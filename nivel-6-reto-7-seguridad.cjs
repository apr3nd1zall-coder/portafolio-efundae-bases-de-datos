const { MongoClient } = require('mongodb');
const { randomBytes, scrypt, timingSafeEqual, createCipheriv, createDecipheriv } = require('node:crypto');
const { promisify } = require('node:util');
const assert = require('node:assert/strict');

const derive = promisify(scrypt);
const policyOptions = { N: 131072, r: 8, p: 1, maxmem: 192 * 1024 * 1024 };
const blocklist = new Set(['password123456789','contrasena1234567','abcdefghijklmnop']);
const tlsCAFile = process.env.RETO8_CA;
if (!tlsCAFile) throw Error('Se requiere el certificado de la CA de pruebas.');
const uri = 'mongodb://127.0.0.1:27038';
const clients = [];
const randomPassword = () => randomBytes(32).toString('base64url');

function connect(auth,tls=true) {
  const c = new MongoClient(uri,{tls,...(tls?{tlsCAFile}:{}),auth,authSource:'admin',serverSelectionTimeoutMS:tls?5000:1200});
  clients.push(c);
  return c;
}

function passwordPolicy(value) {
  const normalized = value.normalize('NFC');
  const length = Array.from(normalized).length;
  if(length<15 || length>128 || blocklist.has(normalized.toLowerCase())) throw Error('Clave fuera de política');
  return normalized;
}

async function hashPassword(value) {
  const salt = randomBytes(16);
  const hash = await derive(passwordPolicy(value),salt,32,policyOptions);
  return {algorithm:'scrypt',N:policyOptions.N,r:policyOptions.r,p:policyOptions.p,salt:salt.toString('base64'),hash:hash.toString('base64')};
}

async function verifyPassword(value,record) {
  const hash = Buffer.from(record.hash,'base64');
  const derived = await derive(value.normalize('NFC'),Buffer.from(record.salt,'base64'),hash.length,policyOptions);
  return timingSafeEqual(hash,derived);
}

async function run(){
 const initial = connect();
 const admin = {username:'n6_laboratorio',password:randomPassword()};
 await initial.db('admin').command({createUser:admin.username,pwd:admin.password,roles:['root'],mechanisms:['SCRAM-SHA-256']});
 const root = connect(admin);
 const app = {username:'n6_aplicacion',password:randomPassword()};
 const dbName = 'bojo_fisio_demo';
 await root.db('admin').command({createUser:app.username,pwd:app.password,roles:[{role:'readWrite',db:dbName}],mechanisms:['SCRAM-SHA-256']});
 const db = connect(app).db(dbName);
 assert.equal((await db.command({ping:1})).ok,1);
 await assert.rejects(()=>connect(undefined,false).connect());
 console.log('OK: TLS validado por la CA y conexión en claro rechazada');

 const key = randomBytes(32);
 const iv = randomBytes(12);
 const synthetic = {fechaNacimiento:'1996-02-01',intervenciones:['cirugía simulada'],alergias:['alergia simulada']};
 const plaintext = JSON.stringify(synthetic);
 const cipher = createCipheriv('aes-256-gcm',key,iv);
 const encrypted = Buffer.concat([cipher.update(plaintext,'utf8'),cipher.final()]);
 const records = db.collection('fichas_fisioterapia');
 await records.insertOne({_id:'practica-01',alg:'A256GCM',iv:iv.toString('base64'),tag:cipher.getAuthTag().toString('base64'),datos:encrypted.toString('base64')});
 const stored = await records.findOne({_id:'practica-01'});
 for (const word of [synthetic.fechaNacimiento,...synthetic.intervenciones,...synthetic.alergias]) assert.ok(!JSON.stringify(stored).includes(word));
 const decipher = createDecipheriv('aes-256-gcm',key,Buffer.from(stored.iv,'base64'));
 decipher.setAuthTag(Buffer.from(stored.tag,'base64'));
 assert.deepEqual(JSON.parse(Buffer.concat([decipher.update(Buffer.from(stored.datos,'base64')),decipher.final()]).toString('utf8')),synthetic);
 console.log('OK: los tres campos sensibles se almacenan cifrados y recuperan correctamente');

 await assert.rejects(()=>hashPassword('corta'),/fuera de política/);
 await assert.rejects(()=>hashPassword('abcdefghijklmnop'),/fuera de política/);
 const secret = randomPassword();
 const verifiers = db.collection('verificadores_demo');
 const record = await hashPassword(secret);
 const separate = await hashPassword(secret);
 assert.notEqual(record.salt,separate.salt);
 assert.notEqual(record.hash,separate.hash);
 await verifiers.insertOne({_id:'cuenta-demo',...record});
 const saved = await verifiers.findOne({_id:'cuenta-demo'});
 assert.ok(!JSON.stringify(saved).includes(secret));
 assert.ok(await verifyPassword(secret,saved));
 assert.ok(!(await verifyPassword(randomPassword(),saved)));
 console.log('OK: política aplicada, verificador con sal única, clave correcta aceptada e incorrecta rechazada');
 console.log('Versión MongoDB: '+(await db.command({buildInfo:1})).version);
}
run().catch(e=>{console.error(e.message);process.exitCode=1;}).finally(()=>Promise.all(clients.map(c=>c.close())));

