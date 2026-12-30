// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Los cuatro formatos de recién nacido que aportó Santiago Polo (30/12/2026),
/// casilla por casilla. Son el modelo de las demás plantillas
/// (formatos.dart). Lo que decidir sobre su contenido está en
/// docs/REVISION_PLANTILLAS.md.
library;

const _reflejosYCabeza = '''
GENERAL: Estado general; Dismorfología
NEUROLÓGICO: Actividad; Tono; Succión; Búsqueda; Prensión palmo-plantar; Moro {simétrico/asimétrico}
CABEZA: Forma; Fontanelas; Suturas; Caput; Cefalohematomas
CUELLO: Inspección; Clavículas; Palpación dolorosa {sí/no}; Crépito {sí/no}; Deformidades
OJOS
OÍDOS
NARIZ
CAVIDAD ORAL: Hallazgos; Paladar íntegro {sí/no}
TÓRAX: Dificultad respiratoria {sí/no}; Murmullo vesicular
CARDIOVASCULAR: Soplos; Pulsos; Llenado capilar
ABDOMEN: Distensión; Masas; Megalias
MUÑÓN UMBILICAL: Signos de infección; Hemostasia
COLUMNA: Hallazgos; Íntegra {sí/no}
GÉNITO-URINARIO''';

const _extremidades =
    'EXTREMIDADES: Movilidad; Alteraciones; Barlow {negativo/positivo}; '
    'Ortolani {negativo/positivo}';

const _anoConSonda = 'ANO: Hallazgos; Paso de sonda rectal {sí/no}; Obtuvo';

const _paraclinicosMaternos = '''
# ECOGRAFÍAS (Resumen priorizando: tamizaje de cromosomopatías, patológicas y tercer nivel)
*
# PARACLÍNICOS MÍNIMOS REQUERIDOS (Anotar fecha y resultado)
Antígeno de superficie hepatitis B (Un examen durante el embarazo)
Sífilis 1er trimestre; Sífilis 2º trimestre; Sífilis último mes
Toxoplasma (Si la madre es toxoinmune, un IgG (+) de cualquier fecha del embarazo. Si es toxosusceptible, IgG/IgM del último mes)
VIH último trimestre
# PARACLÍNICOS ADICIONALES (Fechas y resultados de los STORCH adicionales, revisando la historia materna y la carpeta de control prenatal; cultivo recto-vaginal para estreptococo del grupo B, vaginosis, citología alterada, urocultivo patológico, curvas, glicemia o hemoglobina glicosilada alterada, prueba COVID)
*''';

const _pendiente = '''
# PENDIENTE (Todo lo diferente a lo rutinario —micción, meconio, vacunación, reporte de TSH— que falte antes del egreso: paraclínicos del recién nacido, reportes maternos, situaciones clínicas especiales para vigilar. Si no hay nada, «NADA»)
* {NADA}''';

const _ballard = '''
Edad gestacional por examen físico (Ballard) [semanas]; Peso para la edad gestacional {adecuado/bajo/alto}''';

