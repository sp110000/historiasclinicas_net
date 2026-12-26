import {urg, neu, ped, pul, car, hem, onc, cir, dig, nef, alerta, op, si, reg, bin, edad, kg, mujer, preguntas, total, suma, tipo} from './modelos.js';
import {grupo, opcion, numero as n, valor as v, exigir} from './motor.js';

tipo(765,onc,'ecog-funcional','Estado funcional en oncología','ECOG','Describe autonomía y actividad para el seguimiento oncológico.','Actividad habitual',
 'Sin restricciones|Camina y puede trabajar en actividades ligeras|Autónomo para autocuidado, sin trabajo y activo más de la mitad de la vigilia|Autocuidado limitado, en silla o cama más de la mitad de la vigilia|Dependencia total, en cama o silla|Fallecido','0|1|2|3|4|5','Documentar el momento y cambios frente al nivel basal.',2,'2');
tipo(910,car,'angina-canada','Limitación por angina de esfuerzo','CCS','Gradúa la limitación funcional en angina estable.','Esfuerzo que provoca angina',
 'Solo intenso, rápido o prolongado|Ligera limitación al caminar rápido, subir pendientes o caminar más de dos cuadras|Limitación marcada al caminar una a dos cuadras o subir un piso a paso normal|Con cualquier actividad, puede presentarse en reposo','I|II|III|IV','Dolor en reposo, nuevo o progresivo requiere descartar un síndrome coronario agudo.',2,'III');
tipo(406,'Cuidados intensivos','richmond','Agitación y profundidad de sedación','RASS · Richmond','Registra el nivel de respuesta en adultos críticos tras observación, voz y estímulo físico.','Respuesta observada',
 'Combativo con peligro inmediato|Intenta retirar dispositivos o agrede|Movimientos sin finalidad o lucha con ventilador|Inquieto sin agresividad|Alerta y tranquilo|Contacto visual sostenido al llamado por más de 10 s|Contacto ocular breve al llamado, menos de 10 s|Movimiento o apertura ocular a la voz sin contacto visual|Solo responde a estímulo físico|Sin respuesta a voz ni estímulo físico',
 '+4|+3|+2|+1|0|−1|−2|−3|−4|−5','Repetir si la duración del contacto es incierta. No interpretar durante bloqueo neuromuscular.',6,'−2');
tipo(471,neu,'hoehn','Estadio motor de la enfermedad de Parkinson','Hoehn y Yahr modificada','Describe distribución de los síntomas, equilibrio y autonomía.','Situación funcional',
 'Sin signos|Unilateral|Unilateral y axial|Bilateral sin alteración del equilibrio|Bilateral leve con recuperación en retropulsión|Inestabilidad postural pero independiente|Discapacidad grave, aún camina o se sostiene sin ayuda|Depende de silla o cama salvo asistencia',
 '0|1|1,5|2|2,5|3|4|5','Indicar si se evaluó bajo efecto de medicación. La prueba de retropulsión requiere personal entrenado.',4,'2,5');
tipo(454,neu,'miastenia','Clasificación clínica de miastenia gravis','MGFA','Clasifica la distribución y gravedad de debilidad miasténica.','Manifestación predominante',
 'Debilidad limitada a músculos oculares, posible cierre ocular débil|Leve de extremidades o axial|Leve orofaríngea o respiratoria|Moderada de extremidades o axial|Moderada orofaríngea o respiratoria|Grave de extremidades o axial|Grave orofaríngea o respiratoria, incluida sonda alimentaria sin intubación|Intubación con o sin ventilación, salvo posoperatoria habitual',
 'I|IIa|IIb|IIIa|IIIb|IVa|IVb|V','La afectación respiratoria o bulbar puede requerir intervención urgente.',4,'IIIb');
