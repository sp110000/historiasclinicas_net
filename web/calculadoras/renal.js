import {grupo, numero as n, valor as v, edad, sexo, peso, cr, na, glu, alb, exigir} from './motor.js';

const alta = grupo('Nefrología');
const cys = n('cys','Cistatina C sérica','mg/L',0.05,30);
const filtrado = x => v(x,'mL/min/1,73 m²',1,'Filtrado estimado');
const estable = 'Para adultos con función renal estable y ensayos estandarizados. No aplicar en embarazo, diálisis o lesión renal aguda. Un resultado aislado no confirma enfermedad renal crónica.';
const factor = (x,a,b) => Math.min(x,1)**a * Math.max(x,1)**b;
alta('filtrado','Filtrado glomerular por creatinina','CKD-EPI 2021',
  'Estima la función renal en adultos con creatinina estable, sin coeficiente de raza.',
  [edad,sexo,cr], d=>filtrado(142*factor(d.cr/(d.sexo?0.7:0.9),d.sexo?-0.241:-0.302,-1.2)*0.9938**d.edad*(d.sexo?1.012:1)),
  '142 × mín(x,1)ᵃ × máx(x,1)⁻¹·² × 0,9938^edad. En mujeres x = creatinina/0,7, a = −0,241 y se multiplica por 1,012. En hombres x = creatinina/0,9 y a = −0,302.',
  estable,'ckd',[50,0,0.9],104.049013);
alta('filtrado-combinado','Filtrado glomerular por creatinina y cistatina C','CKD-EPI 2021',
  'Afina la estimación en adultos con ambas mediciones disponibles en el mismo momento.',
  [edad,sexo,cr,cys],d=>filtrado(135*factor(d.cr/(d.sexo?0.7:0.9),d.sexo?-0.219:-0.144,-0.544)*factor(d.cys/0.8,-0.323,-0.778)*0.9961**d.edad*(d.sexo?0.963:1)),
  '135 × mín(x,1)ᵃ × máx(x,1)^−0,544 × mín(y,1)^−0,323 × máx(y,1)^−0,778 × 0,9961^edad. y = cistatina/0,8. Mujeres usan x = creatinina/0,7, a = −0,219 y factor 0,963. Hombres usan x = creatinina/0,9 y a = −0,144.',
  estable,'ckd',[50,0,0.9,0.8],111.040338);
alta('cistatina','Filtrado glomerular por cistatina C','CKD-EPI 2012',
  'Estima el filtrado cuando hay cistatina C estandarizada y la creatinina tiene limitaciones.',
  [edad,sexo,cys],d=>filtrado(133*factor(d.cys/0.8,-0.499,-1.328)*0.996**d.edad*(d.sexo?0.932:1)),
  'Con y = cistatina/0,8, se calcula 133 × mín(y,1)^−0,499 × máx(y,1)^−1,328 × 0,996^edad. En mujeres se multiplica por 0,932.',
  estable,'ckd',[50,0,0.8],108.847526);
alta('depuracion','Depuración estimada de creatinina','Cockcroft–Gault',
  'Para adultos cuando la referencia farmacológica requiere aclaramiento en mililitros por minuto.',
  [edad,sexo,{...peso,nombre:'Peso seleccionado para la ecuación'},cr],
  d=>v((140-d.edad)*d.peso/(72*d.cr)*(d.sexo?0.85:1),'mL/min',1),
  '(140 − edad) × peso / (72 × creatinina). En mujeres se multiplica por 0,85.',
  'Comprueba el criterio de peso del protocolo, sobre todo en obesidad o edema. Requiere creatinina estable. No indica dosis ni equivale al filtrado indexado.','cg2',[50,0,80,1],100);
