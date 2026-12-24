import { readFile,writeFile } from 'node:fs/promises';
import { DatabaseSync } from 'node:sqlite';
import { PGlite } from '@electric-sql/pglite';
import { parse } from 'csv-parse/sync';
import assert from 'node:assert/strict';

const base = name => new URL(name,import.meta.url);
const file = await readFile(base('nivel-6-reto-8-entrada.csv'),'utf8');
const archive = new DatabaseSync(':memory:');
const warehouse = new PGlite();

function money(value){
 const normalized=String(value).trim().replace(',','.');
 if(!/^\d{1,7}(?:\.\d{1,2})?$/.test(normalized))throw Error('Monto inválido');
 const [whole,fraction='']=normalized.split('.');
 return Number(whole)*100+Number(fraction.padEnd(2,'0'));
}

function clean(raw,source){
 const id=raw.id.trim().toUpperCase();
 const cliente=raw.cliente.trim().toUpperCase();
 const estado=raw.estado.trim().toLowerCase();
 const fecha=raw.fecha.trim();
 const parsed=new Date(fecha+'T00:00:00Z');
 if(!/^P-\d+$/.test(id)||!/^C\d+$/.test(cliente))throw Error('Identificador inválido');
 if(!/^\d{4}-\d{2}-\d{2}$/.test(fecha)||!Number.isFinite(parsed.getTime())||parsed.toISOString().slice(0,10)!==fecha)throw Error('Fecha inválida');
 if(!['pagado','pendiente'].includes(estado))throw Error('Estado inválido');
 return {id,cliente,estado,fecha,centimos:money(raw.monto),origen:source};
}

async function load(rows){
 await warehouse.transaction(async trx=>{
  for(const row of rows) await trx.query(
   'INSERT INTO pedidos_integrados VALUES ($1,$2,$3,$4,$5,$6) ON CONFLICT(id) DO UPDATE SET cliente=EXCLUDED.cliente,estado=EXCLUDED.estado,fecha=EXCLUDED.fecha,centimos=EXCLUDED.centimos,origen=EXCLUDED.origen',
   [row.id,row.cliente,row.estado,row.fecha,row.centimos,row.origen]
  );
 });
 const rowsAfter=(await warehouse.query('SELECT id,cliente,estado,centimos,origen FROM pedidos_integrados ORDER BY id')).rows;
 return rowsAfter;
}

try{
 archive.exec(`CREATE TABLE ventas(id TEXT PRIMARY KEY, cliente TEXT NOT NULL, fecha TEXT NOT NULL, monto TEXT NOT NULL, estado TEXT NOT NULL);
 INSERT INTO ventas VALUES ('P-102','C02','2026-01-04','21.00','pagado'), ('P-105','C03','2026-01-07','8.00','pendiente'), ('P-106','C04','2026-01-08','11.25','pagado');`);
 const fromCsv=parse(file.trimEnd(),{columns:true,bom:true,skip_empty_lines:true});
 const fromSql=archive.prepare('SELECT * FROM ventas ORDER BY id').all();
 const accepted=new Map(), rejected=[], conflicts=[];
 let duplicated=0;
 for(const [source,rows] of [['csv',fromCsv],['sql',fromSql]]){
  for(const input of rows){
   let row;
   try{row=clean(input,source);}catch(e){rejected.push({id:input.id,source,reason:e.message});continue;}
   const prior=accepted.get(row.id);
   if(prior){
    const same=['cliente','estado','fecha','centimos'].every(key=>row[key]===prior[key]);
    if(same){duplicated++;continue;}
    conflicts.push({id:row.id,kept:source==='sql'?'sql':prior.origen,previous:prior.origen,incoming:source});
    if(source!=='sql'||prior.origen==='sql')continue;
   }
   accepted.set(row.id,row);
  }
 }
 await warehouse.exec(`CREATE TABLE pedidos_integrados(
   id text PRIMARY KEY,cliente text NOT NULL,
   estado text NOT NULL CHECK(estado IN ('pagado','pendiente')),
   fecha date NOT NULL,centimos integer NOT NULL CHECK(centimos>=0),
   origen text NOT NULL CHECK(origen IN ('csv','sql'))
 ); CREATE INDEX pedidos_integrados_estado_fecha ON pedidos_integrados(estado,fecha);`);
 const first=await load([...accepted.values()]);
 assert.deepEqual(await load([...accepted.values()]),first);
 assert.equal(first.length,5);
 assert.equal(first.find(row=>row.id==='P-102').centimos,2100);
 assert.equal(rejected.length,1);
 assert.equal(conflicts.length,1);
 assert.equal(duplicated,1);
 const byStatus=(await warehouse.query('SELECT estado,count(*)::int AS pedidos,sum(centimos)::int AS centimos FROM pedidos_integrados GROUP BY estado ORDER BY estado')).rows;
 const bySource=(await warehouse.query('SELECT origen,count(*)::int AS pedidos FROM pedidos_integrados GROUP BY origen ORDER BY origen')).rows;
 assert.deepEqual(byStatus,[{estado:'pagado',pedidos:4,centimos:5050},{estado:'pendiente',pedidos:1,centimos:800}]);
 const evidence={csv:fromCsv.length,sql:fromSql.length,rejected,duplicated,conflicts,loaded:first.length,byStatus,bySource,replayVerified:true};
 await writeFile(base('nivel-6-reto-8-ejecucion.json'),JSON.stringify(evidence,null,2)+'\n');
 console.log(JSON.stringify(evidence,null,2));
}finally{archive.close();await warehouse.close();}


