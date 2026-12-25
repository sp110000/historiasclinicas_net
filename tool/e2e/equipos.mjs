// Un consultorio en varios equipos con el mismo token, con la CSP de
// producción y navegadores separados: conexión directa por wifi (QR leído por
// una cámara simulada, sin internet), carpeta y Google Drive (simulado).
// Usa la misma compilación que acceso.mjs:
//   node tool/e2e/equipos.mjs
import assert from 'node:assert/strict';
import fs from 'node:fs';
import { createRequire } from 'node:module';

import { crearServidor } from './servidor.mjs';

const { chromium } = createRequire(import.meta.url)('playwright');
const salida = process.env.OUT_DIR ?? 'build/e2e-equipos';
fs.mkdirSync(salida, { recursive: true });
const servidor = await crearServidor({ sitio: process.env.SITIO ?? 'build/web-acceso' });
const errores = [];
const externas = new Set();
const navegadores = [];
const frase = 'mango azul en la loma del consultorio';

// Google de mentira, uno para todos los equipos.
const drive = new Map();
let serie = 0;
const cabeceras = { 'access-control-allow-origin': '*', 'access-control-allow-headers': '*', 'access-control-allow-methods': '*' };
async function google(r) {
  const p = r.request();
  const u = new URL(p.url());
  externas.add(u.hostname);
  const json = (m) => r.fulfill({ status: 200, headers: cabeceras, contentType: 'application/json', body: JSON.stringify(m) });
  if (p.method() === 'OPTIONS') return r.fulfill({ status: 204, headers: cabeceras });
  if (u.hostname === 'accounts.google.com') {
    return r.fulfill({ status: 302, headers: { location: `${servidor.base}google.html?state=${u.searchParams.get('state')}&code=c1` } });
  }
  if (u.hostname === 'academia.historiasclinicas.net') {
    if (p.method() === 'GET') return json({ cliente: 'id-publico' });
    return json({ acceso: 'a', segundos: 3600, renovar: 'r', permisos: 'https://www.googleapis.com/auth/drive.appdata' });
  }
  if (u.hostname !== 'www.googleapis.com') return r.abort();
  const id = u.pathname.split('/').pop();
  if (u.pathname.startsWith('/upload/')) {
    const b = p.postDataBuffer().toString('latin1');
    const corte = `--${p.headers()['content-type'].split('boundary=')[1]}`;
    const [, meta, datos] = b.split(corte);
    const cuerpo = (x) => x.slice(x.indexOf('\r\n\r\n') + 4, -2);
    const clave = p.method() === 'POST' ? `f${++serie}` : id;
    drive.set(clave, { name: p.method() === 'POST' ? JSON.parse(cuerpo(meta)).name : drive.get(id).name, datos: Buffer.from(cuerpo(datos), 'latin1') });
    return json({ id: clave });
  }
  if (p.method() === 'DELETE') { drive.delete(id); return r.fulfill({ status: 204, headers: cabeceras }); }
  if (u.searchParams.get('alt') === 'media') return r.fulfill({ status: 200, headers: cabeceras, body: drive.get(id).datos });
  return json({ files: [...drive].map(([k, v]) => ({ id: k, name: v.name })) });
}

