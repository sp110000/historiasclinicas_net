// Prueba de red local (docs/VISION_RED_LOCAL.md, etapa 0): dos navegadores se
// unen con dos códigos QR y se pasan una foto por WebRTC, sin ningún servidor.
'use strict';

const $ = (id) => document.getElementById(id);
const mostrar = (...ids) => {
  for (const s of ['inicio', 'mostrar', 'leer', 'pasar']) $(s).hidden = !ids.includes(s);
};
const inicio = performance.now();
const segundos = (ms) => `${(ms / 1000).toFixed(1).replace('.', ',')} s`;
function anotar(texto) {
  $('registro').textContent += `[${segundos(performance.now() - inicio)}] ${texto}\n`;
}
function estado(texto, clase = '') {
  $('estado').textContent = texto;
  $('estado').className = clase;
}
/** Conecta un botón; si algo falla, se ve en pantalla y queda en el resultado. */
function alPulsar(id, accion) {
  $(id).addEventListener('click', async () => {
    $(id).disabled = true;
    try {
      await accion();
    } catch (e) {
      estado(e.message, 'mal');
      anotar(`Error: ${e.name}: ${e.message}`);
    } finally {
      $(id).disabled = false;
    }
  });
}

// ───────────── Código: lo mínimo de la descripción WebRTC, para un QR legible
const b64 = (hex) => btoa(String.fromCharCode(...hex.split(':').map((h) => parseInt(h, 16))));
const deB64 = (s) => [...atob(s)].map((c) => c.charCodeAt(0).toString(16).padStart(2, '0').toUpperCase()).join(':');

function aCodigo({ type, sdp }) {
  const uno = (re) => sdp.match(re)[1].trim();
  const direcciones = [...sdp.matchAll(/^a=candidate:\S+ 1 udp \d+ (\S+) (\d+) typ host/gim)]
    .map((m) => `${m[1]} ${m[2]}`)
    .sort((a, b) => a.includes(':') - b.includes(':')) // primero IPv4
    .slice(0, 5);
  if (!direcciones.length) throw new Error('Este equipo no tiene red. Conéctalo al wifi y empieza de nuevo.');
  return ['HC1', type, uno(/^a=ice-ufrag:(.*)$/m), uno(/^a=ice-pwd:(.*)$/m),
    b64(uno(/^a=fingerprint:sha-256 (.*)$/im)), direcciones.join(',')].join('|');
}

function deCodigo(texto, tipo) {
  const p = texto.trim().split('|');
  if (p.length !== 6 || p[0] !== 'HC1') return null;
  if (p[1] !== tipo) return null;
  const candidatos = p[5].split(',').map((d, i) => {
    const [ip, puerto] = d.split(' ');
    return `a=candidate:${i + 1} 1 udp ${2113937151 - i} ${ip} ${puerto} typ host`;
  });
  return { type: tipo, sdp: ['v=0', 'o=- 1 2 IN IP4 127.0.0.1', 's=-', 't=0 0', 'a=group:BUNDLE 0',
    'm=application 9 UDP/DTLS/SCTP webrtc-datachannel', 'c=IN IP4 0.0.0.0', `a=ice-ufrag:${p[2]}`, `a=ice-pwd:${p[3]}`,
    `a=fingerprint:sha-256 ${deB64(p[4])}`, `a=setup:${tipo === 'offer' ? 'actpass' : 'active'}`, 'a=mid:0',
    'a=sctp-port:5000', 'a=max-message-size:262144', ...candidatos, ''].join('\r\n') };
}

function dibujar(codigo) {
  const qr = qrcode(0, 'L');
  qr.addData(codigo);
  qr.make();
  const n = qr.getModuleCount(), margen = 4, e = 8, c = $('qr');
  c.width = c.height = (n + margen * 2) * e;
  const x = c.getContext('2d');
  x.fillStyle = '#fff';
  x.fillRect(0, 0, c.width, c.height);
  x.fillStyle = '#000';
  for (let f = 0; f < n; f++) for (let k = 0; k < n; k++) if (qr.isDark(f, k)) x.fillRect((k + margen) * e, (f + margen) * e, e, e);
  $('codigo').value = codigo;
}

// ───────────── Cámara
let camara = null;
/** Con la cámara permitida, el navegador entrega la dirección real del equipo. */
async function abrirCamara() {
  if (camara?.active) return;
  try {
    camara = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment', width: { ideal: 1280 } } });
  } catch (e) {
    camara = null;
    anotar(`Sin cámara (${e.name}): se usa el código para copiar y pegar.`);
  }
}
function cerrarCamara() {
  camara?.getTracks().forEach((t) => t.stop());
  camara = null;
}

