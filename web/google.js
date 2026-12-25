// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Regreso de Google: pasa el código de un solo uso a la app abierta en este
// mismo navegador y se cierra. El código no sirve sin el verificador (PKCE),
// que nunca sale de la app.
(function () {
  'use strict';
  const p = new URLSearchParams(location.search);
  history.replaceState(null, '', location.pathname);
  const c = new BroadcastChannel('hc-google');
  c.postMessage(JSON.stringify({ estado: p.get('state'), codigo: p.get('code'), error: p.get('error') }));
  c.close();
  document.getElementById('texto').textContent = p.get('code')
    ? 'Listo. Vuelve a historiasclinicas.net.'
    : 'No se conectó. Cierra esta pestaña y vuelve a intentarlo.';
  setTimeout(() => window.close(), 400);
})();
