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
  const max=String(criterios.reduce((s,c)=>s+Math.max(...c[2]),0)).replace('.',',');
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
  'Necesita datos ecocardiográficos válidos. No extrapolar a disnea aguda ni fracción de eyección reducida.','f637a',[1,1,0,1,1,1],6);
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
const res=escala('Neumología');
res('rapid','Pronóstico de la infección pleural','RAPID','Estratifica riesgo de mortalidad a tres meses al diagnóstico de infección pleural en adultos.',
  [opciones('Urea en mmol/L',['Menos de 5','5–8','Más de 8'],[0,1,2]),opciones('Edad en años',['18–49','50–70','Más de 70'],[0,1,2]),si('Líquido pleural no purulento'),si('Infección adquirida en el hospital'),si('Albúmina sérica <27 g/L')],
  'Usa urea y no nitrógeno ureico. La escala no decide indicaciones de drenaje.','f231 f231d',[1,1,1,0,1],4,
  s=>s<3?'Riesgo bajo':s<5?'Riesgo intermedio':'Riesgo alto');
res('cuatro-c','Mortalidad hospitalaria por enfermedad por coronavirus','4C Mortality Score','Estratifica a adultos ingresados por COVID-19 con los datos iniciales.',
  [opciones('Edad en años',['18–49','50–59','60–69','70–79','80 o más'],[0,2,4,6,7]),si('Sexo masculino al nacer'),opciones('Comorbilidades según protocolo 4C de ISARIC',['Ninguna','Una','Dos o más'],[0,1,2]),opciones('Frecuencia respiratoria por minuto',['Menos de 20','20–29','30 o más'],[0,1,2]),si('Saturación de oxígeno al aire ambiente <92 %',2),si('Escala de coma de Glasgow <15',2),opciones('Urea en mmol/L',['Menos de 7','7–14','Más de 14'],[0,1,3]),opciones('Proteína C reactiva en mg/L',['Menos de 50','50 a menos de 100','100 o más'],[0,1,2])],
  'Modelo británico de 2020. La vacunación, nuevas variantes y cambios terapéuticos limitan su calibración actual. No retirar oxígeno para obtener la saturación.','f979b f979c',[2,1,2,1,1,0,1,1],12);
gi('glasgow-hepatico','Pronóstico de la hepatitis asociada al alcohol','GAHS','Estima pronóstico en adultos con hepatitis asociada al alcohol mediante cinco parámetros.',
  [opciones('Edad en años',['18–49','50 o más'],[1,2]),opciones('Leucocitos en ×10⁹/L',['Menos de 15','15 o más'],[1,2]),opciones('Urea en mmol/L',['Menos de 5','5 o más'],[1,2]),opciones('Razón del tiempo de protrombina o INR',['Menos de 1,5','1,5 a 2','Más de 2'],[1,2,3]),opciones('Bilirrubina total en µmol/L',['Menos de 125','125–250','Más de 250'],[1,2,3])],
  'Usa las unidades SI indicadas. No diagnostica la causa ni establece indicación de corticoides.','f661',[1,0,1,1,2],10);
cv('tisdale','Riesgo de prolongación del intervalo QT corregido','Tisdale','Valora riesgo de prolongación adquirida del QT en adultos ingresados en unidades cardiacas.',
  [si('Edad ≥68 años'),si('Sexo femenino'),si('Uso de diurético de asa'),si('Potasio ≤3,5 mEq/L próximo al electrocardiograma',2),si('QT corregido al ingreso ≥450 ms',2),si('Ingreso por infarto agudo de miocardio',2),si('Ingreso por sepsis',3),si('Ingreso por insuficiencia cardiaca',3),opciones('Medicamentos administrados que prolongan QT',['Ninguno','Uno','Dos o más'],[0,3,6])],
  'La categoría de dos o más medicamentos acumula ambos componentes. No predice directamente arritmia ni reemplaza el electrocardiograma.','f53',[1,1,0,1,1,0,0,0,2],12);
cv('sgarbossa','Isquemia aguda con bloqueo de rama izquierda','Sgarbossa original','Identifica patrones electrocardiográficos de infarto ante síntomas compatibles y bloqueo de rama izquierda.',
  [si('Elevación del ST ≥1 mm concordante con QRS positivo',5),si('Descenso del ST ≥1 mm en V1, V2 o V3',3),si('Elevación discordante del ST ≥5 mm con QRS negativo',2)],
  'Escala original, sin ajuste proporcional. Un resultado bajo no excluye oclusión coronaria aguda.','f120b f120d',[0,1,1],5);
neuro('sedan','Hemorragia sintomática después de trombólisis por ictus','SEDAN','Estima riesgo de hemorragia intracraneal sintomática en ictus isquémico tratado con alteplasa intravenosa.',
  [opciones('Glucemia inicial en mg/dL',['Menos de 145','145–216','Más de 216'],[0,1,2]),si('Signos tempranos de infarto en tomografía inicial'),si('Signo de arteria cerebral hiperdensa'),si('Edad >75 años'),si('Puntuación neurológica NIHSS ≥10')],
  'No se utiliza como contraindicación para reperfusión ni para retrasar el tratamiento.','f126c',[1,1,0,1,1],4);
urg('motor','Respuesta motora simplificada en trauma','SMS','Registra la mejor respuesta motora observada en la evaluación inicial del trauma.',
  [opciones('Mejor respuesta',['Retira ante el dolor o respuesta inferior','Localiza el dolor','Obedece órdenes'],[0,1,2])],
  'La sedación, parálisis y barreras de comunicación pueden impedir la evaluación. No equivale al Glasgow completo.','f109',[1],1);
ped('lyme','Indicadores de meningitis por enfermedad de Lyme','Regla de los siete','Valora riesgo en niños de 2 a 18 años con pleocitosis del líquido cefalorraquídeo en zonas endémicas de Lyme.',
  [si('Cefalea de siete días o más'),si('Células mononucleares ≥70 % en líquido cefalorraquídeo'),si('Parálisis facial u otra neuropatía craneal')],
  'No descarta meningitis bacteriana. No extrapolar sin exposición epidemiológica compatible ni retrasar la atención urgente.','f158',[0,1,0],1);
cir('tlics','Gravedad del traumatismo toracolumbar','TLICS','Integra anatomía, ligamentos y estado neurológico en una lesión toracolumbar traumática.',
  [opciones('Morfología predominante',['Sin lesión morfológica','Compresión simple','Estallido','Traslación o rotación','Distracción'],[0,1,2,3,4]),opciones('Complejo ligamentario posterior',['Íntegro','Lesión dudosa','Lesión confirmada'],[0,2,3]),opciones('Estado neurológico',['Íntegro','Afectación radicular','Lesión medular completa','Lesión medular incompleta','Cauda equina'],[0,2,2,3,3])],
  'Requiere examen e imágenes interpretables. Valorar cada nivel por separado con el equipo de columna.','f54c f54b',[2,1,0],4);