async function equipo(nombre, { video, tamano = { width: 1280, height: 900 }, conGoogle = false } = {}) {
  const n = await chromium.launch({
    args: video ? ['--use-fake-device-for-media-stream', '--use-fake-ui-for-media-stream', `--use-file-for-fake-video-capture=${video}`] : [],
  });
  navegadores.push(n);
  const c = await n.newContext({ viewport: tamano, locale: 'es-CO', permissions: ['clipboard-read', 'clipboard-write'] });
  if (conGoogle) await c.route((u) => u.hostname !== 'localhost', google);
  else await c.route((u) => u.hostname !== 'localhost', (r) => r.abort());
  // El selector de carpetas no se puede manejar: una carpeta del navegador.
  await c.addInitScript(() => {
    globalThis.showDirectoryPicker = async () => (await navigator.storage.getDirectory()).getDirectoryHandle('Consultorio', { create: true });
  });
  const p = await c.newPage();
  p.on('console', (m) => {
    // Sin Google, las peticiones cortadas a propósito dejan un aviso.
    if (m.type() === 'error' && !(/ERR_FAILED/.test(m.text()) && !conGoogle)) errores.push(`${nombre}: ${m.text()}`);
  });
  p.on('pageerror', (e) => errores.push(`${nombre}: ${e.message}`));
  await p.goto(servidor.base);
  await semantica(p);
  return p;
}
const semantica = async (p) => {
  const b = p.locator('flt-semantics-placeholder');
  await b.waitFor({ state: 'attached', timeout: 20000 });
  await b.dispatchEvent('click');
};
const boton = (p, n) => p.getByRole('button', { name: n }).first();
const pulsar = async (p, n) => {
  await boton(p, n).waitFor({ timeout: 20000 });
  await boton(p, n).scrollIntoViewIfNeeded();
  await p.waitForTimeout(250);
  await boton(p, n).click();
};
const ver = (p, t, timeout = 20000) => p.getByText(t).or(p.getByLabel(t)).first().waitFor({ state: 'attached', timeout });
const foto = (p, n) => p.waitForTimeout(600).then(() => p.screenshot({ path: `${salida}/${n}.png` }));
const escribir = async (p, etiqueta, valor) => {
  const c = p.getByLabel(etiqueta).first();
  await c.waitFor({ timeout: 20000 });
  await c.scrollIntoViewIfNeeded();
  await p.waitForTimeout(300);
  await c.click();
  await p.waitForTimeout(300);
  await c.fill(valor);
  await p.waitForTimeout(200);
};
const ajustes = async (p) => {
  await p.evaluate(() => { location.hash = '#/ajustes'; });
  await ver(p, 'Mis equipos');
};
const crearPaciente = async (p, doc, nombre) => {
  await p.evaluate(() => { location.hash = '#/pacientes'; });
  await pulsar(p, /^(Paciente|Ficha nueva|Paciente nuevo)$/);
  await escribir(p, /^Número/, doc);
  await escribir(p, /^Nombres/, nombre);
  await escribir(p, /Primer apellido/, 'Prueba');
  await pulsar(p, /^Crear ficha/);
  await ver(p, new RegExp(nombre));
};
const tiene = async (p, nombre) => {
  await p.evaluate(() => { location.hash = '#/pacientes'; });
  await ver(p, new RegExp(nombre));
};

