# Nivel 6 · Reto 5 · MongoDB avanzado

## Prueba local de índices

MongoDB 8.0.20 y driver oficial para Node.js. El script crea una colección de pedidos con 40.000 documentos sintéticos. Se aplica el mismo filtro por cliente, estado y fecha antes y después, con orden fecha descendente y desempate por id ascendente, y se verifica igualdad de resultados.

| Métrica de explain('executionStats') | Antes | Después |
| --- | ---: | ---: |
| Documentos examinados | 40.000 | 15 |
| Claves examinadas | 0 | 15 |
| Documentos devueltos | 15 | 15 |
| Tiempo reportado en una ejecución (ms) | 17 | 9 |

Antes: COLLSCAN y SORT. Después: IXSCAN sobre cliente_estado_fecha_id, FETCH y LIMIT. Las dos igualdades encabezan el índice y el tramo fecha/id permite recuperar las filas en el orden solicitado. Un FETCH sigue siendo necesario porque la consulta devuelve el documento completo. El tiempo es una observación puntual y no sustituye una serie de medidas. El índice añade almacenamiento y mantenimiento en escrituras.

Para repetir la prueba, instalar el driver con npm install mongodb, iniciar una instancia de laboratorio y ejecutar node nivel-6-reto-5-indices.cjs. MONGO_URI cambia la conexión; la predeterminada es localhost:27029. La prueba crea una base nueva con datos sintéticos.

## Diseño de replicación y fragmentación

```mermaid
flowchart LR
  A[Aplicación] --> R[Dos enrutadores mongos]
  R --> C[Config servers: replica set de 3 miembros]
  R --> S1[Shard 1: replica set de 3 miembros]
  R --> S2[Shard 2: replica set de 3 miembros]
```

Cada shard tiene su propio primario y dos secundarios distribuidos en tres zonas. Con mayoría, el conjunto elige un nuevo primario si el anterior falla. mongos encamina operaciones y se apoya en los metadatos de los config servers, también replicados. El balanceador redistribuye rangos entre shards. Para el historial de pedidos, una clave hash que use cliente facilita distribuir clientes y dirigir búsquedas cuando se conoce el identificador. Los informes globales por fecha pueden consultar varios shards y conviene evaluarlos con datos representativos, especialmente si algunos clientes concentran mucho tráfico. Usar escrituras confirmadas por mayoría para pedidos y leer del primario cuando se necesite confirmar un cambio reciente.

Este diseño es una propuesta para un entorno distribuido. La prueba de índices anterior se ejecutó en una instancia local. La demostración de integración con Atlas y las alertas se documentarán tras disponer de la cuenta.

