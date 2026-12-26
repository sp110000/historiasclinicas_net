import {grupo, opcion, valor as v, puntos} from './motor.js';

// Cada criterio declara sus alternativas clínicas en orden y sus puntos.
// Los campos arrancan vacíos. Un dato desconocido no vale automáticamente cero.
const si=(nombre,p=1)=>[nombre,['No','Sí'],[0,p]];
const opciones=(nombre,etiquetas,pesos)=>[nombre,etiquetas,pesos];
const escala=area=>(id,titulo,sigla,uso,criterios,limite,refs,ejemplo,esperado,extra)=>{
  const campos=criterios.map(([nombre,etiquetas,pesos],i)=>{
    if(etiquetas.length!==pesos.length)throw Error(id);
    return opcion('item'+i,nombre,etiquetas);
  });
  const max=criterios.reduce((s,c)=>s+Math.max(...c[2]),0);
  const metodo=criterios.map(([nombre,etiquetas,pesos])=>
    nombre+' ('+etiquetas.map((e,i)=>e+' = '+pesos[i]).join(', ')+')').join('. ');
  grupo(area)(id,titulo,sigla,uso,campos,d=>{
    const total=criterios.reduce((s,c,i)=>s+c[2][d['item'+i]],0);
    const valor=Number.isInteger(total)?puntos(total,max):v(total,'de '+max,1,'Puntuación');
    return extra?[valor,v(extra(total),'',0,'Interpretación')]:valor;
  },'Suma de puntos. '+metodo+'.',limite,refs,ejemplo,esperado);
};
const ped=escala('Pediatría'),urg=escala('Urgencias'),neuro=escala('Neurología');
const cv=escala('Cardiología'),hem=escala('Hematología'),onc=escala('Oncología');
const cir=escala('Cirugía y anestesia'),gi=escala('Gastroenterología');
const agudo='La sospecha clínica exige evaluación inmediata. Una puntuación baja no descarta la enfermedad.';
const ictus='No retrases la activación del protocolo de ictus, la glucemia ni la neuroimagen por calcular la escala.';
const estrat='Complementa la evaluación clínica. El resultado aislado no determina ingreso, alta ni tratamiento.';
const ecg=si('Electrocardiograma anormal');
const dm=si('Diabetes mellitus'),hta=si('Hipertensión arterial');
const nausea=si('Náuseas o vómito'),anorexia=si('Anorexia'),migracion=si('Migración del dolor a fosa ilíaca derecha');
const fid=si('Dolor a la palpación en fosa ilíaca derecha',2);
ped('torsion','Sospecha de torsión testicular','TWIST','Valora el escroto agudo en niños y adolescentes.',
  [si('Edema testicular',2),si('Testículo duro',2),si('Reflejo cremastérico ausente'),nausea,si('Testículo elevado')],
  'La sospecha de torsión requiere valoración quirúrgica urgente. No demorarla para completar una escala.','f35b',[1,1,1,0,1],6);
ped('crup','Gravedad del crup infantil','Westley','Cuantifica la obstrucción de vía aérea superior en niños de hasta seis años con crup.',
  [si('Desorientación',5),opciones('Cianosis',['Ausente','Con agitación','En reposo'],[0,4,5]),
   opciones('Estridor',['Ausente','Con agitación','En reposo'],[0,1,2]),
   opciones('Entrada de aire',['Normal','Disminuida','Muy disminuida'],[0,1,2]),
   opciones('Retracciones',['Ausentes','Leves','Moderadas','Intensas'],[0,1,2,3])],
  'El sueño fisiológico no equivale a desorientación. Ante compromiso respiratorio, prioriza el manejo de la vía aérea.','f5',[0,0,2,1,2],5);
ped('apendicitis-infantil','Probabilidad clínica de apendicitis en niños','PAS','Pondera hallazgos al evaluar dolor abdominal con sospecha de apendicitis.',
  [migracion,anorexia,nausea,si('Temperatura ≥38 °C'),fid,si('Dolor derecho inferior al toser, saltar o percutir',2),si('Leucocitos >10 000/µL'),si('Neutrófilos absolutos >7500/µL')],
  agudo,'f240b',[1,1,0,1,1,1,1,0],8);
