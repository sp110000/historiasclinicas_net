import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

const fuente = '''#Obstetricia
Ingreso prenatal|Gestas, partos, pérdidas y desenlaces previos|FUM, confiabilidad, ecografía de datación, edad gestacional y FPP|Comorbilidades, fármacos, exposiciones y apoyo social|TA, antropometría y valoración obstétrica según edad gestacional|Grupo, Rh, tamizajes y resultados pendientes
Control prenatal|Edad gestacional, método de datación y FPP|Movimientos fetales, dinámica, sangrado y pérdida de líquido|Cefalea, síntomas visuales, epigastralgia y síntomas urinarios|TA y evolución del peso, altura uterina, FCF y presentación si aplica|Tendencia del crecimiento, estudios y barreras de seguimiento
Primer trimestre|Localización, datación y viabilidad documentadas|Dolor, pérdidas, tolerancia oral y exposiciones
Segundo trimestre|Biometría, anatomía y localización placentaria informadas|Percepción de movimientos y cambios cervicales documentados
Tercer trimestre|Presentación, crecimiento, líquido y bienestar fetal|Plan de nacimiento, transporte y red de apoyo
Alto riesgo obstétrico|Factor de riesgo y trayectoria materno-fetal|Metas y acuerdos entre especialidades
Sangrado temprano|Cantidad, coágulos, dolor lateralizado y síncope|Perfusión, Rh, localización ecográfica y tendencia de hCG
Sangrado tardío|Inicio, volumen, dolor, tono y contracciones|Perfusión materna, placenta y estado fetal documentado
Sospecha de ectópico|Dolor, irradiación, sangrado y antecedentes tubáricos|Estabilidad, hallazgos anexiales, líquido libre y hCG fechada
Pérdida gestacional|Criterios documentados y grado de certeza|Sangrado, dolor, apoyo emocional y preferencias
Hiperémesis|Frecuencia, ingesta, diuresis y pérdida ponderal|Hidratación y alteraciones metabólicas documentadas
Hipertensión en gestación|TA seriada con hora, técnica y antecedentes|Síntomas neurológicos, epigastralgia y disnea|Proteinuria, función renal, hepática, plaquetas y estado fetal
Diabetes gestacional|Prueba diagnóstica, fecha y valores|Registro glucémico, episodios de hipoglucemia y crecimiento fetal
Disminución de movimientos|Patrón habitual, último movimiento y tiempo de cambio|FCF y resultados de vigilancia fetal con hora
Posible ruptura de membranas|Hora, cantidad, color y olor del líquido|Método de confirmación, temperatura, dinámica y FCF
Amenaza de parto pretérmino|Edad gestacional, contracciones y presión pélvica|Cambios cervicales seriados, membranas y bienestar fetal
Ingreso a sala de partos|Paridad, datación, antecedentes uterinos y preferencias|Dinámica, membranas, presentación, FCF y estado cervical
Trabajo de parto|Hora, dilatación, borramiento, estación y posición|Dinámica, FCF, líquido, analgesia y progreso
Bienestar fetal|Indicación, edad gestacional y duración del registro|Línea de base, variabilidad, aceleraciones, desaceleraciones y dinámica
Parto vaginal|Tiempos, presentación, maniobras y nacimiento|Alumbramiento, placenta, canal del parto y pérdida estimada|Adaptación neonatal, identificación y contacto inicial
Posparto inmediato|Tiempo desde alumbramiento, tono, sangrado y constantes|Dolor, periné, micción y lactancia
Hemorragia posparto|Pérdida acumulada, perfusión y tendencia hemodinámica|Tono, trauma, tejido y coagulación|Cronología de intervenciones, hemoderivados y respuesta
Poscesárea|Indicación, día posoperatorio y eventos intraoperatorios|Herida, loquios, involución, movilidad y dolor
Puerperio|Fiebre, sangrado, cefalea, dolor y síntomas trombóticos|Lactancia, ánimo, seguridad y anticoncepción
#Ginecología
Sangrado uterino anormal|Patrón, frecuencia, volumen e impacto funcional|Posibilidad de embarazo, anemia y antecedentes hemorrágicos
Dolor pélvico|Relación cíclica, lateralidad y dispareunia|Embarazo posible, síntomas urinarios y hallazgos pélvicos
Flujo vaginal|Características, prurito, olor y dolor|Exposiciones, embarazo y pruebas realizadas
Amenorrea|Última menstruación, ciclos previos y gestación|Cambios ponderales, ejercicio, galactorrea y fármacos
Dismenorrea|Inicio respecto a menarquia, progresión e incapacidad|Dolor fuera del ciclo y respuesta previa
Endometriosis|Dolor cíclico intestinal, urinario y sexual|Imágenes, cirugías y objetivos reproductivos
Infertilidad|Tiempo de búsqueda y antecedentes reproductivos|Ovulación, factores tubáricos y evaluación de pareja disponible
Planificación familiar|Deseo reproductivo, preferencias y experiencia previa|Elegibilidad evaluada, opciones discutidas y decisión libre
Climaterio|Último ciclo, síntomas vasomotores y genitourinarios|Impacto, sangrado y antecedentes relevantes
Masa mamaria|Lado, cuadrante, distancia al pezón y evolución|Tamaño, movilidad, piel, secreción y ganglios
Citología cervical|Antecedentes de tamización y aspecto cervical|Toma, identificación de muestra y entrega de resultado
Sangrado posmenopáusico|Tiempo de menopausia, recurrencia y hormonas|Origen aparente y estudios endometriales disponibles
#Urgencias
Ingreso a urgencias|Hora de arribo, prioridad, procedencia y atención previa|Vía aérea, ventilación, perfusión, estado neurológico y exposición|Amenazas identificadas, tiempos de intervención y respuesta
Dolor torácico|Hora, carácter, irradiación, esfuerzo y síntomas asociados|Riesgo vascular, trombótico y antecedentes coronarios|Perfusión, pulsos, ECG y biomarcadores seriados con hora
Disnea|Inicio, posición, esfuerzo basal y síntomas asociados|Trabajo respiratorio, saturación y soporte al medirla|Auscultación, congestión y evolución del requerimiento de oxígeno
Palpitaciones|Inicio y fin, regularidad, duración y desencadenantes|Síncope, antecedentes familiares y ritmo documentado
Síncope|Postura, pródromos, testigos, duración y recuperación|Trauma asociado, cardiopatía, constantes y ECG
Elevación tensional|Mediciones repetidas, técnica y medicación habitual|Evidencia evaluada de lesión aguda de órgano
Sospecha de ACV|Última vez en estado basal, descubrimiento y fuente de la hora|Función previa, anticoagulación y última dosis|Glucemia, lateralidad, déficit seriado e imágenes con tiempos
Convulsión|Semiología por testigo, duración y recurrencia|Recuperación, focalidad, glucemia y adherencia
Cefalea aguda|Tiempo hasta máxima intensidad y cambio de patrón|Fiebre, trauma, embarazo, focalidad y meningismo
Vértigo|Duración, desencadenantes y síntomas auditivos|Marcha, nistagmo y signos neurológicos asociados
Alteración de conciencia|Estado basal, última interacción y exposiciones|Glasgow por componentes, pupilas, glucemia y focalidad
Dolor abdominal|Inicio, migración, irradiación, tránsito y síntomas urinarios|Cirugías, posibilidad de gestación y signos peritoneales
Hemorragia digestiva|Aspecto, cantidad, recurrencia y síncope|Perfusión, antitrombóticos, hepatopatía y hemoglobina seriada
Vómito|Contenido, frecuencia, tolerancia y diuresis|Hidratación, distensión y signos neurológicos
Diarrea aguda|Deposiciones, sangre, viajes y antibióticos|Balance de pérdidas y signos de deshidratación
Cólico renal|Irradiación, fiebre, diuresis y riñón único|Función renal y evidencia de obstrucción
Dolor testicular agudo|Hora exacta, náusea, trauma y episodios previos|Posición, edema, sensibilidad y tiempos de valoración
Retención urinaria|Última micción, síntomas previos y medicamentos|Globo, volumen medido y función renal
Crisis asmática|Desencadenante, rescate previo e ingresos críticos|Habla, esfuerzo, entrada de aire y respuesta seriada
Exacerbación de EPOC|Disnea y oxígeno basales, volumen y purulencia del esputo|Estado mental, ventilación y gases disponibles
Anafilaxia|Exposición y latencia, sistemas comprometidos|Vía aérea, perfusión y cronología de respuesta
Hipoglucemia|Última ingesta, fármacos y síntomas neuroglucopénicos|Glucemias con hora y recuperación clínica
Crisis hiperglucémica|Poliuria, vómito, omisiones y precipitantes|Perfusión, cetonas, gases, electrolitos y función renal
Síndrome febril|Día de enfermedad, viajes, contactos y exposiciones|Perfusión, foco aparente y disfunción orgánica evaluada
Sospecha de sepsis|Foco probable, factores del huésped y cronología|Perfusión, diuresis, conciencia y disfunción orgánica|Muestras, intervenciones y respuesta con hora
Dengue|Día de síntomas, defervescencia, dolor y vómitos|Sangrado, perfusión, diuresis y tendencia de hematocrito y plaquetas
Malaria|Zona y fechas de exposición, fiebre y tratamientos previos|Especie y parasitemia reportadas, compromiso sistémico
Politrauma|Mecanismo, energía, tiempos y atención prehospitalaria|Hemorragia, vía aérea, columna, ventilación y circulación|Neurología, exposición, temperatura y revisión secundaria
Trauma craneoencefálico|Mecanismo, amnesia, pérdida de conciencia, vómito y anticoagulación|Glasgow seriado por componentes, pupilas y déficit
Trauma torácico|Mecanismo, dolor y dificultad respiratoria|Simetría, ventilación, perfusión y lesiones asociadas
Trauma abdominal|Impacto, penetración, trayectoria y hora|Perfusión, abdomen seriado e imágenes disponibles
Herida|Tiempo, objeto, contaminación y estado vacunal|Sitio, dimensiones, profundidad y función neurovascular
Quemadura|Agente, tiempo de exposición y espacio cerrado|Extensión, método de cálculo, profundidad y zonas especiales
Accidente ofídico|Hora, lugar, descripción y medidas previas|Progresión del edema, sangrado, neurología y coagulación
Mordedura animal|Especie, circunstancias, localización y seguimiento posible del animal|Profundidad, exposición de mucosas y antecedentes vacunales
Intoxicación|Agente, formulación, cantidad estimada, vía y hora|Coexposiciones, intención, toxíndrome y ECG disponible
Agitación aguda|Inicio, amenazas inmediatas, sustancias y estado basal|Evaluación orgánica, medidas de desescalada y respuesta
Riesgo suicida|Ideación, intención, plan, acceso a medios e intentos previos|Apoyos, factores protectores, seguridad inmediata y acompañamiento
Paro cardiorrespiratorio|Colapso, testigos, inicio de maniobras y ritmo inicial|Cronología de ciclos, ritmos, descargas y medicación|Retorno circulatorio o finalización, fundamento y comunicación
Observación|Pregunta clínica pendiente y hora de ingreso|Parámetros vigilados, tendencia y criterios de destino
Revaloración|Tiempo desde evaluación previa e intervenciones|Cambios objetivos, resultados nuevos y decisión de destino
Alta de urgencias|Estado al egreso y fundamento del alta|Pendientes, responsable, alarmas explicadas y comprensión
#Pediatría
Recién nacido|Edad en horas, gestación, nacimiento y adaptación|Alimentación, peso, eliminación y tamizajes
Ictericia neonatal|Inicio en horas, edad gestacional y factores de hemólisis|Bilirrubina con edad al muestreo, peso e ingesta
Fiebre en lactante|Edad en días, temperatura máxima, método y vacunas|Apariencia, interacción, perfusión y alimentación
Bronquiolitis|Día de evolución, apneas y prematuridad|Tirajes, saturación, ingesta y diuresis
Crup|Tos, disfonía y estridor en reposo o con llanto|Retracciones, entrada de aire y estado de alerta
Diarrea infantil|Número y tipo de pérdidas, lactancia e ingesta|Peso, sed, ojos, pliegue, conciencia y diuresis
Asma infantil|Síntomas nocturnos, limitación y rescate|Técnica con dispositivo, esfuerzo y auscultación
Convulsión febril|Edad, temperatura, duración, focalidad y repetición|Retorno al basal, vacunación y exploración neurológica
Exantema|Secuencia fiebre-erupción, contactos y vacunas|Morfología, distribución, blanqueamiento y mucosas
Desnutrición|Historia alimentaria, enfermedad y acceso a alimentos|Antropometría, indicadores por edad y edema
Crecimiento y desarrollo|Curvas, alimentación, sueño y vacunas|Hitos por dominio, regresión y entorno familiar
Lactancia|Frecuencia, dolor y percepción de transferencia|Observación de toma, agarre, deglución y peso
Dolor abdominal infantil|Patrón, vómito, deposiciones y actividad|Hidratación, marcha, abdomen y región inguinal
Sospecha de maltrato|Relatos por fuente y compatibilidad con desarrollo|Lesiones objetivas, seguridad y rutas activadas
#Medicina general
Consulta externa|Expectativa, síntoma principal y repercusión funcional|Problemas activos, prioridades compartidas y continuidad
Hipertensión arterial|Registro domiciliario, técnica y adherencia|Riesgo cardiovascular, función renal y daño de órgano evaluado
Diabetes tipo 2|Glucemias, hipoglucemias y HbA1c fechada|Evaluación renal, ocular, pies y metas individuales
Dislipidemia|Perfil lipídico fechado y antecedentes familiares|Riesgo global, causas secundarias y tolerancia
Obesidad|Trayectoria ponderal, alimentación, sueño y actividad|Antropometría, impacto metabólico y objetivos acordados
Hipotiroidismo|Síntomas, horario de toma e interacciones|TSH y T4 libre con fechas y contexto
Infección urinaria|Disuria, frecuencia, fiebre y dolor lumbar|Gestación, instrumentación y cultivos previos
Infección respiratoria alta|Cronología nasal, faríngea y de tos|Hidratación, orofaringe y esfuerzo respiratorio
Tos persistente|Duración, expectoración, hemoptisis y exposición|Pérdida de peso, medicamentos y estudios previos
Reflujo|Pirosis, regurgitación, disfagia y desencadenantes|Sangrado, pérdida ponderal y respuesta previa
Dispepsia|Saciedad, dolor epigástrico y uso de antiinflamatorios|Alarmas y estudios de Helicobacter disponibles
Estreñimiento|Frecuencia, consistencia, esfuerzo e inicio|Fármacos, sangrado, pérdida de peso y examen abdominal
Lumbalgia|Carga, irradiación, síntomas esfinterianos y sistémicos|Fuerza, sensibilidad, reflejos y limitación
Fatiga|Sueño, ánimo, esfuerzo y tiempo de evolución|Pérdidas, cambios ponderales y repercusión diaria
#Medicina interna
Insuficiencia cardíaca|Clase funcional, ortopnea y cambio de peso|Perfusión, congestión, función ventricular y renal
Fibrilación auricular|Inicio, carga sintomática y ritmo previo|Frecuencia, riesgo embólico, sangrado y anticoagulación
Neumonía|Inicio, aspiración, antibióticos y contexto de adquisición|Oxigenación, imágenes y gravedad documentada
Tuberculosis|Síntomas, contactos y antecedentes de tratamiento|Microbiología, sensibilidad, adherencia y seguimiento
Enfermedad renal crónica|Creatinina basal, tendencia, filtrado y albuminuria|Volemia, electrolitos, anemia y nefrotóxicos
Lesión renal aguda|Cronología de creatinina y diuresis por intervalo|Perfusión, exposiciones y obstrucción evaluada
Cirrosis|Etiología y descompensaciones previas|Ascitis, conciencia, sangrado y función sintética
Anemia|Pérdidas, dieta, síntomas y transfusiones|Índices eritrocitarios, reticulocitos y estudios de hierro
Trombosis venosa|Lado, extensión, inmovilización y antecedentes|Asimetría, signos pulmonares y ecografía
Anticoagulación|Indicación, duración, última dosis e interacciones|Sangrado, trombosis y controles pertinentes
#Cirugía
Sospecha de apendicitis|Migración, anorexia, vómito y fiebre|Dolor localizado, irritación peritoneal e imágenes
Dolor biliar|Relación alimentaria, duración, fiebre e ictericia|Hipocondrio derecho, perfil hepático y ecografía
Obstrucción intestinal|Últimos gases, deposición, vómito y cirugías|Distensión, hernias, peritonismo e imágenes
Hernia|Sitio, crecimiento, dolor y reductibilidad referida|Defecto, piel y datos obstructivos
Valoración preoperatoria|Procedimiento, urgencia y antecedentes anestésicos|Capacidad funcional, riesgos y pendientes
Control posoperatorio|Operación, fecha, ingesta y tránsito|Herida, drenajes, dolor y recuperación funcional
#Ortopedia
Fractura|Mecanismo, lateralidad y hora|Piel, alineación, estado neurovascular antes y después e imágenes
Esguince de tobillo|Dirección del trauma y capacidad de apoyo|Dolor óseo localizado, edema y estabilidad
Dolor de rodilla|Giro, bloqueo, inestabilidad y derrame|Arcos, interlínea y pruebas toleradas
Hombro doloroso|Trauma, dominancia y dolor nocturno|Movilidad activa y pasiva, fuerza y cuello
Luxación|Articulación, mecanismo y episodios previos|Deformidad, evaluación neurovascular seriada y control radiológico
#Salud mental
Depresión|Ánimo, anhedonia, sueño, duración y funcionamiento|Suicidalidad, episodios de activación y apoyos
Ansiedad|Preocupaciones, síntomas somáticos y evitación|Impacto, estimulantes y estrategias de afrontamiento
Psicosis|Inicio, percepciones, creencias y sustancias|Organización, juicio, riesgo y red de cuidado
Manía|Sueño, energía, impulsividad y conductas de riesgo|Curso episódico, conciencia de enfermedad y seguridad
Consumo de sustancias|Sustancia, cantidad, vía, frecuencia y último consumo|Abstinencia previa, consecuencias y disposición al cambio
Insomnio|Horarios, latencia, despertares y siestas|Somnolencia diurna, ronquido y sustancias
#Neurología
Migraña|Días de cefalea al mes, aura y discapacidad|Cambio de patrón y días de uso de analgésicos
Epilepsia|Tipos de eventos, frecuencia y última crisis|Adherencia, efectos adversos y seguridad
Deterioro cognitivo|Cambio respecto al basal por informante|Autonomía, dominios afectados y pruebas realizadas
Neuropatía|Distribución, progresión y síntomas autonómicos|Fuerza, reflejos, sensibilidad y marcha
#Dermatología
Dermatitis|Prurito, contactos y exposición laboral|Lesión primaria, extensión y sobreinfección evaluada
Acné|Curso, tratamientos y repercusión emocional|Comedones, inflamación, distribución y cicatrices
Lesión pigmentada|Cambio temporal, sangrado y riesgo solar|Medidas, bordes, color y dermatoscopia disponible
Celulitis cutánea|Puerta de entrada, progresión y síntomas sistémicos|Extensión medida, dolor, fluctuación y perfusión
Úlcera crónica|Duración, presión, diabetes y componente vascular|Dimensiones, lecho, exudado, bordes y pulsos
#Oftalmología
Ojo rojo|Dolor, fotofobia, secreción y lentes de contacto|Agudeza por ojo, pupilas y córnea
Pérdida visual|Hora, lateralidad, campo, destellos y dolor|Agudeza, pupilas y fondo si evaluado
Trauma ocular|Agente, velocidad, protección y exposición química|Visión por ojo, lesiones visibles y limitaciones del examen
#Otorrinolaringología
Otalgia|Lateralidad, secreción, fiebre e hipoacusia|Trago, mastoides, conducto y membrana
Epistaxis|Lado, duración, recurrencia y antitrombóticos|Perfusión, punto visible y sangrado posterior evaluado
Faringitis|Odinofagia, tos, fiebre y tolerancia a líquidos|Voz, apertura oral, amígdalas y ganglios
Hipoacusia|Inicio súbito o gradual, lado, tinnitus y vértigo|Otoscopia y pruebas auditivas disponibles
#Urología
Síntomas prostáticos|Chorro, nocturia, urgencia y vaciamiento|Impacto, retención, examen y residuo disponible
Hematuria|Visible o microscópica, coágulos, dolor y tabaquismo|Retención, función renal y sedimento
Disfunción eréctil|Inicio, contexto, deseo y erecciones espontáneas|Factores vasculares, medicamentos e impacto
#Atención primaria
Primera infancia|Cuidado, alimentación, vacunas y desarrollo|Vínculo, salud oral y entorno protector
Infancia|Aprendizaje, alimentación y actividad|Crecimiento, visión, audición y convivencia
Adolescencia|Espacio confidencial, escolaridad y vínculos|Salud mental, sexualidad, sustancias y protección
Juventud|Proyecto vital, trabajo y redes|Salud sexual, hábitos y riesgos psicosociales
Adultez|Hábitos, ocupación y antecedentes familiares|Riesgo cardiometabólico y tamizajes individualizados
Vejez|Autonomía, caídas, cognición y polifarmacia|Fragilidad, nutrición y carga del cuidador
Visita domiciliaria|Motivo, cuidador y condiciones del hogar|Movilidad, acceso a medicamentos y barreras
Consulta rural|Vereda, tiempo de traslado y conectividad|Recursos locales, transporte y continuidad acordada
Teleconsulta|Modalidad, ubicación, consentimiento y calidad de conexión|Datos autorreportados, hallazgos observables y límites remotos
#Hospitalización
Ingreso hospitalario|Justificación de estancia, procedencia y estado basal|Conciliación farmacológica, riesgos y problemas priorizados
Evolución SOAP|Subjetivo y eventos del turno|Objetivo, balance y tendencias por sistema
Entrega de turno|Situación, antecedentes críticos y soportes|Tareas con hora, responsable y contingencias
Interconsulta|Pregunta específica y prioridad|Estudios relevantes, respuesta y acuerdos
Remisión|Razón, capacidad requerida y aceptación|Estado al traslado, soporte, transporte y acompañante
Epicrisis|Fechas, diagnósticos y curso por problemas|Procedimientos, complicaciones y conciliación al alta|Pendientes, citas, responsable y alarmas comunicadas
#Procedimientos
Sutura|Herida, exploración, irrigación y anestesia|Planos, material, número de puntos y función distal
Retiro de puntos|Fecha de cierre y evolución|Estado de bordes, puntos retirados y restantes
Drenaje de absceso|Sitio, extensión, abordaje y analgesia|Contenido, muestra, drenaje y cobertura
Sondaje vesical|Indicación, dispositivo, calibre e intentos|Volumen inicial, aspecto, fijación y tolerancia
Sonda enteral|Vía, calibre y longitud externa|Verificación de ubicación, resultado y fijación
Acceso venoso central|Sitio, lado, guía, barrera e intentos|Catéter, profundidad, fijación y verificación
Intubación|Indicación, evaluación de vía aérea y preparación|Dispositivo, intentos, calibre, profundidad y confirmación
Punción lumbar|Indicación, riesgos evaluados, nivel y posición|Presión si medida, aspecto, tubos y destino de muestras
Inmovilización|Lesión, lado, material y posición|Estado neurovascular previo y posterior, ajuste y cuidados
Inserción de DIU|Elección, evaluación de embarazo y hallazgos|Modelo, lote, medición uterina, técnica e hilos
Retiro de DIU|Motivo, hilos y localización|Técnica, integridad del dispositivo y plan reproductivo
Inserción de implante|Elección, brazo, sitio y anestesia|Producto, lote, palpación posterior y fecha prevista de retiro
Retiro de implante|Localización, palpabilidad y anestesia|Técnica, integridad, cierre y anticoncepción posterior
#Documentación clínica
Consentimiento informado|Capacidad, intervención, beneficios, riesgos y alternativas explicadas|Preguntas, comprensión, decisión y constancia de firmas
Rechazo de intervención|Intervención propuesta y motivo expresado|Capacidad, consecuencias explicadas, alternativas y decisión
Retiro voluntario|Estado clínico, capacidad y razones en palabras del paciente|Riesgos explicados, opciones ofrecidas y condiciones de salida
Descripción de lesiones|Relato textual, fuente, fecha y mecanismo referido|Ubicación anatómica, forma, medidas y características objetivas
Nota de fallecimiento|Circunstancias, hora de valoración y hallazgos de constatación|Hora consignada, comunicación y actuaciones institucionales
#Cuidados paliativos
Valoración paliativa|Trayectoria, funcionalidad y carga de síntomas|Valores, preferencias, decisiones previas y cuidador
Dolor oncológico|Localización, mecanismo probable, intensidad e irrupciones|Rescates usados, alivio, efectos adversos y función
Fin de vida|Cambios recientes, confort y capacidad de comunicación|Objetivos acordados, representante y apoyo familiar
#Medicina estética
Valoración facial|Expectativas, procedimientos previos y productos implantados|Anatomía, asimetrías, piel y consentimiento fotográfico
Toxina botulínica|Producto, lote, dilución y unidades documentadas por sitio|Mapa anatómico, respuesta inmediata e incidencias
Relleno dérmico|Producto, lote, volumen por zona, plano e instrumento|Dolor, perfusión, coloración y síntomas visuales
Control estético|Intervalo, cambios percibidos y eventos adversos|Comparación objetiva, simetría y satisfacción''';

