// Token de acceso de punta a punta, con la CSP de producción: comprar (la
// academia, simulada), volver sin internet, traer el token, entrar SIN
// conexión y emitir uno a mano en emitir.html. También el botón Telemedicina
// (con y sin token, con y sin conexión). Necesita una compilación con la llave
// de prueba y sin TELEMEDICINA_URL:
//
//   ./tool/construir_web.sh --csp-en-html --salida build/web-acceso \
//     --dart-define=CONSULTORIO_ENABLED=true \
//     --dart-define=ACCESO_WHATSAPP=573000000000 \
//     --dart-define=ACCESO_CLAVE_PUBLICA=$(node -p "require('./tool/e2e/fixtures/acceso/llave_prueba.json').publica")
//   node tool/e2e/acceso.mjs
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { createRequire } from 'node:module';

import { crearServidor } from './servidor.mjs';

const { chromium } = createRequire(import.meta.url)('playwright');
const salida = process.env.OUT_DIR ?? 'build/e2e-acceso';
fs.mkdirSync(salida, { recursive: true });
const servidor = await crearServidor({ sitio: process.env.SITIO ?? 'build/web-acceso' });
const navegador = await chromium.launch();
const contexto = await navegador.newContext({ viewport: { width: 1440, height: 900 }, locale: 'es-CO' });
const externas = [];
let volver = '';
let whatsapp = '';
await contexto.route((u) => u.hostname !== 'localhost', (r) => {
  const u = r.request().url();
  externas.push(u);
  if (u.startsWith('https://wa.me/')) whatsapp = u;
  if (u.endsWith('/api/google')) return r.fulfill({ headers: { 'access-control-allow-origin': '*' }, contentType: 'application/json', body: '{"cliente":null}' });
  return u.includes('/token/resultado') && volver
    ? r.fulfill({ status: 302, headers: { location: volver } })
    : r.fulfill({ body: 'academia' });
});
// Firma como src/lib/token.ts de la academia, con la llave de prueba.
const firmar = async (equipo) => {
  const l = JSON.parse(fs.readFileSync(new URL('./fixtures/acceso/llave_prueba.json', import.meta.url)));
  const b = (h) => Buffer.from(h, 'hex');
  const s = crypto.subtle;
  const base = await s.importKey('raw', Buffer.from('clave de prueba'), 'PBKDF2', false, ['deriveKey']);
  const aes = await s.deriveKey({ name: 'PBKDF2', hash: 'SHA-256', salt: b(l.sal), iterations: 600000 }, base, { name: 'AES-GCM', length: 256 }, false, ['decrypt']);
  const llave = await s.importKey('pkcs8', await s.decrypt({ name: 'AES-GCM', iv: b(l.iv) }, aes, b(l.cifrada)), 'Ed25519', false, ['sign']);
  return Buffer.from(await s.sign('Ed25519', llave, Buffer.from(`historiasclinicas.net/acceso/1/${equipo}`))).toString('hex');
};
const errores = [];
const pagina = await contexto.newPage();
pagina.on('console', (m) => m.type() === 'error' && errores.push(m.text()));
pagina.on('pageerror', (e) => errores.push(e.message));

const semantica = async (p) => {
  const b = p.locator('flt-semantics-placeholder');
  await b.waitFor({ state: 'attached', timeout: 40000 });
  await b.dispatchEvent('click');
};
const boton = (p, n) => p.getByRole('button', { name: n }).first();
const foto = (p, n) => p.waitForTimeout(700).then(() => p.screenshot({ path: `${salida}/${n}.png` }));
// Telemedicina se abre en otra pestaña, sin pedir el token.
const telemedicina = async (p, nombre) => {
  const [t] = await Promise.all([p.context().waitForEvent('page'), boton(p, /^Telemedicina/).click()]);
  await t.getByRole('heading', { level: 1, name: 'Consulta con un médico desde donde estés' }).waitFor();
  assert.equal(t.url(), `${servidor.base}telemedicina.html`);
  await t.getByText('Servicio en preparación').waitFor();
  assert.equal(await t.locator('form, input, button, script').count(), 0);
  // Las letras cargan del propio sitio y nada se sale del ancho.
  assert.ok(await t.evaluate(async () => (await document.fonts.ready, document.fonts.check('600 20px Instrument'))));
  assert.ok(await t.evaluate(() => document.documentElement.scrollWidth <= innerWidth));
  if (nombre) await t.screenshot({ path: `${salida}/${nombre}.png`, fullPage: true });
  await t.close();
};