urg('alvarado','Sospecha de apendicitis en adultos','Alvarado','Organiza síntomas, signos y hemograma ante dolor abdominal agudo.',
  [migracion,anorexia,nausea,fid,si('Dolor a la descompresión'),si('Temperatura >37,3 °C'),si('Leucocitos >10 000/µL',2),si('Neutrófilos ≥75 % o desviación izquierda')],
  agudo,'f1009b',[1,0,1,1,1,0,1,0],7);
neuro('thrive','Pronóstico inicial del ictus isquémico','THRIVE','Resume edad, gravedad neurológica y comorbilidades tras un ictus isquémico.',
  [opciones('Edad en años',['18–59','60–79','80 o más'],[0,1,2]),opciones('Puntuación neurológica inicial NIHSS',['0–10','11–20','21–42'],[0,2,4]),hta,dm,si('Fibrilación auricular')],
  'Requiere una NIHSS previa. No usar para excluir reperfusión.','f96',[1,2,0,1,0],6);
neuro('rope','Relación del foramen oval permeable con el ictus','RoPE','Estima la posible atribución de un ictus criptogénico al foramen oval permeable en adultos.',
  [opciones('Edad en años',['18–29','30–39','40–49','50–59','60–69','70 o más'],[5,4,3,2,1,0]),si('Sin hipertensión'),si('Sin diabetes'),si('Sin ictus previo ni ataque isquémico transitorio'),si('No fuma'),si('Infarto cortical en imágenes')],
  'Solo después del estudio etiológico. No establece causalidad ni decide cierre del defecto.','f151 f151b',[2,1,0,1,1,1],7);
neuro('rosier','Reconocimiento de ictus en urgencias','ROSIER','Valora déficits de inicio agudo en adultos tras comprobar la glucemia.',
  [si('Síncope o pérdida de conciencia',-1),si('Actividad convulsiva',-1),si('Asimetría facial nueva'),si('Debilidad asimétrica nueva en brazos'),si('Debilidad asimétrica nueva en piernas'),si('Alteración nueva del habla'),si('Defecto nuevo del campo visual')],
  ictus,'f153b',[1,0,1,1,0,1,0],2);
neuro('lams','Déficit motor prehospitalario por posible ictus','LAMS','Gradúa el déficit motor durante el traslado de un paciente con sospecha de ictus.',
  [si('Asimetría facial'),opciones('Brazo',['Se mantiene','Desciende','Cae rápidamente'],[0,1,2]),opciones('Prensión manual',['Normal','Débil','Ausente'],[0,1,2])],
  ictus,'f499',[1,1,2],4);
cv('chads','Riesgo embólico clásico en fibrilación auricular','CHADS₂','Reconstruye la escala histórica de riesgo de ictus en fibrilación auricular no valvular.',
  [si('Insuficiencia cardiaca'),hta,si('Edad ≥75 años'),dm,si('Ictus o ataque isquémico transitorio previo',2)],
  'Versión histórica. Revisa la escala recomendada por la guía vigente antes de decidir anticoagulación.','f846',[1,0,1,0,1],4);
cv('oesil','Pronóstico a un año tras síncope','OESIL','Estratifica la mortalidad a doce meses en adultos evaluados por síncope.',
  [si('Edad >65 años'),si('Enfermedad cardiovascular previa'),si('Síncope sin pródromos'),ecg],estrat,'f272',[0,1,1,1],3);
urg('sincope','Riesgo de complicaciones tempranas del síncope','San Francisco','Busca factores de desenlaces graves a siete días tras la valoración inicial del síncope.',
  [si('Antecedente de insuficiencia cardiaca'),si('Hematocrito <30 %'),si('Cambio electrocardiográfico nuevo o ritmo no sinusal'),si('Disnea'),si('Presión sistólica al triaje <90 mmHg')],
  'No aplicar en pérdida de conciencia por trauma, intoxicación o convulsión. No determina el alta.','f164',[1,0,0,0,0],1,
  s=>s?'Regla positiva por al menos un criterio':'Ningún criterio presente');
