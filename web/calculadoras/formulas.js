import {grupo, numero as n, sexo, talla, na, serie, binario as b, edad, fc, pas, cr, alb, glu, plaq, peso, valor as v, exigir, puntos} from './motor.js';

const hem=grupo('Hematología'),onc=grupo('Oncología'),renal=grupo('Nefrología'),gi=grupo('Gastroenterología');
const endo=grupo('Endocrinología'),liq=grupo('Electrolitos y gases');
const bun=n('bun','Nitrógeno ureico sérico','mg/dL',0,600);
const imc=n('imc','Índice de masa corporal','kg/m²',8,120);
const ast=n('ast','Aspartato aminotransferasa','U/L',1,50000);
const alt=n('alt','Alanina aminotransferasa','U/L',1,50000);
const bazo=n('bazo','Bazo palpable bajo el reborde costal','cm',0,50);
const pre='Usa datos al diagnóstico de leucemia mieloide crónica en fase crónica, antes del tratamiento.';
const mg=n('beta','Beta-2 microglobulina','mg/L',0.01,200);
const estadio=d=>d.beta>=5.5?3:d.beta<3.5&&d.alb>=3.5?1:2;
const etapa=x=>v(['','I','II','III'][x],'',0,'Estadio');
hem('iss-mieloma','Estadio internacional del mieloma múltiple','ISS','Estadifica el mieloma múltiple sintomático recién diagnosticado.',
  [mg,alb],d=>etapa(estadio(d)),
  'I si beta-2 microglobulina <3,5 y albúmina ≥3,5. III si beta-2 microglobulina ≥5,5. II en los demás casos.',
  'No sirve para diagnosticar mieloma. La función renal influye en la beta-2 microglobulina.','f283 f177',[3,3.5],'I');
hem('r-iss','Estadio internacional revisado del mieloma múltiple','R-ISS','Combina el estadio basal con citogenética y lactato deshidrogenasa al diagnóstico.',
  [mg,alb,b('riesgo','Citogenética de alto riesgo por FISH con del(17p), t(4,14) o t(14,16)'),b('ldh','Lactato deshidrogenasa por encima del límite normal')],
  d=>etapa(estadio(d)===1&&!d.riesgo&&!d.ldh?1:estadio(d)===3&&(d.riesgo||d.ldh)?3:2),
  'I si ISS I, sin anomalías de alto riesgo y con enzima normal. III si ISS III y citogenética adversa o enzima elevada. II en el resto.',
  'Requiere ambos resultados. Una prueba citogenética ausente no equivale a riesgo estándar.','f283 f177',[5.5,3,0,1],'III');
hem('sokal','Pronóstico clásico de leucemia mieloide crónica','Sokal',pre,
  [edad,bazo,plaq,n('bl','Blastos en sangre periférica','%',0,100)],
  d=>v(Math.exp(.0116*(d.edad-43.4)+.0345*(d.bazo-7.51)+.188*((d.plaq/700)**2-.563)+.0887*(d.bl-2.1)),'',3),
  'Exponencial de 0,0116 × (edad − 43,4) + 0,0345 × (bazo − 7,51) + 0,188 × [(plaquetas / 700)² − 0,563] + 0,0887 × (blastos − 2,1).',
  'Modelo histórico. Usar palpación clínica y no longitud esplénica por ecografía.','f71c',[50,5,700,2],1.065294195);
hem('eutos','Respuesta citogenética en leucemia mieloide crónica','EUTOS','Estima el riesgo de no alcanzar respuesta citogenética completa a 18 meses con imatinib.',
  [bazo,n('bas','Basófilos en sangre periférica','%',0,100)],d=>v(7*d.bas+4*d.bazo,'puntos'),
  'Siete veces el porcentaje de basófilos más cuatro veces la medida palpable del bazo. Más de 87 indica riesgo alto.',pre,'f719b',[5,10],90);
