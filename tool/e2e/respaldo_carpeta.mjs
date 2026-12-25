// Respaldo automático a una carpeta, en Chromium y con la CSP de producción.
//
// Uso:
//   ./tool/construir_web.sh --dart-define=CONSULTORIO_ENABLED=true --salida build/web-consultorio
//   node tool/e2e/servidor.mjs 8766 build/web-consultorio &
//   node tool/e2e/respaldo_carpeta.mjs
//
// El selector de carpetas no se puede pulsar en una prueba: se sustituye
// `showDirectoryPicker` por la carpeta privada del navegador (OPFS), que es
// un FileSystemDirectoryHandle de verdad. Todo lo demás (guardarla en
// IndexedDB, permisos, escribir, releer y comprobar, conservar) es el código
// real de web/carpeta_respaldo.js y de la app.
//
// Recorre: crear la frase, elegir la carpeta (respalda enseguida), «Respaldar
// ahora» guarda otro en la carpeta, el archivo es un respaldo íntegro, y tras
// recargar la página la carpeta sigue elegida y activa.

import fs from 'node:fs';
import path from 'node:path';
import { chromium } from 'playwright';

const BASE = process.env.BASE_URL ?? 'http://localhost:8766/';
const OUT = path.resolve(process.env.OUT_DIR ?? 'build/e2e-respaldo-carpeta');
fs.mkdirSync(OUT, { recursive: true });
const FRASE = 'mango azul en la loma del consultorio';

const errores = [];
const paso = (t) => console.log('✓', t);
const comienzo = (t) => new RegExp('^' + t.replace(/[.*+?^${}()|[\]\\]/g, '\\$&'));
const campo = (page, etiqueta) =>
  page.getByRole('textbox', { name: comienzo(etiqueta) }).or(page.getByLabel(comienzo(etiqueta))).first();
const texto = (page, t) =>
  page.getByText(t, { exact: false }).or(page.locator(`flt-semantics[aria-label*="${t}"]`)).first();

async function escribir(page, etiqueta, valor) {
  const c = campo(page, etiqueta);
  for (let i = 0; i < 4; i++) {
    await c.scrollIntoViewIfNeeded();
    await page.waitForTimeout(150 + i * 300);
    await c.click();
    await page.keyboard.press('Control+A');
    await page.keyboard.press('Delete');
    await c.fill(valor);
    await page.waitForTimeout(100);
    if (await c.evaluate((el, v) => el.value === v, valor)) return;
  }
  throw new Error(`No se pudo escribir en "${etiqueta}"`);
}

async function pulsar(page, nombre) {
  const l = page
    .getByRole('button', { name: nombre })
    .or(page.locator(`flt-semantics[flt-tappable][aria-label*="${nombre}"]`))
    .or(page.locator('flt-semantics[flt-tappable]').filter({ hasText: nombre }))
    .first();
  await l.scrollIntoViewIfNeeded();
  await page.waitForTimeout(150);
  await l.click();
  await page.waitForTimeout(300);
}

async function cargar(page, ruta = '') {
  await page.goto(BASE + ruta);
  await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 60000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
  await page.waitForTimeout(800);
}

// Espera hasta que la carpeta tenga [n] respaldos automáticos.
async function esperarRespaldos(page, n) {
  for (let i = 0; i < 120; i++) {
    const a = await carpeta(page);
    if (a.length > n) throw new Error(`Respaldos duplicados: ${JSON.stringify(a)}`);
    if (a.length === n && a.every((x) => x.zip && x.tam >= 500)) return a;
    await page.waitForTimeout(500);
  }
  throw new Error(`La carpeta no llegó a ${n} respaldos: ${JSON.stringify(await carpeta(page))}`);
}

// Archivos de la carpeta (OPFS) con su tamaño y sus 2 primeros bytes.
const carpeta = (page) =>
  page.evaluate(async () => {
    const raiz = await navigator.storage.getDirectory();
    const r = [];
    for await (const [n, h] of raiz.entries()) {
      // Durante la escritura Chromium expone también un temporal .crswap.
      // Examinar solo los archivos definitivos, incluso en el segundo guardado.
      if (h.kind !== 'file' || !n.startsWith('Respaldo_consultorio_auto_') ||
          !n.endsWith('.hcrespaldo')) continue;
      const b = new Uint8Array(await (await h.getFile()).arrayBuffer());
      r.push({ n, tam: b.length, zip: b[0] === 0x50 && b[1] === 0x4b });
    }
    return r;
  });