gi('aims','Pronóstico de la hemorragia digestiva alta','AIMS65','Estima gravedad al ingreso en adultos con sangrado digestivo alto.',
  [si('Albúmina <3 g/dL'),si('Razón internacional normalizada >1,5'),si('Alteración del estado mental'),si('Presión sistólica ≤90 mmHg'),si('Edad >65 años')],
  'Umbral de edad de la publicación original de Saltzman. Prioriza estabilización. No predice por sí sola la necesidad de endoscopia.','f933c',[1,1,0,1,0],3);
urg('celulitis','Probabilidad de celulitis en la pierna','ALT-70','Apoya el diagnóstico diferencial de eritema de extremidad inferior en adultos en urgencias.',
  [si('Afectación unilateral',3),si('Leucocitos ≥10 000/µL'),si('Frecuencia cardiaca ≥90 lat/min'),si('Edad ≥70 años',2)],
  'Evitar en pie diabético ulcerado, quemaduras, heridas penetrantes, cirugía reciente o antibióticos intravenosos recientes.','f951',[1,0,1,1],6);
urg('scorten','Gravedad de la necrólisis epidérmica tóxica','SCORTEN','Estima gravedad durante las primeras 24 horas en pacientes con necrólisis epidérmica.',
  [si('Edad >40 años'),si('Neoplasia maligna'),si('Frecuencia cardiaca >120 lat/min'),si('Desprendimiento epidérmico inicial >10 % de superficie corporal'),si('Urea sérica >10 mmol/L'),si('Glucosa >14 mmol/L'),si('Bicarbonato <20 mmol/L')],
  'Las unidades de urea y glucosa son mmol/L. No confundir urea con nitrógeno ureico. Requiere valoración especializada urgente.','f176d',[1,0,1,1,0,0,1],4);
cir('apfel','Riesgo de náuseas y vómitos posoperatorios','Apfel simplificado','Valora factores de riesgo antes de la anestesia general en adultos.',
  [si('Sexo femenino'),si('No fuma'),si('Antecedente de náuseas o vómitos posoperatorios o cinetosis'),si('Uso previsto de opioides posoperatorios')],
  'No utilizar la variante adulta en niños. El riesgo varía con la técnica anestésica.','f1015b',[1,1,0,1],3);
cir('aub','Riesgo cardiovascular en cirugía no cardiaca','AUB-HAS2','Estratifica el riesgo de complicaciones cardiovasculares perioperatorias en adultos.',
  [si('Antecedente de cardiopatía'),si('Angina o disnea'),si('Edad ≥75 años'),si('Hemoglobina <12 g/dL'),si('Cirugía vascular arterial'),si('Cirugía de emergencia')],
  estrat,'f925b',[1,0,1,0,1,0],3);
cir('ariscat','Riesgo de complicaciones pulmonares posoperatorias','ARISCAT','Estima riesgo respiratorio preoperatorio en adultos sometidos a cirugía.',
  [opciones('Edad en años',['18–50','51–80','Más de 80'],[0,3,16]),
   opciones('Saturación de oxígeno al aire ambiente',['≥96 %','91–95 %','≤90 %'],[0,8,24]),
   si('Infección respiratoria en el último mes',17),si('Hemoglobina ≤10 g/dL',11),
   opciones('Incisión',['Periférica','Abdominal superior','Intratorácica'],[0,15,24]),
   opciones('Duración prevista',['Menos de 2 horas','2 a 3 horas','Más de 3 horas'],[0,16,23]),si('Cirugía urgente',8)],
  'Usa los valores previos a la cirugía. No extrapolar sin comprobar población y tipo de intervención.','f955c f955b f955e',[1,1,0,0,1,1,0],42,
  s=>s<26?'Riesgo bajo':s<45?'Riesgo intermedio':'Riesgo alto');
