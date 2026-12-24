# Implementación de cifrado

Prueba local en MongoDB 8.0.20. La colección fichas_fisioterapia contiene un documento sintético. El cliente serializa fecha de nacimiento, intervenciones y alergias y cifra los tres campos con AES-256-GCM. La colección guarda identificador, algoritmo, IV aleatorio, etiqueta y datos cifrados. No guarda la clave ni el texto en claro. La clave permaneció separada, en memoria. La prueba verificó que los campos no eran visibles en la fila almacenada y que los tres se recuperaban al descifrarla. El ensayo cubre cifrado de campo, sin evaluar el volumen completo ni las copias.

Se creó una CA local y un certificado firmado para 127.0.0.1. MongoDB escuchó solo en loopback con requireTLS y autenticación activa. El driver verificó la CA y el nombre, y rechazó la conexión en claro. Se usó una cuenta de aplicación con readWrite solo en la base de prueba.

Para reproducir: iniciar una instancia aislada y nueva en 127.0.0.1:27038 con autorización, TLS obligatorio y certificado con SAN para ese host. Instalar el driver Node mongodb, definir RETO8_CA con la ruta del certificado de la CA y ejecutar [el script](nivel-6-reto-7-seguridad.cjs). Se usa la excepción local de MongoDB para crear la primera cuenta, por lo que la instancia debe estar vacía.
