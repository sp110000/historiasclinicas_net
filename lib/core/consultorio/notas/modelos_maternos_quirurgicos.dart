// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Formatos de maternidad y cirugía de nivel 4, con la estructura de los
/// neonatales (modelos_neonatales.dart). Borradores redactados para esta
/// biblioteca, no aportados por una institución: pendientes de revisión de
/// obstetricia, cirugía y anestesiología.
library;

const _identificacion = '''
# IDENTIFICACIÓN
Nombre; Documento
Fecha de nacimiento; Edad; Sexo {femenino/masculino/indeterminado}
Fecha de ingreso; Hora de ingreso; Fecha de atención; Hora de atención
Entidad; Procedencia; Hospital que remite
Acompañante; Teléfono; Dirección; Ciudad''';

const _identificacionBreve = '''
# IDENTIFICACIÓN
Nombre; Documento
Fecha de nacimiento; Edad; Sexo {femenino/masculino/indeterminado}
Fecha de ingreso; Fecha de atención; Hora de atención''';

const _vitales = '''
# SIGNOS VITALES
Tensión arterial [mmHg]; Presión arterial media [mmHg]; Frecuencia cardíaca [lpm]
Frecuencia respiratoria [rpm]; Temperatura [°C]; Saturación de oxígeno [%]
Llenado capilar [s]; Estado de conciencia; Dolor (Escala usada y puntaje)''';

const _antecedentes = '''
# ANTECEDENTES
Patológicos; Quirúrgicos
Farmacológicos (Dosis y última toma); Alérgicos (Reacción presentada)
Tóxicos; Familiares
Transfusionales; Anestésicos (Incluir complicaciones propias y familiares)''';

const _gestacion = '''
FUM; Método de datación; Edad gestacional [semanas]; FPP''';

const _obstetricos = '''
# ANTECEDENTES OBSTÉTRICOS
Grávida; Partos; Cesáreas; Abortos; Ectópicos; Vivos; Mortinatos
Desenlaces y complicaciones previas; Cirugía uterina previa (Tipo de incisión y fecha)
Fecha del último nacimiento''';

const _paraclinicosMaternos = '''
# PARACLÍNICOS MATERNOS (Anotar fecha y resultado)
Hemoclasificación; Coombs indirecto; Hemoglobina [g/dl]; Plaquetas
Sífilis; VIH; Antígeno de superficie hepatitis B; Toxoplasma
Estreptococo del grupo B; Urocultivo; Prueba de glucosa
Otros resultados''';

const _examenMaterno = '''
# EXAMEN FÍSICO
GENERAL
NEUROLÓGICO: Hallazgos; Reflejos; Síntomas visuales o cefalea
CABEZA
CUELLO
CAVIDAD ORAL
TÓRAX: Trabajo respiratorio; Ruidos respiratorios
CARDIOVASCULAR: Ruidos; Soplos; Pulsos
MAMAS
ABDOMEN: Hallazgos; Dolor en hipocondrio derecho o epigastrio
PIEL
EXTREMIDADES: Edema; Signos de trombosis''';

const _fetal = '''
# VALORACIÓN OBSTÉTRICA
Número de fetos; Altura uterina [cm]; Situación y presentación; Frecuencia cardíaca fetal [lpm]
Movimientos fetales; Actividad uterina; Tono uterino
Sangrado; Membranas {íntegras/rotas}; Fecha y hora de ruptura; Características del líquido
TACTO VAGINAL: Realizado {sí/no}; Dilatación [cm]; Borramiento [%]; Estación; Posición
MONITORÍA FETAL: Hora y duración; Línea de base; Variabilidad; Aceleraciones; Desaceleraciones; Interpretación''';

const _riesgos = '''
# RIESGOS Y PREPARACIÓN (Qué se encontró y qué se decidió, o por qué no aplica)
Hemorragia obstétrica; Trastorno hipertensivo
Sepsis; Trombosis
Reserva de hemoderivados; Acceso venoso''';

const _puerperio = '''
# VALORACIÓN PUERPERAL (Si ya ocurrió el nacimiento)
Fecha y hora del nacimiento; Vía del nacimiento
Tono e involución uterina; Loquios; Sangrado acumulado [ml]
Periné o herida quirúrgica; Diuresis; Deambulación
Lactancia; Estado de ánimo; Estado del recién nacido''';

const _paraclinicos = '''
# PARACLÍNICOS E IMÁGENES (Anotar fecha y resultado)
*''';

const _diagnosticos = '''
# DIAGNÓSTICOS
*''';