tipo(957,cir,'asa-fisico','Estado físico preanestésico','ASA','Orienta la clasificación de enfermedad sistémica antes de anestesia.','Situación basal',
 'Sano|Enfermedad sistémica leve|Enfermedad sistémica grave|Enfermedad sistémica grave con amenaza constante para la vida|Moribundo sin expectativa de sobrevivir sin cirugía|Muerte encefálica declarada con donación de órganos',
 'I|II|III|IV|V|VI','La clasificación definitiva corresponde al anestesiólogo. Añadir E si la demora supone amenaza significativa para la vida o una parte corporal.',2,'III');
reg(844,cir,'care-cardiaco','Evaluación anestésica para cirugía cardíaca','CARE','Combina estabilidad, comorbilidad y complejidad de cirugía cardíaca.',[
 opcion('c','Situación médica',['Cardiopatía estable sin otras enfermedades','Estable con comorbilidades controladas','Algún problema médico descontrolado','Cardiopatía avanzada con cirugía como último recurso']),bin('x','Cirugía compleja'),bin('e','Emergencia quirúrgica')],
 d=>v(String(d.c===3?5:d.c===2?3+d.x:d.x?3:1+d.c)+(d.e?'E':'')),
 'Cardiopatía estable en cirugía simple puntúa 1 o 2 según comorbilidad. Problema descontrolado o cirugía compleja puntúa 3 y ambos 4. Último recurso puntúa 5. E denota emergencia.',alerta,[2,1,1],'4E');
suma(874,neu,'barthel','Autonomía para movilidad y cuidados cotidianos','Barthel · 100 puntos','Cuantifica la ayuda real que requiere la persona para actividades cotidianas.',[
 op('Alimentación','Dependiente|Precisa preparación o corte|Independiente',[0,5,10]),si('Baño independiente',5),si('Aseo personal independiente',5),
 op('Vestido','Dependiente|Realiza al menos la mitad|Independiente',[0,5,10]),op('Deposiciones','Incontinencia o precisa enemas por otra persona|Accidente ocasional, hasta semanal|Continente',[0,5,10]),
 op('Micción','Incontinencia o sonda que no maneja|Accidente ocasional, hasta uno al día|Continente o maneja su sonda',[0,5,10]),
 op('Uso del retrete','Dependiente|Ayuda parcial|Independiente',[0,5,10]),op('Traslado cama y silla','Sin equilibrio sentado|Gran ayuda, puede sentarse|Ayuda menor|Independiente',[0,5,10,15]),
 op('Movilidad en llano unos 50 metros','Dependiente|Silla de ruedas autónoma|Camina con una persona|Camina solo con o sin dispositivo',[0,5,10,15]),
 op('Escaleras','No puede|Necesita ayuda|Independiente',[0,5,10])],[2,1,1,2,2,2,2,3,3,2],100,'Usar desempeño observado, incluyendo necesidad de supervisión. Puntuación mayor indica mayor independencia.');
reg(615,pul,'hestia','Exclusiones para manejo ambulatorio de embolia pulmonar','Hestia','Identifica motivos para descartar manejo ambulatorio en adultos con embolia pulmonar confirmada.',preguntas([
 'Inestabilidad hemodinámica o necesidad de cuidados intensivos','Necesidad de trombólisis o embolectomía','Sangrado activo o alto riesgo hemorrágico','Oxígeno más de 24 h para mantener saturación >90 %','Embolia pese a anticoagulación en curso','Analgesia intravenosa por dolor intenso durante más de 24 h','Otra razón clínica o social para hospitalización >24 h','Depuración de creatinina <30 mL/min','Insuficiencia hepática grave','Embarazo','Antecedente documentado de trombocitopenia inducida por heparina']),
 d=>[v(total(d),'de 11',0,'Exclusiones'),v(total(d)?'Hay criterios de exclusión':'Sin exclusiones detectadas, verificar seguridad y seguimiento')],
 'Cualquier hallazgo excluye el manejo ambulatorio según la regla. Revisar en la fuente las definiciones de inestabilidad y riesgo hemorrágico.',
 'Incluir sangrado digestivo reciente, ictus o cirugía reciente, coagulopatía, plaquetas <75 ×10⁹/L o hipertensión no controlada. No autoriza alta automática.',[1,...Array(10).fill(0)],1);
