# Visión: la clínica conectada, sin internet

> **Estado: visión, sin construir.** Escrita el 24/12/2026. Lo que falta comprobar dice **VERIFICAR**.

## La idea

Todos los equipos de la clínica comparten la información por el wifi del lugar, sin internet y sin servidores en la nube. Lo que uno guarda aparece en los demás en segundos.

**El ejemplo que la define**

1. El médico escribe la historia de Ana en su portátil y pide una radiografía.
2. En la sala de rayos X, el técnico ve el pedido, busca a Ana y agrega las imágenes.
3. En la historia que el médico tiene abierta aparece «2 imágenes nuevas». Las busca, las abre y sigue escribiendo.

Ese día no hubo internet en la clínica.

## ¿Es posible?

**Sí.** Los navegadores pueden hablarse directamente dentro de una misma red (WebRTC). Hace falta un wifi encendido; no hace falta que tenga internet.

**Lo que se probó (24/12/2026).** Dos Chromium separados, sin servidores de conexión y con las reglas de seguridad (CSP) de la app, abrieron un canal directo y pasaron 12 MB en 0,4 s. La huella SHA-256 coincidió. Los datos para conectarse ocupan unos 590 bytes: caben en un QR.

**Lo que esa prueba no demuestra.** Los dos navegadores estaban en la misma máquina. Falta probar con equipos reales: velocidad por wifi, iPhone y Safari, y el router de la clínica. **VERIFICAR.**

## Principios

1. **Cada equipo funciona solo.** Si se cae el wifi, todos siguen trabajando y se ponen al día al volver.
2. **Costo fijo $0.** Sin nube, sin API de pago y sin servidores contratados.
3. **Los datos no salen de la clínica.** Viajan cifrados y se guardan cifrados.
4. **Lo firmado no se toca.** Una historia o un consentimiento sellado se copia, nunca se modifica.
5. **Nada se pierde en silencio.** Si dos personas cambian lo mismo, la app conserva las dos versiones y pregunta.
6. **Cada quien ve lo que necesita**, y queda registrado quién hizo qué.

## Lo que ya existe y lo que falta

| Hoy | Falta |
|---|---|
| Datos cifrados en cada equipo | Conexión entre equipos |
| Equipo secundario: se configura restaurando un respaldo | Unirse con un QR |
| Paquete `.hcpaquete`: se combina a mano, sin duplicar | Lo mismo, automático y continuo |
| El paquete lleva fichas, mediciones, fotos y documentos **nuevos** | Llevar también **cambios**, agenda, estudios de imagen, sesiones, caja e inventario |
| Serie «S» para un solo secundario | Una serie de numeración por equipo |
| Una sola frase abre todo | Personas con su propio ingreso y su rol |
| Bitácora de acciones | Bitácora con el nombre de la persona |

## Cómo funcionaría

**El computador principal** permanece encendido durante la jornada con la app abierta. Los demás equipos se conectan a él y él reparte los cambios.

**Unir un equipo**
1. En el principal: Ajustes → Equipos → «Agregar equipo», y se elige el rol. Aparece un QR.
2. El equipo nuevo lo escanea y muestra otro QR.
3. El principal lo escanea, y se confirma en ambas pantallas.

El doble QR reemplaza al servidor que normalmente presenta a los dos navegadores. Un equipo sin cámara necesita otra forma, como un archivo o un código para pegar.

**Mantenerse al día.** Cada equipo anota sus cambios en orden. Al conectarse, pregunta «¿qué hay después de lo último que vi?» y recibe solo eso. Primero llegan los datos y las miniaturas; la imagen completa, después o al abrirla.

**Si dos personas cambian lo mismo**

| Dato | Regla |
|---|---|
| Imágenes, evoluciones y documentos firmados | Se suman; no chocan |
| Ficha del paciente | Se combina campo por campo; si es el mismo campo, la app pregunta |
| Historia sin terminar | La edita una persona a la vez; los demás ven quién |
| Citas, caja e inventario | Decide el principal. Sin conexión con él quedan «por confirmar» |

## Personas y permisos

