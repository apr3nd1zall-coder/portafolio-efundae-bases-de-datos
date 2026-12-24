const {spawnSync}=require('node:child_process');
const fs=require('node:fs');
const path=require('node:path');
const {randomUUID,createHash}=require('node:crypto');

const [mongodump,output]=process.argv.slice(2);
if(!mongodump||!output) throw Error('Uso: node script mongodump.exe directorio');
const database='efundae_n6_backup';
const stamp=new Date().toISOString().replace(/[:.]/g,'')+'-'+randomUUID().slice(0,8);
fs.mkdirSync(output,{recursive:true});
const archive=path.join(output,database+'-'+stamp+'.archive.gz');
const temp=archive+'.tmp';
const log=archive+'.log';

// Invoca directamente el ejecutable oficial con un origen local de laboratorio.
const run=spawnSync(mongodump,['--uri','mongodb://127.0.0.1:27029','--db',database,'--archive='+temp,'--gzip'],{encoding:'utf8',windowsHide:true});
fs.writeFileSync(log,(run.stdout||'')+(run.stderr||''));
if(run.error || run.status!==0 || !fs.existsSync(temp) || fs.statSync(temp).size===0){
 fs.appendFileSync(log,'ERROR: '+String(run.error||run.status)+'\n');
 process.exit(1);
}
// Publica únicamente un archivo no vacío después de que mongodump confirme éxito.
fs.renameSync(temp,archive);
const digest=createHash('sha256').update(fs.readFileSync(archive)).digest('hex');
fs.writeFileSync(archive+'.sha256',digest+'  '+path.basename(archive)+'\n');
fs.appendFileSync(log,'OK: '+archive+'\n');
console.log(archive);

