# Buenas prácticas y lecciones

- Mantener un número impar de votantes y repartirlos entre dominios de fallo en producción. Verificar el componente Primary antes de dirigir escrituras.
- Introducir o retirar nodos de forma escalonada. Vigilar WSREP_READY, estado Synced, tamaño del clúster, retraso y control de flujo. Reequilibrar tráfico solo cuando el nodo esté sincronizado.
- La reincorporación del laboratorio usó un nodo limpio. En un clúster persistente conviene dimensionar gcache para favorecer transferencias incrementales y medir el impacto de una transferencia completa sobre el donante.
- Usar conexiones autenticadas y cifradas y segmentar la red. Este laboratorio usó sockets locales para las comprobaciones y una red interna, sin servicios publicados.
- Conservar copias independientes y ensayar su restauración. La replicación conserva copias en línea, incluido un cambio accidental. No forzar un nuevo componente primario sin identificar primero el nodo con el estado válido.
- Guardar un registro de consenso, lecturas y escrituras antes y después de un fallo. En producción, distinguir recuperación de nodo, de host y de región, y medir los objetivos de recuperación.

[Registro de ejecución](https://github.com/apr3nd1zall-coder/portafolio-efundae-bases-de-datos/actions/runs/51622518119/job/159561611819)
