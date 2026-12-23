import { chromium } from 'playwright';
import assert from 'node:assert/strict';
const browser = await chromium.launch();
try {
  const origin = 'http://localhost:8787';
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
  for (const notas of [
    'Paciente FICTICIO. Motivo: dolor de garganta. Refiere dolor desde ayer.\nPlan: revisión en tres días.',
    'Paciente FICTICIO. Motivo: tos. Niega fiebre.',
  ]) {
    const chooser = page.waitForEvent('filechooser');
    const pending = page.evaluate(texto => window.hcClinica.generar(texto), notas);
    await (await chooser).setFiles(process.env.MODELO);
    const raw = await pending;
    const output = JSON.parse(raw);
    assert.deepEqual(Object.keys(output).sort(), [
      'dudas_o_faltantes', 'enfermedad_actual', 'motivo_consulta', 'plan_sugerido',
    ]);
    assert.ok(Object.values(output).every(v => typeof v === 'string'));
    console.log('Resultado con datos sintéticos', output);
  }
  assert.deepEqual(external, []);
} finally {
  await browser.close();
}