const ucr = n('ucr','Creatinina urinaria','mg/dL',0.1,1500);
const vol = n('vol','Volumen de orina recogido','mL',0,40000);
alta('depuracion-medida','Depuración de creatinina en orina de 24 horas','CrCl',
  'Calcula el aclaramiento con recolección completa de orina y creatinina sérica estable.',
  [cr,ucr,{...vol,min:1}],d=>v(d.ucr*d.vol/(1440*d.cr),'mL/min',1),
  'Creatinina urinaria × volumen de 24 horas / (1440 × creatinina sérica).',
  'Una recolección incompleta altera el resultado. La secreción tubular puede sobreestimar el filtrado.','urine cc',[1,100,1440],100);
alta('desindexar','Filtrado glomerular sin ajustar por superficie','TFG absoluta',
  'Convierte un filtrado normalizado a la superficie corporal real de un adulto.',
  [n('tfg','Filtrado indexado','mL/min/1,73 m²',0.01,400),n('sc','Superficie corporal','m²',0.1,5)],
  d=>v(d.tfg*d.sc/1.73,'mL/min',1),'Filtrado indexado × superficie corporal / 1,73.',
  'Comprueba qué estimación solicita el protocolo. No es la depuración de Cockcroft–Gault.','egfr',[90,1.73],90);
const pediatria = grupo('Pediatría');
const alto = n('cm','Estatura','cm',40,250);
const joven = n('edad','Edad en años decimales','años',1,24.999);
const jovenes = 'De 1 a menos de 25 años, principalmente con enfermedad renal crónica. Usar marcadores estandarizados y estables. De 18 a 24 años, contrastar con la estimación de adultos.';
function u25cr({edad:a,sexo:m,cm,cr}) {
  const k=a>=18?(m?41.4:50.8):(m?36.1:39)*(a<12?1.008:m?1.023:1.045)**(a-12);
  return k*cm/100/cr;
}
function u25cys({edad:a,sexo:m,cys}) {
  const k=a>=18?(m?68.3:77.1):m?79.9*(a<12?1.004:0.974)**(a-12):87.2*(a<15?1.011:0.96)**(a-15);
  return k/cys;
}
pediatria('filtrado-joven','Filtrado por creatinina en niños y jóvenes','CKiD U25',
  'Estima el filtrado a partir de la estatura y la creatinina entre 1 y 24 años.',
  [joven,sexo,alto,cr],d=>filtrado(u25cr(d)),
  'Coeficiente de edad y sexo de la tabla U25 × estatura en metros / creatinina.',jovenes,'ckdp',[12,1,150,1],54.15);
pediatria('cistatina-joven','Filtrado por cistatina C en niños y jóvenes','CKiD U25',
  'Para seguimiento de enfermedad renal crónica cuando se cuenta con cistatina C.',
  [joven,sexo,cys],d=>filtrado(u25cys(d)),
  'Coeficiente para cistatina de la tabla U25 según sexo y edad, dividido por cistatina C.',jovenes+' No se recomienda como tamizaje aislado en población sana.','ckdp',[15,0,1],87.2);
pediatria('combinado-joven','Filtrado combinado en niños y jóvenes','CKiD U25',
  'Integra creatinina y cistatina C cuando se tienen los dos resultados.',
  [joven,sexo,alto,cr,cys],d=>filtrado((u25cr(d)+u25cys(d))/2),
  'Promedio de los dos filtrados U25 específicos de edad y sexo, antes del redondeo.',jovenes,'ckdp',[12,1,150,1,1],67.025);
pediatria('schwartz','Filtrado pediátrico según Schwartz','CKiD 2009',
  'Obtén una estimación rápida con talla y creatinina en enfermedad renal crónica pediátrica.',
  [n('edad','Edad cumplida','años',1,16,true),alto,cr],d=>filtrado(0.413*d.cm/d.cr),
  '0,413 × estatura en centímetros / creatinina en mg/dL.',
  'Versión de cabecera de 2009 para 1 a 16 años. Preferir U25 cuando se disponga de sus variables.','ckdp',[10,120,0.6],82.6);
