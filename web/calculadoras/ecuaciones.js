import {urg, neu, ped, pul, car, hem, onc, dig, reu, der, nef, alerta, op, si, reg, bin, edad, kg, mujer, total, suma} from './modelos.js';
import {grupo, opcion, numero as n, valor as v, exigir} from './motor.js';

reg(930,urg,'dimero-edad','Umbral de dímero D ajustado por edad','D-dímero · FEU','En adultos ambulatorios con probabilidad clínica no alta de embolia pulmonar y ensayo de alta sensibilidad con corte estándar de 500 µg/L FEU.',[edad],d=>v(Math.max(500,d.edad*10),'µg/L FEU',0,'Umbral'),'Hasta 50 años se usan 500 µg/L FEU. En mayores se multiplica la edad por 10.','No aplicar a unidades DDU, probabilidad alta ni poblaciones sin validación. El umbral no confirma embolia.',[68],680);
reg(252,ped,'big-trauma','Gravedad del traumatismo pediátrico al ingreso','BIG','Integra valoración neurológica, déficit de base y coagulación en menores de 18 años con trauma.',[
 n('deficit','Déficit de base, positivo si hay déficit','mmol/L',-30,50),n('inr','Razón normalizada internacional','INR',0.3,20),n('g','Glasgow','puntos',3,15,true)],
 d=>v(d.deficit+2.5*d.inr+15-d.g,'puntos'),'Déficit de base + 2,5 × INR + 15 − Glasgow.','Si se informa exceso de base, invertir el signo. Evitar Glasgow alterado por sedación.',[2,1.1,15],4.75);
reg(894,nef,'deficit-bicarbonato','Déficit teórico de bicarbonato','HCO₃⁻','Estima la diferencia respecto a una meta ya definida en un adulto con acidosis metabólica.',[
 n('peso','Peso','kg',20,300),n('actual','Bicarbonato medido','mmol/L',1,40),n('meta','Meta seleccionada','mmol/L',1,40)],
 d=>{exigir(d.meta>d.actual,'La meta debe superar el valor actual.','meta');return v(.5*d.peso*(d.meta-d.actual),'mmol',1,'Déficit teórico')},'Volumen aparente fijo de 0,5 L/kg × peso × (meta − actual).','El volumen de distribución cambia con la acidosis. No representa dosis ni indicación de infusión.',[70,14,18],140);
reg(379,dig,'praga','Extensión endoscópica del esófago de Barrett','Praga C y M','Obtiene la extensión circunferencial y máxima desde las distancias endoscópicas a incisivos.',
 ['Unión gastroesofágica','Borde proximal circunferencial o unión si no hay anillo','Extremo proximal máximo de las lengüetas'].map((t,i)=>n('c'+i,t,'cm',5,70)),
 d=>{exigir(d.c2<=d.c1&&d.c1<=d.c0,'Revisa la posición de la unión y los bordes.');return [v(d.c0-d.c1,'cm',1,'Circunferencial C'),v(d.c0-d.c2,'cm',1,'Máxima M')]},'Restar cada distancia proximal de la distancia a la unión.','Excluir islotes aislados. No confirma histología. Menor reproducibilidad por debajo de 1 cm.',[40,38,35],2);
reg(862,onc,'velocidad-metastasis','Velocidad de aparición de metástasis cerebrales','BMV','En recaída cerebral distante después de la primera radiocirugía estereotáctica.',
 [n('lesiones','Metástasis nuevas acumuladas','lesiones',1,500,true),n('meses','Tiempo desde la primera radiocirugía','meses',0.1,600)],
 d=>v(12*d.lesiones/d.meses,'lesiones/año'),'Metástasis nuevas × 12 / meses transcurridos.','No incluir las lesiones iniciales ni progresión local. Los intervalos cortos amplifican el error.',[3,6],6);
reg(927,car,'adhere','Mortalidad hospitalaria en insuficiencia cardíaca aguda','ADHERE','Reproduce el árbol histórico del registro en adultos hospitalizados por descompensación.',[
 n('bun','Nitrógeno ureico','mg/dL',1,400),n('pas','Presión sistólica','mmHg',30,300),n('cr','Creatinina','mg/dL',0.1,35)],
 d=>v(d.bun<43?(d.pas<115?5.67:2.31):d.pas>=115?5.63:d.cr<2.75?13.23:19.76,'%',2,'Mortalidad observada en el grupo'),
 'Ramas por nitrógeno ureico ≥43 mg/dL y presión sistólica <115 mmHg. Si se cumplen ambas, dividir por creatinina ≥2,75 mg/dL.','Proporciones históricas por grupo. La mortalidad individual y local puede variar.',[43,114,2.75],19.76);
