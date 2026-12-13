# Acceso por key de PANTHER

La aplicación muestra una pantalla de acceso antes del editor. La clave se comprueba mediante un endpoint HTTPS; **no** existe una key maestra incorporada a la IPA.

## Activación del servidor
1. En `project.yml`, cambia `https://license.example.com/api/license/validate` por tu endpoint real HTTPS.
2. El endpoint debe aceptar `POST` con `Content-Type: application/json` y el cuerpo `{"key":"PANTHER-XXXX-XXXX-XXXX"}`.
3. Responde con `{"valid":true,"expires_at":"2027-01-31T23:59:59Z"}` para una key activa, o `{"valid":false,"message":"Key vencida"}` para una key rechazada. Usa códigos HTTP 401/403 para claves no autorizadas.
4. Las keys, sus expiraciones y revocaciones deben residir en un servidor privado o una base de datos con controles de acceso, no en el repositorio. Protege el endpoint frente a abuso y evita registrar keys completas.
5. Cuando se vuelve a iniciar la app, la key guardada se valida de nuevo en el servidor. Al cerrar sesión se elimina la key local. La app no permite entrar sin conexión.

## Importante
La URL `license.example.com` es **solo un marcador de posición**: la activación no funcionará hasta conectar el servidor real. El login es una medida de control de acceso de la interfaz: en una app distribuida públicamente, la lógica cliente puede ser modificada. No almacenes secretos ni funciones protegidas únicamente en la IPA. Este cambio todavía no está compilado o probado en iPhone.