cv('timi-st','Pronóstico del infarto con elevación del segmento ST','TIMI STEMI','Estima el riesgo de mortalidad a 30 días en la presentación inicial de un infarto con elevación del ST.',
  [opciones('Edad en años',['18–64','65–74','75 o más'],[0,2,3]),si('Diabetes, hipertensión o angina previa'),si('Presión sistólica <100 mmHg',3),si('Frecuencia cardiaca >100 lat/min',2),si('Clase de Killip II a IV',2),si('Peso <67 kg'),si('Elevación anterior del ST o bloqueo de rama izquierda'),si('Más de cuatro horas hasta el tratamiento')],
  'Derivada en candidatos a fibrinólisis. No retrasar reperfusión.','f51 f51b',[2,1,1,0,0,0,1,0],8);
cv('timi-sin-st','Riesgo en angina inestable e infarto sin elevación del segmento ST','TIMI UA/NSTEMI','Estratifica eventos isquémicos a 14 días ante síndrome coronario agudo sin elevación persistente del ST.',
  [si('Edad ≥65 años'),si('Al menos tres factores coronarios entre hipertensión, diabetes, tabaquismo actual, hipercolesterolemia y antecedentes familiares'),si('Estenosis coronaria conocida ≥50 %'),si('Uso de aspirina en los últimos siete días'),si('Dos o más episodios de angina en 24 horas'),si('Desviación del ST ≥0,5 mm'),si('Marcadores cardiacos elevados')],
  'No sustituye el electrocardiograma ni las troponinas seriadas.','f52',[1,1,0,0,1,0,1],4);
cv('atria','Riesgo de hemorragia en fibrilación auricular con warfarina','ATRIA','Pondera el riesgo hemorrágico en adultos con fibrilación auricular tratados con warfarina.',
  [si('Anemia con hemoglobina <13 g/dL en hombres o <12 en mujeres',3),si('Filtrado glomerular <30 mL/min/1,73 m² o diálisis',3),si('Edad ≥75 años',2),si('Hemorragia previa'),hta],
  'No retirar anticoagulación basándose solo en el puntaje.','f921c',[1,0,1,1,0],6);
const previo='Trombosis venosa profunda o embolia pulmonar previa';
const vte='Evalúa también sangrado y contraindicaciones. La puntuación no prescribe profilaxis.';
hem('padua','Riesgo de trombosis durante hospitalización médica','Padua','Estima el riesgo tromboembólico venoso en adultos hospitalizados por patología médica.',
  [si('Cáncer metastásico o quimioterapia o radioterapia en los últimos seis meses',3),si(previo,3),si('Reposo previsto de al menos tres días, salvo ir al baño',3),si('Trombofilia conocida',3),si('Cirugía o trauma en el último mes',2),si('Edad ≥70 años'),si('Insuficiencia cardiaca o respiratoria'),si('Infarto agudo de miocardio o ictus isquémico'),si('Infección aguda o enfermedad reumatológica activa'),si('Índice de masa corporal ≥30 kg/m²'),si('Tratamiento hormonal actual')],
  vte,'f293',[0,0,1,0,0,1,0,0,1,0,0],5,s=>s>=4?'Riesgo alto':'Por debajo del umbral de alto riesgo');
const improve=[si(previo,3),si('Trombofilia conocida',2),si('Parálisis actual de extremidad inferior',2),si('Cáncer actual',2),si('Inmovilización ≥7 días'),si('Estancia en cuidados intensivos o coronarios'),si('Edad >60 años')];
hem('improve','Riesgo de tromboembolia en pacientes médicos ingresados','IMPROVE VTE','Evalúa el riesgo trombótico durante el ingreso con el modelo de siete variables.',
  improve,vte,'f553d f553e',[1,0,0,0,1,1,1],6);
hem('improve-dd','Riesgo de tromboembolia hospitalaria con dímero D','IMPROVE-DD','Amplía la estimación en pacientes médicos hospitalizados cuando hay dímero D disponible.',
  [...improve,si('Dímero D ≥2 veces el límite superior normal del ensayo',2)],vte,'f553e f554',[0,1,0,1,0,0,1,1],7);
