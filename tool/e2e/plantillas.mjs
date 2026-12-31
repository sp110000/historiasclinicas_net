// Plantillas en Chromium, sobre lo publicado y con su CSP: el menú (con Sello Digital
// debajo de Calculadoras), la nota prenatal redactada, copiar, «Atrás»
// del navegador sin perder lo escrito, el aviso al recargar, el enlace corto
// /plantillas y abrir sin conexión, a 320, 768 y 1280 px. Datos ficticios.
//
//   ./tool/construir_web.sh --csp-en-html --dart-define=CONSULTORIO_ENABLED=true --salida build/web-consultorio
//   node tool/e2e/plantillas.mjs
//
// Variables: SITIO (build/web-consultorio) y OUT_DIR (build/e2e-plantillas).
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { createRequire } from 'node:module';

import { crearServidor } from './servidor.mjs';

const { chromium } = createRequire(import.meta.url)('playwright');
const salida = process.env.OUT_DIR ?? 'build/e2e-plantillas';
fs.mkdirSync(salida, { recursive: true });
const servidor = await crearServidor({ sitio: process.env.SITIO ?? 'build/web-consultorio' });
const navegador = await chromium.launch();
const errores = [];
const externas = [];

const semantica = async (p) => {
  const b = p.locator('flt-semantics-placeholder');
  await b.waitFor({ state: 'attached', timeout: 40000 });
  await b.dispatchEvent('click');
};
const boton = (p, n) => p.getByRole('button', { name: n }).first();
const foto = (p, n) => p.waitForTimeout(600).then(() => p.screenshot({ path: `${salida}/${n}.png` }));
const escribir = async (p, etiqueta, valor) => {
  const c = p.getByLabel(etiqueta).first();
  await c.scrollIntoViewIfNeeded();
  await p.waitForTimeout(200);
  await c.click();
  await p.waitForTimeout(200);
  await p.keyboard.insertText(valor);
  await p.waitForTimeout(100);
};
const pulsar = async (l) => {
  await l.scrollIntoViewIfNeeded();
  await l.click();
};
// La dirección se actualiza un momento después que la pantalla.
const enPlantillas = (p) => p.waitForFunction(() => location.hash === '#/plantillas', null, { timeout: 5000 });
const biblioteca = (p) => p.getByRole('textbox').first();
// Busca y abre un tema. Flutter tarda en darle el foco al campo: lo escrito
// antes se pierde, así que se repite hasta que sale el resultado.
const buscar = async (p, texto, tema) => {
  for (let i = 0; i < 5; i++) {
    await biblioteca(p).click();
    await p.waitForTimeout(300);
    await p.keyboard.press('Control+A');
    await p.keyboard.insertText(texto);
    if (await p.getByText(/^[1-9]\d? resultados/).or(p.getByLabel(/^[1-9]\d? resultados/)).first().waitFor({ state: 'attached', timeout: 2000 }).then(() => true, () => false)) break;
  }
  await boton(p, tema).click();
};

