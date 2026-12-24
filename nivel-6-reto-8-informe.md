# Nivel 6 · Reto 8 · Integración de fuentes heterogéneas

## Preparación y diseño

Dos fuentes sintéticas representan pedidos web exportados a CSV y ventas de un sistema legado en SQLite. El destino es PostgreSQL, ejecutado con PGlite. Identifico cada pedido mediante id normalizado y conservo el origen elegido para rastrear el dato. El importe se guarda en céntimos enteros y la fecha como DATE. Las restricciones del destino validan estado, origen y monto; la clave primaria protege de duplicados. Un índice cubre filtros por estado y fecha.

```mermaid
flowchart LR
  A[CSV pedidos web] --> C[ETL: extracción, limpieza y conciliación]
  B[SQLite ventas legadas] --> C
  C --> D[PostgreSQL: pedidos integrados]
  C --> E[Registro de rechazos y conflictos]
  D --> F[Consultas por estado y origen]
```

## Extracción

El [script ETL](nivel-6-reto-8-etl.mjs) lee el [CSV](nivel-6-reto-8-entrada.csv) con csv-parse y extrae SQLite mediante SELECT. El origen SQL queda reproducible desde el mismo script. Leyó cinco registros CSV y tres SQL. El primer intento detectó una línea final con otro fin de línea; se corrigió eliminando únicamente espacio en blanco al final del archivo antes de parsearlo.

## Transformación

Se recortan espacios, se normalizan IDs en mayúsculas y estados en minúsculas, se validan formatos y fechas reales y se convierten importes con coma o punto a céntimos sin aritmética de coma flotante. Una fecha inválida se puso en cuarentena. Se eliminó un duplicado exacto. En el conflicto P-102 prevaleció el sistema SQL, definido como registro autorizado de liquidación; quedó constancia del conflicto.

## Carga

La carga transaccional en PostgreSQL usa INSERT … ON CONFLICT por ID. Los cinco registros resultantes se verificaron con aserciones. Se repitió la carga sobre el mismo destino y se comprobó que la salida era idéntica. La ejecución dejó un [registro JSON de evidencia](nivel-6-reto-8-ejecucion.json).

## Análisis

| Estado | Pedidos | Importe |
| --- | ---: | ---: |
| Pagado | 4 | 50,50 € |
| Pendiente | 1 | 8,00 € |

El agrupamiento por estado distingue importes liquidados y pendientes. El agrupamiento por origen mostró dos registros del CSV y tres del sistema SQL, útil para verificar la contribución de cada fuente y revisar la prioridad ante discrepancias.

Para reproducir con Node.js 24: colocar juntos el CSV y el script, ejecutar npm install @electric-sql/pglite@0.6.4 csv-parse y lanzar node nivel-6-reto-8-etl.mjs. El informe y la evidencia describen datos simulados.
