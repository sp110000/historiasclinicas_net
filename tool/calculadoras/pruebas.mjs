// Ejecutar con Node >=22.18 desde la raíz. Datos sintéticos, sin red.
import assert from 'node:assert/strict';
import { test } from 'node:test';
import { fichas } from '../../web/calculadoras/catalogo.js';
import { fuentes } from '../../web/calculadoras/fuentes.js';
import { campos, calcular, mostrar } from '../../web/calculadoras/motor.js';

const ficha=id=>fichas.find(f=>f.id===id);
const evaluar=(id,...args)=>calcular(ficha(id),campos(ficha(id).campos,args)).map(r=>r.dato);
const cerca=(x,y)=>assert.ok(Math.abs(x-y)<0.00001,x+' ≠ '+y);
test('identificadores, títulos y fuentes',()=>{
  assert.equal(fichas.length,new Set(fichas.map(f=>f.id)).size);
  assert.equal(fichas.length,new Set(fichas.map(f=>f.titulo)).size);
  assert.ok(fichas.length>=210);
  for (const f of fichas) {
    assert.match(f.id,/^[a-z0-9-]+$/);
    assert.ok(f.titulo&&f.uso&&f.limite&&f.metodo&&f.referencias.length>0);
    assert.equal(new Set(f.campos.map(c=>c.id)).size,f.campos.length);
    for(const ref of f.referencias) {
      assert.ok(fuentes[ref],f.id+' sin referencia '+ref);
      assert.equal(new URL(fuentes[ref][1]).protocol,'https:');
    }
  }
});
for(const f of fichas){
  test(f.id+' · caso sintético y rechazo de entradas inválidas',()=>{
    assert.equal(f.ejemplo.length,f.campos.length);
    const entrada=campos(f.campos,f.ejemplo);
    const salida=calcular(f,entrada);
    const real=salida[0].dato;
    if(typeof f.esperado==='number')cerca(real,f.esperado);
    else assert.equal(real,f.esperado);
    for(const r of salida)assert.doesNotMatch(mostrar(r),/NaN|Infinity|undefined/);
    for (const c of f.campos) {
      const invalidos=['',null,' ','1e9','NaN','<script>'];
      if(c.tipo==='numero')invalidos.push(c.min-1,c.max+1,'1.20.2');
      if(c.tipo==='opcion')invalidos.push(-1,c.etiquetas.length);
      if(c.tipo==='fecha')invalidos.push('2025-02-29','2101-01-01');
      for (const malo of invalidos)assert.throws(()=>calcular(f,{...entrada,[c.id]:malo}),RangeError);
    }
  });
}
test('calendario obstétrico, año bisiesto y límites',()=>{
  assert.deepEqual(evaluar('gestacion','2024-01-01','2024-10-07'),['40 sem + 0 días','07/10/2024','Tercero',0]);
  assert.equal(evaluar('gestacion','2024-01-01','2024-04-07')[2],'Primero');
  assert.equal(evaluar('gestacion','2024-01-01','2024-04-08')[2],'Segundo');
  assert.equal(evaluar('transferencia','2024-01-01',0,'2024-01-01')[1],'20/09/2024');
  assert.equal(evaluar('transferencia','2024-01-01',1,'2024-01-01')[1],'18/09/2024');
  assert.throws(()=>evaluar('gestacion','2024-02-01','2024-01-01'));
  assert.throws(()=>evaluar('ecografia','2024-01-01',10,7,'2024-02-01'));
  assert.equal(evaluar('ovulacion','2024-01-01',30)[1],'11/01/2024');
});
test('coma decimal, cambios de rama renal y límites lipídicos',()=>{
  assert.deepEqual(evaluar('filtrado',40,1,'0,7'),evaluar('filtrado',40,1,0.7));
  cerca(evaluar('filtrado-joven',18,0,180,1)[0],91.44);
  cerca(evaluar('filtrado-joven',18,1,170,1)[0],70.38);
  cerca(evaluar('depuracion',50,1,80,1)[0],85);
  assert.throws(()=>evaluar('friedewald',200,50,400));
  assert.throws(()=>evaluar('sampson',200,50,801));
  assert.throws(()=>evaluar('no-hdl',80,90));
  const sc=evaluar('superficie',80,180);
  [2,1.996421,2.00656,2.009483].forEach((x,i)=>cerca(sc[i],x));
});
test('Umbrales de escalas y proporciones',()=>{
  assert.equal(evaluar('glasgow',0,5,6)[0],'Total no evaluable');
  assert.throws(()=>evaluar('perc',0,49,99,95,0,0,0,0,0));
  assert.equal(evaluar('cha-va',75,0,0,0,0,0)[0],2);
  assert.equal(evaluar('light',3,6,120,200,180)[0],0);
  assert.equal(evaluar('curb',64,0,29,90,61,7)[0],0);
  assert.throws(()=>evaluar('neutrofilos',5000,90,20));
});
test('Ediciones, cortes, valores negativos y decimales de la tercera fase',()=>{
  assert.deepEqual(evaluar('years',0,0,0,1000),[1000,0,'No permite excluir embolia pulmonar']);
  assert.deepEqual(evaluar('years',1,0,0,499),[500,1,'Por debajo del umbral']);
  assert.equal(evaluar('rosier',1,1,0,0,0,0,0)[0],-2);
  assert.equal(evaluar('iss-mieloma',3.5,4)[0],'II');
  assert.equal(evaluar('r-iss',5.5,3,0,0)[0],'II');
  assert.equal(evaluar('travis',8,45)[0],'No cumple criterios de alto riesgo');
  assert.equal(evaluar('trauma',0,6,0,0,0,0)[0],75);
  assert.equal(evaluar('puqe',4,4,4)[1],'Grave');
  assert.equal(evaluar('puqe',0,0,0)[0],3);
  const f=ficha('vte-bleed');
  assert.equal(mostrar(calcular(f,campos(f.campos,[0,0,0,0,1,0]))[0]),'1,5');
  evaluar('radiobiologia',30,2,3).forEach((x,i)=>cerca(x,[100,60][i]));
  for(const [k,r] of [[10,1000],[20,1500],[21,1520]])assert.equal(evaluar('mantenimiento',k)[0],r);
  assert.throws(()=>evaluar('ttkg',50,4,200,300,75),RangeError);
  assert.throws(()=>evaluar('ktv',60,1,4,2,80),RangeError);
  assert.throws(()=>evaluar('perdida',5000,20,30),RangeError);
});
test('Series numéricas, unidades y orden temporal',()=>{
  assert.deepEqual(evaluar('estadistica','1,5; 2,5\n3,5').slice(0,5),[2.5,3,2.5,1,1]);
  for(const x of ['1;','1;;2','0;1e9','2;NaN',Array(502).fill(1).join(';')])assert.throws(()=>evaluar('estadistica',x),RangeError);
  assert.throws(()=>evaluar('duplicacion-psa','0;30;120','1;2;3;4'),RangeError);
  assert.throws(()=>evaluar('duplicacion-psa','0;10;120','1;2;3'),RangeError);
  assert.equal(evaluar('duplicacion-psa','0;45;120','3;2;1')[0],'Sin tendencia de duplicación positiva');
});
test('Todos los extremos de las escalas por criterios son finitos',()=>{
  for(const f of fichas.filter(x=>x.campos.every(c=>c.id.startsWith('item')))){
    const fila=f.campos.map(()=>0);
    for(let i=0;i<fila.length;i++)for(let j=0;j<f.campos[i].etiquetas.length;j++){
      const datos=fila.with(i,j);
      const [r]=calcular(f,campos(f.campos,datos));
      assert.ok(Number.isFinite(r.dato)&&r.dato<=Number(r.unidad.slice(3)),f.id);
    }
  }
});