let a;
try {
  // Primer equipo: con token y consultorio creado.
  a = await equipo('A', { conGoogle: true });
  await a.evaluate(async () => {}); // la app ya abrió
  const { publica } = JSON.parse(fs.readFileSync(new URL('./fixtures/acceso/llave_prueba.json', import.meta.url)));
  assert.match(publica, /^[0-9a-f]{64}$/);
  const id = await a.evaluate(() => JSON.parse(localStorage.getItem('flutter.hc.acceso.equipo')));
  await a.goto(`${servidor.base}?token=${await firmar(id ?? (await idDeCompra(a)))}`);
  await semantica(a);
  await escribir(a, /^Frase de acceso/, frase);
  await escribir(a, /^Repite la frase/, frase);
  await pulsar(a, /Crear frase/);
  await ver(a, 'Guarda tu código de recuperación', 60000);
  const codigo = await a.evaluate(() => [...document.querySelectorAll('flt-semantics')]
    .map((e) => `${e.getAttribute('aria-label') ?? ''} ${e.textContent}`.match(/Código de recuperación: ([0-9A-Z-]{29})/)?.[1]).find(Boolean));
  await escribir(a, /^Últimos 4 caracteres/, codigo.slice(-4));
  await pulsar(a, /Ya lo guardé/);
  await crearPaciente(a, '1001', 'Ana');

  // ── Por wifi, con QR ──
  await ajustes(a);
  await foto(a, 'mis_equipos');
  await pulsar(a, /^Conectar por wifi/);
  await pulsar(a, /Mostrar un código aquí/);
  await pulsar(a, /Copiar el código/);
  const primero = await a.evaluate(() => navigator.clipboard.readText());
  assert.match(primero, /^HC1\|A\|/);
  assert.ok(primero.length < 420, `el QR es denso: ${primero.length}`);
  await foto(a, 'qr');
  const video = `${salida}/qr.y4m`;
  await aVideo(a, `${salida}/qr.png`, video);
  const b = await equipo('B', { video, tamano: { width: 800, height: 1200 } });
  await pulsar(b, /Ya tengo token en otro equipo/);
  await foto(b, 'equipo_nuevo');
  await pulsar(b, /^Conectar por wifi/);
  await pulsar(b, /Leer el código del otro equipo/);
  await pulsar(b, /Copiar el código/); // leyó el QR y ya tiene la respuesta
  const respuesta = await b.evaluate(() => navigator.clipboard.readText());
  assert.match(respuesta, /^HC1\|B\|/);
  console.log(`✓ La cámara leyó el QR (${primero.length} caracteres)`);
  // El médico se demora: la conexión tiene que aguantar.
  await a.waitForTimeout(Number(process.env.DEMORA ?? 35000));
  await pulsar(a, /Pegar la respuesta/);
  await escribir(a, /^Código/, respuesta);
  await pulsar(a, /^Continuar/);
  await escribir(b, /^Frase de acceso/, frase);
  await foto(b, 'frase');
  await pulsar(b, /Abrir aquí/);
  await ver(a, 'Los dos equipos quedaron al día.', 60000);
  await ver(b, 'Los dos equipos quedaron al día.', 60000);
  await foto(b, 'al_dia');
  await pulsar(b, /^Cerrar/);
  await pulsar(a, /^Cerrar/);
  await tiene(b, 'Ana');
  await foto(b, 'pacientes_nuevo');
  assert.equal(await b.evaluate(() => localStorage.getItem('flutter.hc.acceso.token')), null);
  console.log('✓ Wifi: el equipo nuevo entró con la frase y tiene al paciente, sin internet ni otro token');

  // ── Carpeta (memoria USB: los archivos pasan de un equipo a otro) ──
  await crearPaciente(b, '1002', 'Beto');
  const leerCarpeta = (p) => p.evaluate(async () => {
    const d = await (await navigator.storage.getDirectory()).getDirectoryHandle('Consultorio', { create: true });
    const m = {};
    for await (const [n, h] of d.entries()) m[n] = [...new Uint8Array(await (await h.getFile()).arrayBuffer())];
    return m;
  });
  const ponerCarpeta = (p, m) => p.evaluate(async (todos) => {
    const d = await (await navigator.storage.getDirectory()).getDirectoryHandle('Consultorio', { create: true });
    for (const [n, b] of Object.entries(todos)) {
      const w = await (await d.getFileHandle(n, { create: true })).createWritable();
      await w.write(new Uint8Array(b));
      await w.close();
    }
  }, m);
  await ajustes(b);
  await pulsar(b, /Usar una carpeta/);
  await ver(b, /Al día/);
  const usb = await leerCarpeta(b);
  assert.ok('consultorio.json' in usb && Object.keys(usb).some((n) => n.endsWith('.hcsinc')));
  assert.ok(!Object.values(usb).some((x) => Buffer.from(x).includes('Beto')), 'va cifrado');
  await ponerCarpeta(a, usb);
  await ajustes(a);
  await pulsar(a, /Usar una carpeta/);
  await ver(a, /Al día/);
  await foto(a, 'mis_equipos_dos');
  await tiene(a, 'Beto');
  console.log('✓ Carpeta: lo del segundo llegó al primero, cifrado');

  // ── Google Drive ──
  await ajustes(a);
  await pulsar(a, /Conectar Google Drive/);
  await boton(a, /Desconectar Google Drive/).waitFor({ timeout: 20000 });
  await ver(a, /Al día/);
  assert.ok([...drive.values()].some((x) => x.name === 'consultorio.json'));
  assert.ok(![...drive.values()].some((x) => x.datos.includes('Ana')), 'va cifrado');
  const c = await equipo('C', { conGoogle: true, tamano: { width: 390, height: 844 } });
  await pulsar(c, /Ya tengo token en otro equipo/);
  await foto(c, 'equipo_nuevo_celular');
  await pulsar(c, /Conectar Google Drive/);
  await escribir(c, /^Frase de acceso/, frase);
  await pulsar(c, /Abrir aquí/);
  await tiene(c, 'Beto');
  await foto(c, 'celular_al_dia');
  await crearPaciente(c, '1003', 'Carla');
  await ajustes(c);
  await foto(c, 'mis_equipos_celular');
  await pulsar(c, /Actualizar ahora/);
  await ver(c, /Al día/);
  await ajustes(a);
  await pulsar(a, /Actualizar ahora/);
  await tiene(a, 'Carla');
  console.log('✓ Google Drive: tercer equipo al día, y lo suyo vuelve al primero');

  // Al volver a abrir sigue conectado.
  await c.goto(servidor.base);
  await c.reload();
  await semantica(c);
  await escribir(c, /^Frase de acceso/, frase);
  await pulsar(c, /^(Desbloquear|Abrir)/);
  await c.waitForTimeout(1500);
  await ajustes(c);
  await boton(c, /Desconectar Google Drive/).waitFor({ timeout: 20000 });
  console.log('✓ Al volver a abrir sigue conectado');

  assert.deepEqual([...externas].sort(), ['academia.historiasclinicas.net', 'accounts.google.com', 'www.googleapis.com']);
  assert.deepEqual(errores, []);
  console.log('✓ Sin errores de consola ni otras peticiones externas');
} catch (e) {
  let i = 0;
  for (const n of navegadores) for (const c of n.contexts()) for (const p of c.pages()) await p.screenshot({ path: `${salida}/fallo${i++}.png` }).catch(() => {});
  console.error(errores);
  throw e;
} finally {
  for (const n of navegadores) await n.close();
  servidor.cerrar();
}

