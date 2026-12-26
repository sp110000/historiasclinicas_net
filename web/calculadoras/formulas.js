import {grupo, numero as n, sexo, talla, na, serie, opcion, binario as b, edad, fc, pas, cr, alb, glu, plaq, peso, valor as v, exigir, puntos} from './motor.js';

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
  'No sirve para diagnosticar mieloma. La función renal influye en la beta-2 microglobulina.','f283',[3,3.5],'I');
hem('r-iss','Estadio internacional revisado del mieloma múltiple','R-ISS','Combina el estadio basal con citogenética y lactato deshidrogenasa al diagnóstico.',
  [mg,alb,b('riesgo','Citogenética de alto riesgo por FISH con del(17p), t(4,14) o t(14,16)'),b('ldh','Lactato deshidrogenasa por encima del límite normal')],
  d=>etapa(estadio(d)===1&&!d.riesgo&&!d.ldh?1:estadio(d)===3&&(d.riesgo||d.ldh)?3:2),
  'I si ISS I, sin anomalías de alto riesgo y con enzima normal. III si ISS III y citogenética adversa o enzima elevada. II en el resto.',
  'Requiere ambos resultados. Una prueba citogenética ausente no equivale a riesgo estándar.','f283',[5.5,3,0,1],'III');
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
  'Ecuaciones de referencia en adultos sanos. No extrapolar a otras edades ni usar como única medida funcional.','f982',[0,60,170,70,500],553.5);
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
  'No extrapolar linealmente a otros volúmenes ni interpretar como velocidad horaria. '+aviso,'f67a',[130,39,154,0],0.6);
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
const reuma=grupo('Reumatología');
const recuento=[n('a','Articulaciones dolorosas de 28','',0,28,true),n('b','Articulaciones tumefactas de 28','',0,28,true)];
const globales=[...recuento,n('p','Actividad global según paciente','cm',0,10),n('m','Actividad global según médico','cm',0,10)];
const general=n('g','Salud global según paciente','mm',0,100);
const base=d=>.56*Math.sqrt(d.a)+.28*Math.sqrt(d.b)+.014*d.g;
const artritis='Utiliza el examen de 28 articulaciones en artritis reumatoide. Pies y tobillos no están incluidos. Comprueba la unidad de la escala visual.';
reuma('cdai','Actividad clínica de artritis reumatoide','CDAI','Mide actividad sin esperar reactantes de fase aguda.',globales,
  d=>v(d.a+d.b+d.p+d.m,'puntos'),'Suma de articulaciones dolorosas y tumefactas y de ambas valoraciones globales sobre diez.',artritis,'f830',[4,3,5,4],16);
reuma('sdai','Actividad simplificada de artritis reumatoide','SDAI','Integra la proteína C reactiva con el examen y las valoraciones del paciente y el médico.',
  [...globales,n('crp','Proteína C reactiva','mg/dL',0,150)],d=>v(d.a+d.b+d.p+d.m+d.crp,'puntos'),
  'Suma de ambos recuentos y ambas valoraciones de 0 a 10 más proteína C reactiva en mg/dL.',artritis,'f123',[4,3,5,4,1.5],17.5);
reuma('das-pcr','Actividad articular con proteína C reactiva','DAS28-PCR','Cuantifica la actividad de artritis reumatoide con cuatro variables y proteína C reactiva en mg/L.',
  [...recuento,general,pcr],d=>v(base(d)+.36*Math.log1p(d.pcr)+.96,'puntos'),
  '0,56 × √dolorosas + 0,28 × √tumefactas + 0,014 × salud global en mm + 0,36 × ln(PCR + 1) + 0,96.',artritis,'f728b',[4,1,50,9],3.88893063);
reuma('das-vsg','Actividad articular con sedimentación globular','DAS28-VSG','Cuantifica la actividad de artritis reumatoide con cuatro variables y velocidad de sedimentación globular.',
  [...recuento,general,n('vsg','Velocidad de sedimentación globular','mm/h',1,250)],d=>v(base(d)+.70*Math.log(d.vsg),'puntos'),
  '0,56 × √dolorosas + 0,28 × √tumefactas + 0,014 × salud global en mm + 0,70 × ln(VSG).',artritis,'f729',[4,1,50,20],4.19701259);
const riesgo='Usar en el contexto oncológico estudiado. Infección y otras causas de inflamación o hipoalbuminemia alteran el resultado.';
onc('gps','Pronóstico inflamatorio de Glasgow en cáncer','GPS','Resume la respuesta inflamatoria sistémica en pacientes con cáncer.',
  [pcr,alb],d=>puntos(Number(d.pcr>10)+Number(d.alb<3.5),2),
  'Un punto por proteína C reactiva >10 mg/L y otro por albúmina <3,5 g/dL.',riesgo,'f455b',[5,3],1);
onc('mgps','Pronóstico inflamatorio modificado de Glasgow en cáncer','mGPS','Evalúa el componente inflamatorio del pronóstico oncológico condicionando la albúmina a la proteína C reactiva.',
  [pcr,alb],d=>puntos(d.pcr>10?1+Number(d.alb<3.5):0,2),
  'Cero si la proteína C reactiva es ≤10 mg/L. Por encima de 10 suma un punto y otro si la albúmina es <3,5 g/dL.',riesgo,'f455',[5,3],0);