onc('nodulo','Probabilidad de malignidad de un nódulo pulmonar solitario','Modelo de Mayo','Evalúa un nódulo pulmonar indeterminado no calcificado de 4 a 30 mm en adultos.',
  [edad,b('tab','Tabaquismo actual o previo'),b('ca','Cáncer extratorácico diagnosticado hace más de cinco años'),n('mm','Diámetro del nódulo','mm',4,30),b('esp','Bordes espiculados'),b('sup','Ubicación en lóbulo superior')],
  d=>v(100/(1+Math.exp(6.8272-.0391*d.edad-.7917*d.tab-1.3388*d.ca-.1274*d.mm-1.0407*d.esp-.7838*d.sup)),'%',1),
  '100 / (1 + exp(−x)). x = −6,8272 + 0,0391 × edad + 0,7917 × tabaquismo + 1,3388 × cáncer remoto + 0,1274 × diámetro + 1,0407 × espiculación + 0,7838 × lóbulo superior. Sí equivale a uno.',
  'Evitar si hay antecedente de cáncer pulmonar o cáncer extratorácico en los últimos cinco años. No equivale a un diagnóstico histológico.','f72',[60,1,0,10,1,0],20.18454411);
onc('radiobiologia','Dosis biológica efectiva y equivalente en radioterapia','BED · EQD2','Compara esquemas de fraccionamiento uniforme mediante el modelo lineal cuadrático.',
  [n('n','Fracciones','',1,200,true),n('d','Dosis por fracción','Gy',0.01,50),n('r','Relación alfa/beta del tejido','Gy',0.1,100)],
  d=>{const bed=d.n*d.d*(1+d.d/d.r);return [v(bed,'Gy',2,'Dosis biológica efectiva'),v(bed/(1+2/d.r),'Gy',2,'Equivalente en fracciones de 2 Gy')]},
  'BED = n × d × (1 + d / (α/β)). EQD2 = BED / (1 + 2 / (α/β)).',
  'No incorpora repoblación ni reparación incompleta. Incertidumbre a dosis altas por fracción. No usar como prescripción.','f226',[25,2,10],60);
grupo('Urología')('prostata','Volumen prostático y densidad del antígeno prostático','PSA','Estima volumen por tres diámetros ortogonales y calcula densidad del antígeno prostático específico.',
  [n('a','Diámetro anteroposterior','cm',0.1,25),n('t','Diámetro transversal','cm',0.1,25),n('l','Diámetro longitudinal','cm',0.1,25),n('psa','Antígeno prostático específico total','ng/mL',0,100000)],
  d=>{const ml=d.a*d.t*d.l*Math.PI/6;return [v(ml,'mL',2,'Volumen estimado'),v(d.psa/ml,'ng/mL²',4,'Densidad')]},
  'Volumen elipsoidal = π / 6 × tres diámetros en centímetros. Densidad = antígeno total / volumen.',
  'La aproximación pierde precisión en próstatas irregulares. No determina por sí sola la necesidad de biopsia.','f211',[3,4,5,4],31.41592654);
gi('brecha-fecal','Brecha osmótica fecal','', 'Orienta el mecanismo de la diarrea acuosa con electrolitos en heces líquidas.',
  [n('na','Sodio fecal','mmol/L',0,250),n('k','Potasio fecal','mmol/L',0,250)],d=>v(290-2*(d.na+d.k),'mOsm/kg'),
  '290 − 2 × (sodio fecal + potasio fecal).','Presupone osmolalidad fecal de 290. Evitar muestras contaminadas por orina o agua.','f409',[40,30],150);
gi('fibrosis-metabolica','Fibrosis en enfermedad por hígado graso no alcohólico','NFS','Estima riesgo de fibrosis avanzada en adultos con esteatosis metabólica.',
  [edad,imc,b('dm','Glucemia basal alterada o diabetes'),ast,alt,plaq,alb],
  d=>v(-1.675+.037*d.edad+.094*d.imc+1.13*d.dm+.99*d.ast/d.alt-.013*d.plaq-.66*d.alb,'',3),
  '−1,675 + 0,037 × edad + 0,094 × índice de masa corporal + 1,13 si hay disglucemia + 0,99 × AST/ALT − 0,013 × plaquetas − 0,66 × albúmina.',
  'No establece estadio histológico. Edad y diabetes modifican el desempeño. Evitar durante hepatitis aguda.','f434',[50,25,0,30,30,200,4],-1.725);