reg(412,car,'smith-cuatro','Elevación anterior sutil frente a repolarización precoz','Smith · 4 variables','Para especialistas ante duda específica entre oclusión anterior sutil y variante normal de repolarización.',[
 n('st','Elevación del segmento ST en V3 a 60 ms del punto J','mm',0,5),n('qt','QT corregido automático','ms',200,800),n('qrs','Amplitud total del QRS en V2','mm',0,80),n('r','Amplitud de R en V4','mm',0,80)],
 d=>v(1.062*d.st+.052*d.qt-.151*d.qrs-.268*d.r,'puntos',3),'1,062 × ST + 0,052 × QTc − 0,151 × QRS − 0,268 × R.','No aplicar en isquemia evidente, cambios recíprocos, ondas Q, distorsión terminal, hipertrofia o bloqueo de rama. No demorar reperfusión.',[1,400,10,10],17.672);

const asdas=['Dolor de espalda','Valoración global por el paciente','Dolor o inflamación periférica','Duración de rigidez matutina'].map((x,i)=>n('i'+i,x,'0 a 10',0,10));
const actividad='Cuantifica actividad de espondiloartritis axial con las cuatro valoraciones del paciente y un marcador inflamatorio.';
reg(937,reu,'asdas-pcr','Actividad de espondiloartritis axial con proteína C reactiva','ASDAS-PCR',actividad,[...asdas,n('p','Proteína C reactiva','mg/L',0,1000)],
 d=>v(.121*d.i0+.110*d.i1+.073*d.i2+.058*d.i3+.579*Math.log1p(Math.max(2,d.p)),'',2,'Actividad'),
 '0,121 × espalda + 0,110 × global + 0,073 × periférica + 0,058 × rigidez + 0,579 × ln(1 + PCR). Mínimo de PCR de 2 mg/L.',
 'Para PCR convencional indetectable usar 2 mg/L. Las valoraciones son escalas de 0 a 10, no minutos.',[0,0,0,0,1],.636096515);
reg(938,reu,'asdas-vsg','Actividad de espondiloartritis axial con velocidad de sedimentación','ASDAS-VSG',actividad,[...asdas,n('s','Velocidad de sedimentación','mm/h',0,250)],
 d=>v(.079*d.i0+.113*d.i1+.086*d.i2+.069*d.i3+.293*Math.sqrt(d.s),'',2,'Actividad'),
 '0,079 × espalda + 0,113 × global + 0,086 × periférica + 0,069 × rigidez + 0,293 × raíz de la velocidad de sedimentación.',
 'Variante para cuando no se disponga de proteína C reactiva. No intercambiar los dos marcadores.',[1,1,1,1,25],1.812);
reg(931,reu,'reactantes-edad','Límites orientativos de inflamación según edad','VSG · PCR','Contextualiza reactantes en adultos con artritis reumatoide.',[edad,mujer],
 d=>[v((d.edad+10*d.m)/2,'mm/h',1,'Velocidad de sedimentación'),v(d.edad/50+.6*d.m,'mg/dL',2,'Proteína C reactiva')],
 'Velocidad de sedimentación = (edad + 10 en mujeres) / 2. Proteína C reactiva = edad / 50 + 0,6 en mujeres.',
 'Límites empíricos, no sustituyen el intervalo del laboratorio. La proteína se expresa en mg/dL.',[70,1],40);
reg(396,reu,'osiris','Cribado de osteoporosis posmenopáusica','OSIRIS','Ayuda a priorizar evaluación densitométrica en mujeres posmenopáusicas.',[edad,kg,bin('e','Uso actual de estrógenos'),bin('f','Fractura previa por bajo impacto')],
 d=>v(.2*(d.kg-d.edad)+2*d.e-2*d.f,'puntos',1),'0,2 × (peso en kg − edad) + 2 por estrógenos actuales − 2 por fractura de bajo impacto.','Una puntuación baja indica mayor riesgo. No estima directamente probabilidad de fractura.',[70,60,0,1],-4);
reg(735,urg,'choque-diastolico','Índice de choque diastólico','DSI','Relaciona taquicardia y presión diastólica en adultos con sospecha de sepsis.',[n('fc','Frecuencia cardíaca','lat/min',1,350),n('pad','Presión diastólica','mmHg',1,220)],
 d=>v(d.fc/d.pad),'Frecuencia cardíaca / presión arterial diastólica.','No diagnostica choque. Arritmias y fármacos pueden alterar la relación.',[120,50],2.4);