const calculadoras = async (p) => {
  const [t] = await Promise.all([p.context().waitForEvent('page'), boton(p, /^Calculadoras/).click()]);
  await t.getByRole('heading', { level: 1, name: 'Calculadoras clínicas' }).waitFor();
  assert.equal(t.url(), servidor.base + 'calculadoras/');
  await t.getByRole('link', { name: /Índice de masa corporal/ }).first().waitFor();
  await t.close();
};

try {
  await pagina.goto(servidor.base);
  await semantica(pagina);
  await boton(pagina, /Comprar token/).waitFor();
  await foto(pagina, 'escritorio');
  // La app queda guardada para usarla sin conexión.
  await pagina.waitForFunction(async () => !!(await navigator.serviceWorker.ready).active && !!navigator.serviceWorker.controller, null, { timeout: 60000 });

  await telemedicina(pagina, 'telemedicina_1440');
  await contexto.setOffline(true);
  await telemedicina(pagina);
  await calculadoras(pagina);
  await contexto.setOffline(false);
  await boton(pagina, /^Intelligence, disponible con tu token/).click();
  await pagina.getByText(/Ingresa con tu token/).first().waitFor({ state: 'attached' });
  assert.equal(contexto.pages().length, 1);
  console.log('✓ Sin token: Telemedicina abre, también sin conexión; Intelligence pide el token');

  await pagina.getByLabel(/Tu número de WhatsApp/).first().click();
  await pagina.keyboard.type('3001234567');
  // Sin internet, comprar avisa y no saca de la app.
  await contexto.setOffline(true);
  await boton(pagina, /Comprar token/).click();
  await pagina.getByText(/Sin internet/).first().waitFor({ state: 'attached' });
  await contexto.setOffline(false);
  await boton(pagina, /Comprar token/).click();
  await pagina.waitForURL(/academia\.historiasclinicas\.net\/token\?equipo=/);
  const compra = new URL(pagina.url());
  const equipo = compra.searchParams.get('equipo');
  assert.match(equipo, /^[0-9a-f]{16}$/);
  assert.equal(compra.hash, '#c=3001234567');
  // Pagó, pero cerró antes de volver: la app abre y ofrece traer el token.
  await pagina.goto(servidor.base);
  await semantica(pagina);
  await boton(pagina, /Ya pagué/).waitFor();
  await foto(pagina, 'despues_de_pagar');
  const [ventana] = await Promise.all([contexto.waitForEvent('page'), boton(pagina, /^Ayuda/).click()]);
  await ventana.waitForLoadState();
  await ventana.close();
  const mensaje = new URL(whatsapp).searchParams.get('text');
  const token = await firmar(equipo);
  volver = `${servidor.base}?token=${token}`;
  await boton(pagina, /Ya pagué/).click();
  await pagina.waitForURL(/\?token=/);
  await semantica(pagina);
  await pagina.getByText('Crea tu frase de acceso').first().waitFor({ state: 'attached' });
  await foto(pagina, 'activado');
  await telemedicina(pagina);
  await calculadoras(pagina);
  console.log('✓ Comprar, volver más tarde y activarse sola');

  await contexto.setOffline(true);
  await pagina.goto(servidor.base);
  await semantica(pagina);
  await pagina.getByText('Crea tu frase de acceso').first().waitFor({ state: 'attached' });
  // Se cayó internet justo al volver: el enlace también abre y activa.
  await pagina.evaluate(() => localStorage.removeItem('flutter.hc.acceso.token'));
  await pagina.goto(volver);
  await semantica(pagina);
  await pagina.getByText('Crea tu frase de acceso').first().waitFor({ state: 'attached' });
  // Y pegándolo a mano.
  await pagina.evaluate(() => localStorage.removeItem('flutter.hc.acceso.token'));
  await pagina.goto(servidor.base);
  await semantica(pagina);
  await pagina.getByLabel(/Token de un solo uso/).first().click();
  await pagina.keyboard.insertText(token);
  await boton(pagina, /Ingresar/).click();
  await pagina.getByText('Crea tu frase de acceso').first().waitFor({ state: 'attached' });
  console.log('✓ Sin conexión: entrar, activar con el enlace y pegar el token');

  // El mismo consultorio en otro equipo: con el respaldo, sin otro token.
  const frase = 'mango azul en la loma del consultorio';
  const escribir = async (p, etiqueta, valor) => {
    const c = p.getByLabel(etiqueta).first();
    await c.scrollIntoViewIfNeeded();
    await p.waitForTimeout(300);
    await c.click();
    await p.waitForTimeout(300);
    await c.fill(valor);
    await p.waitForTimeout(150);
  };
  await escribir(pagina, /^Frase de acceso/, frase);
  await escribir(pagina, /^Repite la frase/, frase);
  await boton(pagina, /Crear frase/).click();
  await pagina.getByText('Guarda tu código de recuperación').first().waitFor({ state: 'attached', timeout: 60000 });
  const codigo = await pagina.evaluate(() => [...document.querySelectorAll('flt-semantics')]
    .map((e) => `${e.getAttribute('aria-label') ?? ''} ${e.textContent}`.match(/Código de recuperación: ([0-9A-Z-]{29})/)?.[1]).find(Boolean));
  await escribir(pagina, /^Últimos 4 caracteres/, codigo.slice(-4));
  await boton(pagina, /Ya lo guardé/).click();
  await pagina.goto(`${servidor.base}#/ajustes`);
  await boton(pagina, /Respaldar ahora/).last().waitFor({ timeout: 30000 });
  await foto(pagina, 'ajustes_otro_equipo');
  const [descarga] = await Promise.all([pagina.waitForEvent('download'), boton(pagina, /Respaldar ahora/).click()]);
  await descarga.saveAs(`${salida}/prueba.hcrespaldo`);

  const contextoOtro = await navegador.newContext({ viewport: { width: 800, height: 1200 }, locale: 'es-CO' });
  await contextoOtro.route((u) => u.hostname !== 'localhost', (r) => r.fulfill({ headers: { 'access-control-allow-origin': '*' }, contentType: 'application/json', body: '{"cliente":null}' }));
  const otro = await contextoOtro.newPage();
  await otro.goto(servidor.base);
  await semantica(otro);
  await boton(otro, /Comprar token/).waitFor();
  await foto(otro, 'otro_equipo');
  await boton(otro, /Ya tengo token en otro equipo/).click();
  await boton(otro, /Con un respaldo/).click();
  await boton(otro, /Elegir el respaldo/).waitFor();
  await foto(otro, 'otro_equipo_pasos');
  const [selector] = await Promise.all([otro.waitForEvent('filechooser'), boton(otro, /Elegir el respaldo/).click()]);
  await selector.setFiles(`${salida}/prueba.hcrespaldo`);
  await escribir(otro, /^Frase de acceso/, frase);
  await boton(otro, /Abrir y verificar/).click();
  await boton(otro, /Reemplazar y restaurar/).click({ timeout: 60000 });
  await boton(otro, /Comprar token/).waitFor({ state: 'detached', timeout: 60000 });
  await boton(otro, /Nueva cita/).waitFor();
  assert.equal(await otro.evaluate(() => localStorage.getItem('flutter.hc.acceso.token')), null);
  await foto(otro, 'otro_equipo_abierto');
  console.log('✓ Otro equipo: abre el consultorio con el respaldo, sin otro token');

  // Quien vende, en su navegador.
  const vendedor = await (await navegador.newContext({ permissions: ['clipboard-read', 'clipboard-write'] })).newPage();
  vendedor.on('console', (m) => m.type() === 'error' && errores.push(m.text()));
  await vendedor.goto(`${servidor.base}emitir.html`);
  // Crear una llave propia funciona y queda cifrada.
  await vendedor.fill('#nueva', 'otra clave larga');
  await vendedor.click('#boton-crear');
  await vendedor.locator('#emitir').waitFor();
  assert.match(await vendedor.textContent('#publica'), /^[0-9a-f]{64}$/);
  await vendedor.evaluate(() => localStorage.clear());
  await vendedor.reload();
  await vendedor.setInputFiles('#importar', new URL('./fixtures/acceso/llave_prueba.json', import.meta.url).pathname);
  await vendedor.fill('#clave-netlify', 'clave de prueba');
  await vendedor.click('#boton-netlify');
  await vendedor.getByText(/^Copiada/).waitFor();
  assert.match(await vendedor.evaluate(() => navigator.clipboard.readText()), /^302e020100300506032b6570/);
  await vendedor.fill('#pedido', mensaje);
  await vendedor.fill('#clave', 'mala');
  await vendedor.click('#boton-emitir');
  await vendedor.getByText('La contraseña no es correcta.').waitFor();
  await vendedor.fill('#clave', 'clave de prueba');
  await vendedor.click('#boton-emitir');
  await vendedor.locator('#resultado').waitFor();
  await vendedor.screenshot({ path: `${salida}/emitir.png`, fullPage: true });
  assert.equal(await vendedor.textContent('#token'), token);
  console.log('✓ emitir.html: crear la llave, copiarla para Netlify y emitir el mismo token');

  assert.deepEqual([...new Set(externas.map((u) => new URL(u).hostname))].sort(), ['academia.historiasclinicas.net', 'wa.me']);
  assert.deepEqual(errores, []);
  console.log('✓ Sin errores de consola ni otras peticiones externas');

  // En el celular, con y sin token: el mismo botón, en el menú lateral.
  const conToken = await contexto.storageState();
  for (const [nombre, storageState] of [['sin_token', undefined], ['con_token', conToken]]) {
    const movil = await (await navegador.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2, locale: 'es-CO', storageState })).newPage();
    movil.on('pageerror', (e) => errores.push(e.message));
    await movil.goto(servidor.base);
    await semantica(movil);
    if (storageState) await movil.getByText('Crea tu frase de acceso').first().waitFor({ state: 'attached' });
    else await boton(movil, /Comprar token/).waitFor();
    await foto(movil, storageState ? 'movil_con_token' : 'movil');
    await boton(movil, /Menú del consultorio/).click();
    await foto(movil, `movil_menu_${nombre}`);
    await movil.mouse.move(150, 700);
    await movil.mouse.wheel(0, 2000);
    await foto(movil, `movil_menu_abajo_${nombre}`);
    await movil.mouse.wheel(0, -2000);
    await movil.waitForTimeout(500);
    await telemedicina(movil, storageState ? null : 'telemedicina_390');
    await boton(movil, /Menú del consultorio/).click();
    await calculadoras(movil);
  }
  assert.deepEqual(errores, []);
  console.log('✓ Celular: Telemedicina abre con y sin token');
} catch (e) {
  let i = 0;
  for (const c of navegador.contexts()) for (const p of c.pages()) await p.screenshot({ path: `${salida}/fallo${i++}.png` }).catch(() => {});
  console.error(errores);
  throw e;
} finally {
  await navegador.close();
  servidor.cerrar();
}
