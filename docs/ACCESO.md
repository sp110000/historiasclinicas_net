# Token de acceso

La app vende su acceso con un token. **Internet solo hace falta para comprarlo.** Después todo se verifica en el equipo, sin conexión y sin vencimiento.

No hay servicios de pago aparte de la comisión de Wompi. El sitio sigue siendo estático; la venta la hace la academia (`academia.historiasclinicas.net/token`), con el Wompi y el hosting gratuito que ya tiene.

## Cómo funciona

1. La persona escribe su celular y pulsa **Comprar token**. La app abre la academia, que cobra con Wompi.
2. Al aprobarse el pago, la academia la devuelve a `https://www.historiasclinicas.net/?token=…` y la app se activa sola. Una copia llega al correo.
3. La app guarda el token y comprueba su firma en cada arranque, sin conexión.

**Precios** (aprobados el 24/12/2026): $149.999 de lanzamiento y después $390.000. El token activa un navegador; los otros equipos del mismo médico (hasta 5) entran sin otro token y se ponen al día entre sí ([sincronización](SINCRONIZACION.md)). La integración de una clínica cuesta 2 salarios mínimos legales mensuales vigentes y está en desarrollo ([visión](VISION_RED_LOCAL.md)). Se cobra en pesos; la página de compra muestra la equivalencia del día en la moneda del país. Los valores se cambian en la academia (`docs/token.md`), no aquí: esta app no puede consultar tasas sin internet.

El token es una firma Ed25519 de un identificador al azar del navegador. No sirve en otro navegador.

## Si se cae internet

| Momento | Qué pasa |
|---|---|
| Antes de comprar | La app avisa y no sale a una página de error. |
| Al pagar o al volver | **Ya pagué: traer mi token** lo recupera. No se cobra otra vez. |
| Al abrir el enlace con el token | La app ya está guardada en el navegador: abre y se activa sin conexión. |
| Con el token activo | No hace falta internet. |

## Configurarlo (una sola vez)

1. Abre `https://www.historiasclinicas.net/emitir.html`, crea la llave con una contraseña y **descarga la copia**. Guárdala en dos lugares, nunca en el repositorio.
2. En Netlify, pon las variables de la venta: `docs/token.md` del repositorio academia. La llave privada sale de «Copiar llave para Netlify».
3. **Cuando la venta ya funcione**, en GitHub → Settings → Secrets and variables → Actions → **Variables**:

   | Variable | Valor |
   |---|---|
   | `ACCESO_CLAVE_PUBLICA` | La clave pública que muestra `emitir.html`. Reemplaza la que trae `pages.yml`. Para que los tokens anteriores sigan sirviendo, pon las dos separadas por coma. |
   | `ACCESO_WHATSAPP` | Opcional. Tu WhatsApp con indicativo, `573…`: agrega el botón «Ayuda». |
   | `TELEMEDICINA_URL` | Opcional. A dónde lleva el botón «Telemedicina», con `https://`. Sin ella abre `telemedicina.html`, la página que explica que está en preparación. Ponla cuando `https://telemedicina.historiasclinicas.net` ya abra: también cambian `telemedicina.html` y `conoce.html`. La página está en el repositorio `telemedicina`, carpeta `pagina/`. |

4. Vuelve a ejecutar «Publicar en GitHub Pages».

Para dejar de pedir el token, borra la clave de `pages.yml` y la variable, y publica. Si pierdes la llave, crea otra y pon las dos claves públicas separadas por coma: los tokens anteriores siguen sirviendo.

**Enviar un token a mano** (cortesías o ayuda): la persona pulsa «Código de este equipo» → «Copiar» (o «Ayuda»), y eso se pega en `emitir.html`.

## A quién no se le pide

- A quien ya tiene un consultorio creado en ese navegador, o restaura un respaldo. La custodia de las historias es del médico: nunca se le cierran sus datos.

Desde el 24/12/2026 se le pide a todos los demás, también a quien ya usaba la historia o la receta. Lo que tenía guardado no se borra: vuelve a verse al activar.

- **Telemedicina, Academia y Calculadoras** se abren sin token (`publico: true` en `DestinoConsultorio`).

## Límites

- La verificación ocurre en el navegador. Alguien con conocimientos técnicos puede saltársela, como en cualquier app que funciona sin servidor.
- Las demás herramientas del menú se abren desde aquí con el token, pero sus direcciones son públicas. Cada una funciona sin internet después de abrirla una vez con conexión. La academia y los canales de YouTube necesitan internet.
- Si se borran los datos del navegador, el identificador cambia y hace falta otro token o un respaldo.

## Pruebas

`test/consultorio/acceso_test.dart` y, de punta a punta en Chromium, `tool/e2e/acceso.mjs` (sus instrucciones están al inicio del archivo).