/** Espera el código del otro equipo, por la cámara o pegado. */
async function leer(tipo, titulo) {
  $('titulo-leer').textContent = titulo;
  $('pegado').value = '';
  mostrar('leer');
  await abrirCamara();
  $('camara').hidden = !camara;
  $('sin-camara').open = !camara;
  const video = $('camara');
  if (camara) {
    video.srcObject = camara;
    await video.play();
  }
  const lienzo = document.createElement('canvas'), x = lienzo.getContext('2d', { willReadFrequently: true });
  return new Promise((listo) => {
    let fin = false;
    const terminar = (d) => {
      fin = true;
      video.srcObject = null;
      listo(d);
    };
    alPulsarCodigo = () => {
      const d = deCodigo($('pegado').value, tipo);
      if (!d) throw new Error('Ese código no es el que corresponde. Cópialo completo del otro equipo.');
      terminar(d);
    };
    const mirar = () => {
      if (fin || !camara) return;
      if (video.videoWidth) {
        const k = Math.min(1, 800 / video.videoWidth);
        lienzo.width = video.videoWidth * k;
        lienzo.height = video.videoHeight * k;
        x.drawImage(video, 0, 0, lienzo.width, lienzo.height);
        const r = jsQR(x.getImageData(0, 0, lienzo.width, lienzo.height).data, lienzo.width, lienzo.height, { inversionAttempts: 'dontInvert' });
        const d = r && deCodigo(r.data, tipo);
        if (d) return terminar(d);
      }
      setTimeout(mirar, 120);
    };
    mirar();
  });
}
let alPulsarCodigo = () => {};
alPulsar('usar-codigo', () => alPulsarCodigo());

// ───────────── Conexión
let pc, canal, conectado = false, cortadoEn = 0;

function crearConexion() {
  pc = new RTCPeerConnection({ iceServers: [] });
  pc.addEventListener('connectionstatechange', () => {
    const s = pc.connectionState;
    if (s === 'connected' && cortadoEn) {
      anotar(`Volvió sola después de ${segundos(performance.now() - cortadoEn)}.`);
      cortadoEn = 0;
      estado('Conectados', 'bien');
    } else if (s === 'disconnected' && conectado) {
      cortadoEn ||= performance.now();
      anotar('Se cortó la conexión.');
      estado('Se cortó. Esperando a que vuelva…', 'mal');
    } else if (s === 'failed') {
      anotar(conectado ? 'No volvió sola.' : 'No se encontraron todavía.');
      // El otro equipo puede no haber leído la respuesta aún: no es definitivo.
      estado(conectado ? 'No volvió sola. Pulsa «Empezar de nuevo» en los dos equipos.'
        : 'Aún no se encuentran. Revisa que estén en el mismo wifi; si ya leíste ambos códigos, empieza de nuevo en los dos.', 'mal');
    }
  });
}

/** Espera las direcciones de este equipo: 1,5 s desde la primera, máximo 5 s. */
const reunirDirecciones = () => new Promise((listo) => {
  if (pc.iceGatheringState === 'complete') return listo();
  pc.addEventListener('icegatheringstatechange', () => pc.iceGatheringState === 'complete' && listo());
  pc.addEventListener('icecandidate', () => setTimeout(listo, 1500), { once: true });
  setTimeout(listo, 5000);
});

async function publicar(titulo, esPrincipal) {
  await reunirDirecciones();
  const codigo = aCodigo(pc.localDescription);
  const ocultas = codigo.includes('.local');
  anotar(`Código de ${codigo.length} caracteres; dirección ${ocultas ? 'oculta (.local)' : 'visible'}.`);
  dibujar(codigo);
  $('titulo-mostrar').textContent = titulo;
  $('siguiente').hidden = !esPrincipal;
  mostrar('mostrar');
}

alPulsar('principal', async () => {
  await abrirCamara();
  crearConexion();
  prepararCanal(pc.createDataChannel('hc'));
  await pc.setLocalDescription(await pc.createOffer());
  await publicar('1. Lee este código con el otro equipo', true);
  estado('Esperando al otro equipo');
});

alPulsar('siguiente', async () => {
  const respuesta = await leer('answer', '2. Apunta la cámara a la respuesta del otro equipo');
  mostrar();
  estado('Conectando…');
  await pc.setRemoteDescription(respuesta);
});

alPulsar('otro', async () => {
  const oferta = await leer('offer', '1. Apunta la cámara al código del principal');
  crearConexion();
  pc.addEventListener('datachannel', (e) => prepararCanal(e.channel));
  await pc.setRemoteDescription(oferta);
  await pc.setLocalDescription(await pc.createAnswer());
  await publicar('2. Muestra esta respuesta a la cámara del principal', false);
  estado('Esperando a que el principal lea la respuesta');
});