gi('bard','Valoración simplificada de fibrosis por esteatosis hepática','BARD','Estima riesgo de fibrosis avanzada con antropometría, transaminasas y diabetes.',
  [imc,ast,alt,b('dm','Diabetes tipo 2')],d=>puntos(Number(d.imc>=28)+2*(d.ast/d.alt>=.8)+d.dm,4),
  'Índice de masa corporal ≥28 suma uno. AST/ALT ≥0,8 suma dos. Diabetes suma uno.',
  'Validada en enfermedad por hígado graso no alcohólico. No confirma fibrosis.','f860d',[28,32,40,1],4);
endo('mets-ir','Resistencia a la insulina por perfil metabólico','METS-IR','Estima un índice indirecto de resistencia insulínica en adultos con laboratorio en ayunas.',
  [imc,{...glu,nombre:'Glucosa en ayunas'},n('tg','Triglicéridos en ayunas','mg/dL',1,10000),n('hdl','Colesterol de alta densidad','mg/dL',2,400)],
  d=>v(Math.log(2*d.glu+d.tg)*d.imc/Math.log(d.hdl)),
  'ln(2 × glucosa + triglicéridos) × índice de masa corporal / ln(HDL).',
  'Índice indirecto sin umbral diagnóstico universal. No sustituye criterios de diabetes.','f451',[25,100,100,50],36.45033827);
endo('beam','Cambio de glucemia entre la noche y el desayuno','BeAM','Compara glucemias en diabetes tipo 2 bajo tratamiento con insulina basal.',
  [n('noche','Glucemia al acostarse','mg/dL',1,2000),n('dia','Glucemia en ayunas al despertar','mg/dL',1,2000)],
  d=>v(d.noche-d.dia,'mg/dL'),'Glucemia al acostarse menos la glucemia en ayunas de la mañana siguiente.',
  'No determina dosis. Valora ingesta nocturna, hipoglucemia y el patrón de varios días.','f888',[165,120],45);
endo('ost','Riesgo de baja densidad mineral ósea','OST','Orienta el cribado de osteoporosis en mujeres posmenopáusicas según edad y peso.',
  [edad,peso],d=>[v((d.peso-d.edad)/5,'puntos',2,'Valor continuo'),v(Math.trunc((d.peso-d.edad)/5),'puntos',0,'Valor truncado')],'0,2 × (peso en kg − edad en años). Se incluye la variante truncada hacia cero.',
  'Desarrollado en mujeres asiáticas. No mide riesgo absoluto de fractura ni sustituye densitometría.','f397 f397b',[65,55],-2);
renal('bun-cr','Relación entre nitrógeno ureico y creatinina','BUN/Cr','Compara concentraciones simultáneas para complementar la evaluación de azotemia.',
  [bun,cr],d=>v(d.bun/d.cr),'Nitrógeno ureico / creatinina, ambos en mg/dL.',
  'No introducir urea total. Sangrado digestivo, catabolismo y masa muscular alteran la relación.','f816d',[24,1.2],20);