reg(255,ped,'balance-pediatrico','Balance hídrico y diuresis en pediatría','Ingresos y egresos','Cuantifica ingresos, pérdidas medidas y diuresis durante el mismo periodo.',[kg,n('h','Tiempo','h',.1,168),n('a','Ingresos','mL',0,100000),n('u','Orina','mL',0,100000),n('e','Otras pérdidas medidas','mL',0,100000)],
 d=>[v(d.a-d.u-d.e,'mL',1,'Balance'),v(d.u/d.kg/d.h,'mL/kg/h',2,'Diuresis'),...[[d.a,'Ingresos'],[d.u+d.e,'Egresos'],[d.a-d.u-d.e,'Balance']].flatMap(([x,t])=>[v(x/d.kg,'mL/kg',2,t),v(x/d.kg/d.h,'mL/kg/h',2,t+' por hora')])],
 'Balance = ingresos − orina − otras pérdidas. Dividir por peso y por duración para obtener tasas.','No incluye pérdidas insensibles. Evitar duplicar orina en otras pérdidas.',[10,8,600,160,40],400);
reg(417,nef,'proteina-dia','Excreción diaria aproximada de proteína urinaria','UPCR','Aproxima la pérdida de proteínas en adultos a partir de una muestra aislada.',[n('p','Proteína urinaria','mg/dL',0,30000),n('c','Creatinina urinaria','mg/dL',.1,1500)],
 d=>v(d.p/d.c,'g/día',2,'Aproximación con 1 g diario de creatinina'),'Proteína / creatinina en unidades iguales, multiplicado por una excreción de creatinina supuesta de 1 g/día.','Puede ser impreciso con masa muscular atípica o función renal inestable. No equivale a medición de 24 horas.',[75,50],1.5);
reg(757,'Cuidados intensivos','oxigenador','Transferencia de oxígeno a través de la membrana extracorpórea','ECMO','Evalúa la transferencia neta con gases pre y posmembrana simultáneos y flujo estable.',[
 n('q','Flujo sanguíneo','L/min',.01,15),n('hb','Hemoglobina','g/dL',1,30),n('s1','Saturación antes','%',0,100),n('s2','Saturación después','%',0,100),n('p1','Presión de oxígeno antes','mmHg',0,900),n('p2','Presión de oxígeno después','mmHg',0,900)],
 d=>v(10*d.q*(1.34*d.hb*(d.s2-d.s1)/100+.003*(d.p2-d.p1)),'mL O₂/min',1),'Flujo × 10 × diferencia de contenido de oxígeno (después − antes). Contenido = 1,34 × Hb × saturación/100 + 0,003 × presión.',
 'Usar muestras del circuito. Si es negativo, revisar muestras y dispositivo de inmediato. No mide por sí solo el aporte sistémico.',[4,10,70,100,40,240],184.8);
reg(714,dig,'fni','Índice de esteatohepatitis con fibrosis','FNI','Estima probabilidad según el modelo de esteatohepatitis fibrótica con marcadores metabólicos.',
 [n('ast','Aspartato aminotransferasa','U/L',1,10000),n('a','Hemoglobina glucosilada','%',2,25),n('h','Colesterol de alta densidad','mg/dL',1,300)],
 d=>v(1/(1+Math.exp(10.33-2.54*Math.log(d.ast)-3.86*Math.log(d.a)+1.66*Math.log(d.h))),'',3,'Índice de 0 a 1'),
 '1 / (1 + exp(−z)), con z = −10,33 + 2,54 ln(AST) + 3,86 ln(HbA1c) − 1,66 ln(HDL).','No confirma histología. Considera causas alternativas de elevación de transaminasas.',[40,6,50],.36864997093);
reg(780,dig,'clif-aclf','Pronóstico en falla hepática aguda sobre crónica','CLIF-C ACLF','Para pacientes con cirrosis y falla aguda sobre crónica definida según EASL-CLIF.',[edad,n('of','Disfunción orgánica CLIF-C OF','puntos',6,18,true),n('l','Leucocitos','×10⁹/L',.01,500)],
 d=>v(10*(.33*d.of+.04*d.edad+.63*Math.log(d.l)-2),'puntos',1),'10 × (0,33 × CLIF-C OF + 0,04 × edad + 0,63 × ln(leucocitos) − 2).','Requiere puntaje orgánico calculado previamente. No sustituir por SOFA ni aplicar en cirrosis estable.',[50,12,1],39.6);
