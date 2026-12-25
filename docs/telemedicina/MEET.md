# Vender consultas por Google Meet

Solución temporal sin servidor. La página vive en este mismo sitio (GitHub Pages) y la cita se acuerda por WhatsApp.

## Encenderla
En GitHub → Settings → Secrets and variables → Actions → **Variables**, crea `TELEMEDICINA_PROFESIONALES` con **una línea por profesional** y cinco datos separados por `|`:

```
Nombre completo | Profesión | Registro | WhatsApp | Precio
Ana Ficticia | Médica general | 000001 | 573000000001 | 50000
Luis Ficticio | Psicólogo | 000002 | 573000000002 | 80000
```

- WhatsApp: `57` y diez dígitos. Precio: solo números, en pesos. **Todo será público.**
- Aparecen en el orden de la lista. Cada botón abre el WhatsApp de esa persona.
- Una línea con errores no se publica; «Publicar en GitHub Pages» avisa cuál es. El registro de esa publicación es público y muestra la lista completa: no pongas ahí nada que no quieras publicar.

Vuelve a ejecutar «Publicar en GitHub Pages» después de cada cambio. Para retirar a alguien, borra su línea. Sin ninguna válida, la página vuelve a «en preparación». `TELEMEDICINA_URL` debe quedar vacía.

## Antes de agregar a un profesional
1. Comprueba su título y su registro (en el ReTHUS, si su profesión está ahí).
2. Pregunta quién presta el servicio: cada prestador necesita su propia habilitación en telemedicina.
3. Pídele por escrito permiso para publicar su nombre, registro, número y precio.
4. Acepta esta guía y la política: si la consulta no se pudo hacer, el paciente elige otra hora o recibe su dinero.
5. Cobra en su propia cuenta y lleva la historia clínica en su propio consultorio. No compartan pacientes, claves ni enlaces de Meet.

La página no reparte pagos ni comisiones, y no ve las citas de nadie.

## Cada cita
1. **Acuerda la hora** por WhatsApp y envía los datos de la cuenta.
2. **Verifica el pago en tu banco.** Un pantallazo no prueba nada.
3. **Crea el enlace** en Google Calendar: evento nuevo → «Agregar videollamada de Google Meet». Uno distinto por paciente; repetirlo permite que uno entre en la consulta de otro. En el título, solo «Consulta»: sin nombre ni motivo.
4. **En la llamada**, admite solo a tu paciente. Pídele ver su documento, pregunta dónde está y a quién llamar en una emergencia, y pide el consentimiento.
5. **No grabes** ni uses transcripción o notas automáticas.
6. **Haz la historia en el consultorio**, con la modalidad y el consentimiento anotados, y entrega el PDF por el medio que el paciente acepte.

## Mensajes para copiar
**Pago:** Hola. Tengo libre el [día] a las [hora], hora de Colombia. La consulta cuesta [precio]. Puedes transferir a [cuenta]. Cuando vea el pago en el banco te confirmo. Por favor no envíes síntomas ni exámenes por aquí. Si es una urgencia, llama al 123.

**Confirmación:** Tu cita quedó confirmada: [día], [hora]. Entra 5 minutos antes a este enlace, que es solo tuyo: [enlace]. Ten tu documento a la mano. Si falla, te llamo a este número.

**Consentimiento, leído al empezar:** Esta consulta es a distancia y no puedo examinarte con las manos; si hace falta, te pediré ir en persona. La videollamada pasa por Google Meet y yo no la grabo. Puedes detenerla cuando quieras. Si se corta, te llamo al celular. ¿Aceptas la atención? Y aparte, ¿autorizas que guarde tus datos en tu historia clínica?

Son borradores: que los revise un abogado.

## Lo que esto no resuelve
- **Habilitación.** Sigue haciendo falta declarar la modalidad de telemedicina, uses la plataforma que uses.
- **Google Meet.** La Resolución 1644 de 2026 (art. 24) pide plataformas licenciadas y con certificación de seguridad. No comprobamos que una cuenta gratuita de Gmail sirva para eso: pregúntalo.
- **WhatsApp.** El mismo artículo no lo acepta como plataforma de atención. Úsalo solo para acordar hora y pago.
