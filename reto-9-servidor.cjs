const http = require('node:http');
const { DatabaseSync } = require('node:sqlite');
const { readFileSync } = require('node:fs');
const { join } = require('node:path');
const db = new DatabaseSync(process.env.RETO9_DB || 'inventario.sqlite');
const page = readFileSync(join(__dirname, 'reto-9-inventario.html'));
const host = '127.0.0.1';
const port = Number(process.env.RETO9_PORT || 27039);

db.exec(`PRAGMA journal_mode=WAL;
CREATE TABLE IF NOT EXISTS materiales (
 id INTEGER PRIMARY KEY,
 nombre TEXT NOT NULL CHECK(length(nombre) BETWEEN 1 AND 100),
 existencias INTEGER NOT NULL CHECK(existencias BETWEEN 0 AND 1000000)
) STRICT;`);
const list = db.prepare('SELECT * FROM materiales WHERE id > ? ORDER BY id LIMIT 50');
const get = db.prepare('SELECT * FROM materiales WHERE id = ?');
const add = db.prepare('INSERT INTO materiales(nombre,existencias) VALUES (?,?)');
const edit = db.prepare('UPDATE materiales SET nombre=?,existencias=? WHERE id=?');
const remove = db.prepare('DELETE FROM materiales WHERE id=?');

function json(res, status, value) {
  res.writeHead(status, {'Content-Type':'application/json; charset=utf-8','Cache-Control':'no-store','X-Content-Type-Options':'nosniff'});
  res.end(JSON.stringify(value));
}

async function material(req) {
  let body = '', bytes = 0;
  for await (const chunk of req) {
    bytes += chunk.length;
    if(bytes > 4096) throw Object.assign(new Error('Solicitud demasiado grande'),{status:413});
    body += chunk;
  }
  let value;
  try { value = JSON.parse(body); } catch { throw Object.assign(new Error('JSON inválido'),{status:400}); }
  const nombre = typeof value?.nombre === 'string' ? value.nombre.trim() : '';
  const existencias = value?.existencias;
  if (!nombre || nombre.length > 100 || !Number.isInteger(existencias) || existencias < 0 || existencias > 1000000)
    throw Object.assign(new Error('Revisa el nombre y las existencias'),{status:400});
  return {nombre,existencias};
}

http.createServer(async (req,res) => {
  try {
    const allowed = new Set([host+':'+port,'localhost:'+port]);
    if (!allowed.has(req.headers.host)) return json(res,403,{error:'Origen del servidor no válido'});
    const url = new URL(req.url,'http://'+req.headers.host);
    if(req.method === 'GET' && url.pathname === '/') {
      res.writeHead(200,{'Content-Type':'text/html; charset=utf-8','X-Content-Type-Options':'nosniff','Content-Security-Policy':"default-src 'self'; style-src 'unsafe-inline'; script-src 'unsafe-inline'; frame-ancestors 'none'"});
      return res.end(page);
    }
    const match = /^\/api\/materiales(?:\/([1-9][0-9]*))?$/.exec(url.pathname);
    if(!match) return json(res,404,{error:'Ruta no encontrada'});
    if (req.method !== 'GET' && req.headers.origin && req.headers.origin !== url.origin)
      return json(res,403,{error:'Origen no autorizado'});
    const id = match[1] ? Number(match[1]) : null;
    if (id !== null && !Number.isSafeInteger(id)) return json(res,400,{error:'Identificador inválido'});
    if(req.method === 'GET') {
      if(id !== null) {
        const row = get.get(id);
        return row ? json(res,200,row) : json(res,404,{error:'Material no encontrado'});
      }
      const after = Number(url.searchParams.get('after') || 0);
      if(!Number.isSafeInteger(after) || after < 0) return json(res,400,{error:'Cursor inválido'});
      return json(res,200,list.all(after));
    }
    if(req.method === 'POST' && id === null) {
      const row = await material(req);
      const created = add.run(row.nombre,row.existencias);
      return json(res,201,get.get(created.lastInsertRowid));
    }
    if(req.method === 'PUT' && id !== null) {
      const row = await material(req);
      if(!edit.run(row.nombre,row.existencias,id).changes) return json(res,404,{error:'Material no encontrado'});
      return json(res,200,get.get(id));
    }
    if(req.method === 'DELETE' && id !== null) {
      if(!remove.run(id).changes) return json(res,404,{error:'Material no encontrado'});
      return json(res,200,{eliminado:id});
    }
    return json(res,405,{error:'Método no admitido'});
  } catch(e) {
    if(!e.status) console.error(e.message);
    return json(res,e.status || 500,{error:e.status ? e.message : 'Error interno'});
  }
}).listen(port,host,()=>console.log('http://'+host+':'+port));

