const {MongoClient}=require('mongodb');
const assert=require('node:assert/strict');
async function main(){
 const connection=process.env.N6_ATLAS_URI;
 if(!connection || !connection.startsWith('mongodb+srv://')) throw Error('Falta N6_ATLAS_URI de Atlas');
 const c=new MongoClient(connection,{serverSelectionTimeoutMS:15000});
 try{
  const db=c.db('efundae_nivel6');
  const ping=await db.command({ping:1});
  assert.equal(ping.ok,1);
  const pedidos=db.collection('pedidos');
  const row={_id:'integracion-n6',cliente:'cliente-demo',estado:'pendiente',importeCentimos:2490};
  await pedidos.replaceOne({_id:row._id},row,{upsert:true});
  assert.deepEqual(await pedidos.findOne({_id:row._id}),row);
  await pedidos.updateOne({_id:row._id},{$set:{estado:'verificado'}});
  assert.equal((await pedidos.findOne({_id:row._id})).estado,'verificado');
  console.log('Atlas: ping, escritura, lectura y actualización correctos. Datos sintéticos.');
 }finally{await c.close();}
}
main().catch(e=>{console.error(e.name+': '+(e.codeName||e.code||e.message.replace(/mongodb\+srv:\/\/\S+/g,'[URI oculta]')));process.exitCode=1;});