reg(39,dig,'ukeld','Gravedad hepática según el modelo británico','UKELD','Calcula el índice en adultos con enfermedad hepática avanzada usando unidades internacionales.',
 [n('c','Creatinina','µmol/L',1,2500),n('b','Bilirrubina total','µmol/L',1,2000),n('i','Razón normalizada internacional','INR',.2,20),n('s','Sodio','mmol/L',90,190)],
 d=>v(1.485*Math.log(d.c)+3.13*Math.log(d.b)+5.395*Math.log(d.i)-81.565*Math.log(d.s)+435,'puntos',0),
 '1,485 ln(creatinina) + 3,13 ln(bilirrubina) + 5,395 ln(INR) − 81,565 ln(sodio) + 435.',
 'Ecuación sin topes administrativos. No determina elegibilidad para trasplante. No introducir mg/dL.',[90,30,1.2,135],53.21285266);
const hep=[n('cr','Creatinina','mg/dL',.05,40),n('bt','Bilirrubina total','mg/dL',.01,150),n('inr','Razón normalizada internacional','INR',.1,30),bin('dial','Dos o más diálisis o al menos 24 h de terapia continua en los últimos siete días')];
const sodio=n('na','Sodio','mmol/L',80,200);
const tope=(x,a,b)=>Math.min(b,Math.max(a,x));
const meldBase=d=>tope(Math.round(9.57*Math.log(d.dial?4:tope(d.cr,1,4))+3.78*Math.log(Math.max(d.bt,1))+11.2*Math.log(Math.max(d.inr,1))+6.43),6,40);
const metH='Base = 9,57 ln(creatinina) + 3,78 ln(bilirrubina) + 11,2 ln(INR) + 6,43. Mínimo de cada variable 1. Creatinina máxima 4 o fijada en 4 con diálisis indicada en el formulario. Redondeo al entero y límites 6 a 40.';
const noTrasplante='Solo comparación histórica. No usar para asignación actual de órganos, excepciones ni prioridad oficial.';
reg(443,dig,'meld-clasico','Gravedad hepática clásica sin sodio','MELD clásico','Reconstruye el índice convencional de tres variables en enfermedad hepática avanzada.',hep,d=>v(meldBase(d),'puntos',0),metH,noTrasplante,[1,1,1,0],6);
reg(442,dig,'meld-sodio-opt','Gravedad hepática ajustada por sodio para trasplante histórico','MELD-Na · OPTN 2016','Reproduce la variante histórica de asignación en adultos.',[...hep,sodio],
 d=>{const m=meldBase(d);return v(m<=11?m:Math.min(40,Math.round(m+(1.32-.033*m)*(137-tope(d.na,125,137)))),'puntos',0)},
 metH+' Si la base supera 11, sumar (1,32 − 0,033 × base) × (137 − sodio limitado a 125–137). Máximo 40.',noTrasplante,[1,1,1,0,125],6);
reg(444,dig,'meld-biggins','Gravedad hepática con corrección de sodio de Biggins','MELD-Na · Biggins','Valora el efecto de la hiponatremia con la fórmula histórica original de sodio.',[...hep,sodio],
 d=>v(meldBase(d)+1.59*(135-tope(d.na,120,135)),'puntos',1),metH+' Sumar 1,59 × (135 − sodio limitado a 120–135), sin truncar la suma final.',noTrasplante,[1,1,1,0,130],13.95);
reg(461,hem,'mipi','Pronóstico del linfoma de células del manto','MIPI continuo','Para adultos con linfoma del manto avanzado al diagnóstico.',[edad,bin('ecog','Estado funcional ECOG >1'),n('ldh','Lactato deshidrogenasa dividida por el límite superior normal','razón',.01,100),n('leu','Leucocitos','células/µL',1,1000000,true)],
 d=>{const p=.03535*d.edad+.6978*d.ecog+1.367*Math.log10(d.ldh)+.9393*Math.log10(d.leu);return [v(p,'puntos',3),v(p<5.7?'Bajo':p<6.2?'Intermedio':'Alto','',0,'Riesgo')]},
 '0,03535 × edad + 0,6978 si ECOG >1 + 1,367 log₁₀(LDH relativa) + 0,9393 log₁₀(leucocitos/µL). Cortes 5,7 y 6,2.','No incluye Ki-67. Para convertir ×10⁹/L a células/µL multiplicar por mil.',[60,0,1,10000],5.8782);
reg(429,hem,'mysec','Pronóstico de mielofibrosis secundaria','MYSEC-PM','Tras policitemia vera o trombocitemia esencial. Usar valores al diagnóstico de mielofibrosis.',[edad,bin('h','Hemoglobina <11 g/dL'),bin('b','Blastos circulantes ≥3 %'),bin('c','Ausencia confirmada de mutación CALR'),bin('p','Plaquetas <150 ×10⁹/L'),bin('s','Síntomas constitucionales')],
 d=>{const x=.15*d.edad+2*(d.h+d.b+d.c)+d.p+d.s;return [v(x,'puntos'),v(x<11?'Bajo':x<14?'Intermedio 1':x<16?'Intermedio 2':'Alto','',0,'Riesgo')]},
 '0,15 × edad. Sumar 2 por anemia, blastos o ausencia de mutación CALR y 1 por trombocitopenia o síntomas. Cortes 11, 14 y 16.','No aplicar a mielofibrosis primaria ni sin resultado molecular.',[60,1,0,1,0,1],14);
