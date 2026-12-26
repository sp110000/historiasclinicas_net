// Constructores de escalas, reglas y clasificaciones. El número de fuente identifica la fila del inventario desde cero.
import {fuentes} from './fuentes.js';
import {grupo, opcion, numero as n, valor as v, exigir} from './motor.js';
const urg='Urgencias',neu='Neurología',ped='Pediatría',pul='Neumología',car='Cardiología',hem='Hematología',onc='Oncología',cir='Cirugía y anestesia',dig='Gastroenterología',reu='Reumatología',der='Dermatología',nef='Nefrología';
const alerta='Complementa la valoración clínica. Ningún puntaje aislado decide el alta ni el tratamiento.';
const acv='Activar protocolo de ictus sin demoras. No descarta oclusión ni sustituye neuroimagen.';
const referencia=k=>{let r='a'+k,s=r;while(fuentes[s+'x']){s+='x';r+=' '+s;}return r;};
const op=(nombre,lista,pesos)=>[nombre,lista.split('|'),pesos||lista.split('|').map((_,i)=>i)];
const si=(nombre,p=1)=>[nombre,['No','Sí'],[0,p]];
function suma(k,area,id,titulo,sigla,uso,items,ejemplo,esperado,limite=alerta,interpretar){
 const campos=items.map(([nombre,lista,pesos],i)=>{
   if(lista.length!==pesos.length||!pesos.every(Number.isFinite))throw Error(id);
   return opcion('q'+i,nombre,lista);
 });
 const max=items.reduce((t,i)=>t+Math.max(...i[2]),0);
 const metodo=items.map(([nombre,l,p])=>nombre+' ('+l.map((t,i)=>t+' = '+p[i]).join(', ')+')').join('. ');
 grupo(area)(id,titulo,sigla,uso,campos,d=>{
  const total=items.reduce((t,it,i)=>t+it[2][d['q'+i]],0);
  const r=v(total,'de '+max,2,'Puntaje');
  return interpretar?[r,v(interpretar(total),'',0,'Categoría')]:r;
 },'Suma de los valores seleccionados. '+metodo+'.',limite,referencia(k),ejemplo,esperado);
}
const reg=(k,area,id,titulo,sigla,uso,campos,fn,metodo,limite,ejemplo,esperado)=>grupo(area)(id,titulo,sigla,uso,campos,fn,metodo,limite,referencia(k),ejemplo,esperado);
const bin=(id,nombre)=>opcion(id,nombre,['No','Sí']);
const edad=n('edad','Edad','años',18,120,true);
const kg=n('kg','Peso','kg',0.3,350);
const rango=(id,nombre,max)=>n(id,nombre,'puntos',0,max,true);
const mujer=bin('m','Sexo femenino según la ecuación');
function tipo(k,area,id,titulo,sigla,uso,nombre,textos,valores,nota,i,ejemplo){
 const l=textos.split('|'),r=valores.split('|');
 if(l.length!==r.length)throw Error(id);
 reg(k,area,id,titulo,sigla,uso,[opcion('nivel',nombre,l)],d=>v(r[d.nivel],'',0,'Clasificación'),
 'Selecciona la descripción clínica más ajustada. '+l.map((x,j)=>x+' → '+r[j]).join('. '),nota,[i],ejemplo);
}
const preguntas=lista=>lista.map((t,i)=>bin('c'+i,t));
const total=d=>Object.values(d).reduce((x,y)=>x+y,0);

export {urg, neu, ped, pul, car, hem, onc, cir, dig, reu, der, nef, alerta, acv, op, si, reg, bin, edad, kg, rango, mujer, preguntas, total, suma, tipo};
