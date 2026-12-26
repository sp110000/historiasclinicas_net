import {urg, neu, ped, pul, car, onc, dig, op, si, reg, bin, edad, kg, rango, mujer, preguntas, total, suma, tipo} from './modelos.js';
import {grupo, opcion, numero as n, valor as v, exigir} from './motor.js';

const mental='Salud mental';
const frecuencia=lista=>lista.map((t,i)=>opcion('r'+i,t,['Ningún día','Varios días','Más de la mitad de los días','Casi todos los días']));
const notaEscala='Usar las respuestas del cuestionario validado. Los rótulos abreviados son recordatorios para el profesional. Verificar repercusión funcional y contexto en entrevista.';
reg(335,mental,'phq-nueve','Intensidad de síntomas depresivos','PHQ-9','Puntúa las respuestas sobre las últimas dos semanas para cribado y seguimiento en adultos.',frecuencia([
 '1 · Pérdida de interés o disfrute','2 · Ánimo bajo o desesperanza','3 · Problemas de sueño','4 · Cansancio o escasa energía','5 · Cambios de apetito','6 · Sentimientos de fracaso o culpa','7 · Dificultad de concentración','8 · Lentitud o agitación psicomotora','9 · Pensamientos de muerte o autolesión']),
 d=>{const x=total(d),riesgo=d.r8>0;return [v(x,'de 27',0),...(riesgo?[v('Evaluar ahora seguridad, intención, plan y medios. Activar el protocolo de urgencias ante peligro inmediato.','',0,'Alerta por respuesta al ítem 9')]:[]),v(x<5?'Mínima':x<10?'Leve':x<15?'Moderada':x<20?'Moderadamente grave':'Grave','',0,'Intensidad')]},
 'Sumar de 0 a 3 según frecuencia. Cortes 5, 10, 15 y 20. Cualquier respuesta positiva al último ítem exige evaluación inmediata independiente del total.',
 notaEscala+' Una respuesta negativa no excluye riesgo suicida.',[1,2,1,1,1,1,1,0,0],8);
reg(628,mental,'gad-siete','Intensidad de síntomas de ansiedad generalizada','GAD-7','Cribado y seguimiento de síntomas de ansiedad en adultos durante las últimas dos semanas.',
 frecuencia(['1 · Nerviosismo o tensión','2 · Dificultad para controlar preocupaciones','3 · Preocupación excesiva por varios temas','4 · Dificultad para relajarse','5 · Inquietud motora','6 · Irritabilidad','7 · Temor a que ocurra algo grave']),
 d=>{const p=total(d);return [v(p,'de 21',0),v(p<5?'Mínima':p<10?'Leve':p<15?'Moderada':'Grave','',0,'Intensidad')]},
 'Sumar de 0 a 3 por respuesta. Cortes de intensidad en 5, 10 y 15.',notaEscala,[1,2,2,1,2,1,1],10);
suma(824,mental,'cage','Detección de problemas relacionados con alcohol','CAGE','Resume respuestas al cribado de posibles problemas con el consumo de alcohol.',[
 si('Ha pensado en reducir el consumo'),si('Molestia por críticas sobre la bebida'),si('Culpa relacionada con el consumo'),si('Bebida matutina para aliviar malestar o resaca')],[1,0,1,0],2,notaEscala,s=>s>=2?'Cribado positivo, ampliar evaluación':'Por debajo del umbral de dos respuestas');
const consumo='Nunca|Menos de una vez al mes|Mensualmente|Semanalmente|A diario o casi';
suma(926,mental,'audit-c','Cribado breve de consumo de alcohol','AUDIT-C','Puntúa las tres preguntas de consumo durante los últimos doce meses.',[
 op('Frecuencia de consumo','Nunca|Una vez al mes o menos|Dos a cuatro veces al mes|Dos a tres veces por semana|Cuatro o más veces por semana'),op('Bebidas estándar en un día de consumo','Una o dos, o no consume|Tres o cuatro|Cinco o seis|Siete a nueve|Diez o más'),op('Frecuencia de seis o más bebidas en una ocasión',consumo)],[2,1,1],4,'Variante de seis bebidas. Si nunca consume, marcar la primera opción en los tres campos. Confirmar bebida estándar y corte validados localmente.');