// ───────────── Fotos: cabecera en JSON, trozos de 16 KB y acuse con la huella
const TROZO = 16384;
let entrante = null, alAcusar = null;
const huella = async (b) => [...new Uint8Array(await crypto.subtle.digest('SHA-256', b))].map((x) => x.toString(16).padStart(2, '0')).join('');

function prepararCanal(c) {
  canal = c;
  c.binaryType = 'arraybuffer';
  c.bufferedAmountLowThreshold = 256 * 1024;
  c.addEventListener('open', () => {
    conectado = true;
    cerrarCamara();
    mostrar('pasar');
    estado('Conectados', 'bien');
    anotar(`Conectados. Internet según el navegador: ${navigator.onLine ? 'hay red' : 'sin red'}.`);
    navigator.wakeLock?.request('screen').catch(() => {});
  });
  c.addEventListener('close', () => {
    alAcusar?.(null);
    estado('El otro equipo cerró. Pulsa «Empezar de nuevo» en los dos.', 'mal');
    anotar('El canal se cerró.');
  });
  c.addEventListener('message', ({ data }) => (typeof data === 'string' ? mensaje(JSON.parse(data)) : trozo(data)));
}

function mensaje(m) {
  if (m.acuse) return alAcusar?.(m.acuse);
  entrante = { ...m, partes: [], van: 0, desde: performance.now() };
}

async function trozo(datos) {
  const e = entrante;
  e.partes.push(datos);
  e.van += datos.byteLength;
  if (e.van < e.bytes) return;
  entrante = null;
  const archivo = new Blob(e.partes, { type: e.tipo });
  canal.send(JSON.stringify({ acuse: await huella(await archivo.arrayBuffer()) }));
  anotar(`Recibido: ${mb(e.bytes)} en ${segundos(performance.now() - e.desde)}.`);
  if (!/^image\/(jpeg|png|webp|gif|heic)$/.test(e.tipo)) return;
  const img = new Image();
  img.alt = 'Foto recibida';
  img.src = URL.createObjectURL(archivo);
  $('recibido').replaceChildren(img);
}

const mb = (b) => `${(b / 1e6).toFixed(1).replace('.', ',')} MB`;

async function enviar(buffer, tipo) {
  if (canal?.readyState !== 'open') throw new Error('Los equipos no están conectados.');
  if (alAcusar) throw new Error('Espera a que termine el envío anterior.');
  const t = performance.now();
  const acuse = new Promise((r) => (alAcusar = r));
  try {
    canal.send(JSON.stringify({ bytes: buffer.byteLength, tipo }));
    for (let i = 0; i < buffer.byteLength; i += TROZO) {
      if (canal.bufferedAmount > 1024 * 1024) {
        await Promise.race([acuse, new Promise((r) => canal.addEventListener('bufferedamountlow', r, { once: true }))]);
      }
      canal.send(buffer.slice(i, i + TROZO));
    }
    const recibida = await acuse;
    if (recibida === null) throw new Error('Se cortó antes de terminar el envío.');
    const ok = recibida === (await huella(buffer));
    anotar(`Enviado: ${mb(buffer.byteLength)} en ${segundos(performance.now() - t)}. ${ok ? 'Llegó intacto.' : 'LLEGÓ DAÑADO.'}`);
  } finally {
    alAcusar = null;
  }
}

$('foto').addEventListener('change', async () => {
  const f = $('foto').files[0];
  $('foto').value = '';
  if (!f?.size) return;
  try {
    await enviar(await f.arrayBuffer(), f.type);
  } catch (e) {
    anotar(`Error: ${e.message}`);
  }
});
alPulsar('diez', async () => {
  const d = new Uint8Array(10_000_000);
  for (let i = 0; i < d.length; i += 65536) crypto.getRandomValues(d.subarray(i, i + 65536));
  await enviar(d.buffer, 'application/octet-stream');
});

alPulsar('copiar-codigo', () => navigator.clipboard.writeText($('codigo').value));
alPulsar('copiar', async () => {
  await navigator.clipboard.writeText(`Prueba de red local\n${navigator.userAgent}\n${$('registro').textContent}`);
  estado('Resultado copiado', 'bien');
});
$('reiniciar').addEventListener('click', () => location.reload());

if (!window.RTCPeerConnection || !navigator.mediaDevices) {
  estado('Este navegador no sirve para la prueba. Prueba con otro.', 'mal');
  anotar(navigator.userAgent);
}
