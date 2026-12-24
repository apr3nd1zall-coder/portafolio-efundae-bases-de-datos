# Nivel 5 · Reto 4 · Oracle CRUD para Konnichiwa

## Diseño

N5_CLIENTES contiene ID, nombre, dirección y teléfono. N5_PEDIDOS contiene ID, cliente, fecha, detalle y monto. Las claves primarias son numéricas. Un cliente puede tener varios pedidos y cada pedido exige un cliente válido. Todos los campos de negocio son obligatorios; el monto admite cero y rechaza negativos. La FK restringe el borrado de clientes con pedidos y dispone de un índice.

## Guía de uso

Ejecutar el [script completo](nivel-5-reto-4-oracle-crud.sql) en un esquema de pruebas Oracle. El paquete TIENDA_N5 ofrece CrearCliente, ObtenerCliente, ActualizarCliente, EliminarCliente, y sus cuatro equivalentes para Pedido. Las lecturas usan un argumento OUT del tipo de fila de la tabla. Los cambios de IDs inexistentes y las lecturas sin coincidencia generan NO_DATA_FOUND. El llamador confirma o revierte la transacción.

Ejemplos en PL/SQL: 
tienda_n5.CrearCliente(901,'Cliente de prueba','Calle A','0001');  
tienda_n5.CrearPedido(902,901,DATE '2026-01-05','Kimono',20);  
tienda_n5.ActualizarPedido(902,901,DATE '2026-01-06','Kimono y cinturón',64.25);  
tienda_n5.EliminarPedido(902);  
tienda_n5.EliminarCliente(901);

Para obtener una fila, declarar primero c N5_CLIENTES%ROWTYPE o p N5_PEDIDOS%ROWTYPE y llamar a tienda_n5.ObtenerCliente(901,c) o tienda_n5.ObtenerPedido(902,p). Ejecutar estas llamadas antes de eliminar las filas. El script incluye un bloque completo con las ocho operaciones.

## Informe de pruebas

Ejecutado como script en Oracle FreeSQL. Se crearon tablas e índice, se compilaron especificación y cuerpo, y el bloque PL/SQL terminó correctamente. Se verificaron las operaciones válidas, así como primaria duplicada, pedido huérfano, monto negativo y la prohibición de borrar un cliente con pedidos. La transacción de prueba se revirtió al final.

```text
OK: Crear y obtener cliente
OK: Actualizar cliente
OK: cliente duplicado rechazado
OK: pedido huerfano rechazado
OK: Crear y obtener pedido con monto cero
OK: Actualizar pedido
OK: monto negativo rechazado
OK: cliente con pedidos protegido
OK: eliminar pedido y verificar ausencia
OK: eliminar cliente y verificar ausencia
OK: Pruebas revertidas
```
