# Un consultorio en varios equipos

Con un solo token, el médico tiene su trabajo al día en todos sus equipos, como si tuviera una cuenta, pero sin cuenta: la llave es su frase de acceso. Cada equipo tiene el consultorio completo y funciona sin internet. La licencia es de **un médico, hasta 5 equipos**. Varias personas a la vez son la [integración de una clínica](VISION_RED_LOCAL.md).

## Tres caminos

| Camino | Cuándo se actualiza | Dónde |
|---|---|---|
| **Wifi** (código QR) | Cuando el médico conecta los dos equipos | Cualquier navegador con WebRTC. Sin internet ni servidor |
| **Carpeta** (red local, USB, OneDrive o Drive de escritorio) | Sola | Chrome y Edge de computador |
| **Google Drive** del médico | Sola | Cualquier navegador, con internet. Se ofrece cuando está configurado |

Se pueden usar varios a la vez. «Sola» es: al abrir el consultorio, 15 segundos después de un cambio, cada 3 minutos y al bloquear. La app debe estar abierta.

## Qué garantiza

- **No se pierde nada.** Cada registro lleva cuántas veces lo cambió cada equipo. Si uno es más nuevo, gana. Si dos equipos lo cambiaron sin saberlo el uno del otro, se unen (listas, movimientos) o queda uno y el otro pasa a **Cambios por revisar**.
- **Números sin repetir.** Cada equipo nuevo recibe dos letras propias: `RC-KT000001`, `R-KT000001`.
- **Nada se pisa en pantalla.** Lo de otros equipos entra solo con una lista a la vista, sin diálogos ni nadie escribiendo. Mientras tanto se avisa que está por entrar.
- **Todo viaja cifrado** con la llave del consultorio (AES-256-GCM). En la carpeta o el Drive solo hay archivos ilegibles y el llavero, que se abre con la frase, igual que en un respaldo.
- El borrador y la receta que se están escribiendo se quedan en su equipo hasta guardarlos.

## Límites

- Quitar un equipo hace que deje de sincronizar, pero no borra lo que ya tiene. Si se perdió, hay que quitar también el acceso en la cuenta de Google.
- El tope de equipos se comprueba en el navegador, como el token.
- Un equipo apagado muchos días se pone al día al abrirse; hasta entonces puede mostrar datos viejos. Antes de cerrar la caja conviene actualizar.
- La sincronización no reemplaza los respaldos: si se borra algo, se borra en todos.
- Por wifi, algunas redes de clínicas u hoteles aíslan los equipos entre sí y no los dejan encontrarse.

## Cómo está hecho

- `lib/core/consultorio/sincronizacion/`: versiones, reglas de unión, segmentos cifrados y los tres espacios (`espacio_carpeta`, `espacio_drive`, `directo`).
- `lib/features/consultorio/equipos/`: controlador, pantallas y perfil del médico.
- `web/enlace_directo.js`: WebRTC sin servidores STUN ni TURN, y lectura de QR.
- `web/google.html` recibe el regreso de Google.
- La academia (`/api/google`) solo canjea el permiso de Google, porque exige un secreto que no puede ir en una página pública. No guarda nada y por ahí nunca pasan datos del consultorio.

Pruebas: `test/consultorio/sincronizacion_test.dart`, `test/consultorio/equipos_test.dart` y `node tool/e2e/equipos.mjs` (tres navegadores separados).

## Encender Google Drive

Una sola vez, gratis. Mientras no se haga, la app no ofrece Drive y los otros dos caminos funcionan. Los pasos están en `docs/google-drive.md` de la academia. La app lo detecta sola: no hay que volver a publicarla.