const browser = await chromium.launch();
const context = await browser.newContext({ viewport: { width: 1440, height: 1000 }, locale: 'es-CO' });
await context.addInitScript(() => {
  globalThis.showDirectoryPicker = async () => navigator.storage.getDirectory();
  document.addEventListener('securitypolicyviolation', (e) =>
    console.error(`CSP: ${e.violatedDirective} bloqueó ${e.blockedURI}`),
  );
});
// Ajustes pregunta si Google Drive está activo.
await context.route('https://academia.historiasclinicas.net/api/google', (r) =>
  r.fulfill({ headers: { 'access-control-allow-origin': '*' }, contentType: 'application/json', body: '{"cliente":null}' }),
);
const page = await context.newPage();
page.on('console', (m) => m.type() === 'error' && errores.push(m.text()));
page.on('pageerror', (e) => errores.push(e.message));
try {
  await cargar(page, '#/ajustes');
  await texto(page, 'Crea tu frase de acceso').waitFor({ timeout: 60000 });
  await escribir(page, 'Frase de acceso', FRASE);
  await escribir(page, 'Repite la frase', FRASE);
  await pulsar(page, 'Crear frase');
  await texto(page, 'Guarda tu código de recuperación').waitFor({ timeout: 60000 });
  const codigo = await page.evaluate(() => {
    for (const e of document.querySelectorAll('flt-semantics')) {
      const t = `${e.getAttribute('aria-label') ?? ''} ${e.textContent ?? ''}`;
      const m = t.match(/Código de recuperación: ([0-9A-Z]{4}(?:-[0-9A-Z]{4}){5})/);
      if (m) return m[1];
    }
    return '';
  });
  await escribir(page, 'Últimos 4 caracteres del código', codigo.slice(-4));
  await pulsar(page, 'Ya lo guardé, continuar');
  await texto(page, 'Ajustes del consultorio').waitFor({ timeout: 30000 });
  paso('Consultorio creado');

  await texto(page, 'Elegir carpeta').waitFor({ timeout: 30000 });
  await page.screenshot({ path: path.join(OUT, 'r1_sin_carpeta.png') });
  await pulsar(page, 'Elegir carpeta');
  await texto(page, 'Activo: se guarda en la carpeta').waitFor({ timeout: 60000 });
  const auto = await esperarRespaldos(page, 1);
  if (auto.length !== 1 || !auto[0].zip || auto[0].tam < 500) {
    throw new Error(`Se esperaba 1 respaldo íntegro: ${JSON.stringify(auto)}`);
  }
  await texto(page, 'Último:').waitFor({ timeout: 30000 });
  await page.screenshot({ path: path.join(OUT, 'r2_activo.png') });
  paso(`Al elegir la carpeta se guardó un respaldo (${auto[0].n}, ${auto[0].tam} bytes)`);

  // «Respaldar ahora» con carpeta: guarda ahí (en otro minuto, otro nombre).
  await page.waitForTimeout(61000);
  await pulsar(page, 'Respaldar ahora');
  await texto(page, 'Respaldo guardado en la carpeta').waitFor({ timeout: 60000 });
  await esperarRespaldos(page, 2);
  paso('«Respaldar ahora» guarda en la carpeta, sin descargar');

  // Tras recargar, la carpeta sigue elegida (manejador en IndexedDB).
  await page.reload();
  await page.waitForSelector('flt-semantics-placeholder', { state: 'attached', timeout: 60000 });
  await page.evaluate(() => document.querySelector('flt-semantics-placeholder').click());
  await page.waitForTimeout(800);
  await texto(page, 'El consultorio está bloqueado').waitFor({ timeout: 30000 });
  await escribir(page, 'Frase de acceso', FRASE);
  await pulsar(page, 'Desbloquear');
  await texto(page, 'Activo: se guarda en la carpeta').waitFor({ timeout: 60000 });
  paso('Tras recargar, la carpeta sigue elegida y activa');

  if (errores.length) throw new Error('Errores de consola:\n' + errores.join('\n'));
  paso('Sin errores de consola ni de la CSP');
} catch (e) {
  await page.screenshot({ path: path.join(OUT, 'ERROR.png') }).catch(() => {});
  console.error('✗', e.message);
  process.exitCode = 1;
} finally {
  await browser.close();
}
