// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// QUÉ SE TRANSMITE. Es lo único que hay que cambiar para poner otro canal:
// se usa el primero que funcione, en orden. Siempre HTTPS. Ver
// docs/TELEVISION.md.
//
//   Señal en vivo:   { nombre, sitio, senal: 'https://….m3u8' }
//   Canal propio sin computador encendido (videos en bucle, y todos ven lo
//   mismo a la misma hora):
//                    { nombre, programa: [{ titulo, url: 'https://….mp4', segundos: 1800 }] }
globalThis.CANALES = [
  {
    nombre: 'DW Español',
    sitio: 'https://www.dw.com/es',
    senal: 'https://dwamdstream104.akamaized.net/hls/live/2015530/dwstream104/index.m3u8',
  },
];