renal('ktv','Adecuación de hemodiálisis de compartimento único','spKt/V','Evalúa una sesión de hemodiálisis intermitente mediante Daugirdas de segunda generación.',
  [{...bun,nombre:'Nitrógeno ureico antes de diálisis',min:0.1},n('post','Nitrógeno ureico después de diálisis','mg/dL',0.1,600),n('t','Duración','h',0.1,12),n('uf','Ultrafiltración neta','L',0,20),{...peso,nombre:'Peso posdiálisis'}],
  d=>{const r=d.post/d.bun;exigir(r<=1&&r>.008*d.t,'Revisa las muestras y el tiempo de diálisis.','post');return v(-Math.log(r-.008*d.t)+(4-3.5*r)*d.uf/d.peso,'',3)},
  'R = nitrógeno ureico posterior / previo. −ln(R − 0,008 × horas) + (4 − 3,5 × R) × ultrafiltración / peso.',
  'Depende del protocolo de toma de muestras. No aplicar en diálisis peritoneal o terapia continua.','f496',[100,30,4,2,70],1.40105401);
liq('calcio','Calcio total ajustado por albúmina','', 'Calcula la aproximación convencional cuando se dispone de calcio total y albúmina simultáneos.',
  [n('ca','Calcio total','mg/dL',0.5,30),alb],d=>v(d.ca+.8*(4-d.alb),'mg/dL'),
  'Calcio total + 0,8 × (4 − albúmina en g/dL).',
  'Puede clasificar mal, especialmente en hipoalbuminemia, insuficiencia renal y enfermedad crítica. No estima calcio ionizado. Si es decisivo, medirlo directamente.','f823',[8,3],8.8);
liq('balance','Balance de líquidos','', 'Compara el volumen total administrado y eliminado durante el mismo intervalo.',
  [n('in','Ingresos totales','mL',0,100000),n('out','Egresos totales','mL',0,100000)],
  d=>v(d.in-d.out,'mL'),'Ingresos menos egresos. El signo positivo indica mayor ingreso.',
  'Solo incluye volúmenes registrados. No presupone pérdidas insensibles ni determina volemia.','f881b',[2300,2550],-250);
liq('goteo','Velocidad de goteo intravenoso','', 'Convierte un volumen y duración ya prescritos en flujo y gotas por minuto para un equipo por gravedad.',
  [n('ml','Volumen total','mL',0.1,50000),n('min','Duración total','min',1,10080),n('factor','Factor impreso en el equipo','gotas/mL',1,100,true)],
  d=>[v(d.ml*d.factor/d.min,'gotas/min',2,'Goteo teórico'),v(60*d.ml/d.min,'mL/h',2,'Flujo')],
  'Gotas/min = volumen × factor de goteo / minutos. Flujo horario = 60 × volumen / minutos.',
  'Revisa el equipo y la prescripción. Un goteo fraccionario no es programable por gravedad. No sustituye una bomba de precisión.','f576',[500,240,20],41.66666667);
grupo('Pediatría')('aporte-glucosa','Aporte intravenoso de glucosa neonatal','GIR','Cuantifica el aporte de una infusión de glucosa ya indicada en el recién nacido.',
  [n('c','Concentración final de glucosa','% p/v',0.01,50),n('ml','Flujo','mL/h',0.01,500),n('kg','Peso','kg',0.2,10)],
  d=>v(d.c*d.ml/(6*d.kg),'mg/kg/min'),'Porcentaje de glucosa × mL/h / (6 × kg).',
  'Solo una infusión. Verifica concentración final, peso, otras fuentes y bomba. No recomienda dosis ni vía.','f660',[12,18.75,4.5],8.33333333);
grupo('Neurología')('perfusion-cerebral','Presión de perfusión cerebral','PPC · CPP','Calcula el gradiente en pacientes con monitorización arterial e intracraneal.',
  [n('pam','Presión arterial media','mmHg',1,300),n('pic','Presión intracraneal','mmHg',-30,250)],
  d=>v(d.pam-d.pic,'mmHg'),'Presión arterial media menos presión intracraneal.',
  'Comprueba referencias de altura y simultaneidad. Presiones venosas altas limitan la estimación.','f791',[90,20],70);
