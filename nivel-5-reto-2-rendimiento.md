# Nivel 5 · Reto 2 · Optimización en SQL Server

## Método

Ejecutado en OneCompiler sobre SQL Server 2022, versión 16.0.4275.2, sin instalaciones locales. Usé 10.000 clientes y 100.000 pedidos sintéticos según el esquema del monasterio. El [script reproducible](nivel-5-reto-2-benchmark.sql) crea el esquema desde cero, actualiza estadísticas y ejecuta las mismas consultas con y sin los índices no agrupados. En ambas fases, SELECT INTO materializa la salida temporalmente para comprobar filas, en lugar de imprimir miles de registros. STATISTICS PROFILE devuelve los operadores del plan real y sus estimaciones. STATISTICS IO mide lecturas lógicas. Se comparan páginas de las tablas de origen, no duración de red o tiempo de carga de la web.

## Resultados

| Consulta | Plan inicial | Plan tras crear índices | Lecturas lógicas antes → después | Filas |
| --- | --- | --- | ---: | ---: |
| Pedidos con Monto > 1000 | Clustered Index Scan en Pedidos | Index Seek en IX_R5_Monto | 521 → 11 | 1.408 |
| Clientes y pedidos enviados | Merge Join con escaneos en Pedidos y Clientes | Merge Join; Index Seek en Pedidos y escaneo en Clientes | 593 → 91 | 3.448 |
| Pedidos de 2022 agrupados por cliente | Clustered Index Scan y Hash Match (Aggregate) | Index Seek por fecha y Hash Match (Aggregate) | 521 → 29 | 200 |

## Evidencia del motor


tabla o consulta | antes | después
-----------------|-------|--------
Pedidos: monto | logical reads 521 | logical reads 11
Pedidos: enviados | logical reads 521 | logical reads 19
Clientes: enviados | logical reads 72 | logical reads 72
Pedidos: anual | logical reads 521 | logical reads 29

El recuento y la suma de comprobación de filas coincidieron en ambos estados para cada consulta: monto 1.408 / 923927398; enviados 3.448 / -2035290511; anual 200 / 3200. La suma de comprobación es una verificación auxiliar y no una prueba criptográfica.

## Decisiones

- Monto: filtro selectivo. El índice por Monto cubre las columnas de salida y evita consultar filas de la tabla base por cada coincidencia.
- Enviados: el índice empieza por Estado e incluye ClienteID como segunda clave, junto con las columnas necesarias. Se conserva Merge Join: con Estado fijo, las filas del índice están ordenadas por ClienteID. El escaneo de Clientes sigue leyendo 72 páginas, así que la reducción procede íntegramente de Pedidos.
- Anual: se expresa el filtro como intervalo semiabierto, comparable a BETWEEN para la columna DATE, y se mantiene igual en las dos mediciones. El índice de cobertura permite buscar el rango y leer ClienteID. La agregación por hash se mantiene porque el índice da prioridad al orden por fecha.
- Las reducciones observadas en lecturas fueron del 97,9 %, 84,7 % y 94,4 %. Estos porcentajes corresponden a este conjunto de prueba. Los índices ocupan espacio y deben mantenerse al escribir. Revisaría su uso con carga representativa antes de conservarlos en producción. No se implantaron particiones en esta prueba.
