# Reto 7 · Rendimiento de la tienda Bojo Bushido

## Método

Prueba local con SQLite 3.53.3 en memoria y Node.js 24. Datos sintéticos reproducibles: 120.000 pedidos, 240.000 líneas y 6.000 clientes posibles. Se desactivaron los índices automáticos para aislar el efecto de los índices explícitos. Cada lectura se calentó cinco veces y se registró la mediana de 41 ejecuciones. Se verificó que los resultados de todas las consultas fueran idénticos antes y después y que la reescritura devolviera exactamente las mismas filas. Ejecutar `node reto-7-benchmark.cjs` para reproducir los planes y las mediciones.

## Lecturas

| Consulta | Sin índices (ms) | Con índices (ms) | Filas devueltas |
| --- | ---: | ---: | ---: |
| Historial de cliente | 5.6722 | 0.0173 | 10 |
| Pendientes con substr(fecha) | 8.606 | 0.6378 | 50 |
| Pendientes con rango de fechas | 8.2306 | 0.0429 | 50 |
| Detalle de pedido | 13.6759 | 0.005 | 2 |

### Cambios observados en EXPLAIN QUERY PLAN

- **Historial**. Antes: `SCAN pedidos`, `USE TEMP B-TREE FOR ORDER BY`. Después: `SEARCH pedidos USING INDEX pedidos_cliente_fecha (cliente=?)`.
- **Pendientes, consulta original**. Antes: `SCAN pedidos`, `USE TEMP B-TREE FOR ORDER BY`. Después: `SEARCH pedidos USING COVERING INDEX pedidos_estado_fecha (estado=?)`.
- **Pendientes, consulta reescrita**. Antes: `SCAN pedidos`, `USE TEMP B-TREE FOR ORDER BY`. Después: `SEARCH pedidos USING COVERING INDEX pedidos_estado_fecha (estado=? AND fecha>? AND fecha<?)`.
- **Detalle**. Antes: `SEARCH p USING INTEGER PRIMARY KEY (rowid=?)`, `SCAN l`. Después: `SEARCH p USING INTEGER PRIMARY KEY (rowid=?)`, `SEARCH l USING INDEX lineas_pedido (pedido=?)`.

El historial recorría todos los pedidos y ordenaba los resultados en una estructura temporal. El índice por cliente, fecha e identificador entrega las filas en el orden requerido. En el listado de pendientes, aplicar `substr` a la columna impedía usar la fecha como límite del índice. El rango semiabierto permite buscar por estado y fecha, con la misma salida que la consulta original. En el detalle, SQLite ya encontraba el pedido por clave primaria. El índice de la clave foránea evita recorrer toda la tabla de líneas.

## Escrituras

Mediana de nueve lotes medidos de 2.000 operaciones, en transacciones revertidas tras cada lote. El cronómetro excluye el inicio y la reversión de la transacción.

| Escritura | Sin índices (ms/lote) | Con índices (ms/lote) |
| --- | ---: | ---: |
| Insertar pedidos | 4.927 | 17.3733 |
| Modificar fecha de pedidos | 14.987 | 31.7684 |
| Eliminar líneas por clave primaria | 10.5448 | 7.8269 |

Insertar y modificar los pedidos fue más lento con los índices, coherente con mantener dos estructuras adicionales. El menor tiempo observado al borrar líneas es una medición de esta ejecución y no demuestra una mejora general: el acceso para borrar usa la clave primaria y el índice secundario añade trabajo de mantenimiento. Las pruebas en memoria tampoco miden E/S de disco, concurrencia ni latencia de red.

## Índices y particiones

Se usaron `pedidos(cliente, fecha DESC, id DESC)`, `pedidos(estado, fecha, id)` y `lineas(pedido)`. Se mantienen los tres para las consultas medidas y se revisarían periódicamente según frecuencia de uso y coste de escritura.

En este volumen, los índices bastaron para los accesos probados y no se aplicó particionamiento. Si crece el histórico y predominan las consultas y la retención por fecha, en un motor con particiones nativas se evaluaría dividir pedidos por mes mediante rangos de fecha, con poda de particiones verificada en los planes y archivado de meses cerrados. Habría que comprobar el historial por cliente sin filtro de fecha, la unicidad de identificadores y las referencias de las líneas antes de migrar. Este ensayo no diagnostica por sí mismo la pérdida de pedidos simulada por el enunciado.

