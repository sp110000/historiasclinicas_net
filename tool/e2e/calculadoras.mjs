import assert from 'node:assert/strict';
import { publicas as fichas } from '../../web/calculadoras/catalogo.js';
import { calcular, campos, mostrar } from '../../web/calculadoras/motor.js';

// Se invoca desde pwa_offline después de cortar la conexión.
export async function probarCalculadoras(pagina, base, salida) {
  const errores=[];
  pagina.on('pageerror',e=>errores.push(e.message));
  await pagina.goto(base+'calculadoras/');
  await pagina.locator('#lista a').first().waitFor();
  const cabe=async()=>assert.ok(await pagina.evaluate(()=>document.documentElement.scrollWidth<=innerWidth));
  await cabe();
  await pagina.screenshot({path:salida+'/calculadoras.png'});
  await pagina.setViewportSize({width:390,height:844});
  const buscador=pagina.locator('#buscar');
  await buscador.fill('IMC');
  await pagina.locator('a[href="#imc"]').click();
  await pagina.locator('#c-peso').fill('72,0');
  await pagina.locator('#c-talla').fill('180');
  await pagina.getByText('Calcular',{exact:true}).click();
  await pagina.getByText(/22,22/).first().waitFor();
  await cabe();
  await pagina.locator('#detalle .estrella').click();
  await pagina.locator('#c-peso').fill('78');
  assert.equal(await pagina.locator('.dato').count(),0);
  await pagina.getByText('Nuevo cálculo',{exact:true}).click();
  assert.equal(await pagina.locator('#c-peso').inputValue(),'');
  await pagina.reload();
  await pagina.locator('#c-peso').waitFor();
  assert.equal(await pagina.locator('#c-peso').inputValue(),'');
  await pagina.locator('.atras').click();
  await pagina.locator('#favoritas').click();
  assert.equal(await pagina.locator('#lista a').count(),1);
  await pagina.locator('#favoritas').click();
  await buscador.fill('');
  await pagina.goto(base+'calculadoras');
  await pagina.locator('#lista a').first().waitFor();
  await cabe();
  await pagina.goto(base+'calculadoras/#flacc');
  await pagina.locator('#lista a').first().waitFor();
  assert.equal(await pagina.getByText('FLACC').count(),0);
  // Recorrer todos los enlaces directos y formularios con casos ficticios.
  for(const f of fichas){
    await pagina.goto(base+'calculadoras/#'+f.id);
    await pagina.getByRole('heading',{level:1,name:f.titulo,exact:true}).waitFor();
    await pagina.evaluate(([ids,ejemplo])=>{
      ids.forEach((id,i)=>document.getElementById('c-'+id).value=ejemplo[i]);
      document.querySelector('form').requestSubmit();
    },[f.campos.map(c=>c.id),f.ejemplo]);
    const esperado=mostrar(calcular(f,campos(f.campos,f.ejemplo))[0]);
    assert.ok((await pagina.locator('.dato strong').first().textContent()).startsWith(esperado),f.id);
    await cabe();
  }
  assert.deepEqual(errores,[]);
}
