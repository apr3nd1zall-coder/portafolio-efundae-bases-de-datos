# Nivel 6 · Reto 5 · Integración y monitorización de Atlas

## Configuración e integración verificadas

1. Crear un proyecto de Atlas y elegir el clúster **Free (M0)**. Para la prueba se desplegó eFundaeNivel6 en AWS París (eu-west-3), sin cargar las colecciones de muestra.
2. El asistente añadió la IP de origen a la lista de acceso y creó la cuenta inicial de base de datos. No se abrió la red a todas las direcciones. El usuario inicial tiene permisos administrativos y se usó únicamente para esta comprobación. Para una aplicación persistente, crear un usuario con permisos limitados a la base, guardar la contraseña en un gestor de secretos y retirar el acceso administrativo de la aplicación.
3. En Connect → Drivers and Client Libraries, seleccionar Node.js. Proporcionar la cadena TLS mediante la variable N6_ATLAS_URI, sin guardarla en el repositorio. Instalar el driver oficial con npm install mongodb y arrancar node nivel-6-reto-5-atlas.cjs.
4. La aplicación comprueba el ping, crea o reemplaza un pedido sintético, lee y contrasta sus campos, actualiza el estado y vuelve a leerlo. Resultado observado: «Atlas: ping, escritura, lectura y actualización correctos. Datos sintéticos». La cadena se empleó de forma temporal y no se incluyó en los archivos.

Atlas gestionó el despliegue, la conectividad TLS y el panel de métricas. La configuración M0 se eligió para una prueba funcional; la arquitectura distribuida propuesta en el otro documento se evaluaría aparte.

## Seguridad, monitorización y respuesta

- En Project Alerts → Alert Settings guardé la regla **Connections above 100** para cualquier host del proyecto, con aviso por correo si dura 10 minutos y reenvío tras 60. Verifiqué que la regla aparecía en la lista. No se generó carga artificial sobre el servicio para disparar el correo.
- El sistema también mostraba una regla de porcentaje del límite de conexiones y una de tamaño lógico de clúster gratuito. Una subida de conexiones puede deberse a falta de reutilización del pool, carga legítima o acceso inesperado; la alerta por sí sola no identifica la causa.
- Ante un aviso, revisar las métricas, la hora, los despliegues y el uso de pools. Revisar la actividad del proyecto y las IP autorizadas. Si se detecta acceso inesperado, revocar la IP o credencial afectada, rotar el secreto a través del gestor, verificar el acceso con privilegios mínimos y conservar las evidencias del incidente.

No se publican pantallas de credenciales, IP ni cadenas. Los resultados de la prueba y el código permiten reproducir y auditar la integración.