grupo('Cardiología')('indice-timi','Índice hemodinámico de riesgo en infarto','TIMI Risk Index','Estima riesgo inicial en infarto con elevación del segmento ST mediante edad y constantes.',
  [edad,fc,pas],d=>v(d.fc*(d.edad/10)**2/d.pas),'Frecuencia cardiaca × (edad / 10)² / presión sistólica.',
  'Es un índice continuo, no un porcentaje. No demorar la reperfusión para calcularlo.','f50',[60,80,120],24);
grupo('Urgencias')('years','Evaluación de embolia pulmonar con dímero D','YEARS','Contrasta el dímero D con el umbral adaptado a la probabilidad clínica en adultos estables no gestantes.',
  [b('tvp','Signos clínicos de trombosis venosa profunda'),b('hem','Hemoptisis'),b('pe','Embolia pulmonar como diagnóstico más probable'),n('dd','Dímero D','µg/L FEU',0,1000000)],
  d=>{const k=d.tvp+d.hem+d.pe,t=k?500:1000;return [v(t,'µg/L FEU',0,'Umbral'),puntos(k,3),v(d.dd<t?'Por debajo del umbral':'No permite excluir embolia pulmonar')]},
  'Umbral de 1000 sin criterios o 500 con al menos uno. Un valor igual al umbral no es negativo.',
  'Solo con ensayo validado en unidades equivalentes de fibrinógeno. No usar DDU ni combinar con ajuste por edad. No aplicar en inestabilidad, anticoagulación previa o alta sospecha que exija imagen directa.','f23a f23',[0,0,0,999],1000);
const ped=grupo('Pediatría');
ped('mantenimiento','Líquidos pediátricos de mantenimiento','Holliday–Segar','Estima necesidades basales en niños mayores de 28 días cuando se requiere mantenimiento intravenoso.',
  [n('kg','Peso empleado en el protocolo','kg',1,100)],d=>{
    const ml=100*Math.min(10,d.kg)+50*Math.max(0,Math.min(10,d.kg-10))+20*Math.max(0,d.kg-20);
    return [v(ml,'mL/día',1,'Volumen basal'),v(ml/24,'mL/h',2,'Promedio horario')];
  },'100 mL/kg para los primeros 10 kg, 50 por cada kg adicional hasta 20 y 20 por cada kg restante. Se divide el total entre 24.',
  'No incluye reanimación, déficit ni pérdidas. Revisar límites locales, obesidad, función renal, secreción de hormona antidiurética y electrolitos. No usar en neonatos.','f513',[25],1600);
ped('tubo','Diámetro interno del tubo endotraqueal pediátrico','', 'Estima el calibre inicial del tubo en niños mayores de dos años con anatomía habitual.',
  [n('a','Edad','años',2.01,12)],d=>[v(3.5+d.a/4,'mm',2,'Con balón'),v(4+d.a/4,'mm',2,'Sin balón')],
  'Edad en años dividida entre cuatro más 3,5 con balón o más 4 sin balón.',
  'Estimación sin redondeo comercial. Verifica equipo, fuga y presión del balón. No calcula profundidad ni confirma posición.','f253a',[6],5);
const pcr=n('pcr','Proteína C reactiva','mg/L',0,1500);
gi('travis','Respuesta al tercer día en colitis ulcerosa grave','Oxford · Travis','Identifica riesgo de mala respuesta al tercer día de corticoide intravenoso en colitis ulcerosa aguda grave.',
  [n('heces','Deposiciones en 24 horas','',0,100,true),pcr],
  d=>v(d.heces>8||d.heces>=3&&d.pcr>45?'Cumple criterios de alto riesgo':'No cumple criterios de alto riesgo'),
  'Más de ocho deposiciones o de tres a ocho con proteína C reactiva >45 mg/L.',
  'No determina colectomía. Requiere seguimiento conjunto con gastroenterología y cirugía.','f40a',[8,46],'Cumple criterios de alto riesgo');