reg(749,hem,'dipss','Pronóstico dinámico de mielofibrosis primaria','DIPSS · DIPSS Plus','Reevalúa el riesgo durante el seguimiento. Añade Plus cuando se conocen citogenética y factores adicionales.',[edad,bin('l','Leucocitos >25 ×10⁹/L'),bin('h','Hemoglobina <10 g/dL'),bin('b','Blastos circulantes ≥1 %'),bin('s','Síntomas constitucionales'),opcion('plus','Factores Plus presentes entre cariotipo desfavorable, dependencia transfusional y plaquetas <100 ×10⁹/L',['Datos incompletos, solo índice básico','Ninguno','Uno','Dos','Tres'])],
 d=>{const x=Number(d.edad>65)+d.l+2*d.h+d.b+d.s;const y=x===0?0:x<=2?1:x<=4?2:3;
 const cat=['Bajo','Intermedio 1','Intermedio 2','Alto'];const r=[v(x,'de 6',0,'DIPSS'),v(cat[y],'',0,'Riesgo básico')];if(d.plus){const z=y+d.plus-1;r.push(v(z,'de 6',0,'DIPSS Plus'),v(cat[z<=1?z:z<=3?2:3],'',0,'Riesgo ampliado'))}return r},
 'Edad >65, leucocitosis, blastos y síntomas suman 1 cada uno. Anemia suma 2. Convertir 0, 1–2, 3–4 y 5–6 a 0, 1, 2 y 3 antes de sumar los factores Plus.','Usar la clasificación citogenética específica de DIPSS Plus.',[66,1,1,0,0,2],4);

function derma(k,id,titulo,sigla,signos,ejemplo,resultado,infantil){
 const zonas=['Cabeza y cuello','Brazos y manos','Tronco','Piernas y pies'];
 const campos=infantil?[bin('menor','Edad inferior a 8 años')]:[];
 for(const [i,zona] of zonas.entries()){
  campos.push(opcion('area'+i,zona+' · superficie afectada',['Sin lesiones','>0 a <10 %','10 a <30 %','30 a <50 %','50 a <70 %','70 a <90 %','90 a 100 %']));
  signos.forEach((s,j)=>campos.push(opcion('s'+i+'v'+j,zona+' · '+s,infantil?['Ausente','Leve','Moderada','Grave']:['Ausente','Leve','Moderada','Intensa','Muy intensa'])));
 }
 reg(k,der,id,titulo,sigla,'Cuantifica extensión e intensidad por regiones para comparar evaluaciones sucesivas.',campos,d=>{
   const pesos=d.menor?[.2,.2,.3,.3]:[.1,.2,.3,.4];
   const partes=zonas.map((zona,i)=>{
    const s=signos.reduce((a,_,j)=>a+d['s'+i+'v'+j],0);
    exigir(d['area'+i]||!s,'Una región sin lesiones no puede tener signos positivos.','area'+i);
    return pesos[i]*s*d['area'+i];
   });
   return [v(partes.reduce((a,b)=>a+b,0),'de 72',1),...partes.map((x,i)=>v(x,'puntos',1,zonas[i]))];
 },'En cada región, multiplicar extensión (0 a 6) por suma de intensidades y peso regional. Cabeza, brazos, tronco y piernas pesan 10, 20, 30 y 40 %.'+(infantil?' Antes de los 8 años, 20, 20, 30 y 30 %.':''),
 'Usar superficie relativa de cada región. Evaluación profesional con grados enteros.',ejemplo,resultado);
}
derma(216,'pasi','Extensión y gravedad de psoriasis','PASI',['eritema','induración','descamación'],[2,2,1,2,...Array(12).fill(0)],1,false);
derma(766,'easi','Extensión y gravedad del eccema atópico','EASI',['eritema','engrosamiento o pápulas','excoriación','liquenificación'],[1,2,2,1,2,0,...Array(15).fill(0)],2,true);
reg(411,urg,'stumbl','Complicaciones del trauma torácico cerrado','STUMBL · Battle','En adultos con lesión de pared torácica tras trauma cerrado.',[edad,n('r','Costillas fracturadas','número',0,24,true),bin('a','Anticoagulación previa'),bin('p','Enfermedad pulmonar crónica'),n('s','Saturación en aire ambiente','%',70,100,true)],
 d=>v(Math.floor(d.edad/10)+3*d.r+4*d.a+5*d.p+2*Math.floor((99-Math.min(99,d.s))/5),'puntos',0),
 'Un punto por década cumplida, 3 por costilla, 4 por anticoagulación y 5 por enfermedad pulmonar. Desde 94 % sumar 2 por cada banda de 5 puntos de saturación.','Bandas de saturación entre 70 y 100 %. No retirar oxígeno para puntuar.',[63,3,1,0,94],21);
