# Diario de administración

| Operación | Resultado observado |
| --- | --- |
| Arranque de g1 | 1:Primary:Synced |
| Incorporación de g2 | 2:Primary:Synced |
| Incorporación de g3 | 3:Primary:Synced en g1, g2 y g3 |
| Escritura inicial en g1 | Una fila leída en los tres nodos |
| Alta de g4 | 4:Primary:Synced y una fila visible en g4 |
| Parada ordenada de g4 | g1, g2 y g3 regresaron a 3:Primary:Synced |

El cuarto nodo añadió una copia y capacidad potencial de lectura. Retirarlo redujo ambas. No se instaló un balanceador ni se midió el rendimiento con clientes en paralelo; un balanceador real tendría que excluir un nodo durante su sincronización y volver a incluirlo cuando esté preparado.

[Registro de ejecución](https://github.com/apr3nd1zall-coder/portafolio-efundae-bases-de-datos/actions/runs/51622518119/job/159561611819)