cir('apgar-quirurgico','Evolución posoperatoria según constantes intraoperatorias','Apgar quirúrgico','Estima riesgo posoperatorio al terminar una intervención general o vascular.',
  [opciones('Pérdida sanguínea estimada en mL',['Más de 1000','601–1000','101–600','Hasta 100'],[0,1,2,3]),
   opciones('Presión arterial media mínima en mmHg',['Menos de 40','40–54','55–69','70 o más'],[0,1,2,3]),
   opciones('Frecuencia cardiaca mínima en lat/min',['Más de 85 o bradiarritmia patológica','76–85','66–75','56–65','Hasta 55 sin bradiarritmia patológica'],[0,1,2,3,4])],
  'Usa mínimos del registro anestésico. Ante paro sinusal, disociación auriculoventricular o ritmo de escape patológico asignar cero al componente cardiaco.','f82c',[2,2,3],7);
cir('lee','Riesgo cardiaco revisado para cirugía no cardiaca','RCRI · Lee','Pondera riesgo de complicaciones cardiacas en cirugía mayor no cardiaca programada.',
  [si('Cirugía intraperitoneal, intratorácica o vascular suprainguinal'),si('Cardiopatía isquémica conocida'),si('Antecedente de insuficiencia cardiaca'),si('Antecedente de enfermedad cerebrovascular'),si('Diabetes tratada con insulina'),si('Creatinina preoperatoria >2 mg/dL')],
  'Modelo original para cirugía no cardiaca. No representa una autorización quirúrgica.','f375 f375b',[1,0,0,1,1,0],3);
urg('wisconsin','Signos de posible fractura facial','Wisconsin','Identifica signos asociados con fracturas faciales después de traumatismo.',
  [si('Escalón óseo o inestabilidad facial'),si('Edema o contusión periorbitaria'),si('Glasgow evaluable <14'),si('Maloclusión'),si('Ausencia dental tras el trauma')],
  'Sensibilidad variable en validaciones externas. No excluye fracturas ni reemplaza exploración, valoración de vía aérea o imágenes indicadas.','f20c',[0,1,0,0,0],1,
  s=>s?'Al menos un criterio presente':'Sin criterios identificados');
neuro('phases','Riesgo de ruptura de aneurisma intracraneal a cinco años','PHASES','Estratifica aneurismas intracraneales saculares no rotos mediante factores clínicos y anatómicos.',
  [opciones('Población de derivación',['Norteamérica o Europa excepto Finlandia','Japón','Finlandia'],[0,3,5]),hta,si('Edad ≥70 años'),
   opciones('Diámetro máximo en mm',['Menos de 7','7 a menos de 10','10 a menos de 20','20 o más'],[0,3,6,10]),
   si('Hemorragia subaracnoidea anterior por otro aneurisma'),
   opciones('Localización',['Carótida interna salvo comunicante posterior','Cerebral media','Cerebral anterior, comunicante anterior o posterior, o circulación posterior'],[0,2,4])],
  'No hay coeficiente específico para Colombia. No seleccionar una población equivalente por defecto. Puntuar cada aneurisma por separado y discutir con neurocirugía.','f249c',[0,1,0,1,0,2],8);
onc('capra','Riesgo preoperatorio del cáncer de próstata','CAPRA · UCSF','Evalúa factores pronósticos del cáncer de próstata localizado antes de tratamiento.',
  [si('Edad ≥50 años'),opciones('Antígeno prostático en ng/mL',['Hasta 6','Mayor de 6 hasta 10','Mayor de 10 hasta 20','Mayor de 20 hasta 30','Más de 30'],[0,1,2,3,4]),opciones('Patrón de Gleason en biopsia',['Sin patrón 4 ni 5','Solo patrón secundario 4 o 5','Patrón primario 4 o 5'],[0,1,3]),opciones('Estadio clínico',['T1 o T2','T3a'],[0,1]),si('Cilindros positivos ≥34 %')],
  'No confundir con la versión posterior a prostatectomía. No aplicar en T3b, T4 o enfermedad metastásica.','f37c',[1,1,1,0,0],3);
const rockall=[opciones('Edad en años',['18–59','60–79','80 o más'],[0,1,2]),
  opciones('Estado hemodinámico',['Sistólica ≥100 mmHg y pulso <100','Sistólica ≥100 mmHg y pulso ≥100','Sistólica <100 mmHg'],[0,1,2]),
  opciones('Comorbilidad más grave',['Sin comorbilidad mayor','Cardiopatía isquémica, insuficiencia cardiaca u otra comorbilidad mayor','Insuficiencia renal, hepática o cáncer diseminado'],[0,2,3])];
gi('rockall-previo','Pronóstico del sangrado digestivo antes de endoscopia','Rockall clínico','Resume el riesgo inicial en hemorragia digestiva alta antes de disponer de hallazgos endoscópicos.',
  rockall,'Prioriza estabilización. La escala completa requiere el informe endoscópico.','f185c f185d',[1,1,2],5);
gi('rockall','Pronóstico del sangrado digestivo después de endoscopia','Rockall completo','Estima riesgo de resangrado y mortalidad después de endoscopia por hemorragia digestiva alta.',
  [...rockall,opciones('Diagnóstico endoscópico',['Desgarro de Mallory-Weiss o sin lesión ni estigmas recientes','Otro diagnóstico','Neoplasia digestiva alta'],[0,1,2]),
   si('Sangre en tracto superior, coágulo adherido, vaso visible o sangrado activo',2)],
  'La mancha plana oscura aislada no suma puntos de estigmas. No sustituye tratamiento endoscópico.','f185c f185d',[1,1,0,1,1],5);
hem('improve-sangrado','Hemorragia durante el ingreso por enfermedad médica','IMPROVE Bleeding','Estima riesgo hemorrágico durante los primeros catorce días de hospitalización médica.',
  [opciones('Edad en años',['18–39','40–84','85 o más'],[0,1.5,3.5]),si('Sexo masculino'),
   opciones('Filtrado glomerular en mL/min/1,73 m²',['60 o más','30 a menos de 60','Menos de 30'],[0,1,2.5]),
   si('Cáncer activo en los seis meses previos',2),si('Enfermedad reumática',2),si('Catéter venoso central',2),si('Ingreso en cuidados intensivos o coronarios',2.5),
   si('Insuficiencia hepática con INR >1,5',2.5),si('Plaquetas <50 ×10⁹/L',4),si('Hemorragia en los tres meses previos al ingreso',4),si('Úlcera gastroduodenal activa',4.5)],
  'Valorar junto al riesgo trombótico. No sumar categorías de edad o función renal entre sí.','f552 f552c',[1,1,1,0,0,1,0,0,0,0,1],10);
