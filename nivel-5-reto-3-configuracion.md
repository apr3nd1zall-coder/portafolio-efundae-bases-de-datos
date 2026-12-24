# Configuración del clúster Galera

Laboratorio desechable en GitHub Actions sobre Ubuntu. La imagen se construyó con MariaDB 10.11.14 (paquete 1:10.11.14-0ubuntu0.24.04.1), Galera 26.4.16-2build4 y rsync. Cada nodo tiene un directorio de datos propio, InnoDB, binlog en formato ROW, innodb_autoinc_lock_mode=2 y wsrep activo. El nombre del clúster es efundae-galera. SST mediante rsync. Docker proporciona los nombres g1 a g4 en una red interna, sin puertos publicados al exterior.

g1 formó el componente primario inicial mediante wsrep-new-cluster. g2 se incorporó usando g1 y g3 usando g1 o g2. Consulté WSREP_CLUSTER_SIZE, WSREP_CLUSTER_STATUS y WSREP_LOCAL_STATE_COMMENT hasta confirmar 3:Primary:Synced en cada servidor. Creé una tabla InnoDB e inserté un pedido en g1. Los tres nodos devolvieron una fila, con wsrep_sync_wait=1 para comprobar la lectura causal.

[Workflow](.github/workflows/nivel-5-reto-3-galera.yml) · [Registro de ejecución](https://github.com/apr3nd1zall-coder/portafolio-efundae-bases-de-datos/actions/runs/51622518119/job/159561611819)