const modelosNeonatales = {
  'Valoración del recién nacido':
      '''
# IDENTIFICACIÓN
Nombre
Certificado nacido vivo; Cédula materna
Fecha de nacimiento; Hora de nacimiento; Sexo {femenino/masculino/indeterminado}; Entidad
Madre; Padre
Religión; Teléfono
Dirección; Ciudad
# RESUMEN
~ Recién nacido de sexo {@Sexo}, producto de embarazo {Número de embarazo}, de {Semanas de edad gestacional} semanas de edad gestacional, nace por {Vía del nacimiento (parto o cesárea; si es cesárea, motivo y tipo de anestesia)}.
~ Madre de {Edad materna} años de edad, fórmula gineco-obstétrica {Fórmula gineco-obstétrica}, control prenatal desde la semana {Semana de inicio del control prenatal} y {Número de controles prenatales} controles.
~ Cursó con {Patologías durante el embarazo y manejo (incluir consumo de medicamentos o tóxicos)}.
Grupo sanguíneo materno; Grupo sanguíneo paterno
# ANTECEDENTES MATERNOS PATOLÓGICOS PREVIOS AL EMBARAZO
*
$_paraclinicosMaternos
# NACIMIENTO
~ Nace a las {@Hora de nacimiento} horas, adaptación neonatal {Adaptación neonatal (espontánea; si requirió reanimación conducida, describir las intervenciones: cuáles, con qué y cuánto tiempo hasta la respuesta adecuada)}.
APGAR: Minuto 1; Minuto 5; Minuto 10
# EXAMEN FÍSICO
Peso [g]; Percentil de peso; Talla [cm]; Percentil de talla; Perímetro cefálico [cm]; Percentil de perímetro cefálico
Perímetro torácico [cm]; Perímetro abdominal [cm]
Frecuencia cardíaca [lpm]; Frecuencia respiratoria [rpm]
$_reflejosYCabeza
$_anoConSonda
PIEL
$_extremidades
$_ballard
Diuresis {sí/no}; Meconio {sí/no}
# PROFILAXIS Y TAMIZAJE
= Se aplica profilaxis oftálmica y vitamina K 0.1 ml IM.
Tamizaje tiroideo neonatal n.º
# DIAGNÓSTICOS
~ Recién nacido de {@Semanas de edad gestacional} semanas, peso {@Peso para la edad gestacional} para la edad gestacional.
Otros diagnósticos (Si el peso es bajo, anotar si es simétrico o asimétrico)
# PLAN DE MANEJO
Plan
= - Alojamiento conjunto con la madre.
= - Seno materno a libre demanda.
= - Vigilar termorregulación (debe estar entre 36,5 y 37,5 °C).
= - Vigilar signos de dificultad respiratoria.
= - Vigilar presencia de ictericia en las primeras 24 horas.
= - Cuidados del cordón umbilical.
= - Tomar saturación pre y postductal en la toma de signos vitales.
$_pendiente
# FIRMA
*''',
  'Historia clínica de ingreso neonatal':
      '''
# IDENTIFICACIÓN
Nombre
Certificado nacido vivo; Registro civil; Cédula materna
Fecha de nacimiento; Hora de nacimiento
Fecha de ingreso; Hora de ingreso; Edad al ingreso [días]
Sexo {femenino/masculino/indeterminado}; Entidad
Procedencia; Hospital
Madre; Padre
Religión; Teléfono
Dirección; Ciudad
# ANTECEDENTES PERINATALES
Edad materna [años]; Semana de inicio del control prenatal; Número de controles prenatales
Grávida; Partos; Mortinatos; Cesáreas; Abortos
Edad gestacional [semanas]; Grupo sanguíneo materno; RH materno; Grupo sanguíneo paterno
# ANTECEDENTES PATOLÓGICOS DE LA MADRE PREVIOS AL EMBARAZO
*
# PATOLOGÍAS DEL EMBARAZO, PARTO Y PUERPERIO (Incluir manejo y consumo de medicamentos o tóxicos)
Patologías
$_paraclinicosMaternos
# ANTECEDENTES FARMACOLÓGICOS (Si es prematuro, anotar si tuvo o no)
Corticoide antenatal {sí/no}; Fecha de la primera dosis; Fecha de la segunda dosis
# PARTO
Institución; Tipo de parto {vaginal/cesárea}; Indicación de la cesárea; Anestesia
# DATOS BIOFÍSICOS DEL NIÑO AL NACIMIENTO
APGAR: 1 minuto; 5 minutos; 10 minutos
Peso al nacer [g]; Talla al nacer [cm]; Perímetro cefálico al nacer [cm]
# DATOS BIOFÍSICOS DEL NIÑO AL INGRESO
Peso [g]; Percentil de peso; Talla [cm]; Percentil de talla; Perímetro cefálico [cm]; Percentil de perímetro cefálico
Frecuencia cardíaca [lpm]; Frecuencia respiratoria [rpm]; Temperatura [°C]
Presión sistólica [mmHg]; Presión diastólica [mmHg]; Presión media [mmHg]
Saturación [%]; Glucometría [mg/dl]
# EXAMEN FÍSICO
$_reflejosYCabeza
$_anoConSonda
PIEL
$_extremidades
$_ballard
# COMENTARIO
~ Recién nacido de sexo {@Sexo}, producto de embarazo {@Grávida}, de {@Edad gestacional} semanas de edad gestacional, nace por {@Tipo de parto}; indicación de cesárea: {@Indicación de la cesárea}; anestesia: {@Anestesia}.
~ Madre de {@Edad materna} años de edad, G{@Grávida} P{@Partos} C{@Cesáreas} A{@Abortos} M{@Mortinatos}, control prenatal desde la semana {@Semana de inicio del control prenatal} y {@Número de controles prenatales} controles. Cursó con {@Patologías}.
~ Grupo sanguíneo materno: {@Grupo sanguíneo materno} {@RH materno} y paterno: {@Grupo sanguíneo paterno}.
Motivo de la hospitalización (En orden cronológico de aparición de los problemas)
# DIAGNÓSTICOS DE INGRESO
*
# NIVEL DE ATENCIÓN (Definir con el neonatólogo)
Hospitalizado en {UCI/Intermedio/Básico}
Justificación del nivel de atención
# PLAN DE MANEJO
*
# FIRMA
*''',
  'Evolución diaria neonatal': '''
# IDENTIFICACIÓN
Certificado nacido vivo; Registro civil
Fecha de nacimiento; Fecha de ingreso; Sexo {femenino/masculino/indeterminado}
Peso anterior [g]; Peso actual [g]
Perímetro cefálico anterior [cm]; Perímetro cefálico actual [cm]
Talla anterior [cm]; Talla actual [cm]
# DIAGNÓSTICOS
*
# SIGNOS VITALES
Ambiente; Humedad; Temperatura [°C]
Frecuencia cardíaca [lpm]; Frecuencia respiratoria [rpm]
Saturación de oxígeno [%]; Tensión arterial [mmHg]
# EXAMEN FÍSICO
GENERAL
NEUROLÓGICO
CABEZA
CUELLO
OJOS
OÍDOS
NARIZ
CAVIDAD ORAL
TÓRAX
CARDIOVASCULAR
ABDOMEN
COLUMNA
GÉNITO-URINARIO
ANO
PIEL
EXTREMIDADES
# EDAD
Edad [días]; Edad gestacional [semanas]
Edad gestacional corregida [semanas]; Días de edad corregida (De 0 a 6)
# COMENTARIO (Resumen muy concreto de lo sucedido en las ÚLTIMAS 24 horas)
*
# REVISIÓN POR SISTEMAS (Todos los detalles de las ÚLTIMAS 24 horas: más de lo referido en el comentario)
NEUROLÓGICO
CARDIOVASCULAR
RESPIRATORIO
RADIOLÓGICO
METABÓLICO
ENDOCRINOLÓGICO: Hallazgos; TSH neonatal (Fecha y reporte)
GASTROINTESTINAL
RENAL: Hallazgos; Diuresis [cc/kg/hora]; Balance [cc]
HEMATOLÓGICO: Hallazgos; Grupo sanguíneo materno; Grupo sanguíneo neonato; Coombs directo {negativo/positivo}
INFECCIOSO
CATÉTERES: Periféricos; Centrales
INMUNIZACIÓN: Hepatitis B; BCG
SOCIAL
# JUSTIFICACIÓN (Nivel de atención y justificación definidos con el neonatólogo en la revista)
Nivel de atención {UCI/Intermedio/Básico}
Justificación
# FIRMA
*''',
  'Egreso del recién nacido':
      '''
# EVOLUCIÓN
~ Recién nacido con {Evolución clínica {adecuada/inadecuada}} evolución clínica.
~ Completa {Horas de observación} horas de observación médica.
# DIAGNÓSTICOS
*
# ESCALA LATCH
Puntuación total; Coger; Deglución audible
Tipo de pezón; Comodidad/confort; Colocación al pecho
# SIGNOS VITALES
Frecuencia cardíaca [lpm]; Frecuencia respiratoria [rpm]; Temperatura [°C]
# ANTROPOMETRÍA
Peso [g]; Talla [cm]; Perímetro cefálico [cm]
Perímetro torácico [cm]; Perímetro abdominal [cm]
# EXAMEN FÍSICO
$_reflejosYCabeza
ANO
PIEL
$_extremidades
# ESTADO AL EGRESO
Tolerancia a la vía oral
Diuresis {sí/no}; Meconio {sí/no}
SATURACIÓN: Preductal [%]; Postductal [%]
VACUNACIÓN: Hepatitis B {sí/no}; BCG {sí/no}
Hemoclasificación materna; Hemoclasificación paterna
Hemoclasificación del recién nacido; Coombs directo {negativo/positivo}
~ Se realiza toma de bilicheck a las {Horas de vida del bilicheck} horas, en {Bilicheck en mg/dl} mg/dl, conducta: {Conducta ante el bilicheck}.
# SEGÚN ANTECEDENTES FUE NECESARIO
Tamizaje de hipoglicemia {sí/no}
Exámenes maternos de infecciones perinatales solicitados ahora {sí/no}
Exámenes paraclínicos al recién nacido solicitados ahora (Diferentes a TSH, hemoclasificación o Coombs)
# PLAN DE MANEJO
*
$_pendiente
# INFORMACIÓN A LA FAMILIA
= Se entrega a la familia historia clínica y hemoclasificación; se dan recomendaciones y signos de alarma para reconsultar, como:
= - Temperatura menor a 36,5 °C o mayor a 37,5 °C.
= - Alteraciones en el color de la piel generalizado (amarillo, pálido, morado).
= - Color amarillo (se debe observar a la luz del día, sobre manta, toalla o sábana blanca, haciendo presión sobre la piel con el dedo. Deben consultar si hay color amarillo en la piel debajo del ombligo, nalgas o piernas).
= - Quejido, dificultad respiratoria (respiración agitada, se hunden las costillas o el abdomen durante la respiración, aleteo nasal).
= - Distensión abdominal.
= - Pobre succión y/o vómito persistente.
= - Llanto inconsolable.
= - Enrojecimiento alrededor del ombligo, mal olor, secreción o sangrado por el ombligo.
= - Erupciones en la piel asociadas a secreción purulenta.
= Debe:
= - Alimentar idealmente con lactancia materna exclusiva a libre demanda.
= - Asistir a consulta médica de control del recién nacido sano entre los 3 y 5 días de vida en su entidad de salud.
= - Exponer al bebé a la luz del día, diariamente, antes de las 10 a. m. y después de las 4 p. m., durante 10 minutos de cada lado, con protección ocular.
= - Reclamar el reporte de TSH en 7 días en el laboratorio clínico de la institución; figura con el nombre de la madre como «Hij@ de…».
= - Revisar los documentos del recién nacido entregados y ver los videos de los códigos QR sobre lactancia y cuidados generales.
# FIRMA
*''',
};