grupo('Ginecología y obstetricia')('masa-anexial','Riesgo de malignidad de una masa anexial','RMI I','Combina hallazgos ecográficos, menopausia y marcador tumoral para evaluación preoperatoria.',
  [n('ca','Antígeno CA-125','UI/mL',0,100000),b('meno','Posmenopausia según el protocolo'),b('mult','Multilocularidad'),b('sol','Componentes sólidos'),b('asc','Ascitis'),b('bil','Lesiones bilaterales'),b('met','Metástasis en ecografía')],
  d=>{const z=d.mult+d.sol+d.asc+d.bil+d.met;return v(d.ca*(d.meno?3:1)*(z===0?0:z===1?1:3),'puntos')},
  'CA-125 × factor menopáusico (1 antes, 3 después) × factor ecográfico (0 sin signos, 1 con uno y 3 con dos o más).',
  'No es un porcentaje ni una prueba de cribado. Un valor de cero no excluye malignidad. Aplicar definición de menopausia de la fuente.','f207',[80,1,1,0,1,0,0],720);
ped('choque-pediatrico','Índice de choque pediátrico según edad','SIPA','Compara el índice de choque en trauma pediátrico con los umbrales del estudio de 4 a 16 años.',
  [n('a','Edad cumplida','años',4,16,true),fc,pas],
  d=>{const t=d.a<=6?1.22:d.a<=12?1:.9;return [v(d.fc/d.pas,'',3,'Índice'),v(t,'',2,'Umbral'),v(d.fc/d.pas>t?'Superior al umbral':'No supera el umbral')]},
  'Pulso / presión sistólica. Umbral >1,22 de 4 a 6 años, >1 de 7 a 12 y >0,9 de 13 a 16.',
  'Se calcula antes del redondeo. Un índice normal no excluye hemorragia. No aplicar los umbrales de adultos.','f112',[5,122,100],1.22);
grupo('Urgencias')('trauma-revisado','Gravedad fisiológica del trauma','RTS','Combina estado neurológico, presión y respiración al ingreso en trauma.',
  [n('g','Escala de coma de Glasgow evaluable','puntos',3,15,true),n('p','Presión sistólica','mmHg',0,350,true),n('r','Frecuencia respiratoria','resp/min',0,120,true)],
  d=>{const g=d.g>=13?4:d.g>=9?3:d.g>=6?2:d.g>=4?1:0;
    const p=d.p>=90?4:d.p>=76?3:d.p>=50?2:d.p>0?1:0;
    const r=d.r>29?3:d.r>=10?4:d.r>=6?2:d.r>0?1:0;
    return [v(.9368*g+.7326*p+.2908*r,'',4,'Índice ponderado'),v(g+p+r,'de 12',0,'Suma de triaje')]},
  'Glasgow 3, 4–5, 6–8, 9–12, 13–15 y sistólica 0, 1–49, 50–75, 76–89, ≥90 se codifican 0 a 4. Respiraciones 0, 1–5, 6–9, >29, 10–29 se codifican 0 a 4 en ese orden. Pesos respectivos 0,9368, 0,7326 y 0,2908.',
  'No asumir Glasgow normal en pacientes sedados, intubados o no evaluables. No estima por sí solo una probabilidad de supervivencia.','f182b',[15,110,16],7.8408);
grupo('Urgencias')('quemaduras','Superficie corporal quemada en adultos','Regla de los nueves','Estima extensión de quemaduras de espesor parcial o total en adultos.',
  ['Cabeza y cuello','Brazo derecho','Brazo izquierdo','Tronco anterior','Tronco posterior','Pierna derecha','Pierna izquierda','Periné'].map((nombre,i)=>n('z'+i,nombre+' · fracción afectada de esa región','%',0,100)),
  d=>v([9,9,9,18,18,18,18,1].reduce((s,x,i)=>s+x*d['z'+i],0)/100,'% corporal'),
  'Para cada región introducir de 0 a 100 % de esa región. Cada brazo y cabeza con cuello valen 9 %, tronco anterior y posterior y cada pierna 18 % cada uno, periné 1 %.',
  'No incluir eritema superficial. En niños y proporciones corporales atípicas usar un método adaptado. No calcula reanimación.','f159b',[0,100,0,50,0,0,0,0],18);
const estado=grupo('Gastroenterología');
estado('west-haven','Grado clínico de encefalopatía hepática','West Haven','Clasifica el deterioro neurológico observable en pacientes con hepatopatía después de considerar otras causas.',
  [opcion('nivel','Patrón clínico predominante',['Sin cambios manifiestos','Atención reducida o alteración del sueño, sin desorientación','Letargo, desorientación en el tiempo o cambios conductuales evidentes','Somnolencia intensa o estupor con respuesta a estímulos y desorientación marcada','Coma sin respuesta a estímulos'])],
  d=>v(['Sin encefalopatía manifiesta en la exploración','Grado I','Grado II','Grado III','Grado IV'][d.nivel]),
  'La clasificación progresa de manifestaciones sutiles a desorientación, estupor y coma.',
  'No detecta encefalopatía mínima ni confirma etiología. El compromiso de conciencia exige valoración inmediata.','f4c f4d',[2],'Grado II');
hem('rai','Estadio de leucemia linfocítica crónica','Rai','Estadifica enfermedad confirmada con linfocitosis clonal mediante exploración y hemograma.',
  [b('n','Adenopatías'),b('o','Esplenomegalia o hepatomegalia'),b('a','Hemoglobina <11 g/dL atribuible a la enfermedad'),b('p','Plaquetas <100 ×10⁹/L atribuibles a la enfermedad')],
  d=>v(d.p?'IV':d.a?'III':d.o?'II':d.n?'I':'0','',0,'Estadio'),
  'Desde el estadio 0 por linfocitosis aislada se aplica el estadio mayor entre adenopatías I, visceromegalia II, anemia III y trombocitopenia IV.',
  'No utilizar para diagnosticar la enfermedad. Comprobar causas alternativas de citopenia.','f228b',[1,1,1,0],'III');
