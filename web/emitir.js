// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Emite los tokens de acceso sin servidor (docs/ACCESO.md). La llave privada
// Ed25519 se guarda en este navegador cifrada con la contraseña.
'use strict';

const LLAVE = 'hc.emisor.llave';
const EMITIDOS = 'hc.emisor.emitidos';
const ITERACIONES = 600000;
const $ = (id) => document.getElementById(id);
const hex = (b) => [...new Uint8Array(b)].map((x) => x.toString(16).padStart(2, '0')).join('');
const deHex = (h) => new Uint8Array(h.match(/../g).map((x) => parseInt(x, 16)));
const texto = (t) => new TextEncoder().encode(t);
const avisar = (t) => { $('mensaje').textContent = t; };
const guardada = () => JSON.parse(localStorage.getItem(LLAVE));

async function claveAes(contrasena, sal) {
  const base = await crypto.subtle.importKey('raw', texto(contrasena), 'PBKDF2', false, ['deriveKey']);
  return crypto.subtle.deriveKey(
    { name: 'PBKDF2', hash: 'SHA-256', salt: sal, iterations: ITERACIONES },
    base, { name: 'AES-GCM', length: 256 }, false, ['encrypt', 'decrypt'],
  );
}

function pintar() {
  const l = guardada();
  $('crear').hidden = !!l;
  $('llave').hidden = $('emitir').hidden = !l;
  if (l) $('publica').textContent = l.publica;
}

/** Ejecuta la acción de un botón y muestra el error si falla. */
const alPulsar = (id, f) => $(id).addEventListener('click', async () => {
  avisar('');
  $(id).disabled = true;
  try { await f(); } catch (e) { avisar(e.message || 'No se pudo completar.'); }
  $(id).disabled = false;
});

alPulsar('boton-crear', async () => {
  const contrasena = $('nueva').value;
  if (contrasena.length < 10) throw new Error('La contraseña debe tener al menos 10 caracteres.');
  let par;
  try {
    par = await crypto.subtle.generateKey('Ed25519', true, ['sign', 'verify']);
  } catch {
    throw new Error('Este navegador no puede crear la llave. Actualízalo y vuelve a intentarlo.');
  }
  const sal = crypto.getRandomValues(new Uint8Array(16));
  const iv = crypto.getRandomValues(new Uint8Array(12));
  const cifrada = await crypto.subtle.encrypt(
    { name: 'AES-GCM', iv }, await claveAes(contrasena, sal),
    await crypto.subtle.exportKey('pkcs8', par.privateKey),
  );
  const publica = hex(await crypto.subtle.exportKey('raw', par.publicKey));
  localStorage.setItem(LLAVE, JSON.stringify({ v: 1, publica, sal: hex(sal), iv: hex(iv), cifrada: hex(cifrada) }));
  $('nueva').value = '';
  pintar();
  avisar('Llave creada. Descarga la copia ahora.');
});

$('importar').addEventListener('change', async (e) => {
  try {
    const l = JSON.parse(await e.target.files[0].text());
    if (l.v !== 1 || !/^[0-9a-f]{64}$/.test(l.publica) || ![l.sal, l.iv, l.cifrada].every((x) => /^([0-9a-f]{2})+$/.test(x))) throw 0;
    localStorage.setItem(LLAVE, JSON.stringify(l));
    pintar();
    avisar('Llave cargada.');
  } catch {
    avisar('Ese archivo no es la copia de una llave.');
  }
});

alPulsar('boton-copia', async () => {
  const a = document.createElement('a');
  a.href = URL.createObjectURL(new Blob([localStorage.getItem(LLAVE)], { type: 'application/json' }));
  a.download = 'llave-tokens-historiasclinicas.json';
  a.click();
});

let celular = '';
alPulsar('boton-emitir', async () => {
  $('resultado').hidden = true;
  const mensaje = $('pedido').value;
  const equipo = /Equipo:\s*([0-9a-f]{16})\b/i.exec(mensaje)?.[1].toLowerCase();
  celular = /Celular:\s*(3\d{9})\b/i.exec(mensaje)?.[1] ?? '';
  const transaccion = /Transacci[oó]n:\s*([\w-]+)/i.exec(mensaje)?.[1] ?? '';
  if (!equipo) throw new Error('El mensaje no trae la línea «Equipo: …». Pégalo completo.');
  const emitidos = JSON.parse(localStorage.getItem(EMITIDOS) ?? '[]');
  const repetido = transaccion && emitidos.find((x) => x.transaccion === transaccion && x.equipo !== equipo);
  if (repetido && !confirm(`Ya emitiste un token para OTRO equipo con la transacción ${transaccion} (${repetido.fecha.slice(0, 10)}). ¿Emitir de todos modos?`)) return;
  const l = guardada();
  let privada;
  try {
    privada = await crypto.subtle.importKey('pkcs8', await crypto.subtle.decrypt(
      { name: 'AES-GCM', iv: deHex(l.iv) }, await claveAes($('clave').value, deHex(l.sal)), deHex(l.cifrada),
    ), 'Ed25519', false, ['sign']);
  } catch {
    throw new Error('La contraseña no es correcta.');
  }
  // Igual que mensajeDeAcceso en lib/core/consultorio/acceso/token_acceso.dart.
  $('token').textContent = hex(await crypto.subtle.sign('Ed25519', privada, texto(`historiasclinicas.net/acceso/1/${equipo}`)));
  emitidos.push({ fecha: new Date().toISOString(), celular, equipo, transaccion });
  localStorage.setItem(EMITIDOS, JSON.stringify(emitidos));
  $('clave').value = '';
  $('boton-enviar').hidden = !celular;
  $('resultado').hidden = false;
  avisar(transaccion ? `Verifica en Wompi la transacción ${transaccion} antes de enviarlo.` : 'El mensaje no trae la transacción: búscala en Wompi por el celular.');
});

const respuesta = () => `Tu token de historiasclinicas.net. Copia este mensaje, pégalo en «Token de un solo uso» y pulsa Ingresar:\n\n${$('token').textContent}`;
$('boton-enviar').addEventListener('click', () => {
  window.open(`https://wa.me/57${celular}?text=${encodeURIComponent(respuesta())}`, '_blank', 'noopener');
});
alPulsar('boton-copiar', async () => {
  await navigator.clipboard.writeText(respuesta());
  avisar('Copiado.');
});

pintar();