onc('khorana','Riesgo de trombosis al iniciar quimioterapia','Khorana','Estratifica tromboembolia venosa antes de comenzar quimioterapia ambulatoria.',
  [opciones('Sitio tumoral',['Otro','Pulmón, linfoma, ginecológico, vejiga o testículo','Estómago o páncreas'],[0,1,2]),si('Plaquetas ≥350 ×10⁹/L'),si('Hemoglobina <10 g/dL o tratamiento con estimulantes de la eritropoyesis'),si('Leucocitos >11 ×10⁹/L'),si('Índice de masa corporal ≥35 kg/m²')],
  'Usa el hemograma previo a quimioterapia. '+vte,'f559e',[2,1,0,0,0],3);
urg('ginebra','Probabilidad clínica de embolia pulmonar','Ginebra revisada','Estima probabilidad previa a pruebas en adultos estables con sospecha de embolia pulmonar.',
  [si('Edad >65 años'),si(previo,3),si('Cirugía o fractura en el último mes',2),si('Cáncer activo',2),si('Dolor unilateral de miembro inferior',3),si('Hemoptisis',2),opciones('Frecuencia cardiaca en lat/min',['Menos de 75','75–94','95 o más'],[0,3,5]),si('Dolor a la palpación venosa profunda y edema unilateral',4)],
  'Versión revisada original de tres niveles. No confirma ni descarta por sí sola una embolia.','f646',[1,0,0,0,1,0,1,0],7,
  s=>s<=3?'Probabilidad baja':s<=10?'Probabilidad intermedia':'Probabilidad alta');
cv('bova','Complicaciones tempranas de la embolia pulmonar estable','Bova','Estratifica complicaciones a 30 días en embolia pulmonar confirmada sin inestabilidad hemodinámica.',
  [si('Presión sistólica de 90 a 100 mmHg',2),si('Troponina elevada',2),si('Disfunción ventricular derecha por ecografía o tomografía',2),si('Frecuencia cardiaca ≥110 lat/min')],
  'No aplicar ante hipotensión persistente, shock ni presión sistólica inferior a 90 mmHg.','f884 f884b',[0,1,1,1],5,
  s=>s<3?'Estadio I':s<5?'Estadio II':'Estadio III');
const mayor60=si('Edad >60 años'),ldh=si('Lactato deshidrogenasa por encima del límite superior normal'),avanzado=si('Estadio III o IV de Ann Arbor');
const ipi=[mayor60,ldh,avanzado,si('Estado funcional ECOG ≥2'),si('Más de un sitio extranodal')];
const onco='Usa datos basales antes del tratamiento. El pronóstico individual depende también del subtipo y de la terapia.';
hem('ipi','Pronóstico del linfoma difuso de células B grandes','IPI y R-IPI','Clasifica riesgo al diagnóstico y muestra la agrupación revisada en la era del rituximab.',
  ipi,onco,'f566 f566d',[1,0,1,0,0],2,s=>s===0?'R-IPI muy bueno':s<=2?'R-IPI bueno':'R-IPI desfavorable');
hem('cns-ipi','Riesgo de recaída neurológica del linfoma difuso de células B grandes','CNS-IPI','Estima el riesgo de recaída en sistema nervioso central al diagnóstico.',
  [...ipi,si('Infiltración renal o suprarrenal')],onco,'f785d f566',[1,1,0,1,0,1],4);
hem('flipi','Pronóstico del linfoma folicular','FLIPI','Pondera la extensión y los hallazgos de laboratorio al diagnóstico del linfoma folicular.',
  [mayor60,avanzado,ldh,si('Hemoglobina <12 g/dL'),si('Más de cuatro áreas ganglionares afectadas')],onco,'f695b',[0,1,0,1,1],3);
const ighv=si('Gen de la región variable de la cadena pesada de inmunoglobulina sin mutar (IGHV)');
hem('ips-e','Necesidad de tratamiento en leucemia linfocítica crónica temprana','IPS-E','Estratifica el tiempo hasta el primer tratamiento en enfermedad temprana asintomática.',
  [ighv,si('Linfocitos absolutos >15 ×10⁹/L'),si('Adenopatías palpables')],'No constituye indicación de iniciar tratamiento.','f567',[1,0,1],2);
