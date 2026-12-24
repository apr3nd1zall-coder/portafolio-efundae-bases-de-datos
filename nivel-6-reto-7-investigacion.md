# Investigación sobre seguridad en SGBD

El cifrado en reposo protege los datos de soportes o copias robados. Cifrar el volumen reduce el riesgo si alguien obtiene el disco. Cifrar campos en la aplicación añade protección ante una lectura de la base sin acceso a las claves. Por ejemplo, una ficha de fisioterapia puede conservarse cifrada mientras su identificador técnico permite encontrarla. Las copias deben protegerse igual que los datos activos.

TLS protege el canal frente a observación y modificación y autentica al servidor cuando el cliente verifica su certificado y su nombre. No sustituye a la autorización de cada operación.

La contraseña original no debe guardarse. La aplicación almacena un verificador derivado con una sal distinta por usuario y un coste ajustado. Para acceso real, añadir MFA, limitación de intentos y una lista mantenida de contraseñas filtradas.

[NIST SP 800-63B-4](https://pages.nist.gov/800-63-4/sp800-63b/authenticators/) · [TLS en MongoDB](https://www.mongodb.com/docs/manual/core/security-transport-encryption/).