const tipos=['O negativo','O positivo','A negativo','A positivo','B negativo','B positivo','AB negativo','AB positivo'];
hem('eritrocitos','Compatibilidad básica de concentrados de glóbulos rojos','ABO y RhD','Contrasta el grupo de un concentrado de eritrocitos con el del receptor en transfusión habitual.',
  [opcion('r','Receptor',tipos),opcion('d','Unidad de eritrocitos',tipos)],
  d=>v((d.d & ~d.r)===0?'Sin incompatibilidad ABO/RhD habitual detectada':'Incompatibilidad ABO o RhD en el esquema habitual'),
  'El receptor debe presentar los antígenos A, B y D presentes en los eritrocitos del donante. Se compara exclusivamente el patrón habitual de estos tres antígenos.',
  'No autoriza transfusión ni reemplaza banco de sangre, identificación, búsqueda de anticuerpos o prueba cruzada. No usar para plasma, plaquetas ni protocolos excepcionales.','f232 f232c',[2,4],'Incompatibilidad ABO o RhD en el esquema habitual');
hem('sic','Coagulopatía inducida por sepsis','SIC','Valora plaquetas, coagulación y disfunción orgánica en pacientes con sepsis.',
  [n('inr','Razón internacional normalizada','',0.1,30),{...plaq,min:0},n('sofa','Suma SOFA solo respiratoria, cardiovascular, hepática y renal','puntos',0,16,true)],
  d=>{const q=(d.inr>1.4?2:d.inr>1.2?1:0)+(d.plaq<100?2:d.plaq<150?1:0);
    const t=q+Math.min(d.sofa,2);
    return [puntos(t,6),v(t>=4&&q>2?'Cumple ambos criterios de puntuación':'No cumple ambos criterios de puntuación')]},
  'INR >1,2 y >1,4 suma 1 y 2 respectivamente. Plaquetas <150 y <100 suman 1 y 2. El subtotal de cuatro órganos aporta hasta 2. Se requieren total ≥4 y subtotal de plaquetas e INR >2.',
  'Usar el subtotal indicado de SOFA clásico, no el total de seis sistemas. Considera anticoagulantes y hepatopatía.','f128d f128c',[1.5,125,1],4);
const signos=['Dolor','Calambres','Pesadez','Parestesias','Prurito','Edema pretibial','Induración cutánea','Eritema','Hiperpigmentación','Ectasia venosa','Dolor a la compresión de la pantorrilla'];
grupo('Medicina interna')('villalta','Síndrome postrombótico de la pierna','Villalta','Cuantifica síntomas y signos persistentes tras una trombosis venosa profunda de miembro inferior.',
  [...signos.map((s,i)=>opcion('s'+i,s,['Ausente','Leve','Moderado','Grave'])),b('ulcera','Úlcera venosa presente')],
  d=>{const s=signos.reduce((a,_,i)=>a+d['s'+i],0),t=d.ulcera?Math.max(15,s):s;
    return [puntos(t,33),v(t>=15?'Grave':t>=10?'Moderado':t>=5?'Leve':'Por debajo del umbral')]},
  'Cada manifestación suma de cero a tres. Con úlcera venosa se asigna como mínimo 15 según la convención de la ISTH. Cortes de gravedad en 5, 10 y 15.',
  'Evaluar cada extremidad por separado después de la fase aguda. No descarta trombosis nueva.','f8b f8e f8c',[0,1,1,1,0,0,1,0,0,0,0,1],15);
for(const bebe of [true,false]){
  const mecanismo='Accidente con expulsión, vuelco o muerte de otro ocupante, peatón o ciclista sin casco atropellado por vehículo motorizado, objeto de gran impacto o caída de más de '+(bebe?'0,9':'1,5')+' m';
  ped(bebe?'pecarn-lactante':'pecarn-escolar',bebe?'Trauma craneal en menores de dos años':'Trauma craneal desde los dos hasta los diecisiete años','PECARN craneal',
    'Evalúa el riesgo de lesión cerebral clínicamente importante tras trauma cerrado en las últimas 24 horas con Glasgow 14 o 15.',
    [opcion('glas','Glasgow',['14','15']),b('mental','Agitación, somnolencia, preguntas repetidas o respuesta verbal lenta'),
      b('fract',bebe?'Fractura craneal palpable':'Signos de fractura de base de cráneo'),
      b('mec',mecanismo),b('loc',bebe?'Pérdida de conciencia de cinco segundos o más':'Cualquier pérdida de conciencia'),
      b('a',bebe?'Hematoma temporal, parietal u occipital':'Vómitos'),
      b('b',bebe?'Conducta anormal según cuidadores':'Cefalea intensa')],
    d=>v(!d.glas||d.mental||d.fract?'Riesgo alto':d.mec||d.loc||d.a||d.b?'Riesgo intermedio':'Riesgo muy bajo según la regla'),
    'Glasgow 14, estado mental alterado o signos de fractura propios de la edad tienen prioridad. En su ausencia se comprueban mecanismo y los otros tres predictores.',
    'No aplicar a trauma penetrante, sospecha de maltrato, coagulopatía o examen neurológico no fiable. Precaución adicional antes de tres meses. La regla no sustituye observación ni decide por sí sola la imagen.','f238d f237c',[1,0,0,0,0,1,0],'Riesgo intermedio');
}
const urgencias=grupo('Urgencias');
const elegir=opcion;
const alertaVital=[n('rr','Frecuencia respiratoria','resp/min',0,120,true),n('sat','Saturación de oxígeno','%',0,100,true),
  b('o2','Oxígeno suplementario'),{...pas,entero:true},{...fc,entero:true},n('t','Temperatura','°C',20,45)];