hem('cll-ipi','Pronóstico de leucemia linfocítica crónica','CLL-IPI','Integra edad, estadio y perfil molecular en pacientes sin tratamiento previo.',
  [si('Edad >65 años'),si('Estadio Rai I–IV o Binet B–C'),si('Beta-2 microglobulina >3,5 mg/L',2),si(ighv[0],2),si('Deleción 17p o mutación TP53',4)],
  onco,'f784d',[1,0,1,1,0],5);
const torax=[opciones('Historia sugestiva de isquemia',['Poco','Moderadamente','Muy sugestiva'],[0,1,2]),
  opciones('Electrocardiograma',['Normal','Cambios inespecíficos de repolarización','Depresión significativa del ST'],[0,1,2]),
  opciones('Edad en años',['18–45','46–64','65 o más'],[0,1,2]),
  opciones('Factores de riesgo coronario entre hipertensión, dislipidemia, diabetes, obesidad, tabaquismo y antecedentes familiares',['Ninguno','Uno o dos','Tres o más, o aterosclerosis conocida'],[0,1,2])];
const pecho='Excluir primero infarto con elevación del ST y otras emergencias. No indica alta ni sustituye protocolos de troponinas seriadas.';
urg('hear','Dolor torácico antes de conocer la troponina','HEAR','Resume la sospecha clínica de síndrome coronario agudo en adultos sin resultado de biomarcadores.',
  torax,pecho,'f581a f581',[1,0,1,2],4);
urg('heart','Dolor torácico con troponina inicial','HEART','Estratifica el riesgo de eventos cardiacos en adultos con dolor torácico en urgencias.',
  [...torax,opciones('Troponina inicial respecto al límite superior del ensayo',['Hasta el límite','Mayor del límite y menor de 3 veces','3 veces o más'],[0,1,2])],
  pecho,'f581a f583',[2,1,2,1,0],6);
cv('hfpef','Insuficiencia cardiaca con fracción de eyección preservada','H₂FPEF','Explora la probabilidad de insuficiencia cardiaca ante disnea de esfuerzo inexplicada con fracción preservada.',
  [si('Índice de masa corporal >30 kg/m²',2),si('Dos o más antihipertensivos'),si('Fibrilación auricular paroxística o persistente',3),si('Presión sistólica pulmonar estimada >35 mmHg'),mayor60,si('Relación ecocardiográfica E/e′ >9')],
  'Necesita datos ecocardiográficos válidos. No extrapolar a disnea aguda ni fracción de eyección reducida.','f637a f637',[1,1,0,1,1,1],6);
urg('aorta','Sospecha de síndrome aórtico agudo','ADD-RS','Identifica categorías de alto riesgo de disección aórtica durante la evaluación inicial.',
  [si('Marfan u otra conectivopatía, antecedente familiar aórtico, valvulopatía aórtica, manipulación aórtica reciente o aneurisma torácico conocido'),
   si('Dolor torácico, dorsal o abdominal de inicio brusco, intenso o desgarrador'),
   si('Déficit de pulso, diferencia de presión sistólica, déficit neurológico focal con dolor, soplo nuevo de insuficiencia aórtica con dolor, hipotensión o choque')],
  'Solo un punto por categoría aunque existan varios signos. '+agudo,'f1006',[0,1,1],2);
gi('haps','Evolución inicial de la pancreatitis aguda','HAPS','Busca indicadores que impiden clasificar una pancreatitis aguda como probablemente leve al ingreso.',
  [si('Defensa o rebote abdominal'),si('Creatinina ≥2 mg/dL'),si('Hematocrito ≥43 % en hombres o ≥39,6 % en mujeres')],
  'Incluso sin criterios adversos se requiere seguimiento clínico. No determina el alta ni excluye complicaciones.','f642',[0,1,0],1);
hem('herdoo','Recurrencia trombótica en mujeres tras un primer episodio','HERDOO2','Estima riesgo de recurrencia tras 5 a 12 meses de anticoagulación por primera tromboembolia venosa no provocada en mujeres.',
  [si('Hiperpigmentación, edema o enrojecimiento en al menos una pierna'),si('Dímero D con ensayo VIDAS ≥250 µg/L durante anticoagulación'),si('Índice de masa corporal ≥30 kg/m²'),si('Edad ≥65 años')],
  'No usar en hombres ni intercambiar métodos de dímero D. No suspender anticoagulación solo por el resultado.','f612',[0,1,1,0],2);
