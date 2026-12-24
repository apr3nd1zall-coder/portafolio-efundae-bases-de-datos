import { PGlite } from '@electric-sql/pglite';
import { readFile,writeFile } from 'node:fs/promises';
import { setTimeout as wait } from 'node:timers/promises';
import assert from 'node:assert/strict';

const db = new PGlite();
const fromHere = name => new URL(name,import.meta.url);
const sql = await readFile(fromHere('nivel-6-reto-6-trafico.sql'),'utf8');
const steps = [
  [9,'/',10],[9,'/catalogo',40],[9,'/catalogo',50],
  [10,'/',20],[10,'/catalogo',60],[10,'/catalogo',70],
  [10,'/contacto',30],[10,'/catalogo',80],[11,'/contacto',36],
  [11,'/',15],[11,'/catalogo',90],[11,'/contacto',39]
];

function validate(index,hour,page,seconds) {
  assert.ok(Number.isInteger(index) && index >= 0);
  assert.ok(Number.isInteger(hour) && hour >= 0 && hour < 24);
  assert.match(page,/^\/[a-z]*$/);
  assert.ok(Number.isInteger(seconds) && seconds >= 0 && seconds <= 3600);
}

async function ingest(index,[hour,page,seconds]) {
  validate(index,hour,page,seconds);
  const eventTime = new Date(Date.UTC(2026,0,15,hour,index,0)).toISOString();
  const ip = '192.0.2.'+(index+1);
  try {
    await db.query(
      'INSERT INTO trafico_web(acceso,ip,pagina,permanencia_s) VALUES ($1,$2,$3,$4)',
      [eventTime,ip,page,seconds]
    );
  } catch(error) {
    throw new Error('No se pudo insertar el evento '+(index+1),{cause:error});
  }
}

function escapeXml(text) {
  return String(text).replaceAll('&','&amp;').replaceAll('<','&lt;').replaceAll('>','&gt;');
}
function chart(rows) {
  const scale = Math.max(...rows.map(r=>r.visitas));
  const svg = [
    '<svg xmlns="http://www.w3.org/2000/svg" width="640" height="270" viewBox="0 0 640 270" role="img" aria-labelledby="t">',
    '<title id="t">Visitas simuladas por página</title>',
    '<rect width="640" height="270" fill="#f3f6f7"/>',
    '<text x="30" y="46" font-family="system-ui,sans-serif" font-size="24" fill="#193742">Visitas simuladas por página</text>'
  ];
  rows.forEach((row,i)=>{
    const y=77+i*55;
    const width=Math.round(365*row.visitas/scale);
    svg.push('<text x="30" y="'+(y+22)+'" font-family="system-ui,sans-serif" font-size="16">'+escapeXml(row.pagina)+'</text>');
    svg.push('<rect x="150" y="'+y+'" width="'+width+'" height="30" rx="4" fill="#146b77"/>');
    svg.push('<text x="'+(162+width)+'" y="'+(y+22)+'" font-family="system-ui,sans-serif" font-size="16">'+row.visitas+'</text>');
  });
  svg.push('</svg>');
  return svg.join('\n');
}

try {
  await db.exec(sql);
  const start = performance.now();
  for(const [index,event] of steps.entries()){
    if(index) await wait(Math.max(0,1000*index-(performance.now()-start)));
    await ingest(index,event);
  }
  const pages = (await db.query('SELECT * FROM resumen_paginas ORDER BY visitas DESC,pagina')).rows;
  const hours = (await db.query("SELECT to_char(hora_utc,'HH24:MI') AS hora,visitas FROM resumen_horas ORDER BY visitas DESC,hora_utc")).rows;
  const cadence = (await db.query('SELECT count(*)::int AS total, round(extract(epoch FROM max(insertado_en)-min(insertado_en)),2)::float8 AS lapso_s FROM trafico_web')).rows[0];
  const version = (await db.query('SELECT version() AS version')).rows[0].version;
  assert.equal(cadence.total,12);
  assert.ok(cadence.lapso_s >= 10);
  assert.deepEqual(pages,[{pagina:'/catalogo',visitas:6,media_s:65},{pagina:'/',visitas:3,media_s:15},{pagina:'/contacto',visitas:3,media_s:35}]);
  assert.deepEqual(hours,[{hora:'10:00',visitas:5},{hora:'11:00',visitas:4},{hora:'09:00',visitas:3}]);
  await writeFile(fromHere('nivel-6-reto-6-visitas.svg'),chart(pages));
  console.log(JSON.stringify({version,cadence,pages,hours},null,2));
}finally{
  await db.close();
}