for(const actual of [false,true]){
  const escala2=elegir('esc','Escala de saturación indicada',['Escala 1 · habitual','Escala 2 · indicada por un clínico, hipercapnia confirmada y objetivo 88–92 %']);
  urgencias(actual?'news2':'news',actual?'Alerta temprana por deterioro clínico en adultos':'Alerta temprana en adultos, versión original',actual?'NEWS2':'NEWS',
    actual?'Detecta deterioro fisiológico en hospitalización o urgencias mediante valoración seriada.':'Reproduce el puntaje original para comparar registros que utilizan la versión de 2012.',
    [...alertaVital,b('noalerta',actual?'Nueva confusión o responde solo a voz, dolor o no responde':'Responde solo a voz, dolor o no responde'),...(actual?[escala2]:[])],
    d=>{
      const s=d.sat;
      const sat=d.esc?(s<=83?3:s<=85?2:s<=87?1:s<=92||!d.o2?0:s<=94?1:s<=96?2:3):(s<=91?3:s<=93?2:s<=95?1:0);
      const partes=[d.rr<=8||d.rr>=25?3:d.rr<12?1:d.rr>=21?2:0,sat,2*d.o2,
        d.pas<=90||d.pas>=220?3:d.pas<=100?2:d.pas<=110?1:0,
        d.fc<=40||d.fc>=131?3:d.fc>=111?2:d.fc<=50||d.fc>=91?1:0,
        d.t<=35?3:d.t<=36?1:d.t<=38?0:d.t<=39?1:2,3*d.noalerta];
      return [puntos(partes.reduce((a,c)=>a+c,0),20),v(partes.includes(3)?'Sí':'No','',0,'Algún componente de tres puntos'),
        v(partes.join(' + '),'',0,'Respiración, saturación, oxígeno, presión, pulso, temperatura y conciencia')];
    },'Suma de seis variables fisiológicas con dos puntos adicionales si recibe oxígeno. Temperatura a una décima. '+(actual?'La escala 2 puntúa también saturación excesiva bajo oxígeno.':'La versión original no incorpora la nueva confusión como criterio independiente.'),
    'Desde los 16 años. No usar durante el embarazo ni para excluir deterioro. '+(actual?'Reservar escala 2 para insuficiencia respiratoria hipercápnica confirmada con indicación documentada. No basta el antecedente de EPOC.':'Preferir la versión vigente para valoración actual.'),
    actual?'f427a f426a':'f426 f426b',actual?[21,97,1,120,88,37,0,1]:[21,97,1,120,88,37,0],actual?7:4);
}
urgencias('sofa','Disfunción orgánica secuencial en cuidados intensivos','SOFA original','Cuantifica el compromiso de seis sistemas en adultos, usando el peor valor de cada componente en 24 horas.',
  [n('pf','Presión arterial de oxígeno / fracción inspirada de oxígeno','mmHg',0,1500),b('vent','Soporte respiratorio al medir la relación'),{...plaq,min:0},
   n('bil','Bilirrubina total','mg/dL',0,150),elegir('cv','Categoría circulatoria más grave, fármacos en µg/kg/min por al menos una hora',['Sin fármacos y presión media ≥70 mmHg','Sin fármacos y presión media <70 mmHg','Dopamina hasta 5 o cualquier dosis de dobutamina','Dopamina >5 hasta 15 o adrenalina o noradrenalina hasta 0,1','Dopamina >15 o adrenalina o noradrenalina >0,1']),
   n('glas','Glasgow evaluable','puntos',3,15,true),cr,n('ml','Diuresis de 24 horas','mL',0,50000)],
  d=>{
    const a=[d.vent&&d.pf<100?4:d.vent&&d.pf<200?3:d.pf<300?2:d.pf<400?1:0,
      d.plaq<20?4:d.plaq<50?3:d.plaq<100?2:d.plaq<150?1:0,
      d.bil>=12?4:d.bil>=6?3:d.bil>=2?2:d.bil>=1.2?1:0,d.cv,
      d.glas<6?4:d.glas<10?3:d.glas<13?2:d.glas<15?1:0,
      d.ml<200||d.cr>=5?4:d.ml<500||d.cr>=3.5?3:d.cr>=2?2:d.cr>=1.2?1:0];
    return [puntos(a.reduce((s,x)=>s+x,0),24),v(a.join(' + '),'',0,'Respiración, coagulación, hígado, circulación, conciencia y riñón'),
      v(a[0]+a[2]+a[3]+a[5],'de 16',0,'Subtotal para coagulopatía por sepsis')];
  },'Cada sistema aporta de cero a cuatro según la tabla original. Los grados respiratorios 3 y 4 requieren soporte. Para riñón se toma el mayor grado por creatinina o diuresis.',
  'No es SOFA-2. No usar Glasgow no evaluable por sedación. Un puntaje aislado no establece sepsis ni sustituye la comparación con la función basal.','f69b f69e',[150,1,95,1,0,15,1,800],5);
