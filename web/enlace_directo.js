// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Conexión directa entre dos equipos de la misma red (WebRTC), sin servidor y
// sin internet. Lo que hace falta para encontrarse cabe en un código QR: uno
// lo muestra, el otro lo escanea y responde con el suyo. Por el canal solo
// pasan datos ya cifrados con la llave del consultorio.
//
// Lo llama lib/core/consultorio/sincronizacion/enlace_web.dart.
(function () {
  'use strict';
  const MARCA = 'HC1';
  const TROZO = 16 * 1024;
  const LLENO = 1024 * 1024;
  let pc = null;
  let canal = null;
  let abierto = null;
  let recibidos = [];
  let espera = null;
  let parcial = null;
  let fallo = null;

  function cerrar() {
    if (canal) try { canal.close(); } catch (_) {}
    if (pc) try { pc.close(); } catch (_) {}
    pc = canal = abierto = parcial = null;
    recibidos = [];
    terminar('CERRADO');
  }

  function terminar(motivo) {
    fallo = motivo;
    if (espera) { espera.mal(new Error(motivo)); espera = null; }
  }

  function preparar() {
    cerrar();
    fallo = null;
    // Sin servidores STUN ni TURN: solo la red local.
    pc = new RTCPeerConnection({ iceServers: [] });
    canal = pc.createDataChannel('hc', { negotiated: true, id: 0, ordered: true });
    canal.binaryType = 'arraybuffer';
    canal.bufferedAmountLowThreshold = LLENO / 4;
    const este = pc;
    let unidos = false;
    abierto = new Promise((ok) => { canal.onopen = () => { unidos = true; ok(true); }; });
    // Antes de unirse, «failed» solo dice que el otro todavía no lee la
    // respuesta: manda el límite de `conectado`.
    este.onconnectionstatechange = () => {
      if (unidos && este.connectionState === 'failed') terminar('CERRADO');
    };
    canal.onclose = () => terminar('CERRADO');
    canal.onmessage = (e) => llegar(new Uint8Array(e.data));
  }

  // Mensaje: 4 bytes con el largo y luego los trozos.
  function llegar(b) {
    if (!parcial) {
      parcial = { datos: new Uint8Array(new DataView(b.buffer, b.byteOffset, 4).getUint32(0)), n: 0 };
      b = b.subarray(4);
    }
    parcial.datos.set(b, parcial.n);
    parcial.n += b.length;
    if (parcial.n < parcial.datos.length) return;
    const listo = parcial.datos;
    parcial = null;
    if (espera) { espera.ok(listo); espera = null; } else recibidos.push(listo);
  }

  function recibir() {
    if (recibidos.length) return Promise.resolve(recibidos.shift());
    if (fallo) return Promise.reject(new Error(fallo));
    return new Promise((ok, mal) => { espera = { ok, mal }; });
  }

  async function enviar(bytes) {
    if (!canal || canal.readyState !== 'open') throw new Error('CERRADO');
    const todo = new Uint8Array(4 + bytes.length);
    new DataView(todo.buffer).setUint32(0, bytes.length);
    todo.set(bytes, 4);
    for (let i = 0; i < todo.length; i += TROZO) {
      while (canal && canal.readyState === 'open' && canal.bufferedAmount > LLENO) {
        await new Promise((ok) => {
          const c = canal;
          const t = setTimeout(ok, 500);
          c.onbufferedamountlow = () => { clearTimeout(t); ok(); };
        });
      }
      if (!canal || canal.readyState !== 'open') throw new Error('CERRADO');
      canal.send(todo.subarray(i, Math.min(i + TROZO, todo.length)));
    }
  }

  // Lo enviado ya salió de este equipo.
  async function vaciar() {
    while (canal && canal.readyState === 'open' && canal.bufferedAmount > 0) {
      await new Promise((ok) => setTimeout(ok, 50));
    }
  }

  async function direcciones() {
    if (pc.iceGatheringState !== 'complete') {
      const este = pc;
      await new Promise((ok) => {
        const t = setTimeout(ok, 3000);
        este.addEventListener('icegatheringstatechange', () => {
          if (este.iceGatheringState === 'complete') { clearTimeout(t); ok(); }
        });
      });
    }
    const sdp = pc.localDescription.sdp;
    const uno = (re) => { const m = sdp.match(re); return m ? m[1].trim() : ''; };
    const donde = [];
    for (const m of sdp.matchAll(/a=candidate:\S+ 1 udp \d+ (\S+) (\d+) typ host/gi)) {
      const d = `${m[1]} ${m[2]}`;
      if (!donde.includes(d)) donde.push(d);
    }
    const huella = uno(/a=fingerprint:sha-256 (\S+)/i).replace(/:/g, '');
    return [uno(/a=ice-ufrag:(\S+)/), uno(/a=ice-pwd:(\S+)/), huella, donde.slice(0, 6).join(',')];
  }

  function leerCodigo(codigo, tipo) {
    const p = codigo.trim().split('|');
    const valido = p.length === 6 && p[0] === MARCA && p[1] === tipo
      && /^[A-Za-z0-9+/]{4,256}$/.test(p[2]) && /^[A-Za-z0-9+/]{22,256}$/.test(p[3])
      && /^[0-9A-Fa-f]{64}$/.test(p[4])
      && p[5].split(',').every((d) => /^[0-9A-Za-z.:-]+ \d{1,5}$/.test(d));
    if (!valido) throw new Error('CODIGO');
    return { usuario: p[2], clave: p[3], huella: p[4].toUpperCase().match(/../g).join(':'), donde: p[5].split(',') };
  }

  function sdpDe(c, papel) {
    return ['v=0', 'o=- 1 2 IN IP4 127.0.0.1', 's=-', 't=0 0', 'a=group:BUNDLE 0',
      'm=application 9 UDP/DTLS/SCTP webrtc-datachannel', 'c=IN IP4 0.0.0.0',
      `a=ice-ufrag:${c.usuario}`, `a=ice-pwd:${c.clave}`, `a=fingerprint:sha-256 ${c.huella}`,
      `a=setup:${papel}`, 'a=mid:0', 'a=sctp-port:5000', 'a=max-message-size:262144',
      ...c.donde.map((d, i) => `a=candidate:${i + 1} 1 udp ${2113937151 - i} ${d} typ host`),
      ''].join('\r\n');
  }

  // Con la cámara permitida, el navegador da la dirección real del equipo en
  // la red en lugar de un nombre «.local», que no todos los equipos resuelven.
  async function pedirCamara() {
    try {
      const v = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment' } });
      return v;
    } catch (_) {
      return null;
    }
  }

  const soltar = (v) => v && v.getTracks().forEach((t) => t.stop());

  // Devuelve el código que se muestra en este equipo.
  async function iniciar(conCamara) {
    const v = conCamara ? await pedirCamara() : null;
    try {
      preparar();
      await pc.setLocalDescription(await pc.createOffer());
      return [MARCA, 'A', ...(await direcciones())].join('|');
    } finally {
      soltar(v);
    }
  }

  // Con el código del otro equipo, devuelve la respuesta.
  async function responder(codigo, conCamara) {
    const c = leerCodigo(codigo, 'A');
    const v = conCamara ? await pedirCamara() : null;
    try {
      preparar();
      await pc.setRemoteDescription({ type: 'offer', sdp: sdpDe(c, 'actpass') });
      await pc.setLocalDescription(await pc.createAnswer());
      return [MARCA, 'B', ...(await direcciones())].join('|');
    } finally {
      soltar(v);
    }
  }

  async function completar(codigo) {
    const c = leerCodigo(codigo, 'B');
    if (!pc) throw new Error('CERRADO');
    await pc.setRemoteDescription({ type: 'answer', sdp: sdpDe(c, 'active') });
  }

  // Espera a que los dos equipos se encuentren.
  function conectado(segundos) {
    if (!abierto) return Promise.reject(new Error('CERRADO'));
    let t;
    const limite = new Promise((_, mal) => { t = setTimeout(() => mal(new Error('SIN_RED')), segundos * 1000); });
    return Promise.race([abierto, limite]).finally(() => clearTimeout(t));
  }

  function cargarLector() {
    if (globalThis.jsQR) return Promise.resolve();
    return new Promise((ok, mal) => {
      const s = document.createElement('script');
      s.src = 'red/jsqr.js';
      s.onload = () => ok();
      s.onerror = () => mal(new Error('LECTOR'));
      document.head.appendChild(s);
    });
  }

  // Cámara a pantalla completa hasta leer un código; null si se cancela.
  async function escanear(titulo) {
    let v;
    try {
      v = await navigator.mediaDevices.getUserMedia({ video: { facingMode: 'environment', width: { ideal: 1280 } } });
    } catch (_) {
      throw new Error('CAMARA');
    }
    const capa = document.createElement('div');
    capa.setAttribute('role', 'dialog');
    capa.setAttribute('aria-label', titulo);
    Object.assign(capa.style, { position: 'fixed', inset: '0', zIndex: '2147483647', background: '#000', display: 'flex', flexDirection: 'column', alignItems: 'center', fontFamily: 'system-ui, sans-serif' });
    const texto = document.createElement('p');
    texto.textContent = titulo;
    Object.assign(texto.style, { color: '#fff', fontSize: '18px', margin: '20px', textAlign: 'center' });
    const video = document.createElement('video');
    video.muted = true;
    video.setAttribute('playsinline', '');
    Object.assign(video.style, { flex: '1', minHeight: '0', width: '100%', objectFit: 'contain' });
    const boton = document.createElement('button');
    boton.textContent = 'Cancelar';
    Object.assign(boton.style, { margin: '20px', padding: '14px 32px', fontSize: '17px', border: '0', borderRadius: '10px', background: '#fff', color: '#111' });
    capa.append(texto, video, boton);
    document.body.appendChild(capa);
    boton.focus();
    let cancelado = false;
    const tecla = (e) => { if (e.key === 'Escape') cancelado = true; };
    boton.onclick = () => { cancelado = true; };
    document.addEventListener('keydown', tecla, true);
    try {
      video.srcObject = v;
      await video.play();
      let propio = null;
      try {
        if (globalThis.BarcodeDetector && (await BarcodeDetector.getSupportedFormats()).includes('qr_code')) {
          propio = new BarcodeDetector({ formats: ['qr_code'] });
        }
      } catch (_) {}
      if (!propio) await cargarLector();
      const lienzo = document.createElement('canvas');
      const g = lienzo.getContext('2d', { willReadFrequently: true });
      while (!cancelado) {
        let leido = null;
        if (video.videoWidth) {
          if (propio) {
            try {
              leido = ((await propio.detect(video))[0] || {}).rawValue || null;
            } catch (_) {
              propio = null;
              await cargarLector();
            }
          } else {
            const k = Math.min(1, 900 / Math.max(video.videoWidth, video.videoHeight));
            lienzo.width = video.videoWidth * k;
            lienzo.height = video.videoHeight * k;
            g.drawImage(video, 0, 0, lienzo.width, lienzo.height);
            const r = globalThis.jsQR(g.getImageData(0, 0, lienzo.width, lienzo.height).data, lienzo.width, lienzo.height);
            leido = r && r.data;
          }
        }
        if (leido && leido.startsWith(MARCA + '|')) return leido;
        await new Promise((ok) => setTimeout(ok, 120));
      }
      return null;
    } finally {
      document.removeEventListener('keydown', tecla, true);
      soltar(v);
      capa.remove();
    }
  }

  const disponible = () => typeof RTCPeerConnection === 'function';
  const hayCamara = async () => {
    try {
      return (await navigator.mediaDevices.enumerateDevices()).some((d) => d.kind === 'videoinput');
    } catch (_) {
      return false;
    }
  };

  globalThis.hcEnlace = {
    disponible, hayCamara, iniciar, responder, completar, conectado, enviar, vaciar, recibir, escanear, cerrar,
  };
})();
