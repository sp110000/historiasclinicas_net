# Televisión

Tarjeta en las pantallas del token y de la frase y en el Inicio del consultorio: arriba a la derecha en computador, debajo de lo demás en tablet vertical y celular. No se puede quitar, solo minimizar: ahí se apaga, sonido incluido, y queda una cuadrícula de tres columnas con un icono por canal; tocar uno lo abre. No descarga nada hasta que alguien la enciende.

## Cómo está hecha
- `web/tv/`: página aparte con el reproductor (hls.js 1.7.5, código abierto, servido desde el propio sitio y no por CDN).
- La app la abre en un `iframe` con `sandbox="allow-scripts"`: el navegador la trata como otro origen, así que no puede leer el consultorio. Por eso el video puede salir a internet **sin aflojar la CSP de la app**.
- El marco anula el gesto de ampliar del trackpad (`tv.js`). Si no, el navegador amplía la página entera, Flutter cree que la ventana se encogió y la pantalla queda en blanco.
- El service worker no la guarda. Sin internet, con el canal caído o bloqueado por CORS, muestra un mensaje y «Reintentar».
- En un hosting que aplique `web/_headers` (no GitHub Pages), `frame-ancestors 'none'` y la CSP general bloquearían `tv/`: habría que darle sus propias cabeceras.

## Agregar o quitar canales
Cada canal está en dos sitios, con el mismo `id` y en el mismo orden (una prueba lo exige): la dirección en `web/tv/canal.js` y el icono en `lib/features/consultorio/television/canales.dart`. La señal debe ser HTTPS y permitir CORS. `REAL=1 node tool/e2e/television.mjs` comprueba que todos transmitan.

Solo se admiten señales del propio canal o de su proveedor. Las copias en servidores ajenos (TNT, Golden, ESPN, CNN, History, Animal Planet, RCN Novelas… en iptv-org) son retransmisiones sin permiso y no se agregan.

**Derechos:** que una señal sea pública o aparezca en iptv-org no da permiso para mostrarla en un producto propio. Antes de publicar un canal hay que tener la autorización de su dueño.

## Canal propio
1. **Sin computador encendido ni costo de emisión.** Se graban los programas, se suben a un alojamiento que permita enlazar MP4 con CORS y se escribe la lista (`programa`, con la duración real en segundos). El reloj decide qué va al aire: todos ven lo mismo a la misma hora, en bucle, 24/7.
2. **En vivo de verdad.** OBS (código abierto) en un computador encendido, hacia un servicio que entregue una dirección `.m3u8`. Esa dirección va en `senal`. Alguien tiene que pagar o prestar ese servicio y su ancho de banda.

GitHub Pages no sirve para guardar los videos: el sitio admite 1 GB y unos 100 GB de tráfico al mes.
