// Ejecutar con Node >=22.18 desde la raíz. Datos sintéticos, sin red.
import {prepararBusqueda} from '../../web/calculadoras/busqueda.js';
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
  assert.ok(fichas.length>=330);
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
      assert.ok(Number.isFinite(r.dato)&&r.dato<=Number(r.unidad.slice(3).replace(',','.')),f.id);
    }
  }
});
test('Compatibilidad eritrocitaria habitual en las 64 parejas ABO y RhD',()=>{
  // Donantes aceptados por receptor en el orden O−, O+, A−, A+, B−, B+, AB−, AB+.
  const tabla=[[0],[0,1],[0,2],[0,1,2,3],[0,4],[0,1,4,5],[0,2,4,6],[0,1,2,3,4,5,6,7]];
  for(let r=0;r<8;r++)for(let d=0;d<8;d++)
    assert.equal(evaluar('eritrocitos',r,d)[0].startsWith('Sin incompatibilidad'),tabla[r].includes(d));
});
test('Cortes pediátricos, trauma e indicadores hematológicos',()=>{
  assert.equal(evaluar('choque-pediatrico',6,122,100)[2],'No supera el umbral');
  assert.equal(evaluar('choque-pediatrico',7,122,100)[2],'Superior al umbral');
  for(const id of ['pecarn-lactante','pecarn-escolar']){
    assert.match(evaluar(id,0,0,0,1,1,1,1)[0],/alto/);
    assert.match(evaluar(id,1,0,0,0,0,0,0)[0],/muy bajo/);
    assert.match(evaluar(id,1,0,0,0,1,0,0)[0],/intermedio/);
  }
  assert.equal(evaluar('quemaduras',...Array(8).fill(100))[0],100);
  assert.equal(evaluar('trauma-infantil',0,0,0,0,0,0)[0],-6);
  assert.equal(evaluar('rai',0,1,1,1)[0],'IV');
  assert.equal(evaluar('sic',1.4,100,4)[1],'No cumple ambos criterios de puntuación');
  assert.equal(evaluar('sic',1.41,100,4)[1],'Cumple ambos criterios de puntuación');
});
test('Fuentes sin enlaces repetidos dentro de la misma ficha',()=>{
  for(const f of fichas)assert.equal(new Set(f.referencias.map(k=>fuentes[k][1])).size,f.referencias.length,f.id);
});
test('Oxígeno y saturación en NEWS2 y diferencias frente a NEWS',()=>{
  const x=(s,o=0,e=1)=>evaluar('news2',14,s,o,115,75,37,0,e)[0];
  assert.equal(x(93,0,0),2);
  assert.equal(x(93,0),0);
  assert.deepEqual([83,84,86,88,92,93,95,97].map(s=>x(s,1)),[5,4,3,2,2,3,4,5]);
  assert.equal(evaluar('news',8,91,1,90,40,35,1)[0],20);
  assert.equal(evaluar('news2',8,91,1,90,40,35,1,0)[0],20);
});
test('Disfunción orgánica, soporte y diuresis en el límite',()=>{
  assert.equal(evaluar('sofa',400,0,150,1,0,15,1,500)[0],0);
  assert.equal(evaluar('sofa',99,1,19,12,4,5,5,199)[0],24);
  assert.equal(evaluar('sofa',99,0,150,1,0,15,1,200)[0],5);
  assert.equal(evaluar('sofa',200,1,150,1,0,15,1,500)[0],2);
  assert.equal(evaluar('sofa',100,1,150,1,0,15,1,500)[0],3);
  assert.throws(()=>evaluar('gold',0.70,66),RangeError);
  assert.throws(()=>evaluar('fisher',0,1),RangeError);
  assert.equal(evaluar('gold',0.69,30)[0],'GOLD 3');
});
test('Búsqueda clínica colombiana, acentos y subíndices',()=>{
  const filtrar=prepararBusqueda(fichas);
  for(const [q,id] of [['ACV','thrive'],['TCE','pecarn-lactante'],['TFG','filtrado'],['gestacion','gestacion'],['EPOC','gold'],['H2FPEF','hfpef'],['masa libre grasa','masa-magra'],['TEP','wells-embolia']]){
    assert.ok(filtrar(q)(ficha(id)),q);
  }
  assert.equal(fichas.filter(filtrar('')).length,fichas.length);
});
test('Diferencia de estadios, grupos de grado y ecografía con hallazgos en conflicto',()=>{
  assert.equal(evaluar('iota',0,0,0,0,0,0,0,0,1)[0],'Indeterminado');
  assert.equal(evaluar('iota',1,0,0,0,0,1,0,0,0)[0],'Indeterminado');
  assert.throws(()=>evaluar('iota',1,1,0,0,0,0,0,0,0),RangeError);
  assert.deepEqual(evaluar('gleason',3,4),[7,2]);
  assert.deepEqual(evaluar('gleason',4,3),[7,3]);
  assert.equal(evaluar('grogan',3000,0.05)[0],'I');
  assert.equal(evaluar('gillmore',3001,45)[0],'II');
  assert.equal(evaluar('cid',2,1,1,0)[0],5);
  assert.equal(evaluar('four',4,4,4,4)[0],16);
});

