import {grupo, numero as n, opcion as o, binario as b, valor as v, puntos, exigir, edad, sexo, plaq, hb, alb, cr, na, pas, fc} from './motor.js';

const hem=grupo('Hematología');
const blancos=n('l','Leucocitos totales','células/µL',0,1000000,true);
const porcentaje=(id,nombre)=>n(id,nombre,'%',0,100);
const hemo='Usa el diferencial del mismo hemograma. Comprueba el resultado con el laboratorio.';
hem('neutrofilos','Recuento absoluto de neutrófilos','RAN · ANC',
  'Cuantifica los neutrófilos cuando el laboratorio informa el diferencial en porcentajes.',
  [blancos,porcentaje('s','Neutrófilos segmentados'),porcentaje('b','Bandas')],
  d=>{exigir(d.s+d.b<=100,'Los porcentajes suman más del 100 %.','b');return v(d.l*(d.s+d.b)/100,'células/µL',0)},
  'Leucocitos × (segmentados + bandas) / 100.',
  'Si ya se incluyeron las bandas en el total de neutrófilos, introduce el total y cero en bandas. '+hemo,'anc',[5000,50,5],2750);
hem('linfocitos','Recuento absoluto de linfocitos','RAL · ALC',
  'Obtén los linfocitos por microlitro con el recuento total de leucocitos y la fórmula diferencial.',
  [blancos,porcentaje('p','Linfocitos')],d=>v(d.l*d.p/100,'células/µL',0),
  'Leucocitos × porcentaje de linfocitos / 100.',hemo+' No sustituye al recuento de subpoblaciones.','alc',[5000,30],1500);
const lin=n('l','Linfocitos absolutos','×10⁹/L',0.001,1000);
const neu=n('n','Neutrófilos absolutos','×10⁹/L',0,1000);
const mon=n('m','Monocitos absolutos','×10⁹/L',0,1000);
for(const [id,nombre,sigla,lista,metodo,algoritmo,ejemplo,esperado] of [
  ['neutrofilos-linfocitos','Relación de neutrófilos y linfocitos','NLR',[neu,lin],'Neutrófilos / linfocitos',d=>d.n/d.l,[6,2],3],
  ['plaquetas-linfocitos','Relación de plaquetas y linfocitos','PLR',[plaq,lin],'Plaquetas / linfocitos',d=>d.plaq/d.l,[250,2],125],
  ['inflamacion','Índice de inflamación inmunitaria sistémica','SII',[plaq,neu,lin],'Plaquetas × neutrófilos / linfocitos',d=>d.plaq*d.n/d.l,[250,6,2],750],
  ['respuesta-inflamatoria','Índice de respuesta inflamatoria sistémica','SIRI',[neu,mon,lin],'Neutrófilos × monocitos / linfocitos',d=>d.n*d.m/d.l,[6,0.5,2],1.5]
]) hem(id,nombre,sigla,'Calcula un marcador inflamatorio derivado del hemograma cuando lo solicita un protocolo.',
  lista,d=>v(algoritmo(d),lista.length===3?'×10⁹/L':''),metodo+'. Usar recuentos absolutos.',
  'Marcador inespecífico y dependiente de la población. No hay un punto de corte diagnóstico universal.','nl',ejemplo,esperado);
const rojos=n('r','Eritrocitos','millones/µL',0.01,15);
hem('mentzer','Índice de Mentzer','',
  'Orienta el estudio de microcitosis cuando se consideran ferropenia y rasgo talasémico.',
  [n('v','Volumen corpuscular medio','fL',10,250),rojos],d=>v(d.v/d.r),
  'Volumen corpuscular medio / recuento de eritrocitos en millones por microlitro.',
  'No confirma la etiología. Contrasta con ferritina y estudios de hemoglobina según el caso.','ment',[75,5],15);
hem('saturacion-transferrina','Saturación de transferrina','TSAT',
  'Estima la proporción de capacidad de transporte ocupada por hierro.',
  [n('fe','Hierro sérico','µg/dL',0,3000),n('ct','Capacidad total de fijación de hierro','µg/dL',1,5000)],
  d=>{exigir(d.fe<=d.ct,'Valor superior al 100 %. Verifica unidades y ensayo.','ct');return v(100*d.fe/d.ct,'%',1)},
  '100 × hierro sérico / capacidad total de fijación.','No introduzcas la concentración de transferrina en lugar de la capacidad total.','tsat',[75,300],25);
hem('reticulocitos','Reticulocitos corregidos por hematocrito','CRC',
  'Ajusta el porcentaje de reticulocitos al grado de anemia en un adulto.',
  [porcentaje('p','Reticulocitos'),n('h','Hematocrito','%',1,90)],
  d=>v(d.p*d.h/45,'%'),'Porcentaje observado × hematocrito porcentual / 45.',
  'Presupone hematocrito de referencia del 45 %. No incluye el ajuste por maduración.','ret',[6,30],4);