reg(814,ped,'brue','Evento breve resuelto sin explicación en lactantes','BRUE · AAP','Solo en menores de un año tras evento breve y resuelto con cambio de color, respiración, tono o respuesta que continúa sin explicación después de anamnesis y exploración.',
 preguntas(['Edad >60 días','Edad gestacional al nacer ≥32 semanas','Edad posmenstrual ≥45 semanas','Primer suceso y sin agrupamiento','Duración menor de un minuto','No precisó reanimación por profesional entrenado','Historia sin datos preocupantes','Exploración sin hallazgos preocupantes']),
 d=>v(total(d)===8?'Cumple todos los criterios de menor riesgo':'No cumple los criterios de menor riesgo'),
 'Se exigen las ocho condiciones para el grupo de menor riesgo.','No aplicar con síntomas persistentes, fiebre, inestabilidad o causa identificada. Requiere evaluación pediátrica.',Array(8).fill(1),'Cumple todos los criterios de menor riesgo');
reg(826,'Cuidados intensivos','cam-uci','Detección de delirio en cuidados intensivos','CAM-ICU','Integra los cuatro dominios tras aplicar la evaluación estandarizada en un adulto crítico.',[
 opcion('r','Nivel de sedación de Richmond',['−5 o −4','−3 a −1 o +1 a +4','0']),bin('c','Cambio agudo o evolución fluctuante'),bin('a','Inatención demostrada'),bin('p','Pensamiento desorganizado')],
 d=>{exigir(d.r>0,'No evaluable con este nivel de sedación.','r');return v(d.c&&d.a&&(d.r===1||d.p)?'Cribado positivo':'Cribado negativo')},
 'Cambio o fluctuación e inatención, junto con alteración de conciencia o pensamiento desorganizado.','Requiere formación y evaluación formal de atención y pensamiento. Un cribado negativo no excluye fluctuación posterior.',[1,1,1,0],'Cribado positivo');
reg(600,neu,'hints','Patrón oculomotor en síndrome vestibular agudo','HINTS','Solo por profesionales entrenados en síndrome vestibular agudo continuo con nistagmo espontáneo.',[
 opcion('i','Impulso cefálico',['Sacada correctora unilateral','Normal','Dudoso o no evaluable']),opcion('n','Nistagmo',['Horizontal unidireccional','Cambia de dirección, vertical o torsional puro','Dudoso o ausente']),opcion('s','Desviación vertical ocular',['Ausente','Presente','Dudosa'])],
 d=>v(Object.values(d).includes(1)?'Signo central, evaluación urgente':Object.values(d).includes(2)?'Indeterminado, evaluación urgente':'Patrón periférico sin excluir ictus'),
 'Impulso normal, nistagmo central o desviación vertical sugieren origen central. Si faltan elementos no asignar patrón periférico.',
 'No usar en episodios posicionales o intermitentes. Ante sospecha de ictus o hipoacusia aguda, activar evaluación urgente.',[0,1,0],'Signo central, evaluación urgente');
reg(893,pul,'berlin','Dificultad respiratoria aguda según Berlín','SDRA · ARDS 2012','Clasifica hipoxemia en adultos con posible síndrome de dificultad respiratoria aguda.',[
 bin('t','Inicio en una semana del desencadenante o deterioro respiratorio reciente en esa semana'),bin('b','Opacidades bilaterales no explicadas por derrame, colapso ni nódulos'),bin('o','Edema no explicado completamente por falla cardíaca o sobrecarga'),opcion('modo','Tipo de soporte',['Ventilación invasiva','Presión positiva continua no invasiva']),n('peep','Presión positiva al final de espiración o continua','cmH₂O',0,40),n('p','Presión arterial de oxígeno','mmHg',1,800),n('f','Fracción inspirada de oxígeno','%',21,100)],
 d=>{const x=d.p*100/d.f;return [v(x,'mmHg',1,'PaO₂/FiO₂'),v(!d.t||!d.b||!d.o||d.peep<5||x>300?'No reúne los criterios de Berlín':x>200?'Leve':d.modo?'No graduable como moderado o grave con este soporte':x>100?'Moderado':'Grave','',0,'Clasificación')]},
 'Con criterios clínicos y presión ≥5, relación >200 a 300 leve, >100 a 200 moderado y ≤100 grave. Solo el leve admite presión continua no invasiva.',
 'Usar en altitud ≤1000 m. Para cotas superiores se requiere corrección barométrica. Definición de 2012.',[1,1,1,0,8,80,40],200);