typedef Ficha = ({String area, String nombre, List<String> campos});

List<Ficha> leerCatalogo() {
  final lista = <Ficha>[];
  var area = '';
  for (final linea in fuente.split('\n')) {
    if (linea.startsWith('#')) {
      area = linea.substring(1);
    } else {
      final partes = linea.split('|');
      lista.add((area: area, nombre: partes.first, campos: partes.sublist(1)));
    }
  }
  return lista;
}

final catalogo = leerCatalogo();
const modos = ['Valoración', 'Evolución', 'Remisión'];
const atajos = {
  'Control prenatal': '/cpn',
  'Ingreso a urgencias': '/urg',
  'Evolución SOAP': '/soap',
  'Hipertensión arterial': '/hta',
  'Diabetes tipo 2': '/dm2',
  'Trauma craneoencefálico': '/tce',
  'Diarrea aguda': '/eda',
  'Infección respiratoria alta': '/ira',
  'Remisión': '/rem',
  'Sutura': '/sutura',
};

String normal(String s) => s
    .toLowerCase()
    .replaceAll('á', 'a')
    .replaceAll('é', 'e')
    .replaceAll('í', 'i')
    .replaceAll('ó', 'o')
    .replaceAll('ú', 'u');

List<String> secciones(Ficha f, int modo) => f.area == personales
    ? f.campos
    : [
        'Fecha, hora, profesional y fuente de información',
        if (modo == 0) ...[
          'Motivo en palabras del paciente, edad y contexto',
          'Enfermedad actual: inicio, secuencia, intensidad e impacto',
          'Antecedentes, medicamentos, alergias y reacciones',
        ] else if (modo == 1) ...[
          'Subjetivo: cambios desde la última evaluación y eventos del intervalo',
          'Objetivo: tendencia de constantes, examen y resultados nuevos',
          'Intervenciones realizadas y respuesta observada',
        ] else ...[
          'Pregunta para el receptor, prioridad y recurso requerido',
          'Resumen cronológico, antecedentes, alergias y tratamiento actual',
          'Condición actual, signos vitales con hora y soportes',
        ],
        if (f.area == 'Pediatría')
          'Acompañante, edad exacta y peso medido con fecha',
        if (f.area == 'Obstetricia')
          'Contexto obstétrico, riesgos identificados y controles previos',
        if (f.area == 'Procedimientos')
          'Indicación, consentimiento, verificación del sitio y preparación',
        ...f.campos,
        if (f.area == 'Procedimientos')
          'Incidencias, tolerancia, cuidados y seguimiento',
        if (modo == 0)
          'Signos vitales y exploración realizada, con limitaciones',
        if (modo != 1) 'Estudios disponibles, fechas e interpretación',
        'Análisis por problemas, sustento, alternativas e incertidumbres',
        if (modo == 2) ...[
          'Medidas realizadas, dosis, vías, horarios y respuesta',
          'Destino, aceptación, transporte, acompañamiento y contingencias',
          'Documentos entregados, pendientes y responsable de recepción',
        ] else ...[
          'Plan acordado por problema y justificación',
          'Destino, pendientes, responsables y plazo de reevaluación',
          'Información comunicada, señales de alarma y comprensión',
        ],
      ];