reg(447,urg,'mess','Gravedad de lesión de extremidad inferior','MESS','Organiza la evaluación de trauma grave de extremidad inferior con posible isquemia.',[
 opcion('energia','Energía y partes blandas',['Baja, fractura simple','Media, fractura abierta o múltiple','Alta, aplastamiento o proyectil de alta energía','Muy alta, avulsión extensa o contaminación importante']),
 opcion('isq','Perfusión',['Conservada','Pulsos disminuidos con perfusión conservada','Sin pulso, parestesias y relleno lento','Extremidad fría, paralizada e insensible']),bin('tiempo','Isquemia mayor de seis horas'),opcion('shock','Circulación',['Sistólica >90 mmHg sin choque','Hipotensión transitoria','Hipotensión persistente']),n('a','Edad','años',0,120,true)],
 d=>{exigir(!d.tiempo||d.isq>0,'Revisa la coherencia entre perfusión y duración.','tiempo');return v(1+d.energia+d.isq*(1+d.tiempo)+d.shock+(d.a<30?0:d.a<=50?1:2),'puntos',0)},
 'Energía de 1 a 4, perfusión de 0 a 3 duplicada si isquemia >6 h, choque de 0 a 2 y edad de 0 a 2 con límites 30 y 50 años.','Nunca usar de forma aislada para decidir amputación. Valoración vascular y traumatológica urgente.',[1,2,1,1,35],8);
reg(859,pul,'bap','Pronóstico inicial de exacerbación pulmonar obstructiva','BAP-65','Usar los peores valores del primer día en mayores de 40 años con exacerbación de enfermedad pulmonar obstructiva crónica.',
 [n('a','Edad','años',41,120,true),bin('b','Nitrógeno ureico ≥25 mg/dL'),bin('m','Glasgow <14, desorientación, estupor o coma'),bin('p','Pulso ≥109/min')],
 d=>{const s=d.b+d.m+d.p;return v(s?['','III','IV','V'][s]:d.a>=65?'II':'I','',0,'Clase')},
 'Uno, dos o tres hallazgos distintos de edad indican clases III, IV o V. Sin ellos, clase I antes de los 65 o II desde los 65.',
 'Se usa la variante con corte inclusivo de edad en 65 años. '+alerta,[68,1,0,1],'IV');
reg(439,car,'mehran','Riesgo renal tras intervención coronaria percutánea','Mehran original','Pondera factores clínicos y volumen total de contraste después de intervención coronaria.',
 [bin('h','Hipotensión sostenida con soporte'),bin('b','Balón intraaórtico'),bin('c','Insuficiencia cardíaca avanzada o edema pulmonar'),bin('a','Edad >75 años'),bin('an','Hematocrito <39 % en hombres o <36 % en mujeres'),bin('d','Diabetes'),n('vol','Volumen de contraste','mL',1,2000),n('g','Filtrado glomerular basal','mL/min/1,73 m²',1,250)],
 d=>v(5*(d.h+d.b+d.c)+4*d.a+3*(d.an+d.d)+d.vol/100+(d.g<20?6:d.g<40?4:d.g<60?2:0),'puntos'),
 'Hipotensión, balón y falla cardíaca suman 5 cada uno. Edad suma 4, anemia y diabetes 3 cada una. Volumen/100 sin redondear. Filtrado <20 suma 6, 20 a <40 suma 4, 40 a <60 suma 2.',
 'Versión con filtrado glomerular. No sumar creatinina aparte. No aplicar en diálisis crónica.',[0,0,1,0,1,0,200,45],12);
suma(337,pul,'piro-neumonia','Mortalidad en neumonía comunitaria en cuidados intensivos','PIRO','Estratifica adultos ingresados en cuidados intensivos por neumonía adquirida en la comunidad.',[
 si('Enfermedad pulmonar obstructiva crónica o inmunosupresión'),si('Edad >70 años'),si('Bacteriemia'),si('Opacidades multilobares'),si('Choque'),si('Hipoxemia grave'),si('Falla renal aguda'),si('Síndrome de dificultad respiratoria aguda')],[1,0,0,1,1,1,0,0],4,'Confirmar las definiciones clínicas del estudio. No imputar cultivos pendientes como negativos.');
