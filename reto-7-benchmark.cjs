const { DatabaseSync } = require('node:sqlite');
const { performance } = require('node:perf_hooks');
const assert = require('node:assert/strict');
const db = new DatabaseSync(':memory:');

db.exec(`
  PRAGMA automatic_index = OFF;
  CREATE TABLE pedidos (
    id INTEGER PRIMARY KEY,
    cliente INTEGER NOT NULL,
    fecha TEXT NOT NULL,
    estado TEXT NOT NULL,
    importe INTEGER NOT NULL
  );
  CREATE TABLE lineas (
    id INTEGER PRIMARY KEY,
    pedido INTEGER NOT NULL REFERENCES pedidos(id),
    sku TEXT NOT NULL
  );
  BEGIN;
  WITH RECURSIVE n(i) AS (SELECT 1 UNION ALL SELECT i+1 FROM n WHERE i<120000)
  INSERT INTO pedidos
  SELECT i, (i*37)%6000, date('2023-01-01', '+' || ((i*13)%1096) || ' days'),
         CASE WHEN i%19=0 THEN 'pendiente' ELSE 'pagado' END, 500+i%24000
  FROM n;
  INSERT INTO lineas SELECT id*2, id, 'MAT-' || (id%300) FROM pedidos;
  INSERT INTO lineas SELECT id*2+1, id, 'MAT-' || ((id+23)%300) FROM pedidos;
  COMMIT;
  ANALYZE;
`);

const history = "SELECT id, fecha, importe FROM pedidos WHERE cliente=541 ORDER BY fecha DESC,id DESC LIMIT 10";
const pending = "SELECT id, fecha FROM pedidos WHERE estado='pendiente' AND substr(fecha,1,7)='2025-03' ORDER BY fecha,id LIMIT 50";
const rewritten = "SELECT id, fecha FROM pedidos WHERE estado='pendiente' AND fecha>='2025-03-01' AND fecha<'2025-04-01' ORDER BY fecha,id LIMIT 50";
const lines = "SELECT p.id,l.sku FROM pedidos p JOIN lineas l ON l.pedido=p.id WHERE p.id=50000 ORDER BY l.id";

function median(values) {
  values.sort((a,b)=>a-b);
  return Number(values[Math.floor(values.length/2)].toFixed(4));
}

function measure(sql) {
  const stmt = db.prepare(sql);
  for(let i=0;i<5;i++) stmt.all();
  const elapsed = [];
  for(let i=0;i<41;i++){
    const start = performance.now();
    stmt.all();
    elapsed.push(performance.now()-start);
  }
  return {
    median:median(elapsed),
    plan:db.prepare('EXPLAIN QUERY PLAN '+sql).all().map(row=>row.detail),
    rows:stmt.all()
  };
}

function writes() {
  const statements = {
    insert: db.prepare("INSERT INTO pedidos VALUES (?,541,'2025-03-09','pendiente',990)"),
    update: db.prepare("UPDATE pedidos SET fecha='2025-03-10' WHERE id=?"),
    delete: db.prepare("DELETE FROM lineas WHERE id=?")
  };
  const result = {};
  for (const [name,stmt] of Object.entries(statements)) {
    const samples = [];
    for(let trial=0;trial<11;trial++){
      db.exec('BEGIN');
      const start = performance.now();
      for(let i=1;i<=2000;i++) stmt.run(name==='insert' ? 120000+i : i*59);
      const elapsed = performance.now()-start;
      db.exec('ROLLBACK');
      if(trial>1) samples.push(elapsed);
    }
    result[name] = median(samples);
  }
  return result;
}

const queries = {history,pending,rewritten,lines};
const run = () => Object.fromEntries(Object.entries(queries).map(([k,sql])=>[k,measure(sql)]));
const baseline = run();
const writeBefore = writes();

db.exec(`
  CREATE INDEX pedidos_cliente_fecha ON pedidos(cliente,fecha DESC,id DESC);
  CREATE INDEX pedidos_estado_fecha ON pedidos(estado,fecha,id);
  CREATE INDEX lineas_pedido ON lineas(pedido);
  ANALYZE;
`);

const optimized = run();
const writeAfter = writes();
for(const name of Object.keys(queries)) assert.deepEqual(baseline[name].rows,optimized[name].rows);
assert.deepEqual(baseline.pending.rows,optimized.rewritten.rows);
for(const value of [...Object.values(baseline),...Object.values(optimized)]) {
  assert.ok(value.rows.length>0);
  value.count=value.rows.length;
  delete value.rows;
}
console.log(JSON.stringify({version:db.prepare('SELECT sqlite_version() AS version').get().version,baseline,optimized,writeBefore,writeAfter},null,2));

