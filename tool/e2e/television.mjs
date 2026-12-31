// Televisión de la entrada, con la CSP publicada: no pide nada hasta
// encenderla, reproduce una señal HLS (simulada), vive aislada del
// consultorio y avisa sin internet, si el canal falla o si bloquea CORS.
// Usa la compilación de acceso.mjs, sin su `_headers` (como en GitHub Pages):
//   SITIO=… node tool/e2e/television.mjs
// Con REAL=1 prueba además los canales verdaderos de web/tv/canal.js.
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { createRequire } from 'node:module';

import { crearServidor } from './servidor.mjs';

const { chromium } = createRequire(import.meta.url)('playwright');
const salida = process.env.OUT_DIR ?? 'build/e2e-television';
fs.mkdirSync(salida, { recursive: true });
// Un video corto en WebM: el Chromium de las pruebas no trae H.264.
const webm = async (n) => {
  const p = await n.newPage();
  const b = await p.evaluate(async () => {
    const l = Object.assign(document.createElement('canvas'), { width: 320, height: 180 });
    const g = l.getContext('2d');
    const m = new MediaRecorder(l.captureStream(10), { mimeType: 'video/webm;codecs=vp8' });
    const partes = [];
    m.ondataavailable = (e) => partes.push(e.data);
    const fin = new Promise((ok) => { m.onstop = ok; });
    m.start();
    for (let i = 0; i < 30; i++) {
      g.fillStyle = `hsl(${i * 12} 80% 45%)`;
      g.fillRect(0, 0, 320, 180);
      await new Promise((ok) => setTimeout(ok, 100));
    }
    m.stop();
    await fin;
    return [...new Uint8Array(await new Blob(partes).arrayBuffer())];
  });
  await p.close();
  return Buffer.from(b);
};
const sitio = process.env.SITIO ?? 'build/web-acceso';
const servidor = await crearServidor({ sitio });
const navegador = await chromium.launch();
try {
  const video = await webm(navegador);
  const probar = async (canales, { red, real = false } = {}) => {
    const c = await navegador.newContext({ viewport: { width: 1280, height: 720 }, locale: 'es-CO' });
    const pedidos = [];
    const errores = [];
    await c.route((u) => u.hostname !== 'localhost', (r) => {
      pedidos.push(r.request().url());
      return real ? r.continue() : red(r);
    });
    if (canales) servidor.estado.reemplazos['tv/canal.js'] = `globalThis.CANALES = ${JSON.stringify(canales)};`;
    else delete servidor.estado.reemplazos['tv/canal.js'];
    const p = await c.newPage();
    p.on('console', (m) => /Content Security Policy/.test(m.text()) && !/frame-ancestors/.test(m.text()) && errores.push(m.text()));
    // Quien ya usa el consultorio ve la pantalla de la frase.
    const equipo = 'a'.repeat(16);
    await p.goto(`${servidor.base}conoce.html`);
    await p.evaluate(([e, t]) => {
      localStorage.setItem('flutter.hc.acceso.equipo', JSON.stringify(e));
      localStorage.setItem('flutter.hc.acceso.token', JSON.stringify(t));
    }, [equipo, await firmar(equipo)]);
    await p.goto(servidor.base);
    const b = p.locator('flt-semantics-placeholder');
    await b.waitFor({ state: 'attached', timeout: 40000 });
    await b.dispatchEvent('click');
    const boton = p.getByRole('button', { name: /Ver televisión en vivo/ });
    await boton.waitFor({ timeout: 20000 });
    return { c, p, boton, pedidos, errores, marco: p.frameLocator('iframe') };
  };
  const ok = (r) => r.fulfill({ headers: { 'access-control-allow-origin': '*' }, contentType: 'video/webm', body: video });
  const programa = [{ nombre: 'Canal propio', programa: [{ url: 'https://videos.ejemplo.org/1.webm', segundos: 3 }] }];

  // Está en las tres entradas: token, frase e Inicio, y no solo en una.
  await Promise.all([[1280, 720], [800, 1200], [390, 844]].map(async ([width, height]) => {
    const c = await navegador.newContext({ viewport: { width, height }, locale: 'es-CO' });
    await c.route((u) => u.hostname !== 'localhost', (r) => r.abort());
    const p = await c.newPage();
    const abrir = async () => {
      const b = p.locator('flt-semantics-placeholder');
      await b.waitFor({ state: 'attached', timeout: 60000 });
      await b.dispatchEvent('click');
    };
    const tv = async (nombre) => {
      const boton = p.getByRole('button', { name: /Ver televisión en vivo/ });
      // En pantallas angostas va al final: hay que bajar para verla.
      if (nombre === 'inicio' && width < 1200) {
        await p.waitForTimeout(500);
        await p.mouse.move(width / 2, height / 2);
        await p.mouse.wheel(0, 5000);
      }
      await boton.waitFor({ state: 'attached', timeout: 20000 });
      if (width >= 1200) assert.ok((await boton.boundingBox()).y < 400, `${nombre}: a la vista`);
      await p.screenshot({ path: `${salida}/${nombre}_${width}.png` });
    };
    await p.goto(servidor.base);
    await abrir();
    await p.getByText('Acceso con token').first().waitFor({ timeout: 20000 });
    await tv('token');
    const equipo = 'a'.repeat(16);
    await p.evaluate(([e, t]) => {
      localStorage.setItem('flutter.hc.acceso.equipo', JSON.stringify(e));
      localStorage.setItem('flutter.hc.acceso.token', JSON.stringify(t));
    }, [equipo, await firmar(equipo)]);
    await p.reload();
    await abrir();
    await tv('frase');
    const escribir = async (etiqueta, valor) => {
      const c = p.getByLabel(etiqueta).first();
      await c.waitFor({ timeout: 20000 });
      await c.scrollIntoViewIfNeeded();
      await p.waitForTimeout(300);
      await c.click();
      await p.waitForTimeout(300);
      await c.fill(valor);
      await p.waitForTimeout(200);
    };
    const pulsar = (n) => p.getByRole('button', { name: n }).first().dispatchEvent('click');
    await escribir(/^Frase de acceso/, 'cuatro palabras de prueba juntas');
    await escribir(/^Repite la frase/, 'cuatro palabras de prueba juntas');
    await pulsar(/Crear frase/);
    await p.getByLabel(/^Últimos 4 caracteres/).first().waitFor({ timeout: 60000 });
    const codigo = await p.evaluate(() => [...document.querySelectorAll('flt-semantics')]
      .map((e) => `${e.getAttribute('aria-label') ?? ''} ${e.textContent}`.match(/Código de recuperación: ([0-9A-Z-]{29})/)?.[1]).find(Boolean));
    await escribir(/^Últimos 4 caracteres/, codigo.slice(-4));
    await pulsar(/Ya lo guardé/);
    await p.getByText(/Buen[oa]s (días|tardes|noches)/).first().waitFor({ state: 'attached', timeout: 20000 });
    await tv('inicio');
    await c.close();
  }));
  console.log('✓ Aparece en el token, la frase y el Inicio (computador, tablet y celular)');

  let t = await probar(programa, { red: ok });
  await p500(t.p);
  await t.p.screenshot({ path: `${salida}/apagada.png` });
  assert.deepEqual(t.pedidos, []);
  assert.ok(!servidor.estado.servidos.includes('tv/hls.js'));
  console.log('✓ Apagada no pide nada');
  await t.boton.click();
  await t.marco.getByText('AL AIRE').waitFor({ timeout: 20000 });
  await t.p.waitForTimeout(4500); // da la vuelta al programa
  await t.marco.getByText('AL AIRE').waitFor();
  await t.p.screenshot({ path: `${salida}/encendida.png` });
  const f = t.p.frames().find((x) => x.url().includes('/tv/'));
  assert.equal(await f.evaluate(() => { try { return localStorage.length; } catch (e) { return e.name; } }), 'SecurityError');
  assert.equal(await f.evaluate(() => { try { return parent.document.title; } catch (e) { return e.name; } }), 'SecurityError');
  assert.equal(await f.evaluate(() => getComputedStyle(document.querySelector('.vivo')).position), 'absolute', 'los estilos no cargaron');
  console.log('✓ Canal propio por horario, en bucle; aislado del consultorio');
  await t.c.setOffline(true);
  await t.marco.getByText(/Sin internet/).waitFor();
  await t.c.setOffline(false);
  await t.marco.getByText('AL AIRE').waitFor({ timeout: 20000 });
  await t.p.getByRole('button', { name: 'Minimizar y ver los canales' }).click();
  await t.p.locator('iframe').waitFor({ state: 'detached' }); // ni video ni sonido
  await t.p.waitForTimeout(500);
  const pedidos = t.pedidos.length;
  await t.p.waitForTimeout(3500);
  assert.equal(t.pedidos.length, pedidos, 'minimizada no gasta datos');
  await t.p.screenshot({ path: `${salida}/minimizada.png` });
  await t.p.getByRole('button', { name: 'Abrir la televisión' }).click();
  await t.marco.getByText('AL AIRE').waitFor({ timeout: 20000 });
  await t.p.reload();
  const s = t.p.locator('flt-semantics-placeholder');
  await s.waitFor({ state: 'attached', timeout: 40000 });
  await s.dispatchEvent('click');
  await t.boton.waitFor({ timeout: 20000 });
  await t.c.setOffline(true);
  await t.boton.click();
  await t.p.getByRole('button', { name: /Sin internet/ }).waitFor();
  assert.deepEqual(t.errores, []);
  await t.c.close();
  console.log('✓ Sin internet lo dice, vuelve sola; minimizada se calla y al abrir vuelve');

  // Pellizcar con el trackpad sobre el video no amplía la
  // página: Flutter creería que la ventana se encogió y quedaría en blanco.
  t = await probar(programa, { red: ok });
  await t.boton.click();
  await t.marco.getByText('AL AIRE').waitFor({ timeout: 20000 });
  const caja = await t.p.locator('iframe').boundingBox();
  const cdp = await t.c.newCDPSession(t.p);
  await cdp.send('Input.synthesizePinchGesture', { x: caja.x + caja.width / 2, y: caja.y + caja.height / 2, scaleFactor: 2, gestureSourceType: 'mouse' });
  await p500(t.p);
  assert.deepEqual(await t.p.evaluate(() => [visualViewport.scale, visualViewport.width]), [1, 1280]);
  assert.deepEqual(await t.p.locator('iframe').boundingBox(), caja, 'el video sigue en su sitio');
  await t.c.close();
  console.log('✓ Pellizcar con el trackpad sobre el video no deja la pantalla en blanco');

  // Un canal caído y otro sin CORS avisan; desde la cuadrícula se elige otro.
  const senal = (id) => ({ id, nombre: id, senal: `https://${id}.ejemplo.org/a.m3u8` });
  const red = (r) => (r.request().url().includes('videos') ? ok(r) : r.request().url().includes('france24') ? r.fulfill({ body: '#EXTM3U' }) : r.fulfill({ status: 404 }));
  t = await probar([senal('dw'), senal('france24'), { ...programa[0], id: 'umsa' }], { red });
  const caido = t.marco.getByText('Este canal no está disponible ahora. Puedes elegir otro.');
  const elegir = async (n) => {
    await t.p.getByRole('button', { name: 'Minimizar y ver los canales' }).click();
    await t.p.screenshot({ path: `${salida}/cuadricula.png` });
    await t.p.getByRole('button', { name: n }).click();
  };
  await t.boton.click();
  await caido.waitFor({ timeout: 40000 });
  await t.marco.getByRole('button', { name: 'Reintentar' }).waitFor();
  await t.p.screenshot({ path: `${salida}/no_disponible.png` });
  await elegir('Ver France 24 Español');
  await caido.waitFor({ timeout: 40000 });
  await elegir(/^Ver UMSA/);
  await t.marco.getByText('AL AIRE').waitFor({ timeout: 20000 });
  assert.deepEqual(t.errores, []);
  await t.c.close();
  console.log('✓ Canal caído o sin CORS: mensaje, «Reintentar» y otro canal desde la cuadrícula');

  if (process.env.REAL) {
    delete servidor.estado.reemplazos['tv/canal.js'];
    const c = await navegador.newContext({ viewport: { width: 640, height: 360 } });
    const p = await c.newPage();
    await p.goto(`${servidor.base}tv/index.html`);
    const canales = await p.evaluate(() => globalThis.CANALES.map((x) => x.id));
    await p.close();
    const r = [];
    for (let i = 0; i < canales.length; i += 5) {
      r.push(...await Promise.all(canales.slice(i, i + 5).map(async (id) => {
        const q = await c.newPage();
        await q.goto(`${servidor.base}tv/index.html#${id}`);
        const vivo = await q.getByText('EN VIVO').waitFor({ timeout: 25000 }).then(() => true, () => false);
        await q.waitForTimeout(2000);
        await q.screenshot({ path: `${salida}/real_${id}.png` });
        await q.close();
        return `${vivo ? '✓' : '✗'} ${id}`;
      })));
    }
    console.log('Canales reales:', r.join('  '));
    await c.close();
  }
} finally {
  await navegador.close();
  servidor.cerrar();
}

async function p500(p) { await p.waitForTimeout(800); }

async function firmar(equipo) {
  const l = JSON.parse(fs.readFileSync(new URL('./fixtures/acceso/llave_prueba.json', import.meta.url)));
  const b = (h) => Buffer.from(h, 'hex');
  const s = crypto.subtle;
  const base = await s.importKey('raw', Buffer.from('clave de prueba'), 'PBKDF2', false, ['deriveKey']);
  const aes = await s.deriveKey({ name: 'PBKDF2', hash: 'SHA-256', salt: b(l.sal), iterations: 600000 }, base, { name: 'AES-GCM', length: 256 }, false, ['decrypt']);
  const llave = await s.importKey('pkcs8', await s.decrypt({ name: 'AES-GCM', iv: b(l.iv) }, aes, b(l.cifrada)), 'Ed25519', false, ['sign']);
  return Buffer.from(await s.sign('Ed25519', llave, Buffer.from(`historiasclinicas.net/acceso/1/${equipo}`))).toString('hex');
}