hem('cuatro-t','Sospecha de trombocitopenia inducida por heparina','4T','Estima probabilidad clínica antes de pruebas específicas cuando disminuyen las plaquetas con exposición a heparina.',
  [opciones('Descenso relativo y nadir plaquetario en ×10⁹/L',['Descenso <30 % o nadir <10','Descenso 30–50 % o nadir 10–19 sin criterio de cero','Descenso >50 % con nadir ≥20'],[0,1,2]),
   opciones('Inicio de la caída',['Hasta día 4 sin exposición reciente','Compatible pero incierto, después del día 14 o en un día con exposición hace 31–100 días','Días 5–14 o en un día con exposición en los 30 días previos'],[0,1,2]),
   opciones('Complicaciones',['Ninguna','Trombosis recurrente, progresiva o sospechada, o lesión cutánea no necrótica','Nueva trombosis confirmada, necrosis cutánea, reacción sistémica a bolo intravenoso o hemorragia suprarrenal'],[0,1,2]),
   opciones('Otra explicación de la trombocitopenia',['Definida','Posible','Ninguna evidente'],[0,1,2])],
  'Versión con ventana de 5–14 días de la referencia. Ante datos inciertos revisar la historia y reevaluar. No confirma el diagnóstico.','f981b',[2,2,0,1],5,
  s=>s<=3?'Probabilidad baja':s<=5?'Probabilidad intermedia':'Probabilidad alta');
res('bode','Pronóstico multidimensional de la enfermedad pulmonar obstructiva crónica','BODE','Valora síntomas, estado nutricional, obstrucción y capacidad funcional en enfermedad estable.',
  [si('Índice de masa corporal ≤21 kg/m²'),opciones('Volumen espiratorio forzado en un segundo tras broncodilatador, porcentaje previsto',['65 o más','50–64','36–49','35 o menos'],[0,1,2,3]),
   opciones('Disnea según escala modificada del Medical Research Council',['Grado 0 o 1','Grado 2','Grado 3','Grado 4'],[0,1,2,3]),
   opciones('Metros recorridos en seis minutos',['350 o más','250–349','150–249','Menos de 150'],[0,1,2,3])],
  'Requiere espirometría y prueba de caminata válidas. No aplicar durante exacerbaciones agudas.','f880b f880d',[1,2,1,1],5);
res('qcsi','Riesgo respiratorio temprano en pacientes con coronavirus','qCSI','Estima deterioro respiratorio durante las primeras 24 horas en adultos ingresados con COVID-19.',
  [opciones('Frecuencia respiratoria por minuto',['Hasta 22','23–28','Más de 28'],[0,1,2]),
   opciones('Saturación mínima en las primeras cuatro horas',['Más de 92 %','89–92 %','Hasta 88 %'],[0,2,5]),
   opciones('Oxígeno de bajo flujo en L/min',['0–2','3–4','5–6'],[0,4,5])],
  'No extrapolar a flujos mayores de 6 L/min o pacientes ya críticos. Modelo de la primera etapa de la pandemia.','f222 f222d',[1,1,1],7);
ped('trauma-infantil','Gravedad inicial del trauma infantil','PTS','Resume compromiso fisiológico y lesiones en menores de 18 años con trauma.',
  [opciones('Peso en kg',['Menos de 10','10–20','Más de 20'],[-1,1,2]),
   opciones('Vía aérea',['No se logra mantener','Se logra mantener con ayuda','Normal'],[-1,1,2]),
   opciones('Presión sistólica en mmHg',['Menos de 50','50–90','Más de 90'],[-1,1,2]),
   opciones('Conciencia',['Coma o descerebración','Obnubilación o pérdida de conciencia','Despierto'],[-1,1,2]),
   opciones('Lesiones óseas',['Fractura abierta o fracturas múltiples','Fractura cerrada única','Ninguna'],[-1,1,2]),
   opciones('Heridas cutáneas',['Mayores o penetrantes','Menores','Ausentes'],[-1,1,2])],
  'Valores negativos son posibles. No descarta lesión oculta ni sustituye la evaluación primaria de trauma.','f258c',[1,2,1,2,1,2],9);
urg('shapiro','Probabilidad de bacteriemia en urgencias','Shapiro','Organiza criterios clínicos para considerar hemocultivos ante sospecha de infección en adultos.',
  [si('Edad >65 años'),opciones('Temperatura en °C',['Menos de 38,3','38,3 a menos de 39,4','39,4 o más'],[0,1,3]),si('Sospecha de endocarditis',3),si('Catéter vascular permanente',2),si('Escalofríos'),si('Vómitos'),si('Presión sistólica <90 mmHg'),si('Leucocitos >18 000/µL'),si('Bandas >5 %'),si('Plaquetas <150 000/µL'),si('Creatinina >2 mg/dL')],
  'No usar para omitir cultivos clínicamente indicados ni retrasar antibióticos en sepsis.','f110c f110b',[0,1,0,0,1,0,0,0,0,0,0],2,
  s=>s>=2?'Cumple un criterio mayor o dos menores':'No alcanza el umbral de la regla');
const puntuarFrecuencia=nombre=>opciones(nombre,['Nunca','Menos de una vez al mes','Al menos mensual pero menos de semanal','Al menos semanal pero menos de diaria','Diaria o más'],[0,1,2,3,4]);
gi('wexner','Gravedad de la incontinencia fecal','Wexner','Describe la frecuencia de escapes y el impacto funcional para seguimiento en adultos.',
  ['Pérdida de heces sólidas','Pérdida de heces líquidas','Escape de gases','Uso de protección absorbente','Alteraciones del estilo de vida'].map(puntuarFrecuencia),
  'Cuantifica síntomas. No identifica el mecanismo ni reemplaza la valoración anorrectal.','f6 f6e',[0,1,2,3,1],7);
gi('uceis','Gravedad endoscópica de la colitis ulcerosa','UCEIS','Gradúa el segmento de mayor actividad visible durante la endoscopia de colitis ulcerosa.',
  [opciones('Patrón vascular',['Conservado','Pérdida en parches','Pérdida completa'],[0,1,2]),
   opciones('Sangrado',['Ausente','Mucoso','Luminal leve','Luminal moderado o intenso'],[0,1,2,3]),
   opciones('Erosiones y úlceras',['Ausentes','Erosiones','Úlceras superficiales','Úlceras profundas'],[0,1,2,3])],
  'Variante de 0 a 8. No sumar segmentos distintos. Requiere interpretación endoscópica entrenada.','f36c f36e',[1,2,2],5);
