# Token de acceso (Wompi, sin servidor)

La app vende su acceso con un token. **No hay servidor ni servicios de pago:** solo Wompi, que cobra su comisión por venta. El sitio sigue siendo estático (GitHub Pages) y la app funciona sin conexión.

## Cómo funciona

1. La persona escribe su celular y pulsa **Comprar token**. La app la lleva al enlace de pago de Wompi.
2. Al volver, pulsa **Ya pagué: pedir mi token por WhatsApp**. Se abre WhatsApp con un mensaje listo: celular, código del equipo y número de la transacción.
3. Quien vende comprueba en el panel de Wompi que la transacción esté aprobada, pega el mensaje en `https://www.historiasclinicas.net/emitir.html` y envía el token por WhatsApp.
4. La persona pega el mensaje en **Token de un solo uso** y pulsa **Ingresar**. La app verifica la firma en el equipo, sin conexión, y lo recuerda.

**El paso 3 es manual.** Confirmar un pago de forma automática exige un secreto de Wompi, y un secreto no se puede guardar en un sitio estático.

El token es una firma Ed25519 del código del equipo: 128 caracteres, se pega, no se escribe. No sirve en otro navegador. No vence.

## Configurarlo (una sola vez)

1. **Wompi:** en el panel, crea un enlace de pago con el precio, que admita varios pagos. En la dirección de redirección pon `https://www.historiasclinicas.net/`.
2. **Llave:** abre `emitir.html` en el sitio, crea la llave con una contraseña y **descarga la copia**. Guárdala en dos lugares, nunca en el repositorio.
3. **GitHub:** Settings → Secrets and variables → Actions → **Variables** (ninguna es secreta):

   | Variable | Valor |
   |---|---|
   | `WOMPI_ENLACE` | El enlace de pago, `https://checkout.wompi.co/l/…` |
   | `ACCESO_WHATSAPP` | Tu WhatsApp con indicativo, `573…` |
   | `ACCESO_CLAVE_PUBLICA` | La clave pública que muestra `emitir.html` |

4. Vuelve a ejecutar «Publicar en GitHub Pages».

Si falta alguna o está mal escrita, no se pide token y la app funciona como siempre. Para dejar de pedirlo, borra una y publica.

Si pierdes la llave, crea otra y pon las dos claves públicas separadas por coma: los tokens anteriores siguen sirviendo.

## A quién no se le pide

- A quien ya tiene un consultorio creado en ese navegador, o restaura un respaldo. La custodia de las historias es del médico: nunca se le cierran sus datos.
- A quien ya usaba la historia o la receta en ese navegador (datos del médico, borrador, receta o medicamentos guardados).

## Límites

- La verificación ocurre en el navegador. Alguien con conocimientos técnicos puede saltársela, como en cualquier app que funciona sin servidor.
- Si se borran los datos del navegador, el código del equipo cambia y hace falta otro token o un respaldo.

## Pruebas

`test/consultorio/acceso_test.dart` y, de punta a punta en Chromium, `tool/e2e/acceso.mjs` (sus instrucciones están al inicio del archivo).
