# Reto 6 · Modelado NoSQL para una tienda online

## Elección

MongoDB permite guardar un catálogo con atributos variables y leer un pedido completo en una sola consulta. Cassandra sería adecuada para un flujo masivo de eventos con consultas fijas por clave de partición, y Redis para caché. Para este caso, la consulta del catálogo y la estructura de los pedidos encajan mejor con documentos BSON.

## Colecciones y relaciones

| Colección | Documento de ejemplo | Índices |
| --- | --- | --- |
| productos | {sku: 'KIM-01', nombre: 'Kimono', categoria: 'ropa', atributos: {talla: 'M'}, precioCentimos: 3990, moneda: 'EUR', stock: 12, activo: true} | sku único; categoria, activo y precioCentimos para el catálogo |
| clientes | {emailNormalizado: 'cliente@example.test', nombre: 'Cliente de prueba', fechaAlta: ISODate('2026-01-03')} | emailNormalizado único |
| pedidos | {clienteId: ObjectId(...), claveIdempotencia: 'compra-01', creadoEn: ISODate('2026-01-04'), estado: 'pagado', moneda: 'EUR', lineas: [{productoId: ObjectId(...), sku: 'KIM-01', nombre: 'Kimono', precioUnitarioCentimos: 3990, cantidad: 2}], totalCentimos: 7980} | clienteId y creadoEn descendente; clienteId y claveIdempotencia únicos |

Un cliente puede tener muchos pedidos. Los documentos de pedido referencian al cliente y a los productos. Cada línea conserva SKU, nombre y precio de compra para que el historial no cambie al editar el catálogo. Las líneas se incrustan porque se leen juntas y se limita el tamaño de cada carrito. Los pedidos se guardan por separado para que el historial de un cliente pueda crecer sin inflar su documento.

## Validación y operaciones

- Validador JSON Schema para campos obligatorios, tipos BSON, estado permitido, cantidades positivas y stock no negativo. Guardar importes en céntimos evita errores de redondeo.
- Para listar el catálogo, filtrar por categoría y activo y ordenar por precio. Para el historial, filtrar por clienteId y ordenar por creadoEn descendente. Usar paginación con cursor en listados largos.
- Al confirmar un pedido, comprobar stock con un filtro del tipo stock >= cantidad y decrementar con un update atómico. Si incluye varios SKU, ejecutar las reservas y la inserción del pedido en una transacción en un replica set. Si un SKU no tiene stock, abortar. La clave de idempotencia evita pedidos duplicados en reintentos.
- Medir con explain('executionStats') y revisar documentos examinados antes de introducir más índices. Si el catálogo crece, evaluar partición según la distribución real de lecturas y escrituras antes de seleccionar una clave.

## Ventajas y límites

- Atributos flexibles: una prenda tiene talla y un libro tiene ISBN sin columnas vacías en ambos. El validador protege los campos comunes.
- Lecturas eficientes: el detalle del pedido sale de un solo documento. A cambio, el snapshot duplica datos y debe tratarse como histórico inmutable.
- La referencia de MongoDB no hace cumplir por sí sola la integridad entre colecciones. El servicio valida las referencias al comprar y archiva los productos retirados.
- Las transacciones con varios productos tienen coste y pueden encontrar contención. Conviene mantenerlas cortas y medir antes de escalar. Las líneas se limitan para evitar documentos sobredimensionados.