gi('truelove','Criterios de colitis ulcerosa aguda grave','Truelove y Witts','Evalúa si un brote de colitis ulcerosa en un adulto reúne los criterios clásicos de gravedad.',
  [n('heces','Deposiciones sanguinolentas en 24 horas','',0,100,true),{...fc,nombre:'Frecuencia cardiaca media'},n('t','Temperatura','°C',25,45),n('hb','Hemoglobina','g/dL',0.1,30),n('vsg','Velocidad de sedimentación globular','mm/h',0,250)],
  d=>v(d.heces>=6&&(d.fc>90||d.t>37.8||d.hb<10.5||d.vsg>30)?'Cumple criterios de gravedad':'No reúne todos los criterios de gravedad'),
  'Seis o más deposiciones sanguinolentas y al menos un signo sistémico entre pulso >90, temperatura >37,8, hemoglobina <10,5 y sedimentación >30.',
  'Solo identifica la forma aguda grave. No diferencia enfermedad leve de moderada. Un cuadro grave exige valoración hospitalaria inmediata.','f45a',[6,90,37.8,10.4,30],'Cumple criterios de gravedad');
const region=['Cabeza o cuello','Cara','Tórax','Abdomen o contenido pélvico','Extremidades o cintura pélvica','Superficie externa'];
grupo('Urgencias')('trauma','Gravedad anatómica de lesiones múltiples','ISS de trauma','Resume lesiones traumáticas ya codificadas en seis regiones anatómicas.',
  region.map((r,i)=>n('r'+i,r+' · gravedad máxima','AIS',0,6,true)),d=>{
    const a=Object.values(d).sort((x,y)=>y-x);
    return puntos(a[0]===6?75:a[0]**2+a[1]**2+a[2]**2,75);
  },'Suma de cuadrados de las tres regiones con mayor gravedad. Una lesión de grado 6 asigna directamente 75.',
  'Introducir códigos AIS válidos de una misma edición. Cero significa sin lesión, no dato ausente. No asigna códigos a diagnósticos.','f533a',[2,1,4,3,0,0],29);
grupo('Cirugía y anestesia')('perdida','Pérdida sanguínea máxima teórica','ABL','Estima la pérdida de sangre que llevaría del hematocrito inicial a un umbral definido durante la planificación perioperatoria.',
  [n('ml','Volemia estimada','mL',10,30000),n('i','Hematocrito inicial','%',1,85),n('f','Hematocrito mínimo definido por el equipo','%',1,85)],
  d=>{exigir(d.f<=d.i,'El mínimo no debe superar el valor inicial.','f');return v(d.ml*(d.i-d.f)/d.i,'mL')},
  'Volemia × (hematocrito inicial − mínimo) / hematocrito inicial.',
  'Modelo simplificado con volumen conservado. No indica tolerancia real a la hemorragia, umbral transfusional ni conducta en sangrado activo.','f487a',[5000,40,30],1250);
hem('plaquetas-corregidas','Incremento plaquetario corregido','CCI','Evalúa la respuesta a una transfusión de plaquetas usando recuentos y cantidad realmente transfundida.',
  [n('pre','Plaquetas antes','plaquetas/µL',0,2000000,true),n('post','Plaquetas después','plaquetas/µL',0,2000000,true),n('sc','Superficie corporal','m²',0.05,5),n('dosis','Plaquetas transfundidas','×10¹¹',0.01,100)],
  d=>v((d.post-d.pre)*d.sc/d.dosis,'por µL · m² / 10¹¹',1),
  '(Recuento posterior − previo) × superficie corporal / dosis en cientos de miles de millones.',
  'Verifica el momento del recuento y el contenido de la unidad. Un solo resultado no diagnostica refractariedad inmunitaria.','f804a',[10000,30000,1.8,3],12000);