const craneo=['Glasgow <15 a las dos horas','Sospecha de fractura abierta o deprimida'];
const baseCraneo='Signos de fractura de base de cráneo';
function triaje(d,corte){
 const lista=Object.values(d);
 return v(lista.slice(0,corte).some(Boolean)?'Criterio de alto riesgo':lista.some(Boolean)?'Criterio de riesgo intermedio':'No se identifican criterios de la regla');
}
reg(829,urg,'canada-craneo','Tomografía tras traumatismo craneal menor en adultos','Canadian CT Head Rule','Desde los 16 años, trauma cerrado reciente con Glasgow 13 a 15 y pérdida de conciencia, amnesia o desorientación.',
 preguntas([...craneo,baseCraneo,'Dos o más episodios de vómito','Edad ≥65 años','Amnesia retrógrada mayor de 30 minutos','Peatón atropellado, ocupante eyectado o caída de más de 90 cm o cinco escalones']),
 d=>triaje(d,5),'Los primeros cinco hallazgos identifican riesgo alto y los últimos dos riesgo intermedio. Un criterio positivo orienta a tomografía.',
 'No aplicar a anticoagulación, trastorno hemorrágico, convulsión postraumática, déficit focal, trauma penetrante o inestabilidad. No sustituye observación.',[0,0,0,0,0,1,0],'Criterio de riesgo intermedio');
reg(909,ped,'catch','Tomografía tras trauma craneal menor pediátrico','CATCH original','Trauma cerrado en las últimas 24 h, Glasgow 13 a 15 y pérdida de conciencia, amnesia, desorientación, vómitos persistentes o irritabilidad persistente en menores de dos años.',
 preguntas([...craneo,'Cefalea progresiva','Irritabilidad en la exploración',baseCraneo,'Hematoma grande y blando del cuero cabelludo','Colisión vehicular, caída ≥91 cm o cinco escalones, caída de bicicleta sin casco']),
 d=>triaje(d,4),'Primeros cuatro criterios para alto riesgo de intervención neurológica. Los restantes para lesión en tomografía. Un criterio positivo orienta a tomografía.',
 'No usar en sospecha de maltrato, déficit focal, trauma penetrante o reevaluación. No mezclar con CATCH2.',[0,0,1,0,0,0,1],'Criterio de alto riesgo');
reg(828,urg,'canada-cervical','Necesidad de imagen cervical tras traumatismo','Canadian C-Spine Rule','Desde los 16 años, alerta con Glasgow 15 y estabilidad clínica tras trauma cerrado reciente.',[
 bin('alto','Edad ≥65 años, mecanismo peligroso o parestesias en extremidades'),
 bin('bajo','Algún factor de bajo riesgo presente según lista inferior'),
 opcion('r','Rotación activa solo si está clínicamente autorizada',['No evaluada','No alcanza 45° a ambos lados','Alcanza 45° a ambos lados'])],
 d=>v(d.alto||!d.bajo||d.r===1?'La regla indica imagen':!d.r?'Evaluación incompleta':'Sin indicación de imagen por esta regla'),
 'Alto riesgo o ausencia de factor de bajo riesgo indica imagen sin explorar rotación. Bajo riesgo incluye choque trasero simple, sentado en urgencias, caminó, dolor diferido o ausencia de dolor medio cervical.',
 'No forzar movimiento. Mecanismo peligroso incluye caída ≥90 cm o cinco escalones, carga axial, alta velocidad, vuelco, eyección, vehículo recreativo motorizado o colisión en bicicleta. No usar en parálisis aguda o enfermedad vertebral conocida.',[1,0,0],'La regla indica imagen');
