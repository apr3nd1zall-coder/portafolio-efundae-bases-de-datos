# Reto 9 · Inventario web de Bojo Bushido

La interfaz HTML permite añadir, listar, editar y eliminar materiales. Usa Fetch para llamar a la API HTTP de Node.js. El servidor usa SQLite mediante node:sqlite: crea automáticamente la tabla materiales, conserva los registros en disco y usa consultas preparadas. Elegí este conjunto por su sencillez y porque el ejercicio permite una base local. El prototipo no necesita una cuenta en la nube.

## Configuración y uso

1. Colocar reto-9-servidor.cjs y reto-9-inventario.html en la misma carpeta.
2. Con Node.js 24, ejecutar `node reto-9-servidor.cjs` y abrir http://127.0.0.1:27039.
3. Escribir un nombre y las existencias, y pulsar Añadir. Cada fila permite editar y eliminar. Anterior y Siguiente cambian de página.
4. La base predeterminada es inventario.sqlite en el directorio desde el que se ejecuta. RETO9_DB permite escoger otro archivo; RETO9_PORT cambia el puerto.

## Verificación

En una base nueva se comprobó la respuesta HTML, el alta, la lectura individual y de lista, la edición, la baja y el 404 posterior. Se rechazó una cantidad negativa y una escritura desde un origen ajeno. Las consultas SQL son parametrizadas; los nombres se insertan como texto en la interfaz. Solo se escucha en localhost.

Una prueba HTTP de 55 altas simultáneas devolvió todos los registros en páginas de 50 y 5, sin duplicados. Esta es una comprobación funcional de concurrencia y paginación, no una prueba de capacidad en producción. Para un despliegue habría que añadir autenticación, TLS y valorar una base servidor en función de la carga.
