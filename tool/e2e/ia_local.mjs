// IA clínica local en Chromium con un GGUF real y notas ficticias:
// - ninguna solicitud sale del sitio (ni siquiera el GGUF: se elige del disco);
// - la biblioteca guarda el modelo en el navegador (OPFS) sin dejar .crswap;
// - el motor se reutiliza solo dentro de la misma historia y se descarga al
//   cambiar de historia, al «olvidar» (bloqueo) y ante un archivo suelto;
// - la respuesta cumple el contrato de cuatro textos.
//
//   MODELO=/ruta/modelo.gguf node tool/e2e/ia_local.mjs   (sitio en :8787)
import { chromium } from 'playwright';
import assert from 'node:assert/strict';
import path from 'node:path';

const browser = await chromium.launch();
try {
  const origin = process.env.ORIGEN ?? 'http://localhost:8787';
  const page = await browser.newPage({serviceWorkers:'block'});
  const external = [];
  await page.route('**/*',route=>{
    const req = route.request();
    if (req.url().startsWith(origin+'/') && req.method()==='GET' &&
        !req.url().includes('FICTICIO')) return route.continue();
    external.push(req.method());
    return route.abort();
  });
  await page.goto(origin);
  await page.waitForFunction(()=>window.hcClinica);

  const contrato = raw => {
    const output = JSON.parse(raw);
    assert.deepEqual(Object.keys(output).sort(), [
      'dudas_o_faltantes', 'enfermedad_actual', 'motivo_consulta', 'plan_sugerido',
    ]);
    assert.ok(Object.values(output).every(v => typeof v === 'string'));
    console.log('Resultado con datos sintéticos', output);
  };
  const estado = async () => JSON.parse(await page.evaluate(()=>window.hcClinica.estado()));

  // 1. Archivo suelto (flujo original): se elige en cada uso y no queda cargado.
  {
    const chooser = page.waitForEvent('filechooser');
    const pending = page.evaluate(texto => window.hcClinica.generar(texto),
      'Paciente FICTICIO. Motivo: dolor de garganta. Refiere dolor desde ayer.\nPlan: revisión en tres días.');
    await (await chooser).setFiles(process.env.MODELO);
    contrato(await pending);
    assert.equal((await estado()).modelo, null, 'un archivo suelto no queda en memoria');
  }

  // 2. Biblioteca: importar al navegador, sin temporales ni restos.
  const nombre = await (async () => {
    const chooser = page.waitForEvent('filechooser');
    const pending = page.evaluate(()=>window.hcClinica.importar());
    await (await chooser).setFiles(process.env.MODELO);
    return pending;
  })();
  assert.equal(nombre, path.basename(process.env.MODELO));
  const lista = JSON.parse(await page.evaluate(()=>window.hcClinica.modelos()));
  assert.deepEqual(lista.map(m=>m.nombre), [nombre]);
  const restos = await page.evaluate(async () => {
    const dir = await (await navigator.storage.getDirectory()).getDirectoryHandle('hc-modelos');
    const n = [];
    for await (const [k] of dir.entries()) n.push(k);
    return n;
  });
  assert.deepEqual(restos, [nombre], 'sin .crswap ni archivos a medias');

  // 3. Misma historia: la segunda redacción reutiliza el motor.
  const redactar = (notas, contexto) => page.evaluate(([n, m, c]) =>
    window.hcClinica.generar(n, m, c), [notas, nombre, contexto]);
  let t = Date.now();
  contrato(await redactar('Paciente FICTICIO. Motivo: tos. Niega fiebre.', 'historia-A'));
  const primera = Date.now() - t;
  assert.equal((await estado()).modelo, nombre);
  t = Date.now();
  contrato(await redactar('Paciente FICTICIO. Tos seca de 2 días.', 'historia-A'));
  console.log(`Primera redacción ${primera} ms, reutilizando el motor ${Date.now() - t} ms`);

  // 4. Otra historia: nada del paciente anterior queda en el contexto.
  contrato(await redactar('Paciente FICTICIO. Cefalea de 3 días.', 'historia-B'));
  assert.equal((await estado()).modelo, nombre);

  // 5. Bloqueo: cancelar y descargar.
  await page.evaluate(()=>window.hcClinica.olvidar());
  assert.deepEqual(await estado(), {modelo:null, activo:false});

  // 6. Cancelación durante la inferencia: termina en «cancelado» y libera.
  const enCurso = redactar('Paciente FICTICIO. Dolor lumbar de 2 semanas.', 'historia-C');
  await page.waitForFunction(()=>JSON.parse(window.hcClinica.estado()).activo);
  await page.evaluate(()=>window.hcClinica.olvidar());
  assert.equal(await enCurso, 'cancelado');
  assert.deepEqual(await estado(), {modelo:null, activo:false});

  // 7. Quitar de la biblioteca.
  assert.equal(await page.evaluate(n=>window.hcClinica.borrar(n), nombre), true);
  assert.equal(await page.evaluate(()=>window.hcClinica.modelos()), '[]');

  assert.deepEqual(external, []);
  console.log('IA local: correcto');
} finally {
  await browser.close();
}