suma(977,neu,'dos-helps','Riesgo de crisis según electroencefalografía continua','2HELPS2B','Valora el riesgo tras la primera hora de monitorización en pacientes agudos.',[
 si('Descargas rítmicas breves potencialmente ictales',2),si('Descargas periódicas lateralizadas, bilaterales independientes o delta rítmica lateralizada'),si('Crisis previa'),si('Descargas epileptiformes esporádicas'),si('Patrón periódico o rítmico >2 Hz'),si('Características adicionales rápidas, agudas o rítmicas superpuestas')],[0,1,1,0,1,0],3,'Requiere interpretación neurofisiológica con terminología estandarizada. No decide por sí solo la duración de monitorización.');
suma(817,'Endocrinología','tormenta-tiroidea','Sospecha de tormenta tiroidea','Burch y Wartofsky','Pondera la descompensación sistémica en pacientes con tirotoxicosis.',[
 op('Temperatura en grados Fahrenheit','<99|99 a <100|100 a <101|101 a <102|102 a <103|103 a <104|≥104',[0,5,10,15,20,25,30]),
 op('Pulso/min','<90|90 a 109|110 a 119|120 a 129|130 a 139|≥140',[0,5,10,15,20,25]),
 op('Alteración central','Ausente|Agitación|Delirio, psicosis o letargo intenso|Convulsión o coma',[0,10,20,30]),
 op('Manifestaciones digestivas','Ausentes|Náuseas, diarrea, vómitos o dolor abdominal|Ictericia sin otra explicación',[0,10,20]),
 op('Falla cardíaca','Ausente|Edema periférico|Estertores basales|Edema pulmonar',[0,5,10,15]),si('Fibrilación auricular',10),si('Precipitante identificado',10)],[2,3,1,1,0,0,1],55,
 'Temperatura en °F = °C × 1,8 + 32. La sospecha exige atención inmediata incluso con puntaje bajo.',s=>s>=45?'Muy sugestivo':s>=25?'Compatible con crisis inminente':'Menos sugestivo');
reg(939,neu,'aspectos','Cambios isquémicos tempranos en territorio cerebral medio','ASPECTS','Cuantifica afectación temprana unilateral en tomografía cerebral sin contraste.',
 ['Núcleo caudado','Núcleo lenticular','Cápsula interna','Ínsula','M1 anterior ganglionar','M2 lateral ganglionar','M3 posterior ganglionar','M4 anterior supraganglionar','M5 lateral supraganglionar','M6 posterior supraganglionar'].map((t,i)=>bin('r'+i,t+' con cambio agudo')),
 d=>v(10-Object.values(d).reduce((a,b)=>a+b,0),'de 10',0),'Restar un punto por cada región afectada en el hemisferio evaluado.','Requiere interpretación radiológica experta. No aplicar a circulación posterior ni usar como única decisión terapéutica.',[1,0,0,1,0,0,0,0,0,0],8);
reg(421,car,'medped','Umbrales familiares de colesterol según parentesco','MEDPED de Estados Unidos','Compara colesterol total o LDL sin tratamiento con el umbral de edad y parentesco de un caso confirmado.',[
 n('a','Edad','años',1,120,true),opcion('p','Familiar afectado más cercano',['Primer grado','Segundo grado','Tercer grado','Sin familiar conocido']),opcion('t','Prueba',['Colesterol total','Colesterol LDL']),n('x','Concentración','mg/dL',1,1500)],
 d=>{const i=d.a<20?0:d.a<30?1:d.a<40?2:3;
 const t=[[[220,230,240,270],[240,250,260,290],[270,280,290,340],[290,300,310,360]],[[155,165,170,200],[170,180,185,220],[190,200,210,240],[205,215,225,260]]][d.t][i][d.p];
 return [v(t,'mg/dL',0,'Umbral'),v(d.x>=t?'Alcanza el umbral':'Inferior al umbral')]},
 'Tabla estadounidense con cortes de edad en 20, 30 y 40 años. Se usa el parentesco confirmado más cercano.','No confirma una variante genética ni excluye enfermedad si no se alcanza el umbral.',[30,1,1,210],200);