const personales = 'Mis plantillas';
const clavePropias = 'hc.plantillas.esquemas.v1';

Ficha? esquema(String nombre, String lineas) {
  final campos = lineas
      .split('\n')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();
  if (nombre.trim().isEmpty ||
      nombre.length > 80 ||
      campos.isEmpty ||
      campos.length > 60 ||
      campos.any((c) => c.length > 180) ||
      campos.map(normal).toSet().length != campos.length) {
    return null;
  }
  return (nombre: nombre.trim(), area: personales, campos: campos);
}

class PlantillasPage extends StatefulWidget {
  const PlantillasPage({super.key});
  @override
  State<PlantillasPage> createState() => _Biblioteca();
}

class _Biblioteca extends State<PlantillasPage> {
  String q = '', area = 'Todas';
  bool solo = false;
  List<Ficha> propias = [];
  final busqueda = TextEditingController();

  @override
  void dispose() {
    busqueda.dispose();
    super.dispose();
  }

  Future<void> guardar(List<Ficha> nuevas) async {
    try {
      final ok = await prefs!.setStringList(
        clavePropias,
        nuevas.map((f) => jsonEncode([f.nombre, ...f.campos])).toList(),
      );
      if (!ok) throw StateError('storage');
      if (!mounted) return;
      busqueda.clear();
      setState(() {
        propias = nuevas;
        solo = false;
        q = '';
        area = personales;
      });
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No se pudo guardar en este navegador.'),
          ),
        );
      }
    }
  }

  Future<void> personalizar([Ficha? base]) async {
    final editar = base?.area == personales;
    var titulo = editar ? base!.nombre : '';
    var campos = base == null ? '' : secciones(base, 0).join('\n');
    String? error;
    final resultado = await showDialog<Ficha>(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (context, cambiar) => AlertDialog(
          title: Text(editar ? 'Editar plantilla' : 'Nueva plantilla'),
          content: SizedBox(
            width: 560,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Solo títulos de campos, uno por línea. Nunca escribas datos de pacientes aquí. Se guardan sin cifrar en este navegador y se pierden al borrar sus datos.',
                  ),
                  TextFormField(
                    initialValue: titulo,
                    maxLength: 80,
                    decoration: const InputDecoration(labelText: 'Nombre'),
                    onChanged: (v) => titulo = v,
                  ),
                  TextFormField(
                    initialValue: campos,
                    minLines: 4,
                    maxLines: 10,
                    decoration: const InputDecoration(
                      labelText: 'Campos en orden',
                    ),
                    onChanged: (v) => campos = v,
                  ),
                  if (error != null)
                    Text(
                      error!,
                      style: TextStyle(
                        color: Theme.of(context).colorScheme.error,
                      ),
                    ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () {
                final propuesta = esquema(titulo, campos);
                if (propuesta == null) {
                  cambiar(
                    () => error =
                        'Escribe un nombre y de 1 a 60 campos distintos de hasta 180 caracteres.',
                  );
                } else if ([...catalogo, ...propias].any(
                  (f) =>
                      (!editar || f != base) &&
                      normal(f.nombre) == normal(propuesta.nombre),
                )) {
                  cambiar(() => error = 'Ese nombre ya existe.');
                } else {
                  Navigator.pop(ctx, propuesta);
                }
              },
              child: const Text('Guardar'),
            ),
          ],
        ),
      ),
    );
    if (!mounted || resultado == null) return;
    await guardar([resultado, ...propias.where((f) => !editar || f != base)]);
  }

  Future<void> eliminar(Ficha f) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text('¿Eliminar ${f.nombre}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Cancelar'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Eliminar'),
          ),
        ],
      ),
    );
    if (mounted && ok == true) {
      await guardar(propias.where((e) => e != f).toList());
    }
  }

  final favoritos = <String>{};
  static const clave = 'hc.plantillas.favoritas.v1';
  SharedPreferences? prefs;

  @override
  void initState() {
    super.initState();
    cargar();
  }

  Future<void> cargar() async {
    final p = await SharedPreferences.getInstance();
    if (mounted)
      setState(() {
        for (final raw in p.getStringList(clavePropias) ?? <String>[]) {
          try {
            final partes = List<String>.from(jsonDecode(raw) as List);
            final f = esquema(partes.first, partes.skip(1).join('\n'));
            if (f != null) propias.add(f);
          } catch (_) {
            continue;
          }
        }
        prefs = p;
        favoritos.addAll(p.getStringList(clave) ?? []);
      });
  }

  @override
  Widget build(BuildContext context) {
    final lista = [...propias, ...catalogo]
        .where(
          (f) =>
              (!solo || favoritos.contains(f.nombre)) &&
              (area == 'Todas' || area == f.area) &&
              normal(
                [
                  f.nombre,
                  atajos[f.nombre] ?? '',
                  f.area,
                  ...f.campos,
                ].join(' '),
              ).contains(q),
        )
        .toList();
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 960),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  'Plantillas',
                  style: Theme.of(context).textTheme.headlineMedium,
                ),
                const Text('192 temas · 20 áreas · Incluido con el token'),
                const SizedBox(height: 12),
                const Text(
                  'Borradores sin validación médica. Revisa y adapta cada nota antes de usarla.',
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: prefs == null ? null : () => personalizar(),
                  icon: const Icon(Icons.add),
                  label: const Text('Crear plantilla personal'),
                ),
                TextField(
                  controller: busqueda,
                  decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.search),
                    hintText: 'Buscar tema, campo o /cpn',
                    border: OutlineInputBorder(),
                  ),
                  onChanged: (v) => setState(() => q = normal(v.trim())),
                ),
                DropdownButton<String>(
                  isExpanded: true,
                  value: area,
                  items: {'Todas', personales, ...catalogo.map((f) => f.area)}
                      .map((a) => DropdownMenuItem(value: a, child: Text(a)))
                      .toList(),
                  onChanged: (a) => setState(() => area = a!),
                ),
                Row(
                  children: [
                    Expanded(child: Text('${lista.length} resultados')),
                    FilterChip(
                      label: const Text('Favoritos'),
                      selected: solo,
                      onSelected: (v) => setState(() => solo = v),
                    ),
                  ],
                ),
                if (lista.isEmpty)
                  const Text('Prueba otra búsqueda o cambia los filtros.'),
                for (final f in lista)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: PopupMenuButton<String>(
                      tooltip: 'Personalizar',
                      enabled: prefs != null,
                      onSelected: (v) {
                        if (v == 'borrar') {
                          eliminar(f);
                        } else {
                          personalizar(f);
                        }
                      },
                      itemBuilder: (_) => [
                        PopupMenuItem(
                          value: 'editar',
                          child: Text(
                            f.area == personales
                                ? 'Editar campos'
                                : 'Adaptar valoración',
                          ),
                        ),
                        if (f.area == personales)
                          const PopupMenuItem(
                            value: 'borrar',
                            child: Text('Eliminar'),
                          ),
                      ],
                    ),
                    title: Text(f.nombre),
                    subtitle: Text(
                      [
                        f.area,
                        if (atajos.containsKey(f.nombre)) atajos[f.nombre]!,
                      ].join(' · '),
                    ),
                    trailing: IconButton(
                      tooltip: favoritos.contains(f.nombre)
                          ? 'Quitar de favoritos'
                          : 'Guardar en favoritos',
                      icon: Icon(
                        favoritos.contains(f.nombre)
                            ? Icons.star
                            : Icons.star_border,
                      ),
                      onPressed: () {
                        setState(() {
                          if (!favoritos.add(f.nombre)) {
                            favoritos.remove(f.nombre);
                          }
                        });
                        prefs?.setStringList(clave, favoritos.toList());
                      },
                    ),
                    onTap: () => showDialog<void>(
                      context: context,
                      barrierDismissible: false,
                      builder: (_) => _Editor(f),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Editor extends StatefulWidget {
  const _Editor(this.f);
  final Ficha f;
  @override
  State<_Editor> createState() => _Nota();
}

class _Nota extends State<_Editor> {
  int modo = 0;
  final valores = <String, String>{};

  Future<void> copiar(String texto) async {
    var mensaje = 'Copiado al portapapeles';
    try {
      await Clipboard.setData(ClipboardData(text: texto));
    } catch (_) {
      mensaje = 'No se pudo copiar. Selecciona el texto en la vista previa.';
    }
    if (mounted) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(mensaje)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final f = widget.f;
    final campos = secciones(f, modo);
    String linea(String c) => '$c: ${valores[c] ?? "[No registrado]"}';
    final nota = [
      f.area == personales ? f.nombre : '${modos[modo]} · ${f.nombre}',
      ...campos.map(linea),
    ].join('\n\n');
    final faltan = campos.where((c) => !valores.containsKey(c)).length;
    return Dialog.fullscreen(
      child: Scaffold(
        appBar: AppBar(
          title: Text(f.nombre),
          leading: IconButton(
            tooltip: 'Cerrar y descartar',
            icon: const Icon(Icons.close),
            onPressed: () async {
              final nav = Navigator.of(context);
              if (valores.isEmpty ||
                  await showDialog<bool>(
                        context: context,
                        builder: (ctx) => AlertDialog(
                          title: const Text('¿Descartar la nota?'),
                          actions: [
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, false),
                              child: const Text('Seguir'),
                            ),
                            TextButton(
                              onPressed: () => Navigator.pop(ctx, true),
                              child: const Text('Descartar'),
                            ),
                          ],
                        ),
                      ) ==
                      true) {
                if (mounted) nav.pop();
              }
            },
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 900),
              child: ListView(
                padding: const EdgeInsets.all(18),
                children: [
                  const Text(
                    'Borrador pendiente de revisión médica · Sin autoguardado. No incluyas identificadores.',
                  ),
                  if (f.area != personales)
                    Wrap(
                      spacing: 8,
                      children: [
                        for (var i = 0; i < modos.length; i++)
                          ChoiceChip(
                            label: Text(modos[i]),
                            selected: modo == i,
                            onSelected: valores.isEmpty
                                ? (_) => setState(() => modo = i)
                                : null,
                          ),
                      ],
                    ),
                  if (f.area != personales)
                    const Text(
                      'Elige el formato antes de escribir. Distingue lo negado de lo no evaluado.',
                    ),
                  for (final c in campos)
                    Padding(
                      key: ValueKey(c),
                      padding: const EdgeInsets.only(top: 16),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            c,
                            style: Theme.of(context).textTheme.titleSmall,
                          ),
                          TextFormField(
                            initialValue: valores[c],
                            maxLines: null,
                            autocorrect: false,
                            enableSuggestions: false,
                            decoration: InputDecoration(
                              hintText: 'Sin registrar',
                              suffixIcon: IconButton(
                                tooltip: 'Copiar campo',
                                icon: const Icon(Icons.copy_outlined),
                                onPressed: () => copiar(linea(c)),
                              ),
                            ),
                            onChanged: (v) => setState(() {
                              if (v.trim().isEmpty) {
                                valores.remove(c);
                              } else {
                                valores[c] = v.trim();
                              }
                            }),
                          ),
                        ],
                      ),
                    ),
                  const Divider(height: 36),
                  Text(
                    'Vista previa · $faltan campos sin registrar',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  SelectableText(nota),
                  const Text(
                    'Verifica el contenido y borra el portapapeles después de pegar.',
                  ),
                  FilledButton.icon(
                    icon: const Icon(Icons.copy),
                    label: Text(
                      valores.isEmpty
                          ? 'Copiar formato vacío'
                          : 'Copiar borrador',
                    ),
                    onPressed: () => copiar(nota),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