suma(171,mental,'scoff','Cribado de trastornos de la conducta alimentaria','SCOFF','Identifica motivos para ampliar la evaluación de la conducta alimentaria.',[
 si('Vómito provocado por sensación de plenitud excesiva'),si('Preocupación por pérdida de control de la ingesta'),si('Pérdida reciente de más de 6,35 kg en tres meses'),si('Se percibe con exceso de peso pese a que otros señalan delgadez'),si('La alimentación domina su vida')],[0,1,0,0,1],2,notaEscala,s=>s>=2?'Ampliar evaluación por cribado positivo':'Por debajo del corte, no excluye enfermedad');
reg(215,pul,'psi-port','Gravedad y riesgo de neumonía comunitaria en adultos','PSI · PORT','Estratifica adultos inmunocompetentes con neumonía adquirida en la comunidad.',[
 edad,mujer,...preguntas(['Vive en residencia de cuidados','Neoplasia activa o reciente','Hepatopatía','Insuficiencia cardíaca','Enfermedad cerebrovascular','Enfermedad renal','Alteración mental','Respiraciones ≥30/min','Presión sistólica <90 mmHg','Temperatura <35 o ≥40 °C','Pulso ≥125/min','pH arterial <7,35','Nitrógeno ureico ≥30 mg/dL','Sodio <130 mmol/L','Glucosa ≥250 mg/dL','Hematocrito <30 %','Presión arterial de oxígeno <60 mmHg o saturación <90 %','Derrame pleural'])],
 d=>{const w=[10,30,20,10,10,10,20,20,20,15,10,30,20,20,10,10,10,10];const s=d.edad-10*d.m+w.reduce((a,p,i)=>a+p*d['c'+i],0);
 const uno=d.edad<=50&&!w.slice(1,11).some((_,i)=>d['c'+(i+1)]);
 return [v(uno?'I':s<=70?'II':s<=90?'III':s<=130?'IV':'V','',0,'Clase'),v(s,'puntos',0,'Suma de segunda etapa')]},
 'Clase I si edad ≤50 sin las cinco comorbilidades ni las cinco alteraciones del examen. Después, edad menos 10 en mujeres y sumar por los 18 hallazgos en orden 10, 30, 20, 10, 10, 10, 20, 20, 20, 15, 10, 30, 20, 20, 10, 10, 10 y 10. Cortes 70, 90 y 130.',
 'No usar hallazgos desconocidos como ausentes. La hipoxemia, inestabilidad y situación social requieren valoración independientemente de la clase.',[71,0,...Array(18).fill(0)],'III');
reg(229,dig,'ranson','Pronóstico de pancreatitis aguda biliar y no biliar','Ranson','Integra datos iniciales y evolución en las primeras 48 horas según etiología.',[
 bin('b','Origen biliar'),edad,n('l','Leucocitos al ingreso','/µL',0,500000,true),n('g','Glucosa inicial','mg/dL',1,3000),n('ld','Lactato deshidrogenasa inicial','U/L',1,50000),n('ast','Aspartato aminotransferasa inicial','U/L',1,50000),n('h','Caída del hematocrito en 48 h','puntos porcentuales',-60,70),n('u','Aumento del nitrógeno ureico en 48 h','mg/dL',-200,200),n('ca','Calcio en las primeras 48 h','mg/dL',1,30),opcion('ox','Oxigenación en las primeras 48 h',['No biliar, PaO₂ ≥60 mmHg','No biliar, PaO₂ <60 mmHg','Biliar, no puntúa']),n('d','Déficit de base en las primeras 48 h','mEq/L',-50,50),n('f','Secuestro estimado de líquidos en 48 h','L',0,70)],
 d=>{exigir(Boolean(d.b)===(d.ox===2),'Selecciona oxigenación según etiología.','ox');
 const a=[d.edad>(d.b?70:55),d.l>(d.b?18000:16000),d.g>(d.b?220:200),d.ld>(d.b?400:350),d.ast>250].filter(Boolean).length;
 const h=[d.h>10,d.u>(d.b?2:5),d.ca<8,d.ox===1,d.d>(d.b?5:4),d.f>(d.b?4:6)].filter(Boolean).length;
 return [v(a+h,d.b?'de 10':'de 11',0),v(a,'',0,'Ingreso'),v(h,'',0,'Evolución')]},
 'Un punto por hallazgo. Cortes no biliares y biliares respectivamente al ingreso para edad >55/70, leucocitos >16000/18000, glucosa >200/220, LDH >350/400 y AST >250. Después caída de hematocrito >10, ascenso de nitrógeno >5/2, calcio <8, déficit de base >4/5, secuestro >6/4 y PaO₂ <60 solo no biliar.',
 'Diferencias negativas si hematocrito subió o nitrógeno bajó. No demorar intervención clínica mientras se completa la observación.',[1,71,19000,200,430,200,12,4,8,2,4,6],6);
