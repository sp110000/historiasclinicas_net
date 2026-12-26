// Lectura de puntajes que antes salían como un número sin significado.
// Cada corte procede del resumen del artículo citado (número de PubMed). No añadir cortes de memoria.
// Va al final de catalogo.js: completa fichas ya registradas y no cambia su cálculo.
import {fichas, valor} from './motor.js';
import {fuentes} from './fuentes.js';

const desde=(...tramos)=>x=>tramos.findLast(([minimo])=>x>=minimo)[1];
const vaso=corte=>desde([-Infinity,'Por debajo del corte, no descarta oclusión de gran vaso'],[corte,'Alcanza el corte de sospecha de oclusión de gran vaso']);
const asdas=x=>x<1.3?'Inactiva':x<2.1?'Baja':x<=3.5?'Alta':'Muy alta';
const lecturas={
  'race':[24281224,'Corte 5.',vaso(5)],
  'fast-ed':[39188991,'Corte 4.',vaso(4)],
  'cpsss':[25899242,'Corte 2 para ictus grave (NIHSS ≥15).',desde([0,'Por debajo del corte de ictus grave, no descarta oclusión'],[2,'Alcanza el corte de ictus grave'])],
  'egsys':[18519550,'Corte 3.',desde([-Infinity,'Por debajo del corte, no excluye causa cardiaca'],[3,'Sugiere síncope de origen cardiaco'])],
  'mulbsta':[31849894,'Corte 12.',desde([0,'Por debajo del corte de alto riesgo'],[12,'Riesgo alto de mortalidad a 90 días'])],
  'oakland':[28651935,'Hasta 8 puntos, 95 % de probabilidad de alta segura en el estudio.',desde([0,'Bajo riesgo en el estudio, confirmar con la clínica'],[9,'Supera el corte de bajo riesgo'])],
  'hscore':[24782338,'Probabilidad <1 % hasta 90 puntos y >99 % desde 250.',desde([0,'Probabilidad menor del 1 %'],[91,'Probabilidad intermedia, aumenta con el puntaje'],[250,'Probabilidad mayor del 99 %'])],
  'piro-neumonia':[19114916,'Niveles 0–2, 3, 4 y 5–8.',desde([0,'Riesgo bajo dentro de cuidados intensivos'],[3,'Riesgo leve'],[4,'Riesgo alto'],[5,'Riesgo muy alto'])],
  'delta-p':[21245427,'Riesgo de 0 a 2,6 % con 0–1 punto y superior al 93 % con 4–6.',desde([0,'Probabilidad baja de carcinoma microcítico'],[2,'Probabilidad intermedia'],[4,'Probabilidad muy alta de carcinoma microcítico'])],
  'smart-cop':[18558884,'Corte 3 para soporte respiratorio intensivo o vasopresor.',desde([0,'Por debajo del corte, no excluye deterioro'],[3,'Alcanza el corte de riesgo de soporte intensivo'])],
  'ripasa':[42675728,'Corte 7,5.',desde([0,'Por debajo del corte, no descarta apendicitis'],[7.5,'Alcanza el corte de sospecha de apendicitis'])],
  'coma-mixedematoso':[24518183,'En riesgo de 45 a 59. Potencialmente diagnóstico desde 60.',desde([0,'Por debajo de los cortes, no descarta la urgencia'],[45,'En riesgo de coma mixedematoso'],[60,'Potencialmente diagnóstico'])],
  'mess':[2342140,'Corte 7 en el estudio original.',desde([0,'Por debajo del corte original'],[7,'Alcanza el corte original, no indica amputación por sí solo'])],
  'mehran':[15464318,'Riesgo bajo hasta 5 y muy alto desde 16.',x=>x<=5?'Bajo':x<16?'Intermedio, aumenta con el puntaje':'Muy alto'],
  'smith-cuatro':[28460689,'Corte de mayor exactitud 18,2.',desde([-Infinity,'Por debajo del corte, no descarta oclusión'],[18.2,'Sugiere oclusión anterior sutil'])],
  'asdas-pcr':[36226617,'Cortes 1,3, 2,1 y 3,5.',asdas],
  'asdas-vsg':[36226617,'Cortes 1,3, 2,1 y 3,5, establecidos con ASDAS-PCR.',asdas],
};
for(const [id,[pubmed,nota,leer]] of Object.entries(lecturas)){
  const f=fichas.find(x=>x.id===id),calculo=f.algoritmo,clave='pm'+pubmed;
  f.algoritmo=d=>{
    const r=[calculo(d)].flat();
    return [...r,valor(leer(r[0].dato),'',0,'Lectura')];
  };
  f.metodo+=' Lectura. '+nota;
  fuentes[clave]=['pubmed.ncbi.nlm.nih.gov · '+f.sigla+' · cortes','https://pubmed.ncbi.nlm.nih.gov/'+pubmed+'/'];
  f.referencias.push(clave);
}