cir('sins','Estabilidad de la columna con lesión neoplásica','SINS','Valora posible inestabilidad mecánica de un nivel vertebral afectado por tumor.',
  [opciones('Localización',['S2–S5','T3–T10','C3–C6 o L2–L4','Occipucio–C2, C7–T2, T11–L1 o L5–S1'],[0,1,2,3]),
   opciones('Dolor',['Ausente','Ocasional no mecánico','Mecánico con carga o movimiento, mejora en decúbito'],[0,1,3]),
   opciones('Lesión',['Blástica','Mixta','Lítica'],[0,1,2]),
   opciones('Alineación',['Normal','Nueva cifosis o escoliosis','Subluxación o traslación'],[0,2,4]),
   opciones('Cuerpo vertebral',['Sin colapso y afectación ≤50 %','Sin colapso y afectación >50 %','Colapso menor del 50 %','Colapso mayor del 50 %'],[0,1,2,3]),
   opciones('Afectación de elementos posterolaterales',['Ninguna','Unilateral','Bilateral'],[0,1,3])],
  'Un cálculo por nivel. Si el colapso se informa justo como 50 %, confirmar la categoría con radiología. El déficit neurológico exige evaluación inmediata.','f99 f99d',[2,2,2,0,1,1],9);

gi('autoinmune','Criterios simplificados de hepatitis autoinmune','IAIHG','Integra serología, inmunoglobulina G, biopsia y causas virales en adultos con sospecha de hepatitis autoinmune.',
  [opciones('Autoanticuerpos por metodología convencional, elegir mayor categoría',['Sin títulos significativos','ANA o músculo liso ≥1:40 y por debajo de 1:80','ANA o músculo liso ≥1:80, anti-LKM1 ≥1:40 o anti-SLA positivo'],[0,1,2]),
   opciones('Inmunoglobulina G respecto al límite superior normal',['Normal o inferior','Mayor del límite hasta 1,1 veces','Mayor de 1,1 veces'],[0,1,2]),
   opciones('Histología hepática disponible',['No compatible','Compatible','Típica'],[0,1,2]),si('Hepatitis viral descartada',2)],
  'No sustituye la revisión hepatológica. Los títulos no son intercambiables entre metodologías. No introducir biopsia ausente como negativa.','f108e f108d',[2,1,1,1],6,
  s=>s>=7?'Categoría definida según criterios':s===6?'Categoría probable':'Por debajo del umbral de probable');
res('lent','Pronóstico del derrame pleural maligno','LENT','Estratifica el pronóstico al confirmar un derrame pleural maligno.',
  [si('Lactato deshidrogenasa pleural ≥1500 U/L'),opciones('Estado funcional ECOG',['0','1','2','3 o 4'],[0,1,2,3]),
   si('Relación neutrófilos/linfocitos en sangre ≥9'),opciones('Tipo de tumor',['Mesotelioma o hematológico','Mama, ginecológico o carcinoma renal','Pulmón u otros'],[0,1,2])],
  'Usa la primera toracocentesis y el hemograma más próximo. Para valores exactamente en el límite se aplica la variante de MDCalc.','f518e f518d',[0,2,1,1],4,
  s=>s<=1?'Riesgo bajo':s<=4?'Riesgo intermedio':'Riesgo alto');
ped('pecarn-abdomen','Trauma abdominal cerrado en niños','PECARN abdominal','Busca los siete hallazgos de la regla de lesión intraabdominal con intervención aguda.',
  [si('Lesión de pared abdominal o marca de cinturón'),si('Glasgow <14'),si('Dolor a la palpación abdominal'),si('Traumatismo de pared torácica'),si('Dolor abdominal referido'),si('Ruidos respiratorios disminuidos o ausentes'),si('Vómito')],
  'Usar tras estabilización en niños evaluables. Un criterio no indica automáticamente tomografía. No descarta todas las lesiones ni aplica a trauma penetrante.','f237c f832b',[0,0,1,0,0,0,0],1,
  s=>s?'No reúne la categoría de muy bajo riesgo':'Sin criterios de la regla para intervención aguda');
const trauma='Solo en trauma cerrado reciente con examen fiable. Verifica exclusiones y protocolo local. Una regla positiva no confirma lesión.';
const regla=s=>s?'Al menos un criterio presente':'No se detectan criterios en esta regla';
const distractor=si('Otra lesión dolorosa que distrae del examen'),intoxicacion=si('Datos de intoxicación'),toracico=si('Dolor a la palpación de pared torácica');
const rapido=si('Caída de más de 6,1 m o colisión de automóvil a más de 64,4 km/h con desaceleración brusca');
urg('nexus-cervical','Criterios de bajo riesgo de lesión cervical','NEXUS cervical','Identifica factores que impiden clasificar como bajo riesgo un trauma cervical cerrado en adultos.',
  [si('Dolor en línea media cervical posterior'),intoxicacion,si('Estado de alerta anormal'),si('Déficit neurológico focal'),distractor],
  'Precaución especial en mayores y pacientes con patología vertebral. No aplicar en trauma penetrante.','f319',[0,0,1,0,0],1,regla);
urg('nexus-torax','Criterios de radiografía de tórax tras trauma','NEXUS Chest','Busca indicadores de lesión torácica en pacientes estables y evaluables desde los 15 años.',
  [si('Edad >60 años'),rapido,si('Dolor torácico'),intoxicacion,si('Alerta alterada'),distractor,toracico],
  trauma,'f320 f321',[0,1,0,0,0,0,1],2,regla);
urg('nexus-tc','Criterios de tomografía torácica tras trauma','NEXUS Chest CT','Distingue los criterios para lesiones mayores y para el conjunto de lesiones en pacientes estables desde los 15 años.',
  [si('Radiografía torácica anormal'),distractor,toracico,si('Dolor esternal a la palpación'),si('Dolor a la palpación de columna torácica'),si('Dolor escapular a la palpación'),rapido],
  'La variante para lesiones mayores usa los seis primeros hallazgos. La variante completa incorpora la desaceleración. Solo para pacientes despiertos sin intubación. '+trauma,
  'f320',[0,0,1,0,0,0,1],2,regla);
urg('nexus-craneo','Criterios de tomografía craneal tras traumatismo','NEXUS Head CT','Valora adultos con traumatismo craneal cerrado en las últimas 24 horas en quienes se plantea tomografía.',
  [si('Edad ≥65 años'),si('Signos de fractura craneal significativa'),si('Hematoma del cuero cabelludo'),si('Déficit neurológico'),si('Nivel de alerta anormal'),si('Conducta anormal'),si('Coagulopatía, incluida farmacológica'),si('Vómitos repetidos y enérgicos tras la lesión')],
  trauma,'f322',[0,0,0,0,0,0,1,0],1,regla);