hem('dash','Recurrencia venosa tras finalizar anticoagulación','DASH','Estratifica recurrencia tras una primera tromboembolia venosa no provocada ya tratada.',
  [si('Dímero D anormal aproximadamente un mes después de suspender anticoagulación',2),si('Edad ≤50 años'),opciones('Sexo y uso hormonal al inicio del evento',['Hombre','Mujer sin tratamiento hormonal','Mujer con tratamiento hormonal'],[1,0,-2])],
  'No interrumpir anticoagulación para calcular esta escala. No extrapolar a cáncer activo o episodios recurrentes.','f730',[0,1,2],-1);

const gine=escala('Ginecología y obstetricia');
const episodios=['Ninguno','1–2','3–4','5–6','7 o más'];
gine('puqe','Náuseas y vómitos durante el embarazo','PUQE-24','Cuantifica los síntomas de las últimas 24 horas para valorar su evolución durante la gestación.',
  [opciones('Horas de náusea en las últimas 24 horas, en horas enteras',['Ninguna','Hasta 1','2–3','4–6','Más de 6'],[1,2,3,4,5]),opciones('Episodios de vómito',episodios,[1,2,3,4,5]),opciones('Episodios de arcadas sin vómito',episodios,[1,2,3,4,5])],
  'Valora hidratación, tolerancia oral, pérdida de peso y diagnósticos alternativos. No sustituye la valoración de hiperémesis.','f219',[2,1,2],8,
  s=>s<=6?'Leve':s<=12?'Moderada':'Grave');
gine('perfil-fetal','Perfil biofísico fetal completo','PBF','Integra la prueba sin estrés y cuatro observaciones ecográficas en vigilancia fetal anteparto.',
  [si('Prueba sin estrés reactiva según edad gestacional',2),si('Al menos un episodio de respiración fetal ≥30 segundos en 30 minutos',2),si('Tres o más movimientos separados de cuerpo o extremidades en 30 minutos',2),si('Extensión con retorno a flexión o apertura y cierre de mano en 30 minutos',2),si('Bolsillo libre de cordón y partes fetales de al menos 2 × 2 cm',2)],
  'Variante clásica de cinco componentes. No puntuar estudios incompletos. El líquido escaso requiere valoración obstétrica independiente del total.','f885a f885b',[1,1,1,0,1],8);
gine('bishop-modificado','Madurez cervical por longitud del cuello uterino','Bishop modificado','Valora el cuello uterino previo a la inducción cuando se mide longitud en vez de borramiento.',
  [opciones('Dilatación cervical en cm',['Menor de 1','1 a 2','Mayor de 2 hasta 4','Mayor de 4'],[0,1,2,3]),
   opciones('Longitud cervical en cm',['Mayor de 4','2 a 4','1 a menos de 2','Menor de 1'],[0,1,2,3]),
   opciones('Estación respecto a las espinas ciáticas',['−3','−2','−1 o 0','+1 o +2'],[0,1,2,3]),
   opciones('Consistencia',['Firme','Intermedia','Blanda'],[0,1,2]),si('Posición media o anterior')],
  'Variante de 12 puntos del apéndice B.2. Los intervalos publicados se solapan a 2 cm. Aquí 2 cm vale un punto en ambos campos. Verifica la variante local.','f467c',[1,2,1,2,1],7);
cv('has-bled','Riesgo hemorrágico en fibrilación auricular','HAS-BLED','Identifica factores modificables de hemorragia en pacientes con fibrilación auricular.',
  [si('Presión sistólica >160 mmHg'),si('Diálisis, trasplante renal o creatinina >200 µmol/L'),si('Cirrosis o bilirrubina >2 veces el límite superior junto con transaminasas o fosfatasa alcalina >3 veces el límite'),si('Ictus previo'),si('Hemorragia mayor previa o predisposición hemorrágica'),si('INR inestable o tiempo en rango terapéutico <60 % con antagonistas de vitamina K'),si('Edad >65 años'),si('Uso de antiagregantes o antiinflamatorios no esteroideos'),si('Consumo de al menos ocho bebidas alcohólicas por semana')],
  'El componente de INR lábil aplica a antagonistas de vitamina K. Corregir riesgos modificables. No denegar anticoagulación por la escala aislada.','f620 f620d f620b',[1,1,0,1,0,0,1,1,0],5);