const alta=grupo('Gastroenterología');
const enz=(id,nombre)=>n(id,nombre,'U/L',0.1,100000);
const ast=enz('ast','Aspartato aminotransferasa (AST)');
const alt=enz('alt','Alanina aminotransferasa (ALT)');
const bil=n('bil','Bilirrubina total','mg/dL',0.01,100);
const inr=n('inr','Razón internacional normalizada (INR)','',0.1,30);
const aviso='Interpreta según etiología y población. No sustituye la valoración hepatológica.';
alta('fibrosis','Estimación de fibrosis hepática','FIB-4',
  'Evalúa riesgo de fibrosis avanzada en adultos con enfermedad hepática crónica estable.',
  [edad,ast,alt,plaq],d=>v(d.edad*d.ast/(d.plaq*Math.sqrt(d.alt))),
  'Edad × AST / (plaquetas × √ALT).','Evita usar durante enfermedad aguda. La edad y la etiología modifican el rendimiento.','fn',[50,40,25,200],2);
alta('apri','Índice de aminotransferasa y plaquetas','APRI',
  'Orienta la evaluación no invasiva de fibrosis en hepatitis crónica.',
  [ast,enz('max','Límite superior normal de AST'),plaq],d=>v(100*d.ast/d.max/d.plaq),
  '100 × AST / (límite superior de AST × plaquetas).',aviso,'apri',[80,40,200],1);
alta('patron-hepatico','Patrón de lesión hepática','Factor R',
  'Compara la elevación relativa de alanina aminotransferasa y fosfatasa alcalina ante sospecha de lesión hepática.',
  [alt,enz('a','Límite superior de ALT'),enz('fa','Fosfatasa alcalina'),enz('f','Límite superior de fosfatasa alcalina')],
  d=>v((d.alt/d.a)/(d.fa/d.f)),'(ALT / límite superior de ALT) / (fosfatasa alcalina / su límite superior).',
  'Comprueba que la fosfatasa alcalina sea de origen hepático. El cociente no identifica la causa.','r',[200,40,120,120],5);
alta('higado-graso','Índice de hígado graso','FLI',
  'Estima la probabilidad relativa de esteatosis en adultos con datos metabólicos y antropométricos.',
  [n('tg','Triglicéridos','mg/dL',1,10000),n('imc','Índice de masa corporal','kg/m²',10,100),enz('g','Gamma glutamiltransferasa'),n('c','Cintura','cm',30,300)],
  d=>v(100/(1+Math.exp(-(0.953*Math.log(d.tg)+0.139*d.imc+0.718*Math.log(d.g)+0.053*d.c-15.745))),'de 100',1),
  '100 / (1 + exp(−z)). z = 0,953 ln(triglicéridos) + 0,139 IMC + 0,718 ln(GGT) + 0,053 cintura − 15,745.',
  'El índice no es un porcentaje de grasa ni determina el grado de fibrosis.','fli',[100,25,20,90],27.681072);
alta('ascitis','Gradiente de albúmina entre suero y ascitis','GASA · SAAG',
  'Evalúa la contribución de hipertensión portal en el estudio de ascitis.',
  [alb,n('li','Albúmina del líquido ascítico','g/dL',0,10)],d=>v(d.alb-d.li,'g/dL'),
  'Albúmina sérica menos albúmina en líquido ascítico.','Usa muestras contemporáneas y la misma unidad. No excluye infección.','saag',[3.5,1.5],2);
alta('child','Gravedad de la cirrosis según Child y Pugh','CTP',
  'Clasifica la reserva hepática en adultos con cirrosis, con la variante que utiliza INR.',
  [bil,alb,inr,o('as','Ascitis',['Ausente','Controlable con diuréticos','Refractaria']),o('enc','Encefalopatía',['Ausente','Grado I o II','Grado III o IV'])],
  d=>{const x=5+d.as+d.enc+(d.bil<2?0:d.bil<=3?1:2)+(d.alb>3.5?0:d.alb>=2.8?1:2)+(d.inr<1.7?0:d.inr<=2.3?1:2);
    return [puntos(x,15),v(x<=6?'A':x<=9?'B':'C','',0,'Clase')]},
  'Cinco componentes de 1 a 3 puntos. Los intervalos intermedios son bilirrubina 2–3, albúmina 2,8–3,5 e INR 1,7–2,3. Clases A de 5 a 6, B de 7 a 9 y C de 10 a 15.',
  'Versión estándar. Existen variantes en enfermedad colestásica. La anticoagulación puede alterar el INR.','child',[1,3.6,1.2,0,0],5);