alta('albuminuria','Relación albúmina y creatinina en orina','RAC · UACR',
  'Cuantifica albuminuria en una muestra aislada, idealmente de primera mañana.',
  [n('a','Albúmina urinaria','mg/L',0,50000),ucr],d=>v(100*d.a/d.ucr,'mg/g',1),
  'Albúmina en mg/L dividida por la creatinina convertida a g/L.',
  'Usa la misma muestra y confirma persistencia si se encuentra elevada.','acr',[30,100],30);
alta('proteinuria','Relación proteína y creatinina en orina','RPC · UPCR',
  'Estima la magnitud de la proteinuria a partir de una muestra aislada.',
  [n('p','Proteína total urinaria','mg/dL',0,30000),ucr],d=>v(1000*d.p/d.ucr,'mg/g',1),
  '1000 × proteína / creatinina, ambas en mg/dL.',
  'Distingue proteína total de albúmina. No equivale a una recolección completa de 24 horas.','per',[20,100],200);
alta('diuresis','Diuresis por peso y tiempo','',
  'Normaliza el volumen urinario de un periodo medido por el peso y las horas de observación.',
  [vol,n('peso','Peso','kg',0.2,500),n('h','Duración de la medición','h',0.1,168)],
  d=>v(d.vol/d.peso/d.h,'mL/kg/h'),'Volumen / (peso × horas).',
  'Verifica la recolección, el intervalo y la tendencia. Un promedio no define por sí solo una lesión renal.','dir',[420,70,6],1);
for (const [id,soluto,sigla,suero,orina,refs,muestra,resultado] of [
  ['sodio','sodio','FeNa',na,n('u','Sodio urinario','mmol/L',0,1000),'fena fena2',[140,70,1,100],0.5],
  ['urea','urea','FeUrea',n('s','Urea sérica','mg/dL',0.1,800),n('u','Urea urinaria','mg/dL',0,12000),'fena fena2',[50,1500,1,100],30],
  ['urato','ácido úrico','FeUA',n('s','Ácido úrico sérico','mg/dL',0.1,100),n('u','Ácido úrico urinario','mg/dL',0,1000),'urato',[5,50,1,100],10],
]) {
  alta('excrecion-'+id,'Excreción fraccional de '+soluto,sigla,
    'Evalúa el manejo renal de '+soluto+' con muestras simultáneas de sangre y orina.',
    [suero,orina,cr,ucr],d=>v(100*d.u*d.cr/(d[suero.id]*d.ucr),'%'),
    '100 × soluto urinario × creatinina sérica / (soluto sérico × creatinina urinaria).',
    'Usa las mismas unidades para cada par. Considera diuréticos, función basal y momento de toma. No determina la causa por sí sola.',refs,muestra,resultado);
}
const quimica = grupo('Electrolitos y gases');
const cl = n('cl','Cloro sérico','mmol/L',20,200);
const b = n('b','Bicarbonato','mmol/L',0.1,80);
const brecha=d=>d.na-d.cl-d.b;
quimica('anion','Brecha aniónica sérica','AG · Anion gap','Evalúa aniones no medidos al estudiar una acidosis metabólica.',
  [na,cl,b],d=>v(brecha(d),'mEq/L',1),'Sodio − cloro − bicarbonato, sin potasio.',
  'Compara con el intervalo del laboratorio. La hipoalbuminemia reduce la brecha.','acid',[140,104,24],12);
quimica('anion-albumina','Brecha aniónica corregida por albúmina','AGc',
  'Estima cómo influye una albúmina baja en la brecha aniónica sérica.',
  [na,cl,b,alb,n('ref','Albúmina de referencia del laboratorio','g/dL',3.5,5)],
  d=>v(brecha(d)+2.5*(d.ref-d.alb),'mEq/L',1),'Brecha sin potasio + 2,5 × (albúmina de referencia − albúmina medida).',
  'Corrección aproximada. Confirma unidades y referencia local.','alt bicar',[140,104,24,2,4],17);