urg('orleans','Hallazgos de alerta tras traumatismo craneal leve','Nueva Orleans','Evalúa a adultos con pérdida de conciencia traumática, exploración neurológica normal y Glasgow de 15.',
  [si('Cefalea'),si('Vómito'),si('Edad >60 años'),intoxicacion,si('Amnesia anterógrada persistente'),si('Trauma visible por encima de clavículas'),si('Convulsión tras el trauma')],
  'No usar para excluir lesiones en anticoagulados ni ante deterioro neurológico. '+trauma,'f425',[0,0,1,0,0,1,0],2,regla);
urg('ottawa-cefalea','Sospecha de hemorragia subaracnoidea en cefalea súbita','Ottawa','Valora personas alertas desde los 16 años con cefalea nueva no traumática intensa que llega al máximo en una hora.',
  [si('Edad ≥40 años'),si('Dolor o rigidez cervical'),si('Pérdida de conciencia presenciada'),si('Inicio con esfuerzo'),si('Máxima intensidad instantánea'),si('Flexión cervical limitada al examen')],
  'Excluir déficit neurológico nuevo, aneurisma, hemorragia subaracnoidea previa, tumor cerebral o tres cefaleas similares en al menos seis meses. No retrasar atención urgente.','f401 f401b',[0,1,0,0,1,0],2,regla);
const pasos=si('No puede dar cuatro pasos ni inmediatamente después de lesionarse ni durante la evaluación');
urg('ottawa-rodilla','Criterios de radiografía tras lesión de rodilla','Ottawa','Valora la necesidad de estudiar fractura en adultos con lesión aguda de rodilla.',
  [si('Edad ≥55 años'),si('Dolor óseo aislado en rótula'),si('Dolor en cabeza del peroné'),si('No alcanza 90° de flexión'),pasos],
  trauma,'f400',[0,0,1,0,0],1,regla);
urg('ottawa-tobillo','Criterios de radiografía del tobillo','Ottawa · región maleolar','Evalúa adultos con dolor en zona maleolar después de torsión o trauma agudo.',
  [si('Dolor óseo en punta o borde posterior de los últimos 6 cm del maléolo lateral'),si('Dolor óseo en punta o borde posterior de los últimos 6 cm del maléolo medial'),pasos],
  'No aplicar en neuropatía sensitiva o exploración no fiable. Evaluar el mediopié por separado.','f398',[0,1,0],1,regla);
urg('ottawa-pie','Criterios de radiografía del mediopié','Ottawa · pie','Evalúa adultos con dolor agudo en el mediopié después de un traumatismo.',
  [si('Dolor óseo en base del quinto metatarsiano'),si('Dolor óseo sobre navicular'),pasos],
  'No aplicar en neuropatía sensitiva. No excluye lesiones ligamentarias ni lesiones fuera del mediopié.','f398',[1,0,0],1,regla);
urg('pittsburgh','Riesgo de fractura de rodilla por golpe o caída','Pittsburgh','Aplica la regla tras caída o impacto directo de rodilla con examen fiable.',
  [si('Edad menor de 12 o mayor de 50 años'),si('Incapacidad para dar cuatro pasos con apoyo durante la valoración')],
  'No aplicar en torsión aislada sin caída ni en personas que ya no caminaban antes del trauma.','f338a',[0,1],1,regla);
urg('costillas','Riesgo respiratorio por patrón de fracturas costales','RibScore','Describe lesiones costales en tomografía para estratificar complicaciones pulmonares en trauma.',
  [si('Seis o más costillas fracturadas'),si('Fracturas bilaterales'),si('Tórax inestable radiológico'),si('Tres o más fracturas con desplazamiento bicortical grave'),si('Primera costilla fracturada'),si('Fracturas en las tres regiones, anterior, lateral y posterior')],
  'No sustituye valoración de mecánica ventilatoria ni dolor. Requiere lectura tomográfica.','f405',[1,1,0,1,0,0],3);
ped('kocher','Sospecha de artritis séptica de cadera infantil','Kocher','Diferencia artritis séptica y sinovitis transitoria en niños con dolor atraumático de cadera.',
  [si('Fiebre superior a 38,5 °C'),si('Rechazo del apoyo'),si('Velocidad de sedimentación globular >40 mm/h'),si('Leucocitos >12 000/µL')],
  'Variante de cuatro factores con sedimentación >40 mm/h. Rendimiento variable según edad y patógeno. No descarta infección articular ni sustituye la evaluación urgente.','f494 f494b',[0,1,1,1],3);
ped('pram','Gravedad de la exacerbación asmática pediátrica','PRAM','Evalúa la obstrucción durante una crisis asmática entre los 2 y los 17 años.',
  [opciones('Saturación al aire ambiente',['95 % o más','92–94 %','Menos de 92 %'],[0,1,2]),si('Retracción supraesternal',2),si('Contracción de escalenos',2),
   opciones('Entrada de aire',['Normal','Disminuida en bases','Disminuida en todos los campos','Mínima o ausente'],[0,1,2,3]),
   opciones('Sibilancias',['Ausentes con entrada conservada','Solo espiratorias','Inspiratorias y espiratorias','Audibles sin fonendoscopio o tórax silente con entrada mínima'],[0,1,2,3])],
  'En asimetría usar el campo más afectado. No retirar oxígeno para medir ni interpretar silencio respiratorio con entrada mínima como mejoría.','f256 f256a',[1,1,0,1,2],6);
ped('glasgow-infantil','Estado de conciencia en lactantes y niños pequeños','Glasgow pediátrico','Valora respuestas adaptadas a niños de hasta dos años cuando todos los componentes son evaluables.',
  [opciones('Apertura ocular',['Ninguna','Al dolor','A la voz','Espontánea'],[1,2,3,4]),
   opciones('Respuesta vocal',['Ninguna','Gemido al dolor','Llora al dolor','Llanto irritable','Balbucea o vocaliza normalmente'],[1,2,3,4,5]),
   opciones('Mejor respuesta motora',['Ninguna','Extensión al dolor','Flexión anormal','Retira al dolor','Retira al contacto','Movimiento espontáneo'],[1,2,3,4,5,6])],
  'No sumar si existe un componente no evaluable por intubación, sedación o parálisis. Documentar las tres respuestas.','f254a',[3,4,5],15);
cir('macocha','Predicción de intubación difícil en cuidados intensivos','MACOCHA','Valora factores del paciente, enfermedad y operador antes de intubar a un adulto en cuidados intensivos.',
  [si('Mallampati III o IV',5),si('Apnea obstructiva del sueño',2),si('Movilidad cervical limitada'),si('Apertura bucal <3 cm'),si('Coma'),si('Saturación de oxígeno <80 %'),si('Operador no anestesiólogo')],
  'No retrasar control urgente de la vía aérea. Un Mallampati no evaluable no equivale a normal.','f509a f509b',[1,0,1,0,0,0,1],7);