// El id de este navegador nace al comprar o al ver «Código de este equipo».
async function idDeCompra(p) {
  await pulsar(p, /Código de este equipo/);
  await p.waitForTimeout(800);
  await pulsar(p, /^Cerrar/);
  return p.evaluate(() => JSON.parse(localStorage.getItem('flutter.hc.acceso.equipo')));
}

// Firma como la academia, con la llave de prueba.
async function firmar(equipoId) {
  const l = JSON.parse(fs.readFileSync(new URL('./fixtures/acceso/llave_prueba.json', import.meta.url)));
  const b = (h) => Buffer.from(h, 'hex');
  const s = crypto.subtle;
  const base = await s.importKey('raw', Buffer.from('clave de prueba'), 'PBKDF2', false, ['deriveKey']);
  const aes = await s.deriveKey({ name: 'PBKDF2', hash: 'SHA-256', salt: b(l.sal), iterations: 600000 }, base, { name: 'AES-GCM', length: 256 }, false, ['decrypt']);
  const llave = await s.importKey('pkcs8', await s.decrypt({ name: 'AES-GCM', iv: b(l.iv) }, aes, b(l.cifrada)), 'Ed25519', false, ['sign']);
  return Buffer.from(await s.sign('Ed25519', llave, Buffer.from(`historiasclinicas.net/acceso/1/${equipoId}`))).toString('hex');
}

// La foto de la pantalla con el QR, como la vería la cámara del otro equipo.
async function aVideo(p, png, destino) {
  const y = await p.evaluate(async (b64) => {
    const img = await createImageBitmap(await (await fetch(`data:image/png;base64,${b64}`)).blob());
    const l = new OffscreenCanvas(1280, 900);
    const g = l.getContext('2d');
    g.drawImage(img, 0, 0, 1280, 900);
    const d = g.getImageData(0, 0, 1280, 900).data;
    let s = '';
    for (let i = 0; i < d.length; i += 4) s += String.fromCharCode(Math.round(16 + (0.299 * d[i] + 0.587 * d[i + 1] + 0.114 * d[i + 2]) * 0.859));
    return btoa(s);
  }, fs.readFileSync(png).toString('base64'));
  const cuadro = Buffer.concat([Buffer.from('FRAME\n'), Buffer.from(y, 'base64'), Buffer.alloc((1280 * 900) / 2, 128)]);
  fs.writeFileSync(destino, Buffer.concat([Buffer.from('YUV4MPEG2 W1280 H900 F10:1 Ip A1:1 C420jpeg\n'), cuadro, cuadro, cuadro]));
}