grupo('Neumología')('murray','Gravedad de lesión pulmonar aguda','Murray','Resume imagen, oxigenación y mecánica pulmonar con los cuatro componentes disponibles en ventilación mecánica.',
  [n('q','Cuadrantes con consolidación en radiografía','',0,4,true),n('pf','Relación entre presión arterial de oxígeno y fracción inspirada','mmHg',0,1200),n('peep','Presión positiva al final de la espiración','cmH₂O',0,80,true),n('c','Distensibilidad del sistema respiratorio','mL/cmH₂O',0.1,400)],
  d=>v((d.q+(d.pf>=300?0:d.pf>=225?1:d.pf>=175?2:d.pf>=100?3:4)+(d.peep<=5?0:d.peep<=8?1:d.peep<=11?2:d.peep<=14?3:4)+(d.c>=80?0:d.c>=60?1:d.c>=40?2:d.c>=20?3:4))/4,'de 4'),
  'Media de la puntuación radiográfica, hipoxemia, presión positiva al final de la espiración y distensibilidad, de cero a cuatro cada una.',
  'Versión con datos completos. No establece por sí sola diagnóstico de síndrome de dificultad respiratoria aguda ni indicación de soporte extracorpóreo.','f286a f286e',[3,180,10,35],2.5);
grupo('Nutrición y antropometría')('nri','Índice de riesgo nutricional quirúrgico','NRI','Valora riesgo nutricional perioperatorio en adultos con peso habitual conocido.',
  [n('al','Albúmina sérica','g/L',1,80),peso,n('usual','Peso habitual','kg',10,500)],
  d=>v(1.519*d.al+41.7*d.peso/d.usual,'puntos'),
  '1,519 × albúmina en g/L + 41,7 × peso actual / peso habitual.',
  'No sustituir peso habitual por peso ideal. Edema e inflamación distorsionan ambos componentes.','f269d',[40,70,70],102.46);
grupo('Cardiología')('muerte-subita','Muerte súbita a cinco años en miocardiopatía hipertrófica','HCM Risk-SCD','Estima el riesgo en prevención primaria en personas con miocardiopatía hipertrófica de 16 a 80 años.',
  [n('edad','Edad','años',16,80,true),n('g','Espesor máximo de pared ventricular izquierda','mm',5,34.99),n('ai','Diámetro auricular izquierdo','mm',10,100),n('grad','Gradiente máximo de salida ventricular izquierda en reposo o Valsalva','mmHg',0,154),b('fam','Muerte súbita familiar en primer grado antes de 40 años o asociada a miocardiopatía hipertrófica'),b('tv','Taquicardia ventricular no sostenida documentada'),b('sin','Síncope inexplicado')],
  d=>{const x=.15939858*d.g-.00294271*d.g**2+.0259082*d.ai+.00446131*d.grad+.4583082*d.fam+.82639195*d.tv+.71650361*d.sin-.01799934*d.edad;
    return v(100*(1-.998**Math.exp(x)),'% a cinco años')},
  '100 × (1 − 0,998 elevado a exp(índice)). El índice combina el espesor con su término cuadrático, diámetro auricular, gradiente, tres antecedentes y edad según la ecuación enlazada.',
  'No usar en atletas de élite, fenocopias, prevención secundaria ni tras reducción septal. Se excluye espesor ≥35 mm por incertidumbre del modelo. No decide implante de desfibrilador.','f624d f624e',[50,20,40,30,0,0,0],1.940352575);
onc('milan','Criterios de trasplante por carcinoma hepatocelular','Milán','Compara carga tumoral con los criterios clásicos de selección para trasplante hepático.',
  [n('n','Cantidad de nódulos','',1,200,true),n('cm','Diámetro mayor del nódulo más grande','cm',0.01,60),b('inv','Invasión vascular macroscópica'),b('ext','Extensión extrahepática')],
  d=>v(!d.inv&&!d.ext&&d.n<=3&&d.cm<=(d.n===1?5:3)?'Dentro de criterios clásicos':'Fuera de criterios clásicos'),
  'Una lesión de hasta 5 cm o dos a tres de hasta 3 cm cada una, sin invasión vascular macroscópica ni extensión extrahepática.',
  'No confirma elegibilidad, inscripción ni prioridad de trasplante. Verificar protocolo del centro y contexto de tratamientos previos.','f459',[3,3,0,0],'Dentro de criterios clásicos');
grupo('Neumología')('gold','Grado espirométrico de obstrucción al flujo aéreo','GOLD','Gradúa la obstrucción en pacientes con enfermedad pulmonar obstructiva crónica confirmada.',
  [n('r','Volumen espiratorio del primer segundo / capacidad vital forzada posbroncodilatador','razón de 0 a 1',0,1),n('f','Volumen espiratorio del primer segundo posbroncodilatador','% del previsto',1,200)],
  d=>{exigir(d.r<.7,'La razón no es inferior a 0,70. No asignar este grado.','r');return v(d.f>=80?'GOLD 1':d.f>=50?'GOLD 2':d.f>=30?'GOLD 3':'GOLD 4')},
  'Con razón <0,70, los cortes del porcentaje previsto son 80, 50 y 30.',
  'Solo clasifica obstrucción espirométrica. No asigna grupos clínicos de síntomas y exacerbaciones.','f652b',[.6,50],'GOLD 2');
const clase=(area,id,titulo,sigla,uso,campo,categorias,nombres,nota,refs,i,ejemplo)=>{
  grupo(area)(id,titulo,sigla,uso,[opcion('perfil',campo,categorias)],d=>v(nombres[d.perfil]),
    'Selecciona el perfil clínico observado. '+categorias.map((c,j)=>nombres[j]+' — '+c.toLowerCase()).join('. ')+'.',
    nota,refs,[i],ejemplo);
};
const romanos=['Clase I','Clase II','Clase III','Clase IV'];
clase('Cardiología','nyha','Limitación funcional por insuficiencia cardiaca','NYHA','Registra tolerancia al esfuerzo en insuficiencia cardiaca sintomática actual o previa.',
  'Síntomas atribuibles a insuficiencia cardiaca',['Actividad habitual sin limitación','Síntomas con actividad habitual, reposo cómodo','Síntomas con esfuerzos menores que los habituales, reposo cómodo','Síntomas en reposo con intolerancia a toda actividad'],romanos,
  'Distinguir limitaciones pulmonares o musculoesqueléticas. La clase funcional puede cambiar con el tiempo.','f270',2,'Clase III');