hem('ganzoni','Déficit total de hierro en anemia ferropénica','Ganzoni','Estima el déficit de hierro en adultos con ferropenia confirmada y objetivo individualizado de hemoglobina.',
  [peso,n('hb','Hemoglobina actual','g/dL',0.1,25),n('meta','Objetivo de hemoglobina','g/dL',1,20),n('dep','Hierro para reponer depósitos según protocolo','mg',0,1500)],
  d=>{exigir(d.meta>=d.hb,'El objetivo no puede ser inferior a la hemoglobina actual.','meta');return v(d.peso*(d.meta-d.hb)*2.4+d.dep,'mg de hierro',1)},
  'Peso × (hemoglobina objetivo − actual) × 2,4 + hierro para depósitos.',
  'Déficit teórico, no dosis por infusión. Verificar tipo de peso, reservas, contraindicaciones y límites de la formulación.','f631',[60,9,12,500],932);
endo('peptido-c','Relación entre péptido C y glucemia basal','CPI','Estima la secreción endógena relativa a la glucemia en muestras simultáneas en ayunas.',
  [n('c','Péptido C en ayunas','ng/mL',0,100),{...glu,nombre:'Glucemia en ayunas'}],d=>v(100*d.c/d.glu,'',3),
  '100 × péptido C en ng/mL / glucemia en mg/dL.',
  'Variante multiplicada por cien. La insuficiencia renal altera el péptido C. No usar como único criterio de insulinoterapia.','f821',[2.4,120],2);
grupo('Neumología')('caminata','Distancia prevista en la caminata de seis minutos','Enright y Sherrill','Compara la distancia observada con la esperada en adultos de 40 a 80 años.',
  [sexo,{...edad,min:40,max:80},talla,peso,n('m','Distancia recorrida','m',0,2000)],d=>{
    const x=d.sexo?2.11*d.talla-2.29*d.peso-5.78*d.edad+667:7.57*d.talla-5.02*d.edad-1.76*d.peso-309;
    exigir(x>0,'Resultado fuera del dominio del modelo. Revisa medidas.');
    return [v(x,'m',1,'Distancia esperada'),v(100*d.m/x,'%',1,'Porcentaje de la esperada')];
  },'Hombres, 7,57 × talla − 5,02 × edad − 1,76 × peso − 309. Mujeres, 2,11 × talla − 2,29 × peso − 5,78 × edad + 667. Talla en centímetros.',
  'Ecuaciones de referencia en adultos sanos. No extrapolar a otras edades ni usar como única medida funcional.','f982 f982a',[0,60,170,70,500],553.5);
renal('ttkg','Gradiente transtubular de potasio','TTKG','Reproduce el índice histórico de manejo distal de potasio para revisar estudios previos.',
  [n('ku','Potasio urinario','mmol/L',0,400),n('kp','Potasio plasmático','mmol/L',0.5,15),n('ou','Osmolalidad urinaria','mOsm/kg',1,2000),n('op','Osmolalidad plasmática','mOsm/kg',100,600),n('nu','Sodio urinario','mmol/L',0,500)],
  d=>{exigir(d.nu>25&&d.ou>=d.op,'El modelo presupone sodio urinario >25 y orina al menos tan concentrada como el plasma.');return v(d.ku*d.op/(d.kp*d.ou))},
  '(Potasio urinario / plasmático) × (osmolalidad plasmática / urinaria).',
  'Uso histórico. El reciclaje de urea invalida supuestos del modelo incluso si cumple los filtros. Evitar su uso para decidir manejo de dispotasemias.','f34 f34a',[40,4,600,300,50],5);
const agua=n('agua','Agua corporal total estimada','L',1,160);
const aviso='Modelo teórico de sistema cerrado. No calcula una pauta segura. La diuresis y las pérdidas pueden cambiar el resultado. Requiere controles seriados y supervisión.';
liq('deficit-sodio','Déficit teórico de sodio en hiponatremia','', 'Estima la diferencia de contenido de sodio para un objetivo intermedio ya establecido.',
  [{...na,max:134.99},n('objetivo','Sodio objetivo intermedio','mmol/L',80,145),agua],
  d=>{exigir(d.objetivo>d.na,'El objetivo debe superar el sodio medido.','objetivo');return v((d.objetivo-d.na)*d.agua,'mmol')},
  '(Sodio objetivo − medido) × agua corporal total estimada.',
  'No equivale a sodio para administrar. La hiponatremia puede representar exceso de agua. '+aviso,'f68a',[125,129,40],160);