| Rol | Puede |
|---|---|
| Médico | Todo lo clínico |
| Rayos X | Ver los pedidos y los datos mínimos para identificar al paciente; agregar imágenes. No lee la historia |
| Recepción | Agenda, datos de contacto y caja |
| Administrador | Equipos, personas y respaldos |

**Es el cambio más delicado.** Hoy todos los equipos comparten una llave que abre todo. Para que un rol sea real y no solo un botón escondido, el equipo de rayos X **no debe recibir** las historias. Si un equipo se pierde, se retira en Ajustes: deja de recibir datos, pero conserva cifrado lo que ya tenía.

## Radiografías

- **Entrada:** foto con el celular o archivo JPG, PNG o PDF exportado por el equipo de rayos X.
- **DICOM** (el formato propio de esos equipos): leer el archivo exportado es posible más adelante. Recibirlo directamente del equipo **no** se puede desde un navegador; exigiría un programa instalado.
- **Identificación:** antes de guardar, la app muestra nombre, documento y fecha de nacimiento para confirmar. Una imagen en el paciente equivocado es el error más grave de este flujo.
- **Uso:** las imágenes sirven de consulta y registro. No reemplazan un monitor ni un visor de diagnóstico. **VERIFICAR** los requisitos con quien lleve la habilitación.
- **Espacio:** 20 estudios al día de 10 MB son unos 4 GB al mes. Los equipos pequeños guardarían miniaturas y pedirían la imagen al principal.

## Límites de hacerlo solo con el navegador

- **La app debe estar abierta.** El celular corta la conexión al bloquear la pantalla; al volver, se pone al día.
- **Reconectar puede pedir el QR otra vez** al cerrar la app o reiniciar un equipo. Es la principal incomodidad.
- **El wifi debe permitir que los equipos se vean.** Muchas redes de invitados lo bloquean.
- **El principal es una pieza crítica:** necesita respaldo diario.

**Si el QR diario cansa**, el paso siguiente es una «estación»: un programa gratuito instalado en el principal que mantiene la conexión y podría recibir DICOM. A cambio hay que instalarlo, actualizarlo y resolver el certificado de seguridad que piden los navegadores. Se decide con lo aprendido en la etapa 1.

## Etapas

| Etapa | Qué entrega | Se aprueba si |
|---|---|---|
| 0. Prueba en la clínica | Una página mínima que conecta dos equipos reales y pasa una foto | Funciona sin internet en Windows, Android y iPhone, con el wifi de la clínica |
| 1. Fotos en vivo | Médico + un equipo de imágenes: QR, pedido, imagen y aviso en la historia | La imagen aparece en menos de 5 s; al cortar y volver el wifi no falta ni se repite nada |
| 2. Personas y roles | Ingreso propio, permisos reales, bitácora con nombre y retiro de equipos | El equipo de rayos X no contiene historias, ni siquiera cifradas |
| 3. Toda la clínica | Agenda, recepción, caja e inventario entre varios equipos | Una jornada completa con 5 equipos y cortes de wifi, sin diferencias |
| 4. Estación (opcional) | Conexión permanente y DICOM | Solo si las etapas anteriores muestran que hace falta |

En la etapa 1 el equipo de imágenes todavía tendría la llave completa, como el secundario de hoy. Solo debe usarlo alguien autorizado a ver las historias, hasta terminar la etapa 2.

## Decisiones pendientes

| # | Pregunta | Propuesta |
|---|---|---|
| 1 | ¿Cuántos equipos y de qué tipo (Windows, Android, iPhone)? | Diseñar para 5 |
| 2 | ¿Qué equipo queda encendido como principal? | El computador del médico o el de recepción |
| 3 | ¿Cómo entrega las imágenes el equipo de rayos X? | Empezar con foto o JPG |
| 4 | ¿Cómo se cobra a una clínica? El token es por navegador | Una licencia de clínica que cubra los equipos unidos al principal |
| 5 | ¿Quién responde por la custodia y los accesos? | El titular del consultorio; **VERIFICAR** con abogado (Resolución 1995 de 1999 y Ley 1581 de 2012) |