clase('Cardiología','etapa-cardiaca','Estadio evolutivo de insuficiencia cardiaca','ACC/AHA','Clasifica desde la presencia de factores de riesgo hasta enfermedad avanzada.',
  'Estadio más avanzado documentado',['Riesgo sin síntomas, cardiopatía estructural ni marcadores anormales','Sin síntomas con cambios estructurales, presiones de llenado altas o biomarcadores cardiacos anormales sin otra causa','Cardiopatía con síntomas actuales o previos de insuficiencia cardiaca','Síntomas marcados que interfieren con la vida diaria y hospitalizaciones repetidas pese al tratamiento optimizado'],
  ['A · En riesgo','B · Preinsuficiencia','C · Sintomática actual o previa','D · Avanzada'],
  'La desaparición de síntomas no devuelve al estadio B a quien ya presentó insuficiencia sintomática. Confirmar antecedentes y pruebas objetivas.','f973',2,'C · Sintomática actual o previa');
clase('Cardiología','killip','Insuficiencia cardiaca durante el infarto agudo','Killip','Describe el grado de compromiso hemodinámico durante la presentación de un infarto.',
  'Hallazgo más grave',['Sin signos de congestión','Tercer ruido o estertores basales sin edema pulmonar franco','Edema agudo de pulmón','Choque cardiogénico'],romanos,
  'Reevaluar si cambia la situación clínica. No retrasar reperfusión ni tratamiento del choque.','f561e',2,'Clase III');
clase('Neumología','disnea','Limitación por disnea durante actividades cotidianas','mMRC','Clasifica el impacto funcional de la disnea crónica en un paciente estable.',
  'Situación que mejor describe la disnea',['Solo al realizar ejercicio intenso','Al caminar deprisa o subir una pendiente ligera','Camina más despacio que sus pares o se detiene al caminar a su paso','Necesita parar tras unos cien metros o pocos minutos en terreno llano','No puede salir de casa o siente disnea al vestirse'],
  ['Grado 0','Grado 1','Grado 2','Grado 3','Grado 4'],
  'No evalúa la gravedad de la disnea aguda. Considera otras causas de limitación de la marcha.','f465',3,'Grado 3');
clase('Cirugía y anestesia','mallampati','Visibilidad de la orofaringe antes de intubación','Mallampati modificado','Documenta la exploración orofaríngea en un paciente colaborador sentado, con boca abierta y lengua extendida sin fonar.',
  'Estructuras visibles',['Paladar blando, fauces, úvula y pilares','Paladar blando, fauces y úvula sin pilares completos','Paladar blando y base de la úvula','Solo paladar duro'],romanos,
  'Aporta un componente del examen de vía aérea. Una clase baja no excluye dificultad de intubación.','f472d',1,'Clase II');
clase('Neurología','rankin','Discapacidad funcional después de un ictus','Rankin modificada','Registra dependencia funcional en un momento de seguimiento definido.',
  'Estado funcional',['Sin síntomas','Síntomas sin pérdida de actividades habituales','Perdió actividades previas pero mantiene autonomía personal','Necesita ayuda, camina sin asistencia','Necesita ayuda para caminar y para cuidados personales','Encamado, incontinente y requiere cuidados constantes','Fallecimiento'],
  ['Grado 0','Grado 1','Grado 2','Grado 3','Grado 4','Grado 5','Grado 6'],
  'Registrar la fecha de evaluación y distinguir la situación previa al ictus del estado actual.','f474',3,'Grado 3');
clase('Gastroenterología','esofagitis','Grado endoscópico de esofagitis erosiva','Los Ángeles','Clasifica las roturas mucosas por extensión y continuidad entre pliegues durante endoscopia.',
  'Hallazgo endoscópico de mayor grado',['Lesiones de hasta 5 mm sin unir las crestas de dos pliegues','Alguna lesión mayor de 5 mm sin unir las crestas','Lesiones que unen crestas y afectan menos del 75 % de la circunferencia','Lesiones que afectan al menos el 75 % de la circunferencia'],
  ['Grado A','Grado B','Grado C','Grado D'],
  'Solo para esofagitis erosiva documentada. Una mucosa sin erosiones no corresponde al grado A.','f497',1,'Grado B');
grupo('Neurología')('fisher','Sangrado subaracnoideo y extensión ventricular','Fisher modificado','Gradúa los hallazgos de la tomografía inicial en hemorragia subaracnoidea aneurismática.',
  [opcion('s','Sangre subaracnoidea',['No visible','Capa fina menor de 1 mm','Capa gruesa de 1 mm o más']),b('v','Hemorragia intraventricular')],
  d=>{exigir(d.s||!d.v,'La hemorragia intraventricular aislada requiere clasificación especializada.','s');return v(d.s?2*d.s-1+d.v:0,'',0,'Grado')},
  'Cero sin sangre visible. La capa fina corresponde a 1 y la gruesa a 3. La extensión ventricular añade un grado.',
  'No es la escala original de Fisher. No descarta hemorragia si la tomografía inicial es negativa.','f470b',[2,1],4);