const _cierre = '''
# JUSTIFICACIÓN
Nivel de atención {Hospitalización/Intermedio/UCI}
Justificación
# PLAN DE MANEJO
*
$_final''';

const _final = '''
# PENDIENTE (Lo que falta, quién responde y cuándo se revalora. Si no hay nada, «NADA»)
* {NADA}
# INFORMACIÓN A LA PACIENTE Y LA FAMILIA (Lo explicado, preguntas y decisiones)
*
# FIRMA
*''';

const _finalQuirurgico = '''
# PENDIENTE (Lo que falta, quién responde y cuándo se revalora. Si no hay nada, «NADA»)
* {NADA}
# INFORMACIÓN AL PACIENTE Y LA FAMILIA (Lo explicado, preguntas y decisiones)
*
# FIRMA
*''';

const modelosMaternos = {
  'Historia clínica de ingreso obstétrico':
      '''
$_identificacion
# MOTIVO DE INGRESO (En palabras de la paciente)
*
# ENFERMEDAD ACTUAL (En orden cronológico, con las intervenciones antes del ingreso y su respuesta)
*
# EMBARAZO ACTUAL
$_gestacion
Semana de inicio del control prenatal; Número de controles prenatales
Patologías durante el embarazo y manejo; Medicamentos o tóxicos durante el embarazo
Maduración pulmonar (Medicamento, fechas y dosis); Vacunación en el embarazo
$_obstetricos
$_antecedentes
# ECOGRAFÍAS (Fecha, edad gestacional, crecimiento, placenta y líquido)
*
$_paraclinicosMaternos
$_vitales
Peso [kg]; Talla [cm]
$_examenMaterno
$_fetal
$_riesgos
# COMENTARIO
~ Paciente de {@Edad}, G {@Grávida} P {@Partos} C {@Cesáreas} A {@Abortos}, con embarazo de {@Edad gestacional} semanas por {@Método de datación}.
Análisis por problemas
$_diagnosticos
# PREFERENCIAS DE LA PACIENTE
Acompañamiento; Analgesia; Lactancia; Anticoncepción posterior
$_cierre''',
  'Evolución diaria obstétrica':
      '''
$_identificacionBreve
$_gestacion
Días de hospitalización
$_diagnosticos
# COMENTARIO (Resumen muy concreto de lo sucedido en las ÚLTIMAS 24 horas)
*
$_vitales
Diuresis de 24 horas [ml]; Balance de 24 horas [ml]
$_examenMaterno
# VALORACIÓN FETAL (Si continúa el embarazo)
Frecuencia cardíaca fetal [lpm]; Movimientos fetales
Actividad uterina; Pérdidas vaginales; Membranas {íntegras/rotas}
Vigilancia fetal (Prueba, hora y resultado)
$_puerperio
# TRATAMIENTO ACTUAL
Antihipertensivos (Medicamento, dosis y respuesta); Sulfato de magnesio (Dosis, inicio y vigilancia)
Antibióticos (Medicamento, dosis y día de tratamiento); Maduración pulmonar (Fechas y dosis)
Tromboprofilaxis; Otros
$_paraclinicos
$_cierre''',
  'Atención del parto o la cesárea':
      '''
$_identificacionBreve
$_gestacion
Grávida; Partos (Antes de este nacimiento); Cesáreas (Antes de este nacimiento); Abortos
$_diagnosticos
# TRABAJO DE PARTO
Inicio {espontáneo/inducido/no hubo}; Indicación y método de inducción
Fecha y hora de inicio; Hora de dilatación completa; Ruptura de membranas (Hora y tipo); Características del líquido
Analgesia o anestesia; Medicamentos administrados
Vigilancia fetal; Eventos
# NACIMIENTO
Vía {parto/parto instrumentado/cesárea}; Indicación si fue cesárea o instrumentado
Hora de nacimiento; Presentación y posición; Maniobras; Distocia
Episiotomía {sí/no}; Desgarros (Grado y reparo)
SI FUE CESÁREA: Incisión de piel y útero; Hallazgos; Cierre por planos
# ALUMBRAMIENTO
Hora del alumbramiento; Tipo; Uterotónico (Medicamento, dosis, vía y hora)
Placenta y membranas; Cordón; Revisión del canal del parto
Tono uterino; Pérdida sanguínea [ml] (Medida o estimada)
Intervenciones para el sangrado (Con hora y respuesta)
# RECIÉN NACIDO (Si es múltiple, repetir por cada uno)
Sexo del recién nacido {femenino/masculino/indeterminado}; Peso al nacer [g]; Talla al nacer [cm]
APGAR: Minuto 1; Minuto 5; Minuto 10
Adaptación neonatal; Pinzamiento del cordón; Contacto piel a piel
Identificación verificada {sí/no}; Destino del recién nacido; Quién lo recibe
# RECUENTO Y MUESTRAS
Recuento de compresas completo {sí/no}; Recuento de instrumental completo {sí/no}
Muestras enviadas; Complicaciones
# EQUIPO
Quién atiende; Ayudante; Anestesiología; Pediatría o neonatología; Enfermería o instrumentación
$_vitales
$_cierre''',
  'Egreso obstétrico':
      '''
$_identificacionBreve
Fecha de egreso; Hora de egreso
# DIAGNÓSTICOS
De ingreso
De egreso
# RESUMEN DE LA ESTANCIA (En orden cronológico: nacimiento, complicaciones, intervenciones y respuesta)
*
$_vitales
$_examenMaterno
$_puerperio
$_paraclinicos
# VERIFICACIÓN ANTES DEL EGRESO (Fecha y qué se hizo, o por qué no aplica)
Hemoclasificación materna; Inmunoglobulina anti-D
Tamizajes maternos; Vacunación
Tromboprofilaxis al egreso; Método anticonceptivo elegido
# MEDICAMENTOS AL EGRESO (Dosis, vía, frecuencia y duración)
*
# RECOMENDACIONES
= Se explican los signos de alarma para consultar de inmediato a urgencias:
= - Sangrado vaginal abundante o con coágulos grandes.
= - Dolor de cabeza intenso, visión borrosa, luces o zumbidos.
= - Dolor fuerte en la boca del estómago o al lado derecho del abdomen.
= - Convulsiones, desmayo o confusión.
= - Fiebre, escalofrío o flujo de mal olor.
= - Dificultad para respirar o dolor en el pecho.
= - Dolor, calor o hinchazón en una pierna.
= - Enrojecimiento, secreción o apertura de la herida.
= - Tristeza intensa, o ideas de hacerse daño o de hacer daño al bebé.
# CONTROLES
Control posparto (Fecha y lugar); Control de tensión arterial; Control del recién nacido
$_final''',
};

