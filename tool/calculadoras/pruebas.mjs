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
  assert.ok(fichas.length>=500);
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

test('Fase 4 · todos los selectores y todas las alternativas tienen rótulo',()=>{
 for (const f of fichas) {
  assert.equal(new Set(f.campos.map(c=>c.id)).size,f.campos.length,f.id);
  for(const c of f.campos.filter(c=>c.tipo==='opcion')){
   assert.ok(c.etiquetas.length>=2 && c.etiquetas.every(t=>typeof t==='string'&&t.trim()),f.id);
  }
 }
});
test('Fase 4 · renal, puntos en que difieren AKIN y RIFLE',()=>{
 for(const [actual,akin,rifle] of [[1.3,'Estadio 1','Sin criterio documentado'],[2,'Estadio 1','Lesión (I)'],[3,'Estadio 2','Falla (F)']]){
  assert.equal(evaluar('akin',1,actual,0,0)[0],akin);
  assert.equal(evaluar('rifle',1,actual,0,0,0)[0],rifle);
 }
 assert.equal(evaluar('akin',3.5,4,0,0)[0],'Estadio 3');
 assert.equal(evaluar('akin',1,1,0,1)[0],'Estadio 3');
 assert.equal(evaluar('rifle',1,1,0,3,0)[0],'Falla (F)');
});
test('Fase 4 · patrones neurológicos y protección de respuestas indeterminadas',()=>{
 assert.throws(()=>evaluar('cam-uci',0,1,1,1),RangeError);
 assert.match(evaluar('hints',2,0,0)[0],/Indeterminado/);
 assert.match(evaluar('hints',1,2,0)[0],/central/);
 assert.equal(evaluar('aspectos',...Array(10).fill(1))[0],0);
 assert.equal(evaluar('aspectos',...Array(10).fill(0))[0],10);
 assert.match(evaluar('canada-cervical',0,1,0)[0],/incompleta/);
 assert.match(evaluar('canada-cervical',0,0,2)[0],/indica imagen/);
});
test('Fase 4 · neumología y trauma, fronteras inclusivas',()=>{
 assert.equal(evaluar('dimero-edad',50)[0],500);
 assert.equal(evaluar('dimero-edad',51)[0],510);
 assert.deepEqual([[0,0],[0,1],[1,0],[1,1]].map(x=>evaluar('gold-abe',...x)[0]),['A','B','E','E']);
 for(const [po,esperado] of [[50,'Grave'],[100,'Moderado'],[150,'Leve']])
   assert.equal(evaluar('berlin',1,1,1,0,5,po,50)[1],esperado);
 assert.match(evaluar('berlin',1,1,1,1,5,50,50)[1],/No graduable/);
 assert.deepEqual([100,95,94,90,89,70].map(s=>evaluar('stumbl',40,1,0,0,s)[0]),[7,7,9,9,11,17]);
 assert.throws(()=>evaluar('mess',0,0,1,0,30),RangeError);
});
test('Fase 4 · superficie por regiones en niños y adultos',()=>{
 const x=Array(20).fill(0); x[0]=6;x[1]=3;
 cerca(evaluar('easi',1,...x)[0],3.6);
 cerca(evaluar('easi',0,...x)[0],1.8);
 assert.throws(()=>evaluar('easi',1,0,...x.slice(1)),RangeError);
 const max=Array(4).fill([6,4,4,4]).flat();
 cerca(evaluar('pasi',...max)[0],72);
});
test('Fase 4 · modelos hepáticos y límites de sodio',()=>{
 assert.equal(evaluar('meld-clasico',.5,.6,.9,0)[0],6);
 assert.equal(evaluar('meld-clasico',1,1,1,1)[0],20);
 assert.equal(evaluar('meld-sodio-opt',1,1,1,1,124)[0],28);
 assert.equal(evaluar('meld-sodio-opt',1,1,1,1,140)[0],20);
 assert.equal(evaluar('meld-sodio-opt',1,1,1,0,125)[0],6);
 assert.equal(evaluar('meld-biggins',1,1,1,0,150)[0],6);
});
test('Fase 4 · errores de unidades y datos contradictorios',()=>{
 assert.throws(()=>evaluar('praga',35,40,33),RangeError);
 assert.throws(()=>evaluar('simon-broome',0,180,190,0,0,0,0),RangeError);
 assert.throws(()=>evaluar('deficit-bicarbonato',60,20,18),RangeError);
 assert.equal(evaluar('balance-pediatrico',10,6,30,120,10)[0],-100);
 assert.equal(evaluar('dipss',40,0,0,0,0,0).length,2);
 assert.deepEqual(evaluar('dipss',40,0,0,0,0,4),[0,'Bajo',3,'Intermedio 2']);
});
test('Fase 4 · criterios biliares de Tokio, sospecha, confirmación y prioridad de disfunción',()=>{
 const tokio=(tipo,n,...c)=>evaluar(tipo,...c.concat(Array(n-c.length).fill(0)));
 assert.deepEqual(tokio('tokio-vesicula',13,1,1,0),['Sospecha según criterios','I']);
 assert.deepEqual(tokio('tokio-vesicula',13,1,1,1,1),['Criterios de diagnóstico definitivo','II']);
 assert.equal(tokio('tokio-vesicula',13,1,1,1,1,0,0,0,1)[1],'III');
 assert.equal(tokio('tokio-via-biliar',14,1,1,1,0,1)[1],'I');
 assert.equal(tokio('tokio-via-biliar',14,1,1,1,0,1,1)[1],'II');
 assert.equal(tokio('tokio-via-biliar',14,1,1,1,0,1,1,0,0,1)[1],'III');
 assert.throws(()=>tokio('tokio-via-biliar',14,0,1,1,1),RangeError);
});
test('Fase 4 · citocinas, sedación y fiebre en lactantes',()=>{
 assert.equal(evaluar('liberacion-citocinas',1,2,1)[0],3);
 assert.equal(evaluar('liberacion-citocinas',1,0,3)[0],4);
 assert.throws(()=>evaluar('liberacion-citocinas',0,0,1),RangeError);
 assert.equal(evaluar('paso-fiebre',21,0,0,.49,20,10000)[0],'Alto');
 assert.equal(evaluar('paso-fiebre',22,0,0,.49,20,10000)[0],'Bajo según la regla');
 assert.equal(evaluar('paso-fiebre',22,0,0,.5,20,10000)[0],'Alto');
});
test('Fase 4 · bordes de maduración y de mieloma',()=>{
 for (const [x,y] of [[15,2.5],[16,2],[25,2],[26,1.5],[35,1.5],[36,1]])
  assert.equal(evaluar('produccion-reticulocitaria',6,x)[1],y);
 assert.match(evaluar('mieloma-activo',9,1,0,0,0,1,0,0)[0],/^No/);
 assert.match(evaluar('mieloma-activo',9,1,0,0,0,2,0,0)[0],/^Reúne/);
 assert.match(evaluar('mieloma-activo',60,0,0,0,0,0,0,0)[0],/^Reúne/);
});
test('Fase 4 · la alerta del último ítem de depresión no depende del total',()=>{
 const x=evaluar('phq-nueve',0,0,0,0,0,0,0,0,1);
 assert.equal(x[0],1);
 assert.match(x[1],/Evaluar ahora/);
 assert.equal(evaluar('gad-siete',...Array(7).fill(3))[0],21);
});
test('Fase 4 · ramas de Ranson y neumonía',()=>{
 assert.equal(evaluar('ranson',0,55,16000,200,350,250,10,5,8,0,4,6)[0],0);
 assert.equal(evaluar('ranson',1,71,18001,221,401,251,11,3,7,2,6,5)[0],10);
 assert.throws(()=>evaluar('ranson',1,71,18001,221,401,251,11,3,7,0,6,5),RangeError);
 for(const [a,clase] of [[50,'I'],[51,'II'],[70,'II'],[71,'III'],[90,'III'],[91,'IV']])
   assert.equal(evaluar('psi-port',a,0,...Array(18).fill(0))[0],clase);
});
test('Fase 4 · catálogo sin identificadores repetidos y búsquedas clínicas nuevas',()=>{
 const buscar=prepararBusqueda(fichas);
 for(const [s,id] of [['GAD-7','gad-siete'],['RASS','richmond'],['PHQ-9','phq-nueve'],['GOLD ABE','gold-abe'],['Framingham','framingham-falla']])
   assert.ok(buscar(s)(ficha(id)),s);
});
// Revisión independiente: esperados calculados a mano desde la publicación, no con el motor.
test('Lecturas · cada corte cambia justo donde dice el artículo',()=>{
 const lectura=(id,...a)=>evaluar(id,...a).at(-1);
 const casos=[
  ['race',[2,2,0,0,0],/^Por debajo/],['race',[2,2,1,0,0],/^Alcanza/],
  ['fast-ed',[1,2,0,0,0],/^Por debajo/],['fast-ed',[1,2,1,0,0],/^Alcanza/],
  ['cpsss',[0,1,0],/^Por debajo/],['cpsss',[1,0,0],/^Alcanza/],
  ['egsys',[0,0,0,1,0,0],/^Por debajo/],['egsys',[1,0,0,0,0,0],/^Sugiere/],['egsys',[0,0,0,0,1,1],/^Por debajo/],
  ['mulbsta',[1,1,0,1,0,0],/^Por debajo/],['mulbsta',[1,1,0,2,0,0],/^Riesgo alto/],
  ['oakland',[0,0,0,0,0,0,2],/^Bajo riesgo/],['oakland',[1,0,0,0,0,0,2],/^Supera/],
  ['hscore',[0,0,0,0,0,0,0,0,0],/menor del 1/],['hscore',[1,2,2,2,1,1,1,0,0],/intermedia/],['hscore',[1,2,2,2,2,2,1,1,1],/mayor del 99/],
  ['piro-neumonia',[1,1,0,0,0,0,0,0],/bajo/],['piro-neumonia',[1,1,1,0,0,0,0,0],/leve/],['piro-neumonia',[1,1,1,1,0,0,0,0],/ alto/],['piro-neumonia',[1,1,1,1,1,0,0,0],/muy alto/],
  ['delta-p',[1,0,0,0,0,0],/baja/],['delta-p',[1,1,0,0,0,0],/intermedia/],['delta-p',[1,1,1,1,0,0],/muy alta/],
  ['smart-cop',[1,0,0,0,0,0,0,0],/^Por debajo/],['smart-cop',[1,1,0,0,0,0,0,0],/^Alcanza/],
  ['coma-mixedematoso',[2,2,0,0,0,...Array(10).fill(0)],/^Por debajo/],['coma-mixedematoso',[2,2,0,1,0,...Array(10).fill(0)],/riesgo/],['coma-mixedematoso',[2,4,0,1,0,...Array(10).fill(0)],/^Potencialmente/],
  ['mess',[3,0,0,1,51],/^Alcanza/],['mess',[3,0,0,1,40],/^Por debajo/],
  ['mehran',[1,0,0,0,0,0,1,90],/Intermedio/],['mehran',[0,0,0,0,0,1,200,90],/^Bajo$/],['mehran',[1,1,1,0,0,0,100,90],/^Muy alto$/],
  ['smith-cuatro',[1,400,10,10],/^Por debajo/],['smith-cuatro',[2,400,10,10],/^Sugiere/],
  ['asdas-pcr',[0,0,0,0,0],/^Inactiva$/],['asdas-pcr',[5,5,5,5,2],/^Alta$/],['asdas-pcr',[10,10,10,10,20],/^Muy alta$/],
  ['asdas-vsg',[1,1,1,1,25],/^Baja$/],
 ];
 for(const [id,a,re] of casos)assert.match(lectura(id,...a),re,id+' '+a);
});
test('SMART-COP incluye 93 y 90 % de saturación',()=>{
 assert.match(ficha('smart-cop').limite,/≤93 %.*≤90 %/);
});
test('Cortes corregidos en la revisión de la fase 4',()=>{
 assert.deepEqual(ficha('nccn-ipi').campos[0].etiquetas,['≤40','41 a 60','61 a 75','>75']);
 assert.ok(ficha('kings-college').campos.some(c=>c.nombre.includes('>17,5 mg/dL')));
});
test('Los instrumentos con derechos sin confirmar no se publican',async()=>{
 const {publicas}=await import('../../web/calculadoras/catalogo.js');
 const {reservadas}=await import('../../web/calculadoras/reservadas.js');
 for(const id of reservadas.keys())assert.ok(ficha(id),id+' no existe');
 assert.equal(publicas.length,fichas.length-reservadas.size);
 assert.ok(publicas.every(f=>!reservadas.has(f.id)));
});
// Esperados calculados a mano desde la tabla publicada de cada escala.
test('Fase 5 · extremos y cortes de las escalas nuevas',()=>{
 const z=k=>Array(k).fill(0);
 const casos=[
  ['crusade',[4,5,0,3,...z(4)],1,'Riesgo muy bajo'],['crusade',[0,0,6,0,1,1,1,1],96,'Riesgo muy alto'],
  ['crusade',[4,3,1,3,0,0,0,0],19,'Riesgo muy bajo'],['crusade',[3,3,1,3,0,0,0,0],21,'Riesgo bajo'],['crusade',[4,2,1,3,0,0,0,0],30,'Riesgo bajo'],['crusade',[3,2,1,3,0,0,0,0],32,'Riesgo moderado'],
  ['tia-canadiense',[0,0,0,0,0,0,1,...z(6)],-3,'Riesgo bajo'],['tia-canadiense',[1,0,0,0,0,1,...z(7)],3,'Riesgo bajo'],['tia-canadiense',[1,1,...z(11)],4,'Riesgo medio'],['tia-canadiense',[1,1,1,0,1,1,...z(7)],8,'Riesgo medio'],['tia-canadiense',[1,1,1,1,...z(9)],9,'Riesgo alto'],
  ['reach-b',z(5),0],['reach-b',[6,1,2,1,2],17],['reach-b',[0,0,0,0,3],4],
  ['tash',[5,3,2,0,0,0,0],0],['tash',[0,0,0,1,1,2,1],28],
  ['cuatro-peps',[0,1,1,...z(9)],-4,/^Muy baja/],['cuatro-peps',[2,...z(11)],0,/^Baja/],['cuatro-peps',[2,0,0,0,0,0,0,0,0,1,1,0],6,/^Moderada/],['cuatro-peps',[2,0,0,1,0,0,0,0,0,1,1,1],12,/^Moderada/],['cuatro-peps',[2,0,0,0,1,0,0,0,0,1,1,1],13,/^Alta/],
  ['stone-ureter',[1,2,1,2,1],13,/alta/],['stone-ureter',[1,0,1,0,0],5,/baja/],['stone-ureter',[0,0,1,0,1],6,/moderada/],
  ['hemorragias',Array(11).fill(1),12,/^12,3/],
  ['impede',[1,1,1,1,1,2,0,1,1,0],24,/^Riesgo alto/],['impede',[0,0,0,0,1,0,0,0,0,0],3,/bajo/],['impede',[1,...z(9)],4,/intermedio/],['impede',[1,0,1,...z(7)],8,/alto/],['impede',[0,0,0,0,0,0,1,0,0,2],-7,/bajo/],
  ['hacor',[1,3,3,5,4],25,/alto/],['hacor',[0,0,0,4,0],5,/^Por debajo/],['hacor',[1,0,0,4,0],6,/alto/],
  ['ginebra-hospital',[0,0,1,...z(10)],2,'Riesgo bajo'],['ginebra-hospital',[1,...z(12)],3,'Riesgo alto'],
  ['lips',[1,1,...z(18)],4,/^Por debajo/],['lips',[1,0,0,1,0,0,1,0,0,1,0,0,0,0,0,1,...z(4)],9,/alto/],['lips',[1,0,1,...z(16),1],2,/^Por debajo/],
  ['tokuhashi',[2,2,2,2,5,2],15,/12 meses/],['tokuhashi',[2,2,2,2,0,0],8,/menor/],['tokuhashi',[2,2,2,2,1,0],9,/6 meses o más/],
  ['resp-ecmo',[0,0,0,2,0,0,1,0,0,0,0,0],15],['resp-ecmo',[2,1,2,6,1,1,0,1,1,1,1,1],-22],
  ['soar',[2,1,2,2],7],
 ];
 for(const [id,a,puntos,lectura] of casos){
  const r=evaluar(id,...a);assert.equal(r[0],puntos,id+' '+a);
  if(lectura instanceof RegExp)assert.match(r[1],lectura,id+' '+a);else if(lectura)assert.equal(r[1],lectura,id+' '+a);
 }
});
test('Fase 5 · ecuaciones y reglas nuevas',()=>{
 // SAPS II de 37 puntos: z = −7,7631 + 2,7269 + 0,9971·ln 38 = −1,4092.
 const s=evaluar('saps-ii',2,2,1,0,1,0,1,1,1,1,2,0,0,0,2);
 assert.equal(s[0],37);assert.ok(Math.abs(s[1]-19.64)<.01);
 assert.equal(evaluar('saps-ii',5,0,0,1,3,2,2,0,0,0,0,2,4,3,2)[0],163);
 assert.deepEqual(evaluar('edacs',45,0,0,0,0,0,0,0,0),[2,'Bajo riesgo según el protocolo']);
 assert.equal(evaluar('edacs',46,0,0,0,0,0,0,0,0)[0],4);
 assert.equal(evaluar('edacs',85,0,0,0,0,0,0,0,0)[0],18);
 assert.equal(evaluar('edacs',86,0,0,0,0,0,0,0,0)[0],20);
 assert.equal(evaluar('edacs',50,0,1,0,0,0,0,0,0)[0],8);
 assert.equal(evaluar('edacs',51,0,1,0,0,0,0,0,0)[0],6);
 assert.deepEqual(evaluar('edacs',66,1,0,0,0,0,0,0,0),[18,'No cumple bajo riesgo']);
 assert.equal(evaluar('edacs',45,0,0,0,0,0,0,1,0)[1],'No cumple bajo riesgo');
 assert.equal(evaluar('edacs',45,0,0,0,0,0,0,0,1)[1],'No cumple bajo riesgo');
 cerca(evaluar('acef-ii',80,40,36,0,0)[0],2);cerca(evaluar('acef-ii',80,40,26,1,1)[0],9);
 assert.equal(evaluar('astral',69,0,0,0,0,0)[0],13);assert.equal(evaluar('astral',70,20,1,1,1,1)[0],42);
 assert.equal(evaluar('plan-ictus',109,1,1,1,1,1,1,1,1)[0],25);
});
test('Fase 5 · Phoenix, ICANS y pronóstico',()=>{
 // Sin alteraciones y presión media en el límite de cada edad.
 for(const [edad,normal,uno,dos] of [[0,31,30,16],[1,39,38,24],[2,44,43,30],[3,45,44,31],[4,49,48,35],[5,52,51,37]]){
  const p=pam=>evaluar('phoenix',0,0,0,edad,pam,0,0,0,0,0,0)[0];
  assert.deepEqual([p(normal),p(uno),p(dos)],[0,1,2],'edad '+edad);
 }
 assert.deepEqual(evaluar('phoenix',3,2,2,3,20,1,1,1,1,1,1),[13,6,'Cumple choque séptico']);
 assert.deepEqual(evaluar('phoenix',2,0,0,3,60,0,0,0,0,0,0),[2,0,'Cumple sepsis']);
 assert.equal(evaluar('phoenix',0,1,0,3,60,0,0,0,0,0,0)[2],'No alcanza el criterio de sepsis');
 assert.equal(evaluar('phoenix',0,0,0,3,60,1,1,1,0,1,0)[0],3);
 for(const [a,r] of [[[0,0,0,0,0],/^Sin/],[[1,0,0,0,0],/1$/],[[3,0,0,0,0],/3$/],[[4,0,0,0,0],/4$/],[[2,0,1,0,0],/3$/],[[0,0,2,0,0],/4$/],[[0,0,0,1,0],/4$/],[[1,0,0,0,1],/3$/]])
  assert.match(evaluar('icans',...a)[0],r);
 assert.equal(evaluar('atria-ictus',0,0,0,0,0,0,0,0)[0],0);
 assert.equal(evaluar('atria-ictus',3,0,1,1,1,1,1,1)[0],12);
 assert.equal(evaluar('atria-ictus',3,1,1,1,1,1,1,1)[0],15);
 assert.equal(evaluar('atria-ictus',1,1,0,0,0,0,0,0)[0],7);
 const g=(...a)=>evaluar('go-far',...a),z=k=>Array(k).fill(0);
 assert.match(g(1,...z(12))[1],/^Superior/);
 assert.deepEqual(g(1,0,1,...z(10)),[-5,'Promedio, más de 3 a 15 %']);
 assert.match(g(0,0,0,0,1,1,...z(7))[1],/^Baja/);
 assert.match(g(0,0,1,0,1,1,...z(7))[1],/^Muy baja/);
 assert.match(evaluar('ball-llc',1,0,0,0)[1],/bajo/);assert.match(evaluar('ball-llc',1,1,1,0)[1],/intermedio/);assert.match(evaluar('ball-llc',1,1,1,1)[1],/alto/);
 assert.equal(evaluar('cpis',2,2,2,1,2,1)[0],12);
});
test('Fase 5 · segunda tanda, extremos y cortes',()=>{
 const z=k=>Array(k).fill(0),uno=(k,i)=>z(k).map((_,j)=>+(j===i));
 assert.equal(evaluar('charlson',...z(16))[0],0);
 assert.equal(evaluar('charlson',...Array(8).fill(1),2,2,1,1,2,1,1,1)[0],8+3+2+2+2+6+2+2+6);
 const cap=(...a)=>evaluar('caprini',...a,...z(25-a.length));
 for(const [a,p,r] of [[[1],1,'Bajo'],[[1,1],2,'Moderado'],[[1,2],3,'Alto'],[[2,2],4,'Alto'],[[0,3],5,'Muy alto']])assert.deepEqual(cap(...a),[p,r]);
 assert.equal(evaluar('caprini',3,3,2,...Array(22).fill(1))[0],3+5+2+9+6+9+3+20);
 const dress=(...a)=>evaluar('regiscar',...a);
 assert.deepEqual(dress(0,0,0,0,0,0,0,0,0,0),[-4,'No es un caso']);
 assert.deepEqual(dress(1,1,2,1,1,2,1,2,1,1),[9,'Definitivo']);
 assert.equal(dress(1,0,1,0,0,1,1,1,1,0)[1],'Posible');assert.equal(dress(1,0,2,0,0,1,1,2,1,0)[1],'Probable');assert.equal(dress(1,0,2,0,1,2,1,2,1,0)[1],'Definitivo');
 const gota=(...a)=>evaluar('gota-clasificacion',...a);
 assert.deepEqual(gota(1,0,2,3,2,1,4,0,1,1),[23,'Clasifica como gota']);
 assert.deepEqual(gota(1,0,0,0,0,0,0,1,0,0),[-6,'No alcanza el corte']);
 assert.deepEqual(gota(1,0,2,3,0,0,3,0,0,0),[8,'Clasifica como gota']);
 assert.deepEqual(gota(1,0,2,3,0,0,2,0,0,0),[7,'No alcanza el corte']);
 assert.equal(gota(1,1,0,0,0,1,1,0,0,0)[1],'Gota por criterio suficiente');
 assert.match(gota(0,1,0,0,0,1,1,0,0,0)[1],/^No aplica/);
 assert.equal(evaluar('shorr',...Array(8).fill(1))[0],10);
 assert.match(evaluar('shorr',...uno(8,0))[1],/^Bajo/);assert.match(evaluar('shorr',...uno(8,1))[1],/^Intermedio/);assert.match(evaluar('shorr',1,1,1,0,1,0,0,0)[1],/^Alto/);
 assert.equal(evaluar('hct-ci',...Array(8).fill(1),2,1,2,1,1,1,1)[0],8+3+2+3+2+2+3+3);
 assert.match(evaluar('hct-ci',...uno(15,13))[1],/3 o más/);
 assert.equal(evaluar('soar-modificado',2,1,2,2,2)[0],9);
 for(let i=0;i<14;i++)assert.match(evaluar('chalice',...uno(14,i))[0],/^Tomo/);
 assert.match(evaluar('chalice',...z(14))[0],/^Ningún/);
 for(let i=0;i<5;i++)assert.match(evaluar('palchak',...uno(5,i))[0],/^No cumple/);
 for(let i=0;i<8;i++)assert.equal(evaluar('pecarn-cervical',...uno(8,i))[0],i<3?'Riesgo alto':'Riesgo no despreciable');
 assert.equal(evaluar('pecarn-cervical',...z(8))[0],'Riesgo muy bajo');
 const perc=(...a)=>evaluar('perc-altitud',...a,0,0,0,0,0);
 assert.deepEqual(perc(1,49,99,90),[0,'Regla negativa']);assert.deepEqual(perc(1,50,100,89),[3,'Regla positiva, continuar el estudio']);assert.match(perc(0,49,99,90)[1],/^No aplicar/);
});
test('Fase 5 · tercera tanda, ejemplos publicados y cortes',()=>{
 const s2=(...a)=>evaluar('score2',...a,50,1,140,5.5*38.67,1.3*38.67)[0];
 for(const [r,h,x] of [[0,1,5.9],[3,1,14],[0,0,4.2],[3,0,13.7]])assert.ok(Math.abs(s2(r,h)-x)<=.0501,s2(r,h)+' '+x);
 for(const [h,e,x] of [[0,0,2.1],[0,1,3],[1,0,5.3],[1,1,6.1]]){const y=evaluar('ascvd-2013',h,e,55,213,50,120,0,0,0)[0];assert.ok(Math.abs(y-x)<=.1,y+' '+x);} // La tabla publica la suma ya redondeada.
 const ap=(c={})=>evaluar('apache-ii',...Object.values({edad:40,temp:37,pam:90,fc:80,fr:16,fio2:21,pao2:90,paco2:40,ph:7.4,na:140,k:4,cr:1,ira:0,hto:40,leu:8,gcs:15,cro:0,...c}))[0];
 assert.equal(ap(),0);
 for(const [c,t] of Object.entries({temp:[[29.9,4],[30,3],[31.9,3],[32,2],[34,1],[35.9,1],[36,0],[38.4,0],[38.5,1],[39,3],[40.9,3],[41,4]],pam:[[49,4],[50,2],[69,2],[70,0],[109,0],[110,2],[129.7,3],[160,4]],fc:[[39,4],[40,3],[54,3],[55,2],[69,2],[70,0],[110,2],[140,3],[180,4]],fr:[[5,4],[6,2],[9,2],[10,1],[11,1],[12,0],[24,0],[25,1],[35,3],[50,4]],pao2:[[54,4],[55,3],[60,3],[61,1],[70,1],[71,0]],ph:[[7.14,4],[7.15,3],[7.24,3],[7.25,2],[7.32,2],[7.33,0],[7.49,0],[7.5,1],[7.6,3],[7.7,4]],na:[[110,4],[111,3],[119,3],[120,2],[129,2],[130,0],[149,0],[150,1],[155,2],[160,3],[180,4]],k:[[2.4,4],[2.5,2],[2.9,2],[3,1],[3.4,1],[3.5,0],[5.4,0],[5.5,1],[6,3],[7,4]],cr:[[.5,2],[.6,0],[1.4,0],[1.5,2],[2,3],[3.5,4]],hto:[[19.9,4],[20,2],[30,0],[45.9,0],[46,1],[50,2],[60,4]],leu:[[.9,4],[1,2],[3,0],[14.9,0],[15,1],[20,2],[40,4]],edad:[[44,0],[45,2],[55,3],[65,5],[75,6]],gcs:[[3,12]],cro:[[1,2],[2,5]]}))for(const [x,p] of t)assert.equal(ap({[c]:x}),p,c+' '+x);
 assert.equal(ap({cr:3.5,ira:1}),8);
 for(const [pa,p] of [[108,0],[106,2]])assert.equal(ap({fio2:50,pao2:pa}),p);
 assert.equal(ap({edad:80,temp:42,pam:170,fc:190,fr:60,fio2:100,pao2:50,ph:7,na:190,k:8,cr:5,ira:1,hto:65,leu:50,gcs:3,cro:2}),71);
 const gr=(...a)=>evaluar('grace',...a);
 assert.equal(gr(95,210,70,5,3,1,1,1,0)[0],372);assert.equal(gr(25,40,210,.3,0,0,0,0,0)[0],1);
 assert.equal(gr(62,95,130,1.1,0,0,0,0,0)[1],'Riesgo intermedio');assert.equal(gr(62,95,130,1.1,0,0,0,0,1)[1],'Riesgo bajo');assert.equal(gr(62,95,130,1.1,0,0,1,1,1)[1],'Riesgo alto');
 const gw=(...a)=>evaluar('gwtg-hf',...a);
 assert.equal(gw(110,50,150,130,105,1,0)[0],101);assert.equal(gw(19,200,9,139,79,0,1)[0],0);assert.deepEqual(gw(70,130,20,138,80,0,1),[36,'1 a 5 %']);
 const mg=(...a)=>evaluar('maggic',...a)[0];
 assert.equal(mg(50,55,150,30,.9,0,0,0,0,0,0,1,1),0);assert.equal(mg(85,15,100,14,3,3,1,1,1,1,1,0,0),7+10+5+6+8+8+1+1+3+2+2+3+1);assert.equal(mg(85,45,100,30,.9,0,0,0,0,0,0,1,1),17);assert.equal(mg(66,33,125,30,.9,0,0,0,0,0,0,1,1),3+6+1);
});
test('mNUTRIC asigna tres puntos desde un APACHE II de 28',()=>{
 const c=ficha('nutric-modificado').campos.find(x=>/APACHE/.test(x.nombre)).etiquetas;
 assert.deepEqual(c,['<15','15 a 19','20 a 27','≥28']);
});