hem('vte-bleed','Riesgo hemorrágico durante anticoagulación estable por tromboembolia venosa','VTE-BLEED','Estima riesgo de sangrado después del primer mes de tratamiento de tromboembolia venosa.',
  [si('Cáncer activo',2),si('Hombre con presión sistólica basal ≥140 mmHg'),si('Hemoglobina <13 g/dL en hombres o <12 en mujeres',1.5),si('Antecedente de sangrado',1.5),si('Edad ≥60 años',1.5),si('Depuración de creatinina de 30 a menos de 60 mL/min',1.5)],
  'Evitar en depuración de creatinina <30 mL/min. El puntaje aislado no indica suspender tratamiento.','f13a f13b',[0,1,0,0,1,0],2.5,
  s=>s>=2?'Riesgo alto':'Riesgo bajo');
escala('Medicina familiar')('pen-fast','Probabilidad de alergia a la penicilina','PEN-FAST','Organiza antecedentes de reacción a penicilinas en adultos antes de una evaluación alergológica.',
  [si('Reacción en los últimos cinco años o fecha desconocida',2),si('Anafilaxia, angioedema o reacción cutánea grave',2),si('Necesitó tratamiento o se desconoce',1)],
  'Versión de Massachusetts para datos desconocidos. No autoriza exposición ni elimina la etiqueta. Una reacción cutánea grave contraindica la provocación incluso con puntaje bajo.','f267f',[1,0,1],3);
urg('lrinec','Indicadores de laboratorio de fascitis necrosante','LRINEC','Integra resultados iniciales si se sospecha infección necrosante de tejidos blandos en adultos.',
  [si('Proteína C reactiva ≥150 mg/L',4),opciones('Leucocitos en ×10⁹/L',['Menos de 15','15–25','Más de 25'],[0,1,2]),
   opciones('Hemoglobina en g/dL',['Más de 13,5','11–13,5','Menos de 11'],[0,1,2]),si('Sodio <135 mmol/L',2),si('Creatinina >1,6 mg/dL',2),si('Glucosa >180 mg/dL')],
  'Sensibilidad insuficiente para excluir fascitis. No esperar laboratorios ni la puntuación para solicitar evaluación quirúrgica urgente.','f530c f530a',[1,1,0,1,0,0],7);
const alta=escala('Medicina interna');
alta('hospital','Reingreso potencialmente evitable al mes del alta','HOSPITAL','Orienta la planificación del alta en pacientes de servicios médicos.',
  [si('Hemoglobina al alta <12 g/dL'),si('Alta desde oncología',2),si('Sodio al alta <135 mmol/L'),si('Procedimiento codificado durante el ingreso'),si('Ingreso urgente o emergente'),opciones('Hospitalizaciones en el año previo',['Ninguna','1–5','Más de 5'],[0,2,5]),si('Estancia ≥5 días',2)],
  'No usar como criterio aislado para prolongar o interrumpir una estancia.','f587 f587a f587c',[1,0,0,1,1,1,1],7);
alta('lace','Reingreso no programado o muerte después del alta','LACE','Estima riesgo a 30 días en pacientes adultos dados de alta a la comunidad.',
  [opciones('Días de estancia',['Menos de un día','1','2','3','4–6','7–13','14 o más'],[0,1,2,3,4,5,7]),si('Ingreso urgente por urgencias',3),
   opciones('Comorbilidad según Charlson de la herramienta LACE, sin ajuste etario',['0','1','2','3','4 o más'],[0,1,2,3,5]),opciones('Visitas a urgencias en los seis meses previos, sin contar la actual',['0','1','2','3','4 o más'],[0,1,2,3,4])],
  'Requiere el índice de comorbilidad especificado en la fuente. No sustituirlo por el de Charlson ajustado por edad.','f498 f498c f498a',[4,1,4,2],14);
