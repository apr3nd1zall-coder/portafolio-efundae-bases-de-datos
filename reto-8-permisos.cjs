const { MongoClient } = require('mongodb');
const { randomBytes, createCipheriv, createDecipheriv } = require('node:crypto');
const assert = require('node:assert/strict');

const uri = process.env.RETO8_URI || 'mongodb://127.0.0.1:27038';
const dbName = 'bojo_seguridad';
const ca = process.env.RETO8_CA;
if (!ca) throw new Error('Configura RETO8_CA con el certificado local.');
const password = () => randomBytes(32).toString('base64url');
const clients = [];
const checks = [];

function client(auth) {
  const c = new MongoClient(uri, { tls: true, tlsCAFile: ca, auth, authSource: 'admin', serverSelectionTimeoutMS: 4000 });
  clients.push(c);
  return c;
}

async function denied(label, operation) {
  await assert.rejects(operation, error => error.code === 13);
  checks.push('DENEGADO: ' + label);
}

async function run() {
  const root = { username: 'reto8_bootstrap', password: password() };
  const bootstrap = client();
  await bootstrap.db('admin').command({
    createUser: root.username, pwd: root.password, roles: ['root'], mechanisms: ['SCRAM-SHA-256']
  });
  const control = client(root);
  const admin = control.db('admin');
  const db = control.db(dbName);
  await db.createCollection('catalogo');
  await db.createCollection('pedidos');
  await db.createCollection('datos_privados');
  await db.collection('catalogo').insertOne({ sku: 'S-01', nombre: 'Cinturón' });

  const resource = collection => ({ db: dbName, collection });
  const privilege = (collection, ...actions) => ({ resource: resource(collection), actions });
  const matrix = [
    ['administracion', [], [{ role: 'userAdmin', db: dbName }, { role: 'dbAdmin', db: dbName }]],
    ['desarrollo', [privilege('catalogo', 'find', 'insert', 'update'), privilege('pedidos', 'find', 'insert')], []],
    ['consulta', [privilege('catalogo', 'find')], []]
  ];
  const accounts = {};
  for (const [role, privileges, roles] of matrix) {
    await db.command({ createRole: role, privileges, roles });
    const auth = { username: 'reto8_' + role, password: password() };
    await admin.command({ createUser: auth.username, pwd: auth.password, roles: [{ role, db: dbName }], mechanisms: ['SCRAM-SHA-256'] });
    accounts[role] = auth;
  }

  const key = randomBytes(32);
  const iv = randomBytes(12);
  const cipher = createCipheriv('aes-256-gcm', key, iv);
  const original = 'contacto-sintetico@example.test';
  const ciphertext = Buffer.concat([cipher.update(original, 'utf8'), cipher.final()]);
  await db.collection('datos_privados').insertOne({ ciphertext: ciphertext.toString('base64'), iv: iv.toString('base64'), tag: cipher.getAuthTag().toString('base64') });
  const stored = await db.collection('datos_privados').findOne();
  assert.ok(!JSON.stringify(stored).includes(original));
  const decipher = createDecipheriv('aes-256-gcm', key, Buffer.from(stored.iv, 'base64'));
  decipher.setAuthTag(Buffer.from(stored.tag, 'base64'));
  assert.equal(Buffer.concat([decipher.update(Buffer.from(stored.ciphertext, 'base64')), decipher.final()]).toString(), original);
  checks.push('OK: cifrado de campo y descifrado correcto con la clave separada');

  const dev = client(accounts.desarrollo).db(dbName);
  const reader = client(accounts.consulta).db(dbName);
  const operator = client(accounts.administracion).db(dbName);
  assert.equal(await reader.collection('catalogo').countDocuments(), 1);
  checks.push('OK: consulta lee el catálogo');
  await denied('consulta modifica catálogo', () => reader.collection('catalogo').updateOne({ sku: 'S-01' }, { $set: { nombre: 'Incorrecto' } }));
  await denied('consulta lee pedidos', () => reader.collection('pedidos').findOne());
  await denied('consulta lee datos privados', () => reader.collection('datos_privados').findOne());
  await dev.collection('catalogo').updateOne({ sku: 'S-01' }, { $set: { disponible: true } });
  await dev.collection('pedidos').insertOne({ sku: 'S-01', cantidad: 1 });
  assert.equal(await dev.collection('pedidos').countDocuments(), 1);
  checks.push('OK: desarrollo actualiza catálogo y crea pedidos');
  await denied('desarrollo borra pedidos', () => dev.collection('pedidos').deleteOne({ sku: 'S-01' }));
  await denied('desarrollo lee datos privados', () => dev.collection('datos_privados').findOne());
  await denied('desarrollo administra roles', () => dev.command({ createRole: 'sin_autorizacion', privileges: [], roles: [] }));
  const status = await operator.command({ collStats: 'catalogo' });
  assert.equal(status.count, 1);
  const rolesInfo = await operator.command({ rolesInfo: 'consulta' });
  assert.equal(rolesInfo.roles.length, 1);
  checks.push('OK: administración consulta metadatos y roles');
  await denied('administración lee datos privados con los permisos iniciales', () => operator.collection('datos_privados').findOne());
  await denied('sesión sin autenticar lee catálogo', () => bootstrap.db(dbName).collection('catalogo').findOne());
  const invalid = client({ ...accounts.consulta, password: password() });
  await assert.rejects(() => invalid.connect(), e => e.code === 18);
  checks.push('DENEGADO: contraseña incorrecta');
  const plaintext = new MongoClient(uri, { serverSelectionTimeoutMS: 1300 });
  clients.push(plaintext);
  await assert.rejects(() => plaintext.connect());
  checks.push('DENEGADO: conexión sin TLS');
  console.log(checks.join('\n'));
}

run().catch(error => { console.error(error); process.exitCode = 1; })
  .finally(() => Promise.all(clients.map(c => c.close())));