const modelosQuirurgicos = {
  'Valoración preanestésica completa':
      '''
$_identificacion
# CIRUGÍA PROPUESTA
Diagnóstico; Procedimiento; Lado o sitio; Prioridad {electiva/urgente/emergente}
Fecha prevista; Cirujano
# ENFERMEDAD ACTUAL
*
$_antecedentes
Infección respiratoria reciente; Posibilidad de embarazo
# RIESGO
Clasificación ASA {I/II/III/IV/V/VI}; Capacidad funcional; Riesgo cardiovascular (Escala usada y resultado)
Riesgo pulmonar; Apnea del sueño; Fragilidad
Riesgo de trombosis (Escala usada y resultado); Riesgo de sangrado; Náusea y vómito posoperatorios
$_vitales
Peso [kg]; Talla [cm]
# VÍA AÉREA
Mallampati {I/II/III/IV}; Apertura oral [cm]; Distancia tiromentoniana [cm]
Movilidad cervical; Dentadura y prótesis; Vía aérea difícil previa; Dificultad prevista
# EXAMEN FÍSICO
GENERAL
NEUROLÓGICO
TÓRAX: Trabajo respiratorio; Ruidos respiratorios
CARDIOVASCULAR: Ruidos; Soplos; Pulsos
ABDOMEN
COLUMNA (Si se prevé anestesia neuroaxial)
PIEL
EXTREMIDADES: Accesos venosos; Movilidad
$_paraclinicos
# AYUNO
Última ingesta de sólidos; Última ingesta de líquidos claros
# MEDICAMENTOS ANTES DE CIRUGÍA (Qué continúa, qué se suspende y desde cuándo)
Anticoagulantes y antiagregantes; Antihipertensivos; Medicamentos para la diabetes; Otros
# COMENTARIO (Análisis por problemas y optimización necesaria)
*
# PLAN ANESTÉSICO
Técnica propuesta; Monitoría; Plan de vía aérea
Analgesia posoperatoria; Hemoderivados; Destino posoperatorio {Sala de cirugía ambulatoria/Hospitalización/Intermedio/UCI}
Concepto; Consentimiento anestésico {sí/no}
$_finalQuirurgico''',
  'Nota operatoria':
      '''
$_identificacionBreve
# DIAGNÓSTICOS
Preoperatorio
Posoperatorio
# PROCEDIMIENTO
Programado; Realizado; Lado o sitio
Prioridad {electiva/urgente/emergente}; Tipo de herida {limpia/limpia contaminada/contaminada/sucia}
Quirófano; Hora de inicio; Hora final
# EQUIPO
Cirujano; Ayudantes; Anestesiólogo; Instrumentación; Circulante
# VERIFICACIÓN DE SEGURIDAD
Consentimiento informado {sí/no}; Paciente, sitio y procedimiento confirmados {sí/no}; Alergias
Profilaxis antibiótica (Medicamento, dosis y hora); Tromboprofilaxis; Tipo de anestesia
Posición y protección; Torniquete (Presión y tiempo)
# HALLAZGOS
*
# DESCRIPCIÓN DEL PROCEDIMIENTO (Abordaje, pasos, hemostasia y cierre)
*
# BALANCE
Sangrado [ml]; Líquidos administrados; Hemoderivados; Diuresis [ml]
# IMPLANTES Y DRENES
Implantes (Tipo, referencia y lote); Drenes (Tipo y sitio); Sondas y catéteres
# MUESTRAS
Patología (Qué se envía y cuántos frascos); Cultivos; Rotulado verificado {sí/no}
# RECUENTO
Compresas completas {sí/no}; Agujas completas {sí/no}; Instrumental completo {sí/no}
Conducta si no estuvo completo
# COMPLICACIONES
*
# SALIDA
Estado al salir; Destino {Recuperación/Hospitalización/Intermedio/UCI}
# PLAN DE MANEJO (Dieta, analgesia, antibiótico, tromboprofilaxis, movilización, drenes y vigilancia)
*
$_finalQuirurgico''',
  'Recuperación posanestésica':
      '''
$_identificacionBreve
# RECIBO DEL PACIENTE
Procedimiento realizado; Tipo de anestesia; Hora de llegada
Eventos en cirugía; Alergias; Sangrado en cirugía [ml]
Últimas dosis de opioide, relajante y reversión; Quién entrega; Quién recibe
$_vitales
# VALORACIÓN AL LLEGAR
Vía aérea; Oxígeno; Náusea o vómito
Herida y drenes; Diuresis; Bloqueo motor y sensitivo (Si hubo anestesia regional)
# EVOLUCIÓN EN RECUPERACIÓN (Con hora: eventos, medicamentos y respuesta)
*
# ALDRETE MODIFICADO (Cada componente de 0 a 2)
AL LLEGAR: Actividad; Respiración; Circulación; Conciencia; Saturación; Total
AL SALIR: Actividad; Respiración; Circulación; Conciencia; Saturación; Total
# SALIDA DE RECUPERACIÓN
Hora de salida; Dolor al salir; Sangrado al salir; Destino {Hospitalización/Domicilio/Intermedio/UCI}
Quién autoriza la salida; Quién recibe al paciente; Acompañante al salir
# PLAN DE MANEJO
*
$_finalQuirurgico''',
  'Evolución posoperatoria diaria':
      '''
$_identificacionBreve
Procedimiento realizado; Fecha de la cirugía; Día posoperatorio
$_diagnosticos
# COMENTARIO (Resumen muy concreto de lo sucedido en las ÚLTIMAS 24 horas)
*
$_vitales
# EXAMEN FÍSICO
GENERAL
NEUROLÓGICO
TÓRAX: Trabajo respiratorio; Ruidos respiratorios
CARDIOVASCULAR: Ruidos; Pulsos
ABDOMEN: Distensión; Ruidos intestinales; Dolor; Irritación peritoneal
HERIDA: Bordes; Secreción; Signos de infección
PIEL
EXTREMIDADES: Perfusión distal; Edema; Signos de trombosis
# RECUPERACIÓN
Tolerancia a la vía oral; Flatos y deposiciones; Náusea o vómito
Diuresis; Movilización; Control del dolor
# DISPOSITIVOS (Sitio, fecha de inserción y si aún se necesita)
Drenes (Cantidad y aspecto en 24 horas); Sonda vesical; Sonda enteral; Catéteres venosos
# TRATAMIENTO ACTUAL
Analgesia; Antibióticos (Medicamento, dosis y día de tratamiento); Tromboprofilaxis
Líquidos y nutrición; Medicamentos habituales reiniciados
$_paraclinicos
# RESULTADO DE PATOLOGÍA Y CULTIVOS
*
# ANÁLISIS
*
$_cierreQuirurgico''',
};

const _cierreQuirurgico = '''
# JUSTIFICACIÓN
Nivel de atención {Hospitalización/Intermedio/UCI}
Justificación
# PLAN DE MANEJO
*
$_finalQuirurgico''';
