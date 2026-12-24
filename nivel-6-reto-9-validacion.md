# Nivel 6 · Reto 9 · Copias programadas de MongoDB

## Configuración

El script llama a mongodump 100.20.1 mediante el sistema operativo. Se usó MongoDB Community 8.0.20, puerto 27029, base local efundae_n6_backup con tres pedidos sintéticos. El proceso requiere lectura en la base de origen y escritura en el directorio de destino. El laboratorio escucha en loopback y no usa cuentas ni datos de producción.

Ejecutar con Node.js 24: node nivel-6-reto-9-backup.cjs RUTA_A_MONGODUMP CARPETA_DESTINO. El script genera un archivo comprimido con nombre UTC único, conserva un log, comprueba el código de salida y solo publica una copia no vacía si el comando fue exitoso. Guarda la huella SHA-256 al lado. El archivo temporal incompleto, si aparece, no se considera una copia válida.

## Programación

1. Crear una tarea en el Programador de tareas de Windows con el usuario actual, sin elevar privilegios y sin ejecutar instancias paralelas.
2. En la acción, elegir node.exe y especificar, entre comillas, las rutas completas del script, mongodump.exe y la carpeta de copias programadas. Fijar como carpeta inicial la del script.
3. Para el ensayo, fijar un disparo a una hora próxima, repetición de un minuto y duración de tres minutos. Activar la opción de iniciar cuando esté disponible si se pierde el inicio previsto.
4. Filtrar los logs por fecha, revisar el resultado y validar la suma antes de restaurar. Ante fallo, confirmar que MongoDB escucha, que existe espacio y que la cuenta puede escribir en el destino. Después, volver a generar la copia y comprobarla.

La frecuencia de un minuto fue solo de laboratorio. En producción, definir la tasa según el RPO, las ventanas de carga y el espacio disponible. Conservar copias independientes y probar restauraciones periódicas.

## Resultado validado

| Prueba | Resultado |
| --- | --- |
| Lanzamiento manual | Archivo comprimido de 418 bytes con tres documentos |
| Programador de tareas | Ejecución automática a las 18:06:30, hora local, código 0 |
| Log de la tarea | mongodump terminó con tres documentos y publicó el archivo de 418 bytes |
| Integridad | SHA-256 recalculado coincide con el manifiesto |
| Restauración aislada | mongorestore restauró tres documentos, cero fallos; datos idénticos al origen |

La primera tarea usaba un archivo PowerShell que la política local impedía ejecutar. Se sustituyó por un comando Node.js que llama directamente a la herramienta de copia, sin modificar la política. La tarea de laboratorio se deshabilitó al concluir. Los archivos de respaldo no se subieron al repositorio.
