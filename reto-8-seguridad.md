# Reto 8 · Seguridad de Bojo Bushido

Pruebas efectuadas en MongoDB Community 8.0.20 sobre datos sintéticos, con autorización activa y escucha en 127.0.0.1. El servidor requirió TLS con un certificado validado por el cliente mediante una CA de laboratorio. La identificación de usuarios se hizo con SCRAM-SHA-256.

| Rol | Acceso configurado |
| --- | --- |
| consulta | Leer catálogo |
| desarrollo | Leer, insertar y actualizar catálogo; leer e insertar pedidos |
| administración | Gestionar usuarios y roles de la base y consultar estadísticas |

La cuenta inicial se usó para preparar el laboratorio. Cada cuenta recibió una contraseña independiente de 32 bytes aleatorios generada al provisionarla. No se publican credenciales. Para cuentas persistentes, custodiar los secretos en un gestor y sustituir y revocar credenciales al rotarlas. La regla de generación está en el script de provisión. El administrador de usuarios puede conceder privilegios en su ámbito, por lo que su acceso debe tratarse como privilegiado aunque sus permisos iniciales de lectura sean limitados.

Se cifró el campo de contacto sintético con AES-256-GCM antes de guardarlo. La clave permaneció separada, en memoria. Se comprobó que la fila almacenada no contenía el contacto en claro y se recuperó el valor original. La prueba cubre cifrado de campo, no todo el volumen ni las copias de seguridad. En producción, usar un gestor de claves y auditar altas, cambios de roles y fallos de autenticación.

## Resultado de la ejecución

```text
OK: cifrado de campo y descifrado correcto con la clave separada
OK: consulta lee el catálogo
DENEGADO: consulta modifica catálogo
DENEGADO: consulta lee pedidos
DENEGADO: consulta lee datos privados
OK: desarrollo actualiza catálogo y crea pedidos
DENEGADO: desarrollo borra pedidos
DENEGADO: desarrollo lee datos privados
DENEGADO: desarrollo administra roles
OK: administración consulta metadatos y roles
DENEGADO: administración lee datos privados con los permisos iniciales
DENEGADO: sesión sin autenticar lee catálogo
DENEGADO: contraseña incorrecta
DENEGADO: conexión sin TLS
```

## Reproducción

Instalar el paquete Node.js `mongodb` junto a `reto-8-permisos.cjs`. Arrancar una instancia nueva y vacía de MongoDB en 127.0.0.1:27038 con autorización, TLS obligatorio, un certificado de servidor para 127.0.0.1 y una CA local. Usar autenticación SCRAM para el cliente. Definir `RETO8_CA` con la ruta del certificado de la CA y ejecutar `node reto-8-permisos.cjs`. Usar únicamente una instancia de laboratorio nueva, porque el script crea la primera cuenta administrativa mediante la excepción de conexión local. Detenerla al acabar.

[Usuarios de MongoDB](https://www.mongodb.com/docs/manual/core/security-users/) · [Autenticación SCRAM](https://www.mongodb.com/docs/manual/core/security-scram/)