async function recorrer(ancho) {
  const contexto = await navegador.newContext({
    viewport: { width: ancho, height: 900 },
    locale: 'es-CO',
    permissions: ['clipboard-read', 'clipboard-write'],
  });
  await contexto.route((u) => u.hostname !== 'localhost', (r) => {
    externas.push(r.request().url());
    return r.fulfill({ body: 'externo' });
  });
  const p = await contexto.newPage();
  p.setDefaultTimeout(15000);
  p.on('console', (m) => m.type() === 'error' && errores.push(`${ancho}: ${m.text()}`));
  p.on('pageerror', (e) => errores.push(`${ancho}: ${e.message}`));
  try {
    await p.goto(servidor.base);
    await semantica(p);
    if (ancho < 1100) await boton(p, /Menú del consultorio/).click();
    await boton(p, /^Sello Digital/).waitFor({ state: 'attached' });
    const alto = async (n) => (await boton(p, n).boundingBox()).y;
    const [calculadoras, sello, intelligence] = [await alto(/^Calculadoras/), await alto(/^Sello Digital/), await alto(/^Intelligence/)];
    assert.ok(calculadoras < sello && sello < intelligence, 'Sello Digital va debajo de Calculadoras');
    await foto(p, `menu_${ancho}`);
    const [t] = await Promise.all([contexto.waitForEvent('page'), pulsar(boton(p, /^Sello Digital/))]);
    await t.waitForURL('https://sello.historiasclinicas.net/');
    await t.close();
    // En el móvil, elegir un destino cierra el menú.
    if (ancho < 1100) await boton(p, /Menú del consultorio/).click();
    await pulsar(boton(p, /^Plantillas/));
    await biblioteca(p).waitFor();
    await enPlantillas(p);
    await foto(p, `biblioteca_${ancho}`);

    await buscar(p, '/cpn', /^Control prenatal/);
    await p.getByRole('checkbox', { name: 'Redactada (prototipo)' }).click();
    await escribir(p, /^Fecha de la atención/, '01/12/2026');
    await escribir(p, /^FUM/, '01/07/2026');
    await foto(p, `prenatal_${ancho}`);

    // «Atrás» pregunta, y seguir deja todo como estaba.
    await p.goBack();
    await p.getByText('¿Descartar la nota?').first().waitFor({ state: 'attached' });
    await boton(p, /^Seguir$/).click();
    await p.waitForTimeout(400);
    await enPlantillas(p);
    // Recargar también pregunta.
    const [aviso] = await Promise.all([p.waitForEvent('dialog'), p.evaluate(() => { setTimeout(() => location.reload(), 0); })]);
    assert.equal(aviso.type(), 'beforeunload');
    await aviso.dismiss();

    // La lista se construye al bajar: el botón no existe hasta llegar.
    await p.mouse.move(ancho / 2, 500);
    for (let i = 0; i < 30 && !(await boton(p, /Copiar borrador/).isVisible()); i++) {
      await p.mouse.wheel(0, 600);
      await p.waitForTimeout(150);
    }
    await p.mouse.wheel(0, 3000);
    await p.waitForTimeout(400);
    await boton(p, /Copiar borrador/).click();
    await p.waitForTimeout(300);
    const copiado = await p.evaluate(() => navigator.clipboard.readText());
    assert.match(copiado, /^Control prenatal del 01\/12\/2026\./);
    assert.match(copiado, /edad gestacional por FUM: 21 semanas \+ 6 días; FPP por FUM: 07\/04\/2027/);
    assert.match(copiado, /Sin registrar: .*sangrado vaginal/);
    await foto(p, `prenatal_nota_${ancho}`);
    // Nada de la nota queda guardado.
    assert.ok(!(await p.evaluate(() => JSON.stringify(localStorage))).includes('01/07/2026'));

    await p.goBack();
    await boton(p, /^Descartar$/).click();
    await biblioteca(p).waitFor();
    await p.waitForTimeout(400);
    await enPlantillas(p);
    // Sin nada abierto, «Atrás» sí sale.
    await p.goBack();
    await p.waitForFunction(() => location.hash !== '#/plantillas');

    // El formato del recién nacido, tal como se ve.
    await p.goForward();
    await biblioteca(p).waitFor();
    await buscar(p, '/rn', /^Valoración del recién nacido/);
    await p.getByRole('button', { name: 'Copiar IDENTIFICACIÓN' }).waitFor();
    await foto(p, `rn_${ancho}`);
    await p.mouse.move(ancho / 2, 500);
    await p.mouse.wheel(0, 700);
    await foto(p, `rn_resumen_${ancho}`);
    for (let i = 0; i < 40 && !(await boton(p, 'Copiar EXAMEN FÍSICO').isVisible()); i++) {
      await p.mouse.wheel(0, 400);
      await p.waitForTimeout(150);
    }
    await p.mouse.wheel(0, 500);
    await foto(p, `rn_examen_${ancho}`);
    await boton(p, /Cerrar y descartar/).click();
    await biblioteca(p).waitFor();
    await buscar(p, '/ucievo', /^Evolución diaria UCI de adultos Cuidado intensivo · Nivel 4/);
    await p.getByRole('button', { name: 'Copiar IDENTIFICACIÓN' }).waitFor();
    for (let i = 0; i < 40 && !(await boton(p, 'Copiar SOPORTES ACTUALES').isVisible()); i++) {
      await p.mouse.wheel(0, 400);
      await p.waitForTimeout(150);
    }
    await p.mouse.wheel(0, 400);
    await foto(p, `uci_soportes_${ancho}`);
    await boton(p, /Cerrar y descartar/).click();
    await biblioteca(p).waitFor();

    await buscar(p, '/parto', /^Atención del parto o la cesárea Maternidad · Nivel 4/);
    await p.getByRole('button', { name: 'Copiar IDENTIFICACIÓN' }).waitFor();
    for (let i = 0; i < 40 && !(await boton(p, 'Copiar NACIMIENTO').isVisible()); i++) {
      await p.mouse.wheel(0, 400);
      await p.waitForTimeout(150);
    }
    await p.mouse.wheel(0, 400);
    await foto(p, `parto_${ancho}`);
    await boton(p, /Cerrar y descartar/).click();
    await biblioteca(p).waitFor();

    // Importar un archivo de otro equipo y exportarlo de nuevo.
    const compartido = {
      tipo: 'historiasclinicas.net/plantillas',
      version: 1,
      plantillas: [{ nombre: 'Ensayo ficticio', lineas: ['# MOTIVO', '*', 'Peso [kg]; Talla [cm]'] }],
    };
    await p.mouse.move(ancho / 2, 500);
    await p.mouse.wheel(0, -5000);
    const [selector] = await Promise.all([p.waitForEvent('filechooser'), boton(p, /^Importar$/).click()]);
    await selector.setFiles({ name: 'colega.json', mimeType: 'application/json', buffer: Buffer.from(JSON.stringify(compartido)) });
    await p.getByText(/Ensayo ficticio/).first().waitFor({ state: 'attached' });
    await foto(p, `importar_${ancho}`);
    await p.getByRole('button', { name: /^Importar$/ }).last().click();
    await boton(p, /^Exportar mis plantillas$/).click();
    const [descarga] = await Promise.all([p.waitForEvent('download'), boton(p, /^Descargar$/).click()]);
    assert.deepEqual(JSON.parse(fs.readFileSync(await descarga.path(), 'utf8')), compartido);
    await foto(p, `mis_plantillas_${ancho}`);

    // El enlace corto, también sin conexión.
    await p.waitForFunction(async () => !!(await navigator.serviceWorker.ready).active && !!navigator.serviceWorker.controller, null, { timeout: 60000 });
    for (const [sinRed, enlace] of [[false, 'plantillas/'], [true, 'plantillas/'], [true, 'plantillas']]) {
      await contexto.setOffline(sinRed);
      await p.goto(servidor.base + enlace);
      await p.waitForURL(/#\/plantillas$/);
      await semantica(p);
      await biblioteca(p).waitFor();
      await p.getByText(/217 temas/).first().waitFor({ state: 'attached' });
    }
    console.log(`✓ ${ancho} px`);
  } catch (e) {
    await p.screenshot({ path: `${salida}/ERROR_${ancho}.png` }).catch(() => {});
    throw e;
  } finally {
    await contexto.close();
  }
}

try {
  const r = await Promise.allSettled([320, 768, 1280].map(recorrer));
  for (const { reason } of r) if (reason) console.error(reason);
  assert.ok(r.every((x) => x.status === 'fulfilled'));
  assert.deepEqual([...new Set(externas.map((u) => new URL(u).hostname))], ['sello.historiasclinicas.net']);
  assert.deepEqual(errores, []);
  console.log('✓ Sin errores de consola ni otras peticiones externas');
} finally {
  await navegador.close();
  servidor.cerrar();
}