alta('meld','Gravedad de enfermedad hepática terminal','MELD 3.0',
  'Estima el puntaje pronóstico en adultos con enfermedad hepática avanzada.',
  [sexo,bil,na,inr,cr,alb,b('dial','En los últimos 7 días, al menos dos diálisis o 24 horas de hemodiálisis venovenosa continua')],
  d=>{
    const l=Math.log(Math.max(1,d.bil)),s=137-Math.max(125,Math.min(d.na,137)),a=3.5-Math.max(1.5,Math.min(3.5,d.alb));
    const c=Math.log(d.dial?3:Math.max(1,Math.min(3,d.cr)));
    const x=6+1.33*d.sexo+4.56*l+0.82*s-0.24*s*l+9.09*Math.log(Math.max(1,d.inr))+11.14*c+1.85*a-1.83*a*c;
    return puntos(Math.min(40,Math.max(6,Math.round(x))),40);
  },'Versión 3.0 para adultos. Logaritmos naturales con mínimo 1. Creatinina máxima 3 y fijada en 3 si cumple diálisis. Sodio limitado a 125–137 y albúmina a 1,5–3,5. Resultado de 6 a 40.',
  'No equivale al puntaje oficial de asignación de órganos. Verifica con el centro de trasplante.','meld opt',[0,1,137,1,1,3.5,0],6);
alta('abic','Pronóstico en hepatitis asociada al alcohol','ABIC',
  'Combina edad, bilirrubina, creatinina y coagulación para estratificar hepatitis asociada al alcohol.',
  [edad,bil,cr,inr],d=>v(0.1*d.edad+0.08*d.bil+0.3*d.cr+0.8*d.inr),
  '0,1 × edad + 0,08 × bilirrubina + 0,3 × creatinina + 0,8 × INR.',aviso,'abic',[50,10,1,1.5],7.3);
alta('maddrey','Función discriminante de Maddrey','mDF',
  'Valora gravedad en hepatitis asociada al alcohol con el tiempo de control del laboratorio.',
  [n('tp','Tiempo de protrombina del paciente','s',1,400),n('tc','Tiempo control del laboratorio','s',1,100),bil],
  d=>v(4.6*(d.tp-d.tc)+d.bil,'puntos',1),'4,6 × (tiempo del paciente − tiempo control) + bilirrubina total.',
  'No sustituyas el tiempo control por INR. No determina por sí sola tratamiento.','abic',[20,12,5],41.8);
alta('albi','Función hepática por albúmina y bilirrubina','ALBI',
  'Evalúa la reserva hepática en pacientes con carcinoma hepatocelular.',
  [n('b','Bilirrubina total','µmol/L',0.1,2000),n('a','Albúmina sérica','g/L',1,80)],
  d=>v(0.66*Math.log10(d.b)-0.085*d.a,'',3),'0,66 × log₁₀ de bilirrubina en µmol/L − 0,085 × albúmina en g/L.',
  'Usa unidades internacionales. No introduzcas los valores en mg/dL y g/dL.','albi',[10,40],-2.74);
alta('bisap','Gravedad inicial de pancreatitis aguda','BISAP',
  'Estima riesgo en las primeras 24 horas de hospitalización por pancreatitis aguda.',
  [edad,n('bun','Nitrógeno ureico','mg/dL',0,500),n('g','Glasgow evaluable','puntos',3,15,true),b('s','Al menos dos criterios de respuesta inflamatoria sistémica'),b('p','Derrame pleural en imágenes')],
  d=>puntos(Number(d.edad>60)+Number(d.bun>25)+Number(d.g<15)+d.s+d.p,5),
  'Un punto por edad >60, nitrógeno ureico >25, Glasgow <15, respuesta inflamatoria sistémica y derrame pleural.',
  'No reemplaza la vigilancia de falla orgánica.','bis',[61,26,15,1,0],3);
alta('blatchford','Riesgo en hemorragia digestiva alta','Glasgow-Blatchford · GBS',
  'Estima el riesgo previo a la endoscopia al evaluar a un adulto con hemorragia digestiva alta.',
  [sexo,n('u','Urea sanguínea','mmol/L',0,300),hb,pas,fc,b('m','Melena'),b('s','Síncope'),b('h','Hepatopatía conocida'),b('i','Insuficiencia cardiaca')],
  d=>puntos((d.u<6.5?0:d.u<8?2:d.u<10?3:d.u<25?4:6)+(d.hb<10?6:d.hb<12?(d.sexo?1:3):!d.sexo&&d.hb<13?1:0)+(d.pas<90?3:d.pas<100?2:d.pas<110?1:0)+Number(d.fc>=100)+d.m+2*(d.s+d.h+d.i),23),
  'Suma ponderada de urea, hemoglobina según sexo, presión sistólica y pulso. Melena suma uno. Síncope, hepatopatía y falla cardiaca suman dos cada uno.',
  'Requiere urea en mmol/L. No uses valores de nitrógeno ureico en mg/dL ni decidas el alta solo por el puntaje.','gbs',[0,25,9,89,100,1,1,1,1],23);