suma(504,onc,'manchester','Pronóstico del carcinoma pulmonar de células pequeñas','Manchester','Clasifica el pronóstico previo al tratamiento según seis factores históricos.',[
 si('Lactato deshidrogenasa elevada'),si('Sodio <132 mmol/L'),si('Fosfatasa alcalina >1,5 veces el límite superior'),si('Bicarbonato <24 mmol/L'),si('Enfermedad extendida'),si('Karnofsky <60')],[1,0,0,1,1,0],3,'Modelo histórico de seis factores. No extrapolar supervivencia individual.',s=>s<=1?'Favorable':s<=3?'Intermedio':'Desfavorable');
tipo(873,mental,'bars','Nivel de actividad conductual en urgencias','BARS','Registra agitación o somnolencia durante la observación clínica.','Actividad observada',
 'Difícil o imposible despertar|Dormido, responde a voz o contacto|Somnoliento con apariencia de sedación|Despierto y tranquilo|Actividad evidente, se calma con indicaciones|Muy activo de forma persistente|Violencia con peligro inmediato',
 '1|2|3|4|5|6|7','Evaluar causas médicas y seguridad del entorno. La escala no ordena contención ni sedación.',3,'4');
tipo(945,urg,'inhalacion','Lesión por inhalación según broncoscopia','AIS inhalación','Gradúa daño bronquial observado por broncoscopia después de inhalación de humo.','Mayor lesión identificada',
 'Sin eritema, hollín, edema, secreciones ni obstrucción|Eritema leve o depósitos dispersos|Eritema, hollín o secreciones moderadas con posible compromiso bronquial|Inflamación grave, friabilidad, hollín abundante, broncorrea u obstrucción|Desprendimiento mucoso, necrosis u obliteración endoluminal',
 '0|1|2|3|4','Requiere broncoscopia especializada. No evalúa intoxicación por monóxido de carbono ni vía aérea superior.',2,'2');
const tox='Grado descriptivo de toxicidad. Verificar versión del protocolo y descartar otras causas. No genera órdenes de medicación.';
tipo(539,onc,'hipotiroidismo-inmune','Gravedad de hipotiroidismo durante inmunoterapia','CTCAE · Tiroides','Clasifica el impacto clínico del hipotiroidismo durante tratamiento oncológico.','Manifestación de mayor grado',
 'Solo hallazgo clínico o de laboratorio sin intervención indicada|Síntomas con indicación de reemplazo y limitación instrumental|Síntomas graves que limitan autocuidado o requieren ingreso|Peligro vital con intervención urgente|Fallecimiento atribuible',
 '1|2|3|4|5',tox,1,'2');
reg(540,onc,'hepato-inmune','Elevación de enzimas hepáticas y bilirrubina en inmunoterapia','CTCAE · Hepática','Clasifica elevaciones con pruebas basales normales según múltiplos del límite superior normal.',[
 n('t','Mayor razón entre AST o ALT y su límite normal','veces',0,1000),n('b','Bilirrubina total sobre límite normal','veces',0,200)],
 d=>v(Math.max([1,3,5,20].filter(t=>d.t>t).length,[1,1.5,3,10].filter(t=>d.b>t).length),'',0,'Mayor grado bioquímico'),
 'Contar umbrales superados de transaminasas (1, 3, 5 y 20) y bilirrubina (1, 1,5, 3 y 10). Tomar el mayor. Cero significa sin elevación.',
 'Excluir valores basales elevados y disfunción hepática clínica, que requieren evaluación específica. '+tox,[5,1.6],2);
tipo(541,onc,'neumonitis-inmune','Gravedad de neumonitis durante inmunoterapia','CTCAE · Neumonitis','Clasifica repercusión respiratoria de neumonitis atribuible al tratamiento.','Hallazgo de mayor gravedad',
 'Solo hallazgos sin síntomas ni intervención|Síntomas con tratamiento indicado y limitación instrumental|Síntomas graves con necesidad de oxígeno o limitación de autocuidado|Compromiso respiratorio vital con intervención urgente|Fallecimiento atribuible',
 '1|2|3|4|5',tox,2,'3');
tipo(547,onc,'colitis-inmune','Gravedad de colitis durante inmunoterapia','CTCAE · Colitis','Gradúa manifestaciones de colitis tras descartar infección y otras causas.','Hallazgo de mayor gravedad',
 'Asintomática, hallazgo sin intervención|Dolor abdominal, moco o sangre en heces|Dolor abdominal grave o signos peritoneales|Compromiso vital con intervención urgente|Fallecimiento atribuible',
 '1|2|3|4|5','La diarrea tiene una graduación distinta. '+tox,1,'2');