reg(107,car,'simon-broome','Criterios británicos de hipercolesterolemia familiar','Simon Broome','Combina colesterol, antecedentes y hallazgos clínicos para clasificar sospecha familiar.',
 [bin('menor','Edad menor de 16 años'),n('ct','Colesterol total','mg/dL',1,1500),n('ldl','Colesterol LDL','mg/dL',1,1400),bin('x','Xantomas tendinosos personales o en familiar de primer o segundo grado'),bin('g','Variante genética causal demostrada'),bin('i','Infarto antes de 60 años en primer grado o antes de 50 en segundo grado'),bin('f','Colesterol total familiar elevado según criterios de la fuente')],
 d=>{exigir(d.ldl<=d.ct,'El LDL no puede superar el colesterol total.','ldl');const alto=d.ct>(d.menor?260:290)||d.ldl>(d.menor?155:190);return v(!alto?'No alcanza el umbral lipídico':d.x||d.g?'Definida':d.i||d.f?'Posible':'Datos insuficientes para clasificar')},
 'Mayores o iguales a 16 años, total >290 o LDL >190 mg/dL. Menores, total >260 o LDL >155. Con umbral lipídico, xantomas o genética dan categoría definida y antecedente familiar compatible da posible.',
 'Preferir valores previos al tratamiento. Verificar umbral familiar según edad y grado de parentesco. Una variante patogénica exige valoración incluso con lípidos bajos.',[0,300,210,1,0,0,0],'Definida');
reg(896,hem,'binet','Estadio clínico de leucemia linfocítica crónica','Binet','Estadifica según hemograma y número de áreas linfoides agrandadas.',[
 n('hb','Hemoglobina','g/dL',1,25),n('p','Plaquetas','×10⁹/L',0,2000),...['Cervical','Axilar','Inguinal','Bazo','Hígado'].map((x,i)=>bin('q'+i,x+' aumentado'))],
 d=>v(d.hb<10||d.p<100?'C':d.q0+d.q1+d.q2+d.q3+d.q4>=3?'B':'A','',0,'Estadio'),
 'Hemoglobina <10 o plaquetas <100 clasifican C. Sin estos hallazgos, tres o más áreas clasifican B y menos de tres A.','La afectación bilateral de una región cuenta una vez. Evaluar la causa de las citopenias.',[11,150,1,1,0,1,0],'B');
reg(917,onc,'damico','Riesgo de recaída del cáncer de próstata localizado','D’Amico','Agrupa tumores clínicamente localizados antes del tratamiento definitivo.',[
 opcion('t','Estadio clínico',['T1 a T2a','T2b','T2c']),n('g','Suma de Gleason','puntos',2,10,true),n('p','Antígeno prostático específico','ng/mL',0,5000)],
 d=>v(d.t===2||d.g>=8||d.p>20?'Alto':d.t===1||d.g===7||d.p>=10?'Intermedio':'Bajo'),
 'Alto con T2c, Gleason ≥8 o antígeno >20. Intermedio con T2b, Gleason 7 o antígeno entre 10 y 20 si no hay criterio alto. Resto bajo.',
 'Solo T1 a T2 sin diseminación conocida. No usar para estadificación patológica.',[0,6,10],'Intermedio');
reg(436,nef,'mdrd','Filtrado glomerular por la ecuación histórica de dieta y enfermedad renal','MDRD-IDMS','Permite revisar resultados históricos de laboratorio en adultos con creatinina estable.',[edad,mujer,n('c','Creatinina sérica estandarizada','mg/dL',.1,40)],
 d=>v(175*d.c**-1.154*d.edad**-.203*(d.m ? .742 : 1),'mL/min/1,73 m²',1),
 '175 × creatinina elevada a −1,154 × edad elevada a −0,203. Multiplicar por 0,742 en mujeres. Sin factor racial.',
 'Versión histórica sin multiplicador racial. Para evaluación actual preferir ecuaciones validadas sin raza. No usar en lesión renal aguda ni embarazo.',[50,0,1],79.094655318);
reg(385,urg,'parkland','Volumen teórico inicial en quemaduras extensas','Parkland clásico','Compara la fórmula clásica de 24 horas en adultos con quemaduras térmicas de espesor parcial o completo de al menos 20 %.',[
 n('k','Peso','kg',25,300),n('sc','Superficie corporal quemada sin eritema superficial','%',20,100)],
 d=>[v(4*d.k*d.sc,'mL',0,'Volumen clásico en 24 h'),v(2*d.k*d.sc,'mL',0,'Fracción de las primeras 8 h'),v(2*d.k*d.sc,'mL',0,'Fracción de las siguientes 16 h')],
 'Modelo clásico de 4 mL × kg × porcentaje entero. Mitad en cada intervalo contado desde la lesión.',
 'Solo referencia histórica. La guía de la American Burn Association para adultos con ≥20 % propone iniciar con 2 mL/kg/% para reducir sobrecarga. No usar el volumen clásico como orden. Revisar líquidos previos, diuresis y protocolo de quemados.',[70,30],8400);