reg(320,urg,'nexus-mayor','Trauma torácico con sospecha de lesiones mayores','NEXUS Chest CT-Major','En pacientes estables desde 15 años tras trauma cerrado de tórax, despiertos y no intubados.',preguntas([
 'Radiografía torácica anormal','Lesión distractora','Dolor de pared torácica a la palpación','Dolor esternal a la palpación','Dolor vertebral torácico a la palpación','Dolor escapular a la palpación']),
 d=>v(total(d),'de 6',0,'Criterios presentes'),'Cuenta seis hallazgos. La variante para lesión mayor omite la desaceleración brusca.','La ausencia de criterios indica bajo riesgo de lesión mayor en la población estudiada. Su presencia no obliga automáticamente a tomografía.',[0,1,0,0,1,0],2);
reg(652,pul,'gold-abe','Grupo clínico de enfermedad pulmonar obstructiva crónica','GOLD ABE 2026','Clasificación inicial de síntomas y exacerbaciones tras confirmar obstrucción posbroncodilatador.',[
 bin('e','Al menos una exacerbación moderada o grave en los últimos doce meses'),opcion('s','Carga de síntomas según el instrumento aplicado',['Disnea mMRC 0–1 o CAAT <10','Disnea mMRC ≥2 o CAAT ≥10'])],
 d=>v(d.e?'E':d.s?'B':'A','',0,'Grupo clínico'),'Edición 2026. Con al menos una exacerbación moderada o grave se asigna E. Sin ellas, síntomas bajos A y altos B.',
 'Aplicar una escala de síntomas y revisar discrepancias. El grado espirométrico se calcula aparte. No mezclar con los umbrales de ediciones anteriores.',[1,0],'E');
reg(45,dig,'truelove-actividad','Actividad de colitis ulcerosa por criterios clínicos y sedimentación','Truelove y Witts · ECCO','Gradúa la actividad de un brote ya identificado mediante la adaptación europea con velocidad de sedimentación.',[
 n('h','Deposiciones con sangre por día','',0,100,true),n('p','Pulso','lat/min',10,300),n('t','Temperatura','°C',25,45),n('hb','Hemoglobina','g/dL',1,25),n('s','Velocidad de sedimentación','mm/h',0,300)],
 d=>v(d.h>=6&&(d.p>90||d.t>37.8||d.hb<10.5||d.s>30)?'Grave':d.h<4&&d.p<90&&d.t<37.5&&d.hb>11.5&&d.s<20?'Leve':d.h>=4&&d.p<=90&&d.t<=37.8&&d.hb>=10.5&&d.s<=30?'Moderada':'Hallazgos discordantes, reevaluar'),
 'Leve con <4, pulso <90, temperatura <37,5, hemoglobina >11,5 y sedimentación <20. Grave con ≥6 y pulso >90, temperatura >37,8, hemoglobina <10,5 o sedimentación >30. Moderada con ≥4 sin criterios sistémicos graves.',
 'No usar para establecer remisión. Toxicidad sistémica o hallazgos discordantes exigen evaluación inmediata.',[4,88,37,12,15],'Moderada');
reg(806,hem,'produccion-reticulocitaria','Índice de producción de reticulocitos','IPR · RPI','Estima respuesta medular en anemia con corrección por maduración circulante.',[
 n('r','Reticulocitos','%',0,100),n('h','Hematocrito','%',1,45,true)],
 d=>{const dias=d.h>35?1:d.h>25?1.5:d.h>15?2:2.5;return [v(d.r*d.h/45/dias,'',2,'Índice'),v(dias,'días',1,'Maduración estimada'),v(d.r*d.h/45,'%',2,'Recuento corregido')]},
 'Reticulocitos × hematocrito / 45 / días de maduración. Para hematocrito entero de 36–45, 26–35, 16–25 o ≤15 se usan 1, 1,5, 2 o 2,5 días respectivamente.','Corrección empírica con referencia de 45 %. No sustituye recuento absoluto ni interpretación del frotis.',[18,25],5);