reg(1005,car,'adapt','Evaluación acelerada de dolor torácico a dos horas','ADAPT','Reproduce la estrategia original en adultos con posible síndrome coronario agudo y sin elevación persistente del segmento ST.',[
 rango('t','Índice TIMI para angina inestable o infarto sin elevación',7),bin('e','Cambios isquémicos nuevos en electrocardiograma'),bin('p','Troponinas negativas al ingreso y a las dos horas según el ensayo del protocolo')],
 d=>v(d.t===0&&!d.e&&d.p?'Cumple criterios originales de bajo riesgo':'No cumple criterios de bajo riesgo'),
 'Exige TIMI de cero, electrocardiograma sin isquemia nueva y dos troponinas negativas a 0 y 2 h.',
 'No mezclar con algoritmos de troponina ultrasensible de otras ventanas. Requiere muestras completas. No autoriza alta automática.',[0,0,1],'Cumple criterios originales de bajo riesgo');
reg(582,car,'heart-pathway','Ruta de dolor torácico con troponinas seriadas','HEART Pathway original','Aplica la versión del ensayo original tras calcular HEART y disponer de troponinas a cero y tres horas.',
 [rango('h','Puntaje HEART original',10),bin('t','Ambas troponinas negativas al ingreso y a tres horas')],
 d=>v(d.h<=3&&d.t?'Bajo riesgo según ruta original':'No clasificado como bajo riesgo'),
 'Requiere HEART de 0 a 3 y dos troponinas negativas.','No aplicar ante infarto con elevación del segmento ST, inestabilidad o muestras faltantes. No sustituye el protocolo local de alta sensibilidad.',[3,1],'Bajo riesgo según ruta original');
suma(996,neu,'abbey','Dolor observado en personas con deterioro cognitivo avanzado','Abbey','Integra seis dominios observados en personas con demencia que no pueden comunicar el dolor.',
 ['Vocalización de malestar','Expresión facial dolorosa','Cambios de postura o movimientos','Cambio conductual','Cambios fisiológicos','Signos físicos de posible dolor'].map(x=>op(x,'Ausente|Leve|Moderado|Grave')),
 [0,1,2,1,0,1],5,'Registro resumido de una evaluación formal. Investigar causas distintas de dolor.',s=>s<3?'Sin indicios claros':s<8?'Leve':s<14?'Moderado':'Grave');
tipo(515,ped,'lansky','Estado funcional pediátrico según actividad de juego','Lansky','Describe actividad y participación infantil durante el seguimiento oncológico.','Mejor descripción habitual',
 'Juego normal sin limitación|Leve restricción de esfuerzo intenso|Activo con fatiga temprana|Menos tiempo de juego y mayor restricción|Se levanta, casi solo actividades tranquilas|Recostado gran parte del día, se viste y juega sin esfuerzo|Casi siempre en cama, participa en juego tranquilo|En cama, requiere ayuda para actividades tranquilas|Somnolencia frecuente, solo actividades muy pasivas|No juega ni sale de la cama|Sin respuesta',
 '100|90|80|70|60|50|40|30|20|10|0','Considerar edad y desarrollo. No convertir automáticamente a escalas de adultos.',3,'70');
suma(169,urg,'scarf','Evolución respiratoria tras fracturas costales','SCARF','Repite la evaluación respiratoria y del dolor en pacientes críticos con fracturas costales.',[
 si('Espirometría incentivada inferior al 50 % del objetivo'),si('Frecuencia respiratoria >20/min'),si('Dolor ≥5 sobre 10'),si('Tos insuficiente para eliminar secreciones')],[1,1,0,1],3,'No imputar espirometría no evaluable como normal. Comparar con mediciones previas.');
tipo(688,'Endocrinología','edmonton','Estadio clínico de obesidad según repercusión funcional','Edmonton · EOSS','Valora consecuencias médicas, psicológicas y funcionales en adultos con obesidad.','Dominio más afectado',
 'Sin factores de riesgo ni síntomas o limitación apreciables|Riesgos subclínicos, síntomas o limitación leves|Enfermedad establecida o limitación moderada de actividades|Daño de órgano o limitaciones importantes de salud mental o función|Enfermedad avanzada con discapacidad grave o en fase terminal',
 '0|1|2|3|4','Completar la evaluación de todos los dominios antes de elegir el más grave. El índice de masa corporal aislado no determina el estadio.',2,'2');
