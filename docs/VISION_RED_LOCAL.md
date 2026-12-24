# Visión: la clínica conectada, sin internet

> **Estado: visión.** Escrita el 24/12/2026. Solo está construida la página de prueba de la etapa 0. Lo que falta comprobar dice **VERIFICAR**.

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

**Lo que esa prueba no demuestra.** Los dos navegadores estaban en la misma máquina. Falta probar con los equipos reales, su velocidad por wifi y el router de la clínica. **VERIFICAR.**

## Los clientes: clínicas con Windows

Definido el 24/12/2026: la mayoría de los equipos de las clínicas clientes son **Windows** y ya usan otro programa. Esto cambia el diseño:

| Realidad | Qué implica |
|---|---|
| Computadores de escritorio **sin cámara** | El QR no puede ser la forma principal de unir equipos; queda para celulares y tablets |
| Ya comparten carpetas en su red | **Vía principal propuesta:** una carpeta compartida de Windows donde la app deja y recoge los cambios **cifrados**. Sin instalar nada, sin QR y sin que haya que reconectar cada día |
| Navegador Edge o Chrome | Los dos permiten a una página usar una carpeta que la persona elige; la app ya lo hace para el respaldo automático. Firefox no |
| El programa de rayos X guarda o exporta archivos | La app puede vigilar esa carpeta y ofrecer las imágenes nuevas para asignarlas a un paciente |
| Ya tienen un programa con sus pacientes | Empezar **al lado** del programa actual, no en su reemplazo. Importar pacientes desde Excel o CSV. Leer directamente la base de datos de otro programa queda fuera |
| Firewall, antivirus y permisos de Windows | Probar en redes reales. La app no debe pedir permisos de administrador |

**Cómo quedarían las dos vías**

- **Computadores (Windows y Mac):** carpeta compartida. Cada equipo escribe solo sus propios archivos y lee los de los demás, así nadie pisa a nadie. La app revisa cada pocos segundos.
- **Celulares y tablets:** conexión directa por wifi con QR, hacia un computador que tenga cámara. Sin cámara, falta definir la forma.

**VERIFICAR** antes de construir: que Edge y Chrome recuerden el permiso de la carpeta de red al reiniciar, cuánto tarda en verse un cambio y qué pasa si el computador que comparte la carpeta se apaga.

## Precio

- **Un navegador:** token individual.
- **Toda la clínica:** 2 salarios mínimos legales mensuales vigentes en Colombia (aprobado el 24/12/2026). Se anuncia como «en desarrollo» y no se cobra hasta entregarla.

Falta definir cuántos equipos cubre, si el pago es único y si incluye instalación y soporte.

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

El doble QR reemplaza al servidor que normalmente presenta a los dos navegadores. Esta vía es para celulares y tablets; los computadores usarían la carpeta compartida.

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
| 0. Prueba en la clínica | Dos páginas mínimas: conexión directa por wifi (hecha) y carpeta compartida (falta) | Celulares: el Mac, la tablet Huawei y los dos Samsung pasan la foto sin internet. Computadores: dos Windows ven el mismo cambio en menos de 5 s |
| 1. Fotos en vivo | Médico + un equipo de imágenes: unión, pedido, imagen y aviso en la historia | La imagen aparece en menos de 5 s; al cortar y volver el wifi no falta ni se repite nada |
| 2. Personas y roles | Ingreso propio, permisos reales, bitácora con nombre y retiro de equipos | El equipo de rayos X no contiene historias, ni siquiera cifradas |
| 3. Toda la clínica | Agenda, recepción, caja e inventario entre varios equipos | Una jornada completa con 5 equipos y cortes de wifi, sin diferencias |
| 4. Estación (opcional) | Conexión permanente y DICOM | Solo si las etapas anteriores muestran que hace falta |

En la etapa 1 el equipo de imágenes todavía tendría la llave completa, como el secundario de hoy. Solo debe usarlo alguien autorizado a ver las historias, hasta terminar la etapa 2.

## Tus equipos de prueba (24/12/2026)

| Equipo | Papel propuesto | Qué vigilar |
|---|---|---|
| Mac con macOS Monterey | Principal | Chrome dejó de actualizarse en Monterey con la versión 150. Sirve para la prueba; para trabajar con historias conviene un navegador con parches de seguridad o actualizar macOS, si el Mac lo admite. Hay que evitar que se duerma |
| Tablet Huawei | Imágenes o consulta | Es la mayor duda: su navegador puede ser distinto si no tiene Google. **VERIFICAR** con la prueba |
| 2 Samsung | Tomar fotos | Chrome. Al bloquear la pantalla se corta la conexión |

## La prueba de la etapa 0

Página: `https://www.historiasclinicas.net/red.html`. No guarda nada y no toca los datos de la app. **Sin fotos de pacientes.**

1. Con internet, abre primero `www.historiasclinicas.net` en los cuatro equipos (en el Mac y los Samsung, con Chrome) y espera un minuto: así queda guardada para abrir sin internet. Después abre la página de prueba.
2. Desconecta el cable de internet del router, sin apagarlo. Todos siguen en el mismo wifi, y los celulares con los datos móviles apagados.
3. En el Mac: **El principal**. En la tablet: **El otro equipo**. Permite la cámara en ambos.
4. Lee con la tablet el código del Mac; después, con el Mac, la respuesta de la tablet.
5. Pasa una foto y los 10 MB, en los dos sentidos.
6. Apaga el wifi de la tablet 10 segundos y enciéndelo. Luego bloquea su pantalla un minuto.
7. **Copiar resultado** en los dos equipos y guárdalo.
8. **Empezar de nuevo**, y repite con cada Samsung.

Une los equipos de a dos: alcanza para saber si la red y los navegadores sirven. Unir varios a la vez es la etapa 1.

La prueba automática (`tool/e2e/red_local.mjs`) hace lo mismo entre dos Chromium con el sitio apagado, leyendo los QR con una cámara simulada.

## Decisiones pendientes

| # | Pregunta | Propuesta |
|---|---|---|
| 1 | ¿Cuántos equipos y de qué tipo? | **Respondida (24/12/2026):** un Mac, una tablet Huawei y dos Samsung |
| 2 | ¿Qué equipo queda encendido como principal? | El Mac, conectado a la corriente |
| 3 | ¿Cómo entrega las imágenes el equipo de rayos X? | Empezar con foto o JPG |
| 4 | ¿Cómo se cobra a una clínica? | **Respondida:** 2 salarios mínimos. Falta el número de equipos y qué incluye |
| 5 | ¿Quién responde por la custodia y los accesos? | El titular del consultorio; **VERIFICAR** con abogado (Resolución 1995 de 1999 y Ley 1581 de 2012) |
| 6 | ¿Qué programas usan hoy las clínicas y qué pueden exportar? | Preguntarlo a los primeros 3 clientes |
