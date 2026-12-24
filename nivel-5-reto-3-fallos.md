# Prueba de fallo y recuperación

Con tres nodos sincronizados, forcé la parada de g1 mediante docker kill. g2 y g3 mantuvieron mayoría y ambos notificaron 2:Primary:Synced. Inserté un segundo pedido en g2 y verifiqué dos filas en ambos supervivientes.

El contenedor de g1 se sustituyó por uno nuevo, con el directorio de datos recién inicializado, y se unió usando g2 y g3 como semillas. Los tres servidores terminaron en 3:Primary:Synced y cada uno devolvió dos filas.

El ensayo comprobó la recuperación de un nodo ante una caída individual, incluida la escritura durante la degradación. Los contenedores estaban en el mismo runner, de modo que no se simuló la pérdida del host, una zona completa ni una partición de red.

[Registro de ejecución](https://github.com/apr3nd1zall-coder/portafolio-efundae-bases-de-datos/actions/runs/51622518119/job/159561611819)
