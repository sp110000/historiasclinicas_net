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
  const chooser = page.waitForEvent('filechooser');
  const pending = page.evaluate(()=>window.hcClinica.generar(
    'Paciente FICTICIO. Motivo: dolor de garganta. Refiere dolor desde ayer.\nPlan: revisión en tres días.'));
  await (await chooser).setFiles(process.env.MODELO);
  const raw = await pending;
  assert.ok(raw.startsWith('{'),raw.slice(0,80));
  const output=JSON.parse(raw);
  assert.deepEqual(Object.keys(output).sort(),['dudas_o_faltantes','enfermedad_actual','motivo_consulta','plan_sugerido']);
  assert.ok(Object.values(output).every(v=>typeof v==='string'));
  assert.deepEqual(external,[]);
  console.log('Resultado con datos sintéticos',output);
} finally {
  await browser.close();
}
