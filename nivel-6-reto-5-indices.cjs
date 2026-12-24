const {MongoClient}=require('mongodb');
const assert=require('node:assert/strict');
async function run(){
 const c=new MongoClient(process.env.MONGO_URI||'mongodb://127.0.0.1:27029');
 try{
  const db=c.db('efundae_n6_'+Date.now());
  const col=db.collection('pedidos');
  for(let base=0;base<40000;base+=1000){
   await col.insertMany(Array.from({length:1000},(_,i)=>{
    const id=base+i;
    return {id, cliente:id%239, estado:id%11===0?'enviado':'pendiente', fecha:new Date(Date.UTC(2025,0,1+id%365)), total:10+id%500};
   }));
  }
  const q={cliente:42,estado:'enviado',fecha:{$gte:new Date('2025-01-01')}};
  const get=()=>col.find(q).sort({fecha:-1,id:1}).limit(20);
  const a=await get().explain('executionStats');
  const rows=await get().toArray();
  await col.createIndex({cliente:1,estado:1,fecha:-1,id:1},{name:'cliente_estado_fecha_id'});
  const b=await get().explain('executionStats');
  assert.deepEqual(await get().toArray(),rows);
  assert.ok(a.executionStats.totalDocsExamined>b.executionStats.totalDocsExamined);
  const summary=x=>{const s=x.executionStats;return {plan:x.queryPlanner.winningPlan,devueltos:s.nReturned,examinados:s.totalDocsExamined,claves:s.totalKeysExamined,ms:s.executionTimeMillis}};
  console.log(JSON.stringify({version:(await db.command({buildInfo:1})).version,coleccion:db.databaseName,antes:summary(a),despues:summary(b)},null,2));
 }finally{await c.close();}
}
run().catch(e=>{console.error(e);process.exitCode=1;});