cir('obesidad-quirurgica','Riesgo de mortalidad en cirugía bariátrica','OS-MRS','Estima riesgo perioperatorio en candidatos a cirugía bariátrica con el modelo histórico.',
  [si('Sexo masculino'),si('Edad ≥45 años'),si('Índice de masa corporal >50 kg/m²'),hta,si('Riesgo tromboembólico por antecedente, filtro de vena cava, hipoventilación o hipertensión pulmonar')],
  'La calibración varía por técnica y centro. Usar con evaluación anestésica.','f395a',[1,1,0,0,1],3,s=>s<=1?'Clase A':s<=3?'Clase B':'Clase C');
cir('nutricion-preoperatoria','Cribado nutricional antes de cirugía','PONS','Busca factores de riesgo de desnutrición perioperatoria en adultos.',
  [si('Índice de masa corporal <18,5 kg/m² o <20 si es mayor de 65 años'),si('Pérdida involuntaria >10 % del peso en seis meses'),si('Ingesta <50 % de la habitual durante la última semana'),si('Albúmina <3 g/dL')],
  'Una señal positiva orienta a una valoración nutricional completa. La albúmina varía con inflamación e hidratación.','f377',[0,1,0,1],2,regla);
const nut=escala('Nutrición y antropometría');
nut('orai','Selección para densitometría ósea en mujeres','ORAI','Estima la conveniencia de estudiar baja densidad mineral ósea en mujeres desde los 45 años.',
  [opciones('Edad en años',['45–54','55–64','65–74','75 o más'],[0,5,9,15]),opciones('Peso en kg',['70 o más','60 a menos de 70','Menos de 60'],[0,3,9]),si('No utiliza estrógenos actualmente',2)],
  'Regla de cribado, no estima fracturas ni diagnostica osteoporosis. Valorar indicaciones clínicas independientes.','f296',[1,1,1],10);
nut('must','Riesgo de desnutrición en adultos','MUST','Organiza información antropométrica, pérdida de peso y enfermedad aguda durante el cribado nutricional.',
  [opciones('Índice de masa corporal en kg/m²',['Mayor de 20','18,5–20','Menor de 18,5'],[0,1,2]),
   opciones('Pérdida involuntaria de peso en tres a seis meses',['Menos del 5 %','5–10 %','Más del 10 %'],[0,1,2]),
   si('Enfermedad aguda con ausencia de ingesta nutricional actual o prevista por más de cinco días',2)],
  'Basado en el instrumento de BAPEN. Cautela ante retención de líquidos o peso no fiable. No aplicar en gestación o pediatría.','f501d f501e',[1,1,0],2,
  s=>s===0?'Riesgo bajo':s===1?'Riesgo medio':'Riesgo alto');
cv('orbit','Riesgo de hemorragia mayor con anticoagulación oral','ORBIT','Valora sangrado en pacientes con fibrilación auricular que reciben o iniciarán anticoagulación.',
  [si('Edad ≥75 años'),si('Anemia previa, hemoglobina <13 g/dL en hombres o <12 en mujeres, o hematocrito <40 % en hombres o <36 % en mujeres',2),si('Antecedente de hemorragia',2),si('Filtrado glomerular <60 mL/min/1,73 m²'),si('Tratamiento antiagregante')],
  'No excluir de anticoagulación por este resultado. Revisar motivos de sangrado y tratamientos concomitantes.','f299d f299e',[1,0,1,0,1],4);
hem('riete','Riesgo de hemorragia mayor al iniciar anticoagulación por tromboembolia','RIETE','Estratifica el riesgo durante los tres primeros meses de tratamiento por tromboembolia venosa.',
  [si('Hemorragia mayor reciente',2),si('Creatinina >1,2 mg/dL',1.5),si('Hemoglobina <13 g/dL en hombres o <12 en mujeres',1.5),si('Cáncer'),si('Embolia pulmonar sintomática, no incidental'),si('Edad >75 años')],
  'No confundir con la escala de sangrado durante anticoagulación estable. Revisar tratamiento y factores modificables.','f407a',[0,1,0,1,1,0],3.5);
hem('malt','Pronóstico del linfoma de tejido linfoide asociado a mucosas','MALT-IPI','Pondera el riesgo al diagnóstico de linfoma extranodal de zona marginal de tipo MALT.',
  [si('Edad ≥70 años'),avanzado,ldh],onco,'f502',[1,0,1],2);
hem('plasmic','Probabilidad de deficiencia grave de la proteasa ADAMTS13','PLASMIC','Valora sospecha de púrpura trombótica trombocitopénica en adultos con microangiopatía trombótica.',
  [si('Plaquetas <30 ×10⁹/L'),si('Reticulocitos >2,5 %, haptoglobina indetectable o bilirrubina indirecta >2 mg/dL'),si('Sin cáncer activo durante el último año'),si('Sin trasplante de órgano sólido ni de progenitores hematopoyéticos'),si('Volumen corpuscular medio <90 fL'),si('Razón internacional normalizada <1,5'),si('Creatinina <2 mg/dL')],
  'No sustituye la medición de ADAMTS13 ni la valoración hematológica urgente. El desempeño cambia en poblaciones con comorbilidad importante.','f341a f341d',[1,1,1,1,0,1,1],6);
onc('mascc','Complicaciones de la neutropenia febril en adultos','MASCC','Estima el riesgo de complicaciones en pacientes oncológicos con neutropenia febril.',
  [opciones('Carga clínica de síntomas',['Grave','Moderada','Ausente o leve'],[0,3,5]),si('Presión sistólica >90 mmHg',5),si('Sin enfermedad pulmonar obstructiva crónica',4),si('Tumor sólido o neoplasia hematológica sin antecedente de infección fúngica',4),si('Sin deshidratación que requiera líquidos parenterales',3),si('Inicio de la fiebre fuera del hospital',3),si('Edad <60 años',2)],
  'Una puntuación ≥21 identifica menor riesgo según el modelo. No autoriza manejo ambulatorio por sí sola ni justifica demorar tratamiento urgente.','f486d',[1,1,1,1,1,0,1],21);
onc('mirels','Riesgo de fractura patológica en huesos largos','Mirels','Valora lesiones metastásicas de huesos largos antes de una posible fractura.',
  [opciones('Localización',['Extremidad superior','Extremidad inferior no peritrocantérica','Región peritrocantérica'],[1,2,3]),
   opciones('Dolor',['Leve','Moderado','Limita la función'],[1,2,3]),opciones('Lesión',['Blástica','Mixta','Lítica'],[1,2,3]),
   opciones('Tamaño relativo al diámetro óseo',['Menos de un tercio','Entre uno y dos tercios','Más de dos tercios'],[1,2,3])],
  'No usar en columna. El puntaje no determina por sí solo la necesidad de fijación.','f463',[1,1,2,1],9);