quimica('anion-orina','Brecha aniónica urinaria','UAG','Estudia la excreción indirecta de amonio en acidosis metabólica hiperclorémica.',
  ['Sodio','Potasio','Cloro'].map((nombre,i)=>n('u'+i,nombre+' urinario','mmol/L',0,800)),
  d=>v(d.u0+d.u1-d.u2,'mEq/L',1),'Sodio urinario + potasio urinario − cloro urinario.',
  'Puede resultar engañosa con otros aniones urinarios o poco aporte distal de sodio.','uag',[40,20,80],-20);
quimica('winter','Compensación respiratoria en acidosis metabólica','Winter',
  'Compara la presión de dióxido de carbono medida con la esperada en acidosis metabólica primaria.',
  [{...b,max:24}],d=>[v(1.5*d.b+8,'mmHg',1,'Presión esperada'),v(1.5*d.b+6,'mmHg',1,'Límite inferior'),v(1.5*d.b+10,'mmHg',1,'Límite superior')],
  '1,5 × bicarbonato + 8, con un margen de ±2 mmHg.',
  'No aplicar a alcalosis ni a trastornos respiratorios primarios.','bicar:2',[12],26);
const bun = n('bun','Nitrógeno ureico en sangre','mg/dL',0,500);
const osm = d=>2*d.na+d.glu/18+d.bun/2.8;
quimica('osmolaridad','Osmolaridad sérica calculada','',
  'Estima la concentración osmótica a partir de sodio, glucosa y nitrógeno ureico.',
  [na,glu,bun],d=>v(osm(d),'mOsm/L',1),'2 × sodio + glucosa/18 + nitrógeno ureico/2,8.',
  'Fórmula sin etanol. El nitrógeno ureico y la urea total son magnitudes diferentes.','osmo',[140,90,14],290);
quimica('brecha-osmolar','Brecha osmolar sérica','',
  'Compara la osmolalidad medida con el cálculo cuando se sospechan osmoles no medidos.',
  [na,glu,bun,n('med','Osmolalidad medida','mOsm/kg',100,700),n('et','Etanol en sangre','mg/dL',0,1500)],
  d=>v(d.med-osm(d)-d.et/5,'mOsm/kg',1),'Medida − (2 × sodio + glucosa/18 + nitrógeno ureico/2,8 + etanol/5).',
  'Aproximación numérica entre osmolalidad y osmolaridad. No asumas etanol cero si se desconoce. Una brecha normal no excluye intoxicación.','osmo',[140,90,14,320,100],10);
quimica('tonicidad','Osmolaridad efectiva en hiperglucemia','Tonicidad',
  'Estima la tonicidad plasmática sin incluir el aporte de urea.',
  [na,glu],d=>v(2*d.na+d.glu/18,'mOsm/L',1),'2 × sodio medido + glucosa/18.',
  'Usa sodio medido, sin corregir por glucosa. No contempla otros osmoles efectivos.','gluc',[140,180],290);
quimica('sodio','Sodio corregido por hiperglucemia','Katz',
  'Estima el sodio esperado al normalizar la glucemia en ausencia de cambios externos de agua y sales.',
  [na,{...glu,min:100}],d=>v(d.na+1.6*(d.glu-100)/100,'mmol/L',1),'Sodio + 1,6 × (glucosa − 100) / 100.',
  'Factor aproximado, con mayor incertidumbre en hiperglucemia extrema. No prescribe líquidos.','gluc',[130,500],136.4);
quimica('agua','Déficit de agua libre en hipernatremia','',
  'Estima en adultos la diferencia de agua corporal respecto a un sodio de referencia de 140 mmol/L.',
  [{...na,min:146},peso,n('fraccion','Fracción estimada de agua corporal','L/kg',0.3,0.7)],
  d=>v(d.peso*d.fraccion*(d.na/140-1),'L'),'Peso × fracción de agua corporal × (sodio/140 − 1).',
  'Selecciona la fracción según composición corporal y volemia. No incluye pérdidas en curso ni establece un volumen o una velocidad de infusión.','na2',[154,70,0.5],3.5);