gi('lille','Respuesta a corticoides en hepatitis asociada al alcohol','Lille al día 7','Cuantifica respuesta tras siete días de tratamiento en hepatitis grave asociada al alcohol.',
  [edad,n('a','Albúmina basal antes de infusiones','g/L',1,80),n('b0','Bilirrubina inicial','µmol/L',0.1,3000),
   n('b7','Bilirrubina al día 7','µmol/L',0.1,3000),{...cr,nombre:'Creatinina basal'},n('tp','Tiempo de protrombina inicial, no INR','s',1,200)],
  d=>{const r=3.19-.101*d.edad+.147*d.a+.0165*(d.b0-d.b7)-.206*(d.cr>=1.3)-.0065*d.b0-.0096*d.tp;return v(1/(1+Math.exp(r)),'',4)},
  '1 / (1 + exp(R)). R = 3,19 − 0,101 × edad + 0,147 × albúmina + 0,0165 × (bilirrubina inicial − final) − 0,206 si creatinina ≥1,3 − 0,0065 × bilirrubina inicial − 0,0096 × tiempo de protrombina.',
  'Confirmar unidades internacionales y día de extracción. No intercambiar con versiones de cuatro días ni modificar el tratamiento por el índice aislado.','f523e',[55,30,300,250,1,20],.325633767);
gi('harvey','Actividad clínica de la enfermedad de Crohn','Harvey–Bradshaw','Permite seguir síntomas del día anterior y hallazgos clínicos en enfermedad de Crohn conocida.',
  [opcion('salud','Estado general',['Muy bueno','Algo inferior al habitual','Malo','Muy malo','Pésimo']),opcion('dolor','Dolor abdominal',['Ninguno','Leve','Moderado','Intenso']),n('liq','Evacuaciones líquidas del día anterior','',0,100,true),
   opcion('masa','Masa abdominal',['Ausente','Dudosa','Definida','Definida y dolorosa']),
   ...['Artralgia','Uveítis','Eritema nudoso','Aftas orales','Pioderma gangrenoso','Fisura anal','Fístula nueva','Absceso'].map((x,i)=>b('com'+i,x))],
  d=>v(Object.values(d).reduce((s,x)=>s+x,0),'puntos',0),
  'Estado general de 0 a 4, dolor y masa de 0 a 3 según orden, más una unidad por deposición líquida y por complicación presente.',
  'La actividad clínica puede diferir de la inflamación objetiva. Descartar causas intercurrentes de diarrea.','f619f f619g',[1,2,4,0,1,0,0,0,0,0,0,0],8);
onc('galad','Modelo de biomarcadores para carcinoma hepatocelular','GALAD','Calcula el índice de detección en adultos con enfermedad hepática crónica cuando están disponibles los tres biomarcadores.',
  [edad,sexo,n('afp','Alfafetoproteína total','ng/mL',.001,1e7),n('l','Fracción L3','%',0,100),n('p','Des-gamma-carboxiprotrombina','ng/mL',.001,1e7)],
  d=>v(-10.08+.09*d.edad+1.67*(d.sexo===0)+2.34*Math.log10(d.afp)+.04*d.l+1.33*Math.log10(d.p),'',3),
  '−10,08 + 0,09 × edad + 1,67 si masculino + 2,34 × log₁₀(AFP) + 0,04 × AFP-L3 porcentual + 1,33 × log₁₀(DCP).',
  'Índice sin transformar, no porcentaje ni diagnóstico. Solo con resultados cuantificables en las unidades indicadas. No introducir DCP en mAU/mL.','f630 f630g',[60,0,10,5,10],.86);
grupo('Ginecología y obstetricia')('iota','Características ecográficas de masas anexiales','Reglas simples IOTA','Integra rasgos de benignidad y malignidad en una masa anexial evaluada por ecografía experta.',
  [b('uni','Lesión unilocular sin componente sólido'),b('min','Componente sólido presente menor de 7 mm en su mayor diámetro'),b('sombra','Sombras acústicas'),b('regular','Lesión multilocular lisa menor de 100 mm sin componente sólido'),
   b('sol','Tumor sólido irregular'),b('asc','Ascitis'),b('pap','Al menos cuatro proyecciones papilares'),b('irr','Lesión multilocular sólida irregular ≥100 mm'),opcion('color','Puntuación Doppler',['1 · Sin flujo','2 o 3 · Flujo intermedio','4 · Flujo muy intenso'])],
  d=>{
    exigir(d.uni+d.regular+d.sol+d.irr<=1,'Selecciona una sola morfología predominante.','uni');
    exigir(!(d.uni||d.regular)||!(d.min||d.pap),'La morfología sin componente sólido contradice los hallazgos.','min');
    const benigno=d.uni||d.min||d.sombra||d.regular||d.color===0;
    const maligno=d.sol||d.asc||d.pap||d.irr||d.color===2;
    return v(benigno&&!maligno?'Patrón benigno':maligno&&!benigno?'Patrón maligno':'Indeterminado');
  },'Los primeros cuatro rasgos y ausencia de flujo son indicadores B. Los siguientes cuatro y flujo muy intenso son M. Ambas familias o ninguna dan resultado indeterminado.',
  'Son reglas cualitativas, no histología ni probabilidad numérica del modelo de riesgo. Las lesiones indeterminadas requieren caracterización adicional.','f565f f565g',[1,0,0,0,0,0,0,0,0],'Patrón benigno');