cv('marburgo','Origen coronario del dolor torácico en atención primaria','Marburgo','Orienta la sospecha de cardiopatía coronaria en adultos con dolor torácico en consulta ambulatoria.',
  [si('Hombre ≥55 años o mujer ≥65 años'),si('Enfermedad vascular conocida, coronaria, cerebral o periférica'),si('El dolor aumenta con ejercicio'),si('El dolor no se reproduce por palpación'),si('El paciente sospecha una causa cardiaca')],
  'No excluye síndrome coronario agudo. Ante síntomas de alarma aplicar ruta de urgencias.','f483 f483d',[1,0,1,0,0],2);
cv('sgarbossa-modificado','Isquemia con bloqueo de rama izquierda y discordancia proporcional','Sgarbossa modificado por Smith','Evalúa patrones del segmento ST en un electrocardiograma con bloqueo de rama izquierda y sospecha de isquemia aguda.',
  [si('Elevación concordante del ST ≥1 mm'),si('Descenso concordante del ST ≥1 mm en V1, V2 o V3'),si('Elevación discordante del ST ≥1 mm y al menos el 25 % de la profundidad de la onda S en la misma derivación')],
  'El recuento indica condiciones presentes, no el puntaje original. Una regla negativa no excluye oclusión coronaria.','f475a f120d',[0,0,1],1,regla);
neuro('rcvs','Sospecha de vasoconstricción cerebral reversible','RCVS₂','Orienta el diagnóstico diferencial entre arteriopatías en pacientes de 18 a 55 años con primera angiografía intracraneal anormal.',
  [si('Uno o más episodios de cefalea en trueno',5),si('Compromiso de la carótida intracraneal',-2),si('Desencadenante vasoconstrictor identificado',3),si('Sexo femenino'),si('Hemorragia subaracnoidea de convexidad')],
  'No usar para descartar hemorragia subaracnoidea aneurismática. La cefalea en trueno requiere evaluación urgente.','f345a f345d',[1,1,0,1,0],4);
gi('nas','Actividad histológica de enfermedad por hígado graso','NAS','Resume lesiones de actividad en biopsia hepática con esteatosis metabólica.',
  [opciones('Esteatosis',['Menos del 5 %','5–33 %','Más de 33 hasta 66 %','Más de 66 %'],[0,1,2,3]),
   opciones('Focos de inflamación lobulillar por campo de 200 aumentos',['Ninguno','Menos de 2','2 a 4','Más de 4'],[0,1,2,3]),
   opciones('Balonización hepatocelular',['Ausente','Pocas células','Numerosas o prominentes'],[0,1,2])],
  'Requiere interpretación por patología. No incluye estadio de fibrosis ni sustituye el diagnóstico de esteatohepatitis.','f433 f433d',[2,1,1],4);
ped('cuero-cabelludo','Hematoma aislado del cuero cabelludo en lactantes','Infant Scalp Score','Estratifica lactantes menores de 12 meses con hematoma aislado después de traumatismo craneal menor.',
  [opciones('Edad en meses completos',['6–11','3–5','0–2'],[1,2,3]),opciones('Tamaño del hematoma',['Pequeño, apenas palpable','Mediano, claramente palpable','Grande, consistencia esponjosa'],[1,2,3]),opciones('Localización',['Frontal','Occipital','Temporal o parietal'],[0,1,2])],
  'Solo con hematoma presente y sin otros signos de lesión cerebral. No excluye maltrato ni determina por sí solo la indicación de tomografía.','f532e f532g',[1,1,2],6);
cv('interchest','Origen coronario del dolor en consulta ambulatoria','INTERCHEST','Pondera la posibilidad de enfermedad coronaria en adultos que consultan por dolor torácico en atención primaria.',
  [si('Antecedente de enfermedad coronaria'),si('Hombre ≥55 años o mujer ≥65 años'),si('Aparece con el esfuerzo'),si('Sensación de presión torácica'),si('El médico sospecha inicialmente una enfermedad seria'),si('La palpación reproduce el dolor',-1)],
  'No permite descartar un síndrome coronario agudo. Evaluar de inmediato los síntomas de alarma.','f535e f535f',[0,1,1,1,0,1],2);
escala('Geriatría')('katz','Independencia en actividades básicas de la vida diaria','Katz','Cuantifica autonomía en seis actividades básicas para seguimiento funcional de adultos mayores.',
  [si('Se baña sin ayuda o solo requiere ayuda para una parte del cuerpo'),si('Se viste sin ayuda salvo para atar el calzado'),si('Usa el inodoro y realiza higiene y ajuste de ropa sin ayuda'),si('Se traslada entre cama y silla sin ayuda personal'),si('Mantiene control de orina y heces'),si('Lleva la comida del plato a la boca sin ayuda')],
  'Versión numérica. Considerar desempeño real, dependencia de supervisión y ayudas técnicas según el instrumento de referencia.','f557',[1,1,0,1,0,1],4);
ped('kawasaki','Manifestaciones principales de la enfermedad de Kawasaki','Kawasaki clásica','Revisa criterios principales en niños con fiebre de al menos cinco días sin otra causa explicativa.',
  [si('Inyección conjuntival bilateral sin exudado'),si('Cambios orales como labios fisurados o lengua aframbuesada'),si('Exantema polimorfo'),si('Eritema, edema o descamación compatible en extremidades'),si('Adenopatía cervical de al menos 1,5 cm')],
  'No esperar al quinto día para consultar ante sospecha. Puede existir enfermedad incompleta con menos criterios, especialmente en lactantes. Requiere valoración pediátrica urgente.','f558 f558e',[1,1,1,0,1],4,
  s=>s>=4?'Reúne al menos cuatro manifestaciones principales':'Menos de cuatro, valorar formas incompletas');
hem('cid','Coagulación intravascular diseminada manifiesta','ISTH clásica','Valora adultos con un trastorno predisponente conocido y sospecha de coagulopatía de consumo.',
  [opciones('Plaquetas en ×10⁹/L',['100 o más','50 a menos de 100','Menos de 50'],[0,1,2]),opciones('Aumento de marcadores de fibrina según laboratorio',['Ninguno','Moderado','Marcado'],[0,2,3]),opciones('Prolongación del tiempo de protrombina frente al límite superior en segundos',['Menos de 3','3 a menos de 6','6 o más'],[0,1,2]),si('Fibrinógeno <1 g/L')],
  'Versión clásica, distinta de las revisiones posteriores. No equivale a la escala específica de sepsis. La variación temporal y los umbrales locales son importantes.','f573 f573f',[2,2,1,0],6,
  s=>s>=5?'Compatible con la forma manifiesta en el contexto adecuado':'No alcanza el umbral clásico de cinco');