const creat=[n('base','Creatinina basal','mg/dL',.05,30),n('c','Creatinina actual','mg/dL',.05,50)];
const falla=d=>d.c>=4&&d.c-d.base>=.5-1e-9;
reg(946,nef,'akin','Estadio de lesión renal aguda según la red internacional','AKIN 2007','Clasifica el cambio de creatinina dentro de 48 horas o la reducción de diuresis tras corregir hipovolemia y descartar obstrucción.',[
 ...creat,opcion('u','Criterio urinario más grave documentado',['Ninguno con seguimiento suficiente','<0,5 mL/kg/h durante más de 6 h','<0,5 mL/kg/h durante más de 12 h','<0,3 mL/kg/h durante 24 h o anuria durante 12 h']),bin('r','Terapia de reemplazo renal por lesión aguda')],
 d=>{const s=d.c>3*d.base+1e-9||falla(d)||d.r?3:d.c>2*d.base+1e-9?2:d.c-d.base>=.3-1e-9||d.c>=1.5*d.base-1e-9?1:0;return v(['Sin criterio documentado','Estadio 1','Estadio 2','Estadio 3'][Math.max(s,d.u)])},
 'Peor criterio. Aumento ≥0,3 o ≥1,5 veces para 1, >2 veces para 2, >3 veces o valor ≥4 con incremento ≥0,5 o reemplazo renal para 3. Aplicar los intervalos originales de diuresis.',
 'No asumir diuresis normal si no se midió. No intercambiar los puntos de corte históricos con KDIGO.',[1,2,0,0],'Estadio 1');
reg(202,nef,'rifle','Gravedad y evolución de falla renal aguda','RIFLE','Clasifica deterioro renal agudo según el peor criterio de función, diuresis o pérdida persistente.',[
 ...creat,opcion('g','Descenso de filtrado respecto al basal',['≤25 % o usar solo creatinina','>25 a 50 %','>50 a 75 %','>75 %']),opcion('u','Criterio urinario más grave documentado',['Ninguno con medición suficiente','<0,5 mL/kg/h durante 6 h','<0,5 mL/kg/h durante 12 h','<0,3 mL/kg/h durante 24 h o anuria durante 12 h']),opcion('t','Pérdida completa de función renal',['Ausente o hasta 4 semanas','Más de 4 semanas hasta 3 meses','Más de 3 meses'])],
 d=>{const s=d.c>=3*d.base-1e-9||falla(d)?3:d.c>=2*d.base-1e-9?2:d.c>=1.5*d.base-1e-9?1:0;return v(d.t===2?'Enfermedad terminal (E)':d.t===1?'Pérdida (L)':['Sin criterio documentado','Riesgo (R)','Lesión (I)','Falla (F)'][Math.max(d.g,d.u,s)])},
 'Creatinina ≥1,5, ≥2 o ≥3 veces el basal. También falla si alcanza 4 con aumento agudo ≥0,5 mg/dL. Se toma el peor estadio. La pérdida completa prolongada define L o E.',
 'Clasificación histórica. Usar valor basal fiable y diuresis medida, sin sustituir datos ausentes por cero.',[1,2,0,0,0],'Lesión (I)');