test('Grobman 2021, contraste con los 12 escenarios de la tabla 3',()=>{
  const casos=[
    [30,71,171,0,2,0,95.6],[30,71,156,0,2,0,90.5],[30,71,156,0,1,0,77.7],
    [30,71,171,0,0,0,77.2],[30,44,156,0,0,0,73.4],[23,71,156,0,0,0,63.3],
    [30,71,156,0,0,0,59.4],[37,71,156,0,0,0,55.4],[23,71,156,1,0,0,48.7],
    [30,71,156,1,0,0,44.6],[30,71,156,0,0,1,35.8],[37,71,156,0,0,1,32.1]
  ];
  // Margen en puntos porcentuales para la ecuación publicada, sin reajustar pesos.
  for(const fila of casos)assert.ok(Math.abs(evaluar('parto-prenatal',...fila.slice(0,6))[0]-fila[6])<0.45);
});
test('Flamm, límites del borramiento, dilatación y edad',()=>{
  assert.equal(evaluar('parto-ingreso',40,0,0,24,3.9)[0],0);
  assert.equal(evaluar('parto-ingreso',40,0,0,25,4)[0],2);
  assert.equal(evaluar('parto-ingreso',39,3,1,75,4)[0],9);
  assert.equal(evaluar('parto-ingreso',39,3,1,76,4)[0],10);
});
test('Extensión a distancia, cápsula y ganglios en ovario',()=>{
  assert.equal(evaluar('figo-ovario',3,2,0,0)[0],'IIIA1(ii)');
  assert.equal(evaluar('figo-ovario',5,2,3,0)[0],'IIIC');
  assert.equal(evaluar('figo-ovario',5,2,3,1)[0],'IVA');
  assert.equal(evaluar('figo-ovario',0,0,0,2)[0],'IVB');
});
test('Fiebre y hematocrito neonatal, criterios de exclusión y puntos de corte',()=>{
  assert.throws(()=>evaluar('recambio-neonatal',34,2,65),RangeError);
  assert.throws(()=>evaluar('fiebre-lactante',30,0,0,2000,0.1),RangeError);
  assert.match(evaluar('fiebre-lactante',28,1,0,4090,1.71)[1],/neonatal/);
  assert.match(evaluar('fiebre-lactante',29,1,0,4090,1.71)[0],/^Cumple/);
  for(const fila of [[1,4090,1.71],[0,4091,1.71],[0,4090,1.72]])
    assert.match(evaluar('fiebre-lactante',30,1,...fila)[0],/^No cumple/);
});