liq('cambio-sodio','Cambio previsto de sodio con un litro de solución','Adrogué–Madias','Estima el cambio teórico de natremia tras un litro en adultos sin otras entradas ni pérdidas.',
  [na,{...agua,min:10},n('s','Sodio de la solución','mmol/L',0,1200),n('k','Potasio de la solución','mmol/L',0,300)],
  d=>v((d.s+d.k-d.na)/(d.agua+1),'mmol/L',2,'Cambio teórico por un litro'),
  '(Sodio de la solución + potasio de la solución − sodio sérico) / (agua corporal total + 1).',
  'No extrapolar linealmente a otros volúmenes ni interpretar como velocidad horaria. '+aviso,'f67 f67a',[130,39,154,0],0.6);
const media=xs=>xs.reduce((s,x)=>s+x,0)/xs.length;
grupo('Investigación')('estadistica','Estadística descriptiva de una muestra','','Resume entre 2 y 500 observaciones numéricas sin identificadores. Usa la misma unidad para todas.',
  [serie('x','Valores separados por punto y coma o salto de línea','',-1e12,1e12)],({x})=>{
    const a=[...x].sort((u,w)=>u-w),m=media(a),k=a.length,j=Math.floor(k/2);
    const vari=a.reduce((s,t)=>s+(t-m)**2,0)/(k-1);
    return [v(m,'',4,'Media'),v(k,'',0,'Observaciones'),v(k%2?a[j]:(a[j-1]+a[j])/2,'',4,'Mediana'),
      v(vari,'',4,'Varianza muestral'),v(Math.sqrt(vari),'',4,'Desviación estándar muestral'),
      v(Math.sqrt(vari/k),'',4,'Error estándar de la media'),v(a[0],'',4,'Mínimo'),v(a[k-1],'',4,'Máximo')];
  },'Media aritmética, mediana ordenada y varianza con divisor n − 1. Error estándar = desviación muestral / raíz de n.',
  'La coma y el punto son decimales. No introducir separadores de miles. El error estándar supone observaciones independientes.','f876 f876c',['2;4;6;8'],5);
grupo('Urología')('duplicacion-psa','Tiempo de duplicación del antígeno prostático','PSADT','Estima la tendencia en seguimiento de cáncer de próstata. Introduce las dos series en el mismo orden y separa los números con punto y coma.',
  [serie('dias','Días desde la primera muestra, comenzando por cero','días',0,366,3),
   serie('psa','Antígeno prostático total de cada muestra','ng/mL',0.2,100000,3)],
  ({dias,psa})=>{
    exigir(dias.length===psa.length,'Debe haber un resultado por cada fecha.','psa');
    exigir(dias[0]===0&&dias.at(-1)>=91&&dias.every((t,i)=>Number.isInteger(t)&&(!i||t-dias[i-1]>=28)),
      'Inicia en cero. Usa días enteros, con intervalos de al menos 28 días y un periodo total de 91 a 366 días.','dias');
    const y=psa.map(Math.log),mx=media(dias),my=media(y);
    const pendiente=dias.reduce((s,t,i)=>s+(t-mx)*(y[i]-my),0)/dias.reduce((s,t)=>s+(t-mx)**2,0);
    return pendiente>0?v(Math.log(2)/pendiente/(365.25/12),'meses',2):v('Sin tendencia de duplicación positiva');
  },'Regresión lineal del logaritmo natural del antígeno frente a días. Tiempo = ln(2) / pendiente. Se usan meses medios de 30,4375 días y 91 días como mínimo operativo de tres meses.',
  'Usa al menos tres mediciones comparables ≥0,20 ng/mL, sin cambios de tratamiento. Una pendiente cercana a cero produce estimaciones muy inestables.','f213a',['0;100;200','1;2;4'],3.2854209446);