reg(7,hem,'policitemia-vera','Criterios de policitemia vera con biopsia medular','OMS 2016','Integra hemograma, anatomía patológica, mutación y eritropoyetina en adultos estudiados por eritrocitosis.',[
 mujer,n('h','Hemoglobina','g/dL',1,30),n('t','Hematocrito','%',3,90),bin('mrc','Masa eritrocitaria demostrada >25 % sobre la prevista'),bin('b','Biopsia hipercelular con panmielosis y megacariocitos maduros pleomorfos'),bin('j','Mutación JAK2 V617F o del exón 12'),bin('epo','Eritropoyetina sérica por debajo del límite normal')],
 d=>v((d.h>(d.m?16:16.5)||d.t>(d.m?48:49)||d.mrc)&&d.b&&(d.j||d.epo)?'Cumple combinación de criterios':'No reúne la combinación con biopsia'),
 'Primer criterio por hemoglobina >16,5 o hematocrito >49 % en hombres, >16 o >48 % en mujeres, o masa aumentada. Exige además biopsia compatible y mutación o eritropoyetina baja.',
 'No aplica la excepción de eritrocitosis sostenida sin biopsia. Si no hay estudio de masa basar el primer criterio en hemograma. Confirmar con hematología.',[1,16.1,47,0,1,1,0],'Cumple combinación de criterios');
tipo(682,onc,'fuhrman','Grado nuclear histórico de carcinoma renal','Fuhrman','Interpreta la descripción nuclear de informes anatomopatológicos antiguos.','Morfología predominante según informe',
 'Núcleos uniformes de unos 10 µm con nucléolos imperceptibles|Núcleos irregulares de unos 15 µm con nucléolos visibles a 400 aumentos|Núcleos muy irregulares de unos 20 µm con nucléolos prominentes a 100 aumentos|Rasgos del tercero con núcleos multilobulados aberrantes o células fusiformes',
 'I|II|III|IV','Clasificación histórica diferente de OMS/ISUP. No convertir automáticamente entre sistemas.',2,'III');
suma(350,hem,'rema','Sospecha de clonalidad mastocitaria en anafilaxia','REMA','Orienta el estudio especializado después de una reacción de activación mastocitaria sistémica.',[
 op('Sexo usado en el modelo','Femenino|Masculino',[-1,1]),op('Síntomas cutáneos durante la reacción','Sin urticaria, prurito ni angioedema|Con urticaria, prurito o angioedema',[1,-2]),si('Presíncope o síncope',3),op('Triptasa basal (ng/mL)','<15|15 a 25|>25',[-1,0,2])],[1,0,1,0],4,'Usar triptasa basal fuera de la reacción. No usar en lugar del tratamiento inmediato de la anafilaxia.',s=>s>=2?'Mayor sospecha de clonalidad':'Puntaje bajo, no excluyente');
reg(493,dig,'kings-college','Pronóstico de insuficiencia hepática aguda','King’s College','Evalúa criterios históricos de mal pronóstico al contactar un centro de trasplante.',[
 bin('par','Causa por paracetamol'),n('inr','Razón normalizada internacional','INR',.2,40),bin('ac','Si es por paracetamol, pH arterial <7,30 tras reanimación'),bin('renal','Si es por paracetamol, creatinina >3,4 mg/dL y encefalopatía grado III o IV el mismo día'),
 bin('a','Si es otra causa, edad <10 o >40 años'),bin('eti','Si es otra causa, hepatitis no A no B, halotano o reacción idiosincrásica a fármacos'),bin('i','Si es otra causa, más de siete días entre ictericia y encefalopatía'),bin('b','Si es otra causa, bilirrubina >17,5 mg/dL (300 µmol/L)')],
 d=>v((d.par?d.ac||(d.inr>6.5&&d.renal):d.inr>6.5||d.a+d.eti+d.i+d.b+Number(d.inr>3.5)>=3)?'Cumple criterios de mal pronóstico':'No cumple el conjunto evaluado'),
 'Por paracetamol, pH bajo o combinación de INR >6,5, creatinina alta y encefalopatía avanzada. Otras causas, INR >6,5 o tres entre edad, etiología, intervalo, bilirrubina e INR >3,5.',
 'Marcar No en preguntas de la rama que no corresponde. No usar con datos desconocidos de la rama activa. No esperar a reunir criterios para derivar urgentemente.',[1,7,0,1,0,0,0,0],'Cumple criterios de mal pronóstico');
