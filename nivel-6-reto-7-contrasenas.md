# Política de contraseñas

El script aplica de 15 a 128 caracteres, normaliza Unicode a NFC y rechaza una lista de valores débiles de demostración. Admite frases largas sin imponer mezclas de caracteres. Para producción, reemplazar la lista de prueba por una fuente mantenida y añadir límites de intentos y MFA.

La aplicación deriva un verificador con scrypt (N=131072, r=8, p=1) y una sal aleatoria de 16 bytes. Guarda el algoritmo, los parámetros, la sal y el resultado. La verificación recalcula el valor y compara en tiempo constante. Las cuentas internas de la base usan contraseñas aleatorias y SCRAM-SHA-256.

La ejecución rechazó una contraseña corta y una bloqueada, generó dos sales y verificadores distintos para la misma contraseña y aceptó la clave correcta mientras rechazó la incorrecta. El documento almacenado no contenía la contraseña original.

[Script y pruebas](nivel-6-reto-7-seguridad.cjs) · [NIST, autenticadores](https://pages.nist.gov/800-63-4/sp800-63b/authenticators/).
