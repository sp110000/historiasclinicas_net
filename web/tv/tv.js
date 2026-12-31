// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Televisión: reproduce el canal de canal.js que pide la dirección (`#id`) o,
// si no pide ninguno, el primero. Si no hay internet o el canal no responde,
// lo dice; nunca queda un reproductor roto.
(function () {
  'use strict';
  const $ = (id) => document.getElementById(id);
  const tv = document.querySelector('.tv');
  const video = $('video');
  const ESPERA = 20000;
  const SIN_INTERNET = 'Sin internet. El resto de la app sigue funcionando.';
  const CAIDO = 'Este canal no está disponible ahora. Puedes elegir otro.';
  let hls = null;
  let reloj = 0;
  let intento = 0;
  let quieto = null;

  function mostrar(estado, texto, reintentar = false) {
    tv.dataset.estado = estado;
    $('mensaje').textContent = texto || '';
    $('reintentar').hidden = !reintentar;
  }

  function soltar() {
    clearTimeout(reloj);
    clearTimeout(quieto);
    if (hls) hls.destroy();
    hls = null;
    video.onended = video.onerror = null;
    video.removeAttribute('src');
    video.load();
  }

  async function reproducir() {
    try {
      await video.play();
    } catch (e) {
      if (e.name !== 'NotAllowedError') return;
      // El navegador no deja empezar con sonido: empieza callado.
      video.muted = true;
      $('sonido').hidden = false;
      await video.play().catch(() => {});
    }
  }

  // Señal en vivo (HLS).
  function senal(url, fallar) {
    if (globalThis.Hls && Hls.isSupported()) {
      hls = new Hls({ enableWorker: false, capLevelToPlayerSize: true, backBufferLength: 30 });
      let recuperado = false;
      hls.on(Hls.Events.ERROR, (_, d) => {
        if (!d.fatal) return;
        if (d.type === Hls.ErrorTypes.MEDIA_ERROR && !recuperado) {
          recuperado = true;
          hls.recoverMediaError();
        } else {
          fallar();
        }
      });
      hls.on(Hls.Events.MANIFEST_PARSED, reproducir);
      hls.loadSource(url);
      hls.attachMedia(video);
    } else if (video.canPlayType('application/vnd.apple.mpegurl')) {
      video.onerror = fallar;
      video.src = url;
      reproducir();
    } else {
      fallar();
    }
  }

  // Canal propio sin emisor: el reloj dice qué video va y por qué segundo.
  function programa(lista, fallar) {
    const total = lista.reduce((a, v) => a + v.segundos, 0);
    if (!(total > 0)) return fallar();
    let t = (Date.now() / 1000) % total;
    const v = lista.find((x) => t < x.segundos || ((t -= x.segundos), false)) || lista[0];
    const seguir = () => programa(lista, fallar);
    video.onloadedmetadata = () => {
      video.onloadedmetadata = null;
      if (t > 1) video.currentTime = Math.min(t, video.duration - 0.5);
      reproducir();
    };
    video.onended = seguir;
    video.onerror = fallar;
    video.src = v.url;
    clearTimeout(quieto);
    quieto = setTimeout(seguir, (v.segundos - t) * 1000 + 250);
    return undefined;
  }

  function abrir() {
    soltar();
    const este = ++intento;
    if (navigator.onLine === false) return mostrar('aviso', SIN_INTERNET, true);
    const canales = globalThis.CANALES || [];
    const canal = canales.find((c) => `#${c.id}` === location.hash) || canales[0];
    if (!canal) return mostrar('aviso', CAIDO, true);
    mostrar('cargando', 'Conectando…');
    const fallar = () => { if (este !== intento) return; intento++; soltar(); mostrar('aviso', CAIDO, true); };
    video.onplaying = () => {
      if (este !== intento) return;
      clearTimeout(reloj);
      $('nombre').textContent = canal.nombre;
      $('vivo').textContent = canal.programa ? 'AL AIRE' : 'EN VIVO';
      mostrar('vivo');
    };
    reloj = setTimeout(fallar, ESPERA);
    if (canal.programa) programa(canal.programa, fallar);
    else senal(canal.senal, fallar);
    return undefined;
  }

  $('reintentar').onclick = () => abrir();
  $('sonido').onclick = () => { video.muted = false; $('sonido').hidden = true; };
  video.addEventListener('volumechange', () => { if (!video.muted) $('sonido').hidden = true; });
  // Pellizcar con el trackpad sobre el marco ampliaba la página entera: Flutter
  // creía que la ventana se había encogido y la pantalla quedaba en blanco. El
  // resto de la app ya ignora ese gesto. Ctrl/Cmd y + siguen funcionando.
  const sinAmpliar = (e) => { if (e.type !== 'wheel' || e.ctrlKey) e.preventDefault(); };
  for (const t of ['wheel', 'gesturestart', 'gesturechange']) {
    document.addEventListener(t, sinAmpliar, { passive: false, capture: true });
  }
  addEventListener('offline', () => { soltar(); intento++; mostrar('aviso', SIN_INTERNET, true); });
  addEventListener('online', () => abrir());
  abrir();
})();