const nt=n('nt','Fracción aminoterminal del propéptido natriurético tipo B','pg/mL',0,500000);
const cardiaca=grupo('Cardiología');
cardiaca('gillmore','Estadio de amiloidosis cardiaca por función renal y péptido natriurético','Gillmore','Estratifica la amiloidosis cardiaca por transtiretina confirmada.',
  [nt,n('fil','Filtrado glomerular estimado','mL/min/1,73 m²',0,250)],d=>etapa(1+Number(d.nt>3000)+Number(d.fil<45)),
  'Estadios I, II y III con cero, uno o dos hallazgos. Péptido >3000 y filtrado <45.',
  'No utilizar para diagnosticar amiloidosis ni para estadificar la variedad por cadenas ligeras.','f650 f655g',[3000,44],'II');
cardiaca('grogan','Estadio de amiloidosis cardiaca por troponina y péptido natriurético','Grogan','Estratifica la cardiomiopatía por transtiretina de tipo silvestre.',
  [nt,n('tn','Troponina T','ng/mL',0,1000)],d=>etapa(1+Number(d.nt>3000)+Number(d.tn>.05)),
  'Estadios I, II y III con cero, uno o dos marcadores altos. Cortes estrictos de >3000 pg/mL y >0,05 ng/mL.',
  'Comprobar ensayo y unidades de troponina T. No sustituir por troponina I.','f655 f655g',[3001,.051],'III');
grupo('Urología')('gleason','Grupo de grado del adenocarcinoma de próstata','Gleason · ISUP','Convierte los dos patrones comunicados por anatomía patológica al grupo de grado correspondiente.',
  [n('p','Patrón primario','',3,5,true),n('s','Segundo patrón comunicado','',3,5,true)],
  d=>{const x=d.p+d.s;return [v(x,'',0,'Suma de Gleason'),v(x===6?1:x===7?(d.p===3?2:3):x===8?4:5,'',0,'Grupo de grado')]},
  'Suma 6 equivale a grupo 1. Los patrones 3 + 4 y 4 + 3 son grupos 2 y 3. Suma 8 equivale a 4 y sumas 9–10 a 5.',
  'Introducir patrones ya asignados por patología. No decide qué componente elegir si hay patrones terciarios.','f665 f665a',[4,3],7);
clase('Oncología','karnofsky','Capacidad funcional en pacientes con cáncer','Karnofsky','Registra el grado de autonomía y necesidades de asistencia en adultos con cáncer.',
  'Funcionamiento observado',['Fallecimiento','Situación agónica','Muy enfermo, necesita soporte activo e ingreso','Discapacidad grave que requiere hospitalización','Requiere cuidados y asistencia especiales','Necesita ayuda considerable y atención médica frecuente','Requiere ayuda ocasional y realiza la mayoría de cuidados propios','Se cuida, sin capacidad para actividad habitual o trabajo activo','Actividad normal con esfuerzo y algunos síntomas','Actividad normal con manifestaciones menores','Actividad normal sin síntomas ni signos de enfermedad'],
  Array.from({length:11},(_,i)=>10*i+' %'),'Usar valoración funcional integral. No convertir automáticamente a otras escalas de desempeño.','f556e',6,'60 %');
clase('Neurología','hunt-hess','Gravedad clínica de la hemorragia subaracnoidea aneurismática','Hunt y Hess','Clasifica la presentación neurológica en una hemorragia aneurismática confirmada.',
  'Perfil clínico',['Sin síntomas o cefalea leve con rigidez mínima','Cefalea moderada o intensa y rigidez sin déficit salvo pares craneales','Somnolencia, confusión o déficit focal leve','Estupor o hemiparesia moderada a grave','Coma profundo con rigidez de descerebración o situación agónica'],
  ['Grado I','Grado II','Grado III','Grado IV','Grado V'],'Graduación clínica sin corrección por comorbilidad. Sedación y otros factores pueden impedir asignar grado.','f589e',2,'Grado III');
clase('Neurología','fisher-original','Extensión tomográfica de la hemorragia subaracnoidea','Fisher original','Describe la distribución de sangre en la tomografía inicial en hemorragia subaracnoidea.',
  'Patrón en tomografía',['Sin sangre visible','Sangre difusa o capas verticales menores de 1 mm','Coágulo localizado o capa de al menos 1 mm','Coágulo intraventricular o intracerebral con sangre subaracnoidea difusa o ausente'],
  ['Grado 1','Grado 2','Grado 3','Grado 4'],'Clasificación original. Para patrones superpuestos confirmar con neurorradiología. No confundir con Fisher modificado.','f692',2,'Grado 3');
clase('Gastroenterología','forrest','Estigmas de hemorragia en la úlcera péptica','Forrest','Clasifica signos endoscópicos de sangrado actual o reciente en una úlcera péptica.',
  'Hallazgo endoscópico',['Hemorragia arterial en chorro','Sangrado activo rezumante','Vaso visible sin sangrado','Coágulo adherido','Mancha plana pigmentada','Base limpia'],
  ['Ia','Ib','IIa','IIb','IIc','III'],'No utilizar para hemorragia varicosa. Requiere descripción endoscópica adecuada.','f700e',2,'IIa');
clase('Gastroenterología','bristol','Consistencia de las heces','Bristol','Registra la forma predominante de las deposiciones durante el seguimiento intestinal.',
  'Aspecto predominante',['Bolas duras separadas','Cilindro grumoso','Cilindro con grietas superficiales','Cilindro liso y blando','Fragmentos blandos bien delimitados','Fragmentos pastosos de bordes irregulares','Líquida sin fragmentos sólidos'],
  Array.from({length:7},(_,i)=>'Tipo '+(i+1)),'Describe consistencia. No determina causa, gravedad ni necesidad de estudios.','f869',3,'Tipo 4');