res('gap','Pronóstico en fibrosis pulmonar idiopática','GAP','Estratifica la fibrosis pulmonar idiopática confirmada mediante datos demográficos y pruebas funcionales.',
  [si('Sexo masculino'),opciones('Edad en años',['Hasta 60','61–65','Más de 65'],[0,1,2]),opciones('Capacidad vital forzada, porcentaje previsto',['Más de 75','50–75','Menos de 50'],[0,1,2]),opciones('Difusión de monóxido de carbono, porcentaje previsto',['Más de 55','Mayor de 35 hasta 55','Hasta 35','Imposible por deterioro respiratorio'],[0,1,2,3])],
  'No puntuar como imposible una prueba no solicitada. Modelo previo al uso extendido de antifibróticos.','f632 f632e',[1,1,1,2],5,
  s=>s<=3?'Estadio I':s<=5?'Estadio II':'Estadio III');
hem('ice','Evaluación de encefalopatía tras terapia con células inmunitarias','ICE','Registra desempeño neurológico de adultos tratados con células efectoras inmunitarias.',
  [opciones('Aciertos de orientación entre año, mes, ciudad y hospital',['0','1','2','3','4'],[0,1,2,3,4]),opciones('Objetos nombrados correctamente de tres',['0','1','2','3'],[0,1,2,3]),si('Cumple una orden sencilla'),si('Escribe una frase estándar'),si('Cuenta hacia atrás desde cien de diez en diez')],
  'Valorar lenguaje y capacidad basal. No establece por sí sola el grado de neurotoxicidad. Integrar conciencia, convulsiones, función motora y edema cerebral.','f670f',[3,2,1,1,0],7);
onc('imdc','Pronóstico del carcinoma renal metastásico','IMDC','Clasifica riesgo basal antes del primer tratamiento sistémico de enfermedad renal metastásica.',
  [si('Estado funcional de Karnofsky <80 %'),si('Menos de un año desde diagnóstico al tratamiento sistémico'),si('Hemoglobina inferior al límite normal'),si('Calcio corregido superior al límite normal'),si('Neutrófilos superiores al límite normal'),si('Plaquetas superiores al límite normal')],
  'Usar límites del laboratorio local. No sustituye evaluación de histología y opciones terapéuticas.','f675 f675e',[1,0,0,0,1,0],2,
  s=>s===0?'Favorable':s<3?'Intermedio':'Desfavorable');
neuro('four','Evaluación neurológica del coma por cuatro dominios','FOUR','Gradúa respuestas oculares, motoras, de tronco encefálico y respiratorias sin componente verbal.',
  [opciones('Ojos',['No abre al dolor','Abre al dolor','Abre a voz fuerte','Abiertos sin seguimiento','Seguimiento o parpadeo a la orden'],[0,1,2,3,4]),
   opciones('Respuesta motora',['Ninguna o estado mioclónico generalizado','Extensión','Flexión','Localiza el dolor','Realiza gesto manual solicitado'],[0,1,2,3,4]),
   opciones('Tronco encefálico',['Sin reflejos pupilar, corneal ni tusígeno','Sin reflejos pupilar y corneal, conserva tos','Ausencia de reflejo pupilar o corneal','Una pupila dilatada fija','Pupilares y corneales conservados'],[0,1,2,3,4]),
   opciones('Respiración',['Apnea o solo al ritmo del ventilador','Respira por encima del ventilador','Irregular sin intubación','Cheyne-Stokes sin intubación','Regular sin intubación'],[0,1,2,3,4])],
  'Requiere exploración entrenada y revisión de sedación, bloqueo y factores de confusión. No diagnostica muerte encefálica.','f676 f676f',[4,3,4,1],12);
neuro('func','Independencia funcional tras hemorragia intracerebral','FUNC','Estratifica la posibilidad de recuperar independencia a 90 días tras hemorragia intracerebral primaria.',
  [opciones('Volumen en cm³',['Más de 60','30–60','Menos de 30'],[0,2,4]),opciones('Edad en años',['80 o más','70–79','Menos de 70'],[0,1,2]),opciones('Localización',['Infratentorial','Profunda','Lobar'],[0,1,2]),si('Glasgow inicial ≥9',2),si('Sin deterioro cognitivo previo')],
  'No extrapolar a trauma, transformación hemorrágica o anticoagulación supraterapéutica. No utilizar para limitar cuidados.','f683f f683g',[1,1,2,1,1],8);
onc('fong','Recurrencia tras resección de metástasis hepáticas colorrectales','Fong','Evalúa criterios pronósticos antes de cirugía hepática por metástasis de cáncer colorrectal.',
  [si('Tumor primario con ganglios positivos'),si('Intervalo al diagnóstico de metástasis hepáticas menor de doce meses'),si('Más de una metástasis hepática'),si('Mayor lesión de más de 5 cm'),si('Antígeno carcinoembrionario preoperatorio >200 ng/mL')],
  'Modelo histórico. El puntaje aislado no define resecabilidad ni elegibilidad para cirugía.','f698e f698g',[1,0,1,0,0],2);
urg('sincope-canada','Eventos graves a treinta días tras síncope','Canadian Syncope Risk Score','Estima riesgo tras evaluar un síncope en urgencias desde los 16 años dentro de las primeras 24 horas.',
  [si('Predisposición vasovagal por calor, bipedestación prolongada, miedo, emoción o dolor',-1),si('Cardiopatía conocida'),si('Alguna sistólica <90 o >180 mmHg',2),si('Troponina superior al percentil 99',2),si('Eje del QRS menor de −30° o mayor de 100°'),si('Duración del QRS >130 ms'),si('QT corregido >480 ms',2),opciones('Impresión diagnóstica en urgencias',['Vasovagal','Otra o incierta','Cardiaca'],[-2,0,2])],
  'Excluir pérdida de conciencia de más de cinco minutos, alteración mental persistente, convulsión, trauma mayor e intoxicación. No utilizar cuando ya se identificó una causa grave.','f838g f838',[1,0,0,0,0,0,0,0],-3);
escala('Cuidados intensivos')('dolor-ventilado','Dolor conductual en pacientes con ventilación mecánica','BPS','Cuantifica señales conductuales de dolor en adultos ventilados que no pueden comunicarlo.',
  [opciones('Expresión facial',['Relajada','Tensión parcial','Tensión completa','Mueca intensa'],[1,2,3,4]),
   opciones('Miembros superiores',['Sin movimiento','Flexión parcial','Flexión completa con dedos flexionados','Retracción persistente'],[1,2,3,4]),
   opciones('Adaptación al ventilador',['Tolera movilización','Tose, tolera la mayor parte del tiempo','Lucha con el ventilador','No es posible controlar la ventilación'],[1,2,3,4])],
  'No aplicar durante bloqueo neuromuscular. Priorizar el autorreporte cuando sea posible y valorar otras causas de asincronía.','f890g',[1,0,1],5);
