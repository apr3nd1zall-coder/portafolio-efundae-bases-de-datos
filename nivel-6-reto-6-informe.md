# Nivel 6 · Reto 6 · Tráfico web en tiempo real

## Diseño

El [esquema SQL](nivel-6-reto-6-trafico.sql) crea trafico_web con clave de identidad, hora del evento con zona horaria, IP de tipo inet, ruta, permanencia en segundos y la hora real de inserción. Los índices permiten filtrar por hora y por página y hora. Las IP pertenecen al rango de documentación 192.0.2.0/24 y todos los eventos son sintéticos.

## Simulación verificada

1. Colocar juntos el SQL y el [simulador](nivel-6-reto-6-simulador.mjs). Instalar la dependencia con npm install @electric-sql/pglite@0.6.4.
2. Ejecutar node nivel-6-reto-6-simulador.mjs. Crea una base temporal, simula 12 visitas e inserta una por segundo mediante consultas parametrizadas. La validación rechaza rutas y duraciones inválidas. Un error de inserción detiene la prueba mostrando el evento afectado.
3. El motor ejecutado fue PostgreSQL 19.0 compilado en WASM mediante PGlite 0.6.4. Las 12 filas se insertaron a lo largo de 11,01 segundos. Las horas de acceso simuladas cubren tres franjas; esto permite comparar horas sin esperar tres horas reales.

## Resultados

| Página | Visitas | Permanencia media (s) |
| --- | ---: | ---: |
| /catalogo | 6 | 65 |
| / | 3 | 15 |
| /contacto | 3 | 35 |

| Hora UTC | Visitas |
| --- | ---: |
| 10:00 | 5 |
| 11:00 | 4 |
| 09:00 | 3 |

El catálogo concentró la mitad de las visitas y obtuvo la permanencia media más alta. Las 10:00 UTC fueron la franja de mayor actividad. Los resultados se verificaron con aserciones; describen exclusivamente la muestra simulada.

## Visualización

![Visitas simuladas por página](nivel-6-reto-6-visitas.svg)

El simulador generó el gráfico SVG a partir de las filas reales de resumen_paginas. Las dos tablas muestran el tráfico por hora y la permanencia por página. En esta ejecución usé PGlite y generé el gráfico desde Node.js. Para reproducir las vistas en pgAdmin, ejecutar el SQL en una base PostgreSQL conectada, importar las visitas de prueba y abrir ambas vistas desde Query Tool. Las columnas pagina y visitas forman los ejes del gráfico de barras; pagina y media_s forman los del gráfico de permanencia.
