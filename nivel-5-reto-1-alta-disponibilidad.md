# Nivel 5 · Reto 1 · Alta disponibilidad para la federación

La aplicación web y móvil permitirá buscar profesionales por escuela, ubicación y habilidades y registrar contrataciones. Las escrituras de disponibilidad y reservas necesitan consistencia transaccional. Las búsquedas informativas toleran un pequeño retraso. El diseño usa una región con tres zonas y recuperación separada en otra región.

## Conceptos y ejemplos

- **Alta disponibilidad:** capacidad de mantener un servicio operativo y recuperarlo rápidamente ante un fallo. El objetivo medible es el porcentaje de solicitudes válidas que completan su operación dentro del umbral acordado. Por ejemplo, un comercio debe seguir aceptando pedidos tras perder un servidor.
- **Replicación:** mantenimiento de copias de los datos en nodos diferentes. En modo síncrono, el primario espera confirmación de una réplica para confirmar el cambio; en modo asíncrono puede devolver la respuesta antes. Una agenda puede consultar su catálogo en una réplica asíncrona, pero debe comprobar y confirmar las citas en la base primaria para evitar duplicidades.
- **Clúster:** conjunto de nodos coordinados para prestar un servicio y gestionar fallos. Por ejemplo, un sistema logístico puede redirigir las escrituras a una réplica promovida tras un fallo del primario. El respaldo independiente conserva un punto recuperable ante borrados accidentales o corrupción que se replica.

## Replicación

![Flujo de datos](nivel-5-reto-1-replicacion.svg)

Un único primario PostgreSQL recibe las escrituras. La API confirma la contratación en una transacción con una clave de idempotencia única y una restricción que impida duplicar reservas del mismo intervalo. La búsqueda de disponibilidad inmediatamente anterior al pago lee del primario. El catálogo público puede leer de una réplica si su retraso permanece por debajo del umbral operativo, provisionalmente cinco segundos.

La replicación física transmite el registro WAL. La réplica B confirma la persistencia del WAL antes de que el primario confirme la operación crítica. La réplica C sigue de forma asíncrona mientras B está sana y puede convertirse en síncrona tras ponerse al día. Una réplica sin ese historial no se promociona automáticamente. Para proteger operaciones confirmadas se propone modo síncrono estricto, a costa de bloquear las escrituras mientras no haya una réplica síncrona elegible. El modelo de primario único evita conflictos de escrituras entre sedes y es suficiente para el volumen inicial.

## Clúster y recuperación

![Clúster y conmutación](nivel-5-reto-1-cluster.svg)

- Un par de puntos de entrada redundantes reenvía las escrituras al nodo que Patroni reconoce como líder. Las aplicaciones vuelven a establecer conexiones y reintentan operaciones transitorias usando la misma clave de idempotencia.
- Cada zona aloja un nodo PostgreSQL administrado por Patroni y un miembro de etcd. La mayoría de dos miembros de etcd concede el liderazgo. Si A falla, se promueve una réplica elegible con el WAL requerido. El antiguo primario debe quedar aislado de las escrituras antes de reincorporarse como réplica; se usa fencing o watchdog según la plataforma.
- Si se pierde el cuórum o no hay réplica elegible, se detienen las escrituras. Tras una caída regional se recupera en la región secundaria desde un respaldo base y WAL archivado. No se abre el tráfico hasta verificar integridad, acceso y retraso.
- Objetivos de diseño por validar: RTO de dos minutos ante pérdida de un primario; sin pérdida prevista de commits confirmados en ese escenario si la réplica síncrona persiste y se promociona con seguridad. Para pérdida regional, objetivo inicial de RTO dos horas y RPO quince minutos, sujeto a simulacros y alertas sobre el retraso de archivado.
- Pruebas de aceptación: caída del primario durante una contratación, reintento sin duplicados, pérdida de una zona, pérdida de cuórum y restauración en una base aislada. Medir RTO/RPO y observar latencia de confirmación, retraso de WAL y salud de etcd.

Este entregable es un diseño. Los objetivos y pruebas se proponen para la futura implantación.

