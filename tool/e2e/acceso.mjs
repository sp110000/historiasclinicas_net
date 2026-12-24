// Token de acceso de punta a punta, con la CSP de producción: comprar (Wompi
// interceptado), pedir el token, emitirlo en emitir.html, ingresar y seguir
// entrando SIN conexión. Necesita una compilación con la llave de prueba:
//
//   ./tool/construir_web.sh --csp-en-html --salida build/web-acceso \
//     --dart-define=CONSULTORIO_ENABLED=true \
//     --dart-define=WOMPI_ENLACE=https://checkout.wompi.co/l/prueba \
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
let whatsapp = '';
await contexto.route((u) => u.hostname !== 'localhost', (r) => {
  const u = r.request().url();
  externas.push(u);
  if (u.startsWith('https://wa.me/')) whatsapp = u;
  return u.startsWith('https://checkout.wompi.co/')
    ? r.fulfill({ status: 302, headers: { location: `${servidor.base}?id=123-456` } })
    : r.fulfill({ body: 'ok' });
});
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

try {
  await pagina.goto(servidor.base);
  await semantica(pagina);
  await boton(pagina, /Comprar token/).waitFor();
  await foto(pagina, 'escritorio');
  // La app queda guardada para usarla sin conexión.
  await pagina.waitForFunction(async () => !!(await navigator.serviceWorker.ready).active && !!navigator.serviceWorker.controller, null, { timeout: 60000 });

  await pagina.getByLabel(/Tu número de WhatsApp/).first().click();
  await pagina.keyboard.type('3001234567');
  await boton(pagina, /Comprar token/).click();
  await pagina.waitForURL(/id=123-456/);
  await semantica(pagina);
  await boton(pagina, /Ya pagué/).waitFor();
  await foto(pagina, 'despues_de_pagar');
  const [ventana] = await Promise.all([contexto.waitForEvent('page'), boton(pagina, /Ya pagué/).click()]);
  await ventana.waitForLoadState();
  await ventana.close();
  const mensaje = new URL(whatsapp).searchParams.get('text');
  assert.match(mensaje, /Celular: 3001234567\nEquipo: [0-9a-f]{16}\nTransacción: 123-456$/);
  console.log('✓ Comprar en Wompi, volver y pedir el token por WhatsApp');

  // Quien vende, en su navegador.
  const vendedor = await (await navegador.newContext()).newPage();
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
  await vendedor.fill('#pedido', mensaje);
  await vendedor.fill('#clave', 'mala');
  await vendedor.click('#boton-emitir');
  await vendedor.getByText('La contraseña no es correcta.').waitFor();
  await vendedor.fill('#clave', 'clave de prueba');
  await vendedor.click('#boton-emitir');
  await vendedor.locator('#resultado').waitFor();
  await vendedor.screenshot({ path: `${salida}/emitir.png`, fullPage: true });
  const token = await vendedor.textContent('#token');
  console.log('✓ Emitir el token en emitir.html');

  // Desde aquí, sin conexión.
  await contexto.setOffline(true);
  await pagina.getByLabel(/Token de un solo uso/).first().click();
  await pagina.keyboard.insertText(token);
  await boton(pagina, /Ingresar/).click();
  await pagina.getByText('Crea tu frase de acceso').first().waitFor({ state: 'attached' });
  await foto(pagina, 'activado');
  await pagina.reload();
  await semantica(pagina);
  await pagina.getByText('Crea tu frase de acceso').first().waitFor({ state: 'attached' });
  console.log('✓ Activar y volver a entrar sin conexión');

  assert.deepEqual([...new Set(externas.map((u) => new URL(u).hostname))].sort(), ['checkout.wompi.co', 'wa.me']);
  assert.deepEqual(errores, []);
  console.log('✓ Sin errores de consola ni otras peticiones externas');

  const movil = await (await navegador.newContext({ viewport: { width: 390, height: 844 }, deviceScaleFactor: 2 })).newPage();
  await movil.goto(servidor.base);
  await semantica(movil);
  await boton(movil, /Comprar token/).waitFor();
  await foto(movil, 'movil');
} catch (e) {
  await pagina.screenshot({ path: `${salida}/fallo.png` });
  console.error(errores);
  throw e;
} finally {
  await navegador.close();
  servidor.cerrar();
}
