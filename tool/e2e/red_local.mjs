// Prueba de red local (web/red.html) entre dos Chromium separados: une los
// equipos leyendo los QR de verdad con una cámara simulada, pasa datos y una
// foto, congela un equipo y lo devuelve (como al bloquear la pantalla), y repite con el código pegado. El sitio se
// apaga antes de empezar: todo sale del service worker.
//
//   ./tool/construir_web.sh
//   node tool/e2e/red_local.mjs          (SITIO=build/web, OUT_DIR=build/e2e-red)

import assert from 'node:assert/strict';
import fs from 'node:fs';
import path from 'node:path';
import { chromium } from 'playwright';
import { crearServidor } from './servidor.mjs';

const OUT = path.resolve(process.env.OUT_DIR ?? 'build/e2e-red');
fs.mkdirSync(OUT, { recursive: true });
// En GitHub Pages no hay cabeceras; las de otros hostings bloquean la cámara.
const servidor = await crearServidor({ sitio: process.env.SITIO ?? 'build/web' });
const navegadores = [];
const errores = [];
async function equipo({ camara = true, ...opciones } = {}) {
  const proceso = await chromium.launchServer();
  const n = await chromium.connect(proceso.wsEndpoint());
  n.grupo = proceso.process().pid;
  n.servidor = proceso;
  navegadores.push(n);
  const c = await n.newContext(opciones);
  await c.addInitScript((camara) => {
    // La cámara muestra lo que diga window.verQr (un ImageBitmap), algo inclinado.
    navigator.mediaDevices.getUserMedia = async () => {
      if (!camara) throw new DOMException('no', 'NotAllowedError');
      const l = document.createElement('canvas');
      l.width = 1280;
      l.height = 720;
      const x = l.getContext('2d');
      setInterval(() => {
        x.setTransform(1, 0, 0, 1, 0, 0);
        x.fillStyle = '#777';
        x.fillRect(0, 0, 1280, 720);
        x.translate(640, 360);
        x.rotate(0.12);
        if (window.verQr) x.drawImage(window.verQr, -250, -250, 500, 500);
      }, 80);
      return l.captureStream(15);
    };
  }, camara);
  const p = await c.newPage();
  p.on('pageerror', (e) => errores.push(e.message));
  p.on('console', (m) => m.type() === 'error' && errores.push(m.text()));
  await p.goto(servidor.base);
  await p.evaluate(() => navigator.serviceWorker.ready.then(() => 0));
  return p;
}
const qr = (p) => p.evaluate(() => document.getElementById('qr').toDataURL());
const ver = (p, img) => p.evaluate(async (i) => {
  // Sin data: en un <img>, que la CSP de la página no permite.
  const b = Uint8Array.from(atob(i.split(',')[1]), (c) => c.charCodeAt(0));
  window.verQr = await createImageBitmap(new Blob([b], { type: 'image/png' }));
}, img);
const conectado = (p) => p.locator('#estado', { hasText: 'Conectados' }).waitFor({ timeout: 30000 });

try {
  const [mac, tableta, a, b] = await Promise.all([equipo(), equipo({ viewport: { width: 800, height: 1200 } }),
    equipo({ camara: false }), equipo({ camara: false })]);
  servidor.cerrar();
  await assert.rejects(fetch(servidor.base));
  for (const p of [mac, tableta, a, b]) await p.goto(`${servidor.base}red.html`);
  await mac.click('#principal');
  await mac.locator('#qr').waitFor();
  await mac.screenshot({ path: `${OUT}/principal.png`, fullPage: true });
  await ver(tableta, await qr(mac));
  await tableta.click('#otro');
  await tableta.locator('#qr').waitFor();
  await tableta.screenshot({ path: `${OUT}/respuesta.png`, fullPage: true });
  // La persona se demora en leer la respuesta: igual deben unirse.
  await mac.waitForTimeout(Number(process.env.DEMORA ?? 40000));
  await ver(mac, await qr(tableta));
  await mac.click('#siguiente');
  await Promise.all([conectado(mac), conectado(tableta)]);
  console.log('✓ Unidos leyendo los dos QR, con demora y con el sitio apagado');

  await tableta.click('#diez');
  await tableta.getByText('Llegó intacto').waitFor({ timeout: 30000 });
  await tableta.setInputFiles('#foto', path.resolve('assets/acceso/corazon.png'));
  await mac.getByAltText('Foto recibida').waitFor({ timeout: 10000 });
  assert.ok(await mac.getByAltText('Foto recibida').evaluate((i) => i.decode().then(() => i.naturalWidth > 0)));
  await mac.screenshot({ path: `${OUT}/recibida.png`, fullPage: true });
  // Todos los procesos de la tableta se detienen y después siguen.
  const { grupo } = tableta.context().browser();
  process.kill(-grupo, 'SIGSTOP');
  await mac.getByText('Se cortó la conexión').waitFor({ timeout: 20000 });
  await mac.waitForTimeout(3000);
  process.kill(-grupo, 'SIGCONT');
  await mac.getByText('Volvió sola').waitFor({ timeout: 20000 });
  const antes = await tableta.evaluate(() => document.getElementById('registro').textContent.match(/Llegó intacto/g).length);
  await tableta.click('#diez');
  await tableta.waitForFunction((n) => document.getElementById('registro').textContent.match(/Llegó intacto/g).length === n + 1, antes);
  console.log('✓ Corte: avisa, vuelve sola y sigue enviando');
  await tableta.context().browser().servidor.kill();
  await mac.getByText(/El otro equipo cerró|Se cortó/).first().waitFor({ timeout: 30000 });
  console.log('✓ 10 MB intactos, foto visible y aviso al perder el otro equipo');

  await a.click('#principal');
  await a.locator('#qr').waitFor();
  await b.click('#otro');
  await b.fill('#pegado', 'cualquier cosa');
  await b.click('#usar-codigo');
  await b.getByText('no es el que corresponde').first().waitFor();
  await b.fill('#pegado', await a.inputValue('#codigo'));
  await b.click('#usar-codigo');
  await b.locator('#qr').waitFor();
  await a.click('#siguiente');
  await a.fill('#pegado', await b.inputValue('#codigo'));
  await a.click('#usar-codigo');
  await Promise.all([conectado(a), conectado(b)]);
  console.log('✓ Sin cámara: unidos pegando los códigos');
  assert.deepEqual(errores, []);
} finally {
  await Promise.all(navegadores.map((n) => n.servidor.kill()));
}
process.exit(0);
