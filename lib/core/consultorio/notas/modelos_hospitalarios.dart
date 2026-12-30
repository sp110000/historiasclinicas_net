// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Formatos de urgencias, hospitalización y pediatría hospitalaria de nivel 4,
/// con la estructura de los neonatales (modelos_neonatales.dart). Borradores
/// redactados para esta biblioteca, no aportados por una institución:
/// pendientes de revisión de cada especialidad.
library;

const _persona = '''
Nombre; Documento
Fecha de nacimiento; Edad; Sexo {femenino/masculino/indeterminado}
Entidad; Procedencia; Hospital que remite''';

const _contacto = '''
Acompañante; Teléfono; Dirección; Ciudad; Fuente de la información''';

// En urgencias se escribe la llegada, no el ingreso: la fecha de ingreso pasa
// de un formato a otro y la de hospitalización puede ser otro día.
const _llegada =
    '''
# IDENTIFICACIÓN
$_persona
Fecha de llegada; Hora de llegada; Medio de llegada
Fecha de atención; Hora de atención''';

const _identificacionBreve = '''
# IDENTIFICACIÓN
Nombre; Documento
Fecha de nacimiento; Edad; Sexo {femenino/masculino/indeterminado}
Fecha de ingreso; Fecha de atención; Hora de atención; Días de hospitalización''';

const _motivo = '''
# MOTIVO DE CONSULTA (En palabras del paciente o su acompañante)
*
# ENFERMEDAD ACTUAL (En orden cronológico, con las intervenciones previas y su respuesta)
*''';

const _antecedentes = '''
# ANTECEDENTES
Patológicos; Quirúrgicos
Farmacológicos (Dosis y última toma); Alérgicos (Reacción presentada)
Tóxicos; Familiares
Transfusionales; Hospitalizaciones previas''';

const _vitales = '''
# SIGNOS VITALES
Tensión arterial [mmHg]; Presión arterial media [mmHg]; Frecuencia cardíaca [lpm]
Frecuencia respiratoria [rpm]; Temperatura [°C]; Saturación de oxígeno [%]; Oxígeno al medirla
Glucometría [mg/dl]; Llenado capilar [s]; Dolor (Escala usada y puntaje)''';

const _examen = '''
# EXAMEN FÍSICO
GENERAL
NEUROLÓGICO: Glasgow ocular; Glasgow verbal; Glasgow motor; Pupilas; Focalización
CABEZA
CUELLO
OJOS
OÍDOS
NARIZ
CAVIDAD ORAL
TÓRAX: Expansión; Trabajo respiratorio; Ruidos respiratorios
CARDIOVASCULAR: Ruidos; Soplos; Pulsos; Ingurgitación yugular
ABDOMEN: Distensión; Ruidos intestinales; Dolor; Irritación peritoneal; Masas; Megalias
COLUMNA
GÉNITO-URINARIO
PIEL: Hidratación; Lesiones; Lesiones por presión
EXTREMIDADES: Movilidad; Edema; Pulsos distales; Signos de trombosis''';

const _paraclinicos = '''
# PARACLÍNICOS E IMÁGENES (Anotar fecha y resultado)
*''';

const _diagnosticos = '''
# DIAGNÓSTICOS
*''';

const _comentario24 = '''
# COMENTARIO (Resumen muy concreto de lo sucedido en las ÚLTIMAS 24 horas)
*''';

const _dispositivos = '''
# DISPOSITIVOS (Sitio, fecha de inserción y si aún se necesita)
Accesos venosos; Sonda vesical; Sonda enteral; Oxígeno; Drenes y otros''';

const _sistemas = '''
# REVISIÓN POR SISTEMAS (Todos los detalles de las ÚLTIMAS 24 horas: más de lo referido en el comentario)
NEUROLÓGICO
CARDIOVASCULAR
RESPIRATORIO: Hallazgos; Requerimiento de oxígeno
METABÓLICO: Hallazgos; Rango de glucometrías; Electrolitos
GASTROINTESTINAL: Hallazgos; Vía oral o nutrición; Deposiciones
RENAL: Hallazgos; Creatinina [mg/dl]; Diuresis; Balance de 24 horas [ml]
HEMATOLÓGICO: Hallazgos; Hemoglobina [g/dl]; Plaquetas; Transfusiones
INFECCIOSO: Hallazgos; Cultivos (Muestra, fecha y resultado); Antimicrobianos (Medicamento, dosis y día de tratamiento)
SOCIAL: Red de apoyo; Barreras para el egreso''';

const _conciliacion = '''
# CONCILIACIÓN DE MEDICAMENTOS
Continúa; Suspendidos y motivo; Nuevos''';

const _seguridad = '''
# PREVENCIÓN Y SEGURIDAD (Qué se encontró y qué se decidió, o por qué no aplica)
Riesgo de trombosis y profilaxis; Riesgo de caídas
Lesiones por presión; Aislamiento
Estado nutricional; Delirium''';

const _justificacion = '''
# JUSTIFICACIÓN
Nivel de atención {Hospitalización/Intermedio/UCI}
Justificación''';

const _final = '''
# PENDIENTE (Lo que falta, quién responde y cuándo se revalora. Si no hay nada, «NADA»)
* {NADA}
# INFORMACIÓN AL PACIENTE Y LA FAMILIA (Lo explicado, preguntas y decisiones)
*
# FIRMA
*''';

const _cierre =
    '''
$_justificacion
# PLAN DE MANEJO
*
$_final''';

const _pediatricos = '''
# ANTECEDENTES PEDIÁTRICOS
PERINATALES: Edad gestacional al nacer [semanas]; Peso al nacer [g]; Hospitalización neonatal
Vacunación; Alimentación; Desarrollo
Contactos enfermos; Jardín o colegio; Contexto social y cuidador''';

const _antropometria = '''
Peso [kg] (Medido o estimado, y con qué método); Percentil de peso; Talla [cm]; Percentil de talla; Perímetro cefálico [cm]''';

const modelosHospitalarios = {
  'Historia clínica de urgencias':
      '''
$_llegada
$_contacto
# CLASIFICACIÓN (Triage)
Prioridad {I/II/III/IV/V}; Hora de clasificación; Atención antes de llegar
$_motivo
$_antecedentes
Posibilidad de embarazo; Última ingesta
$_vitales
Peso [kg]; Talla [cm]
$_examen
$_paraclinicos
$_diagnosticos
# COMENTARIO (Análisis por problemas: sustento, alternativas e incertidumbres)
*
# TRATAMIENTO EN URGENCIAS (Medicamento, dosis, vía, hora y respuesta)
*
# INTERCONSULTAS (Especialidad, hora de solicitud y respuesta)
*
# DESTINO
Conducta {Observación/Hospitalización/Intermedio/UCI/Cirugía/Remisión/Egreso}
Justificación
# PLAN DE MANEJO
*
$_final''',
  'Atención en sala de reanimación':
      '''
$_llegada
# EVENTO
Mecanismo o causa; Hora del evento; Atención prehospitalaria
Alergias; Medicamentos; Antecedentes; Última ingesta; Entorno del evento
# VALORACIÓN PRIMARIA (Hallazgo, intervención y hora)
A. Vía aérea y columna cervical
B. Respiración y ventilación
C. Circulación y control de hemorragia
D. Estado neurológico
E. Exposición y temperatura
Glasgow ocular; Glasgow verbal; Glasgow motor; Pupilas
$_vitales
# INTERVENCIONES (Con hora y respuesta)
Vía aérea y ventilación; Accesos vasculares
Líquidos; Vasoactivos; Hemoderivados
Procedimientos; Ecografía en el punto de atención; Medicamentos
# PARO CARDIORRESPIRATORIO (Solo si ocurrió)
Hora de inicio del paro; Presenciado {sí/no}; Ritmo inicial
Descargas (Hora y energía); Medicamentos del paro (Dosis y hora)
Causas reversibles buscadas; Retorno de la circulación (Hora); Hora de finalización de maniobras
# VALORACIÓN SECUNDARIA (De la cabeza a los pies)
*
$_paraclinicos
$_diagnosticos
# REVALORACIÓN (Con hora)
*
# EQUIPO
Líder; Vía aérea; Circulación; Medicamentos a cargo de; Registro
# DESTINO
Conducta {Cirugía/UCI/Intermedio/Hospitalización/Remisión/Fallecimiento}
Quién recibe; Hora de salida
# PLAN DE MANEJO
*
$_final''',
  'Evolución en observación de urgencias':
      '''
$_llegada
Horas en observación
$_diagnosticos
# COMENTARIO (Resumen muy concreto de lo sucedido desde la última nota)
*
$_vitales
$_examen
$_paraclinicos
# TRATAMIENTO Y RESPUESTA (Medicamento, dosis, hora y efecto)
*
# INTERCONSULTAS (Especialidad, hora de solicitud y respuesta)
*
# ANÁLISIS
*
# DESTINO
Conducta {Continúa en observación/Hospitalización/Intermedio/UCI/Cirugía/Remisión/Egreso}
Justificación
# PLAN DE MANEJO
*
$_final''',
  'Historia clínica de ingreso hospitalario':
      '''
# IDENTIFICACIÓN
$_persona
Fecha de ingreso; Hora de ingreso; Fecha de atención; Hora de atención
$_contacto
$_motivo
$_antecedentes
Funcionalidad y estado basal; Voluntades anticipadas
$_vitales
Peso [kg]; Talla [cm]
$_examen
$_paraclinicos
# COMENTARIO
~ Paciente de {@Edad}, sexo {@Sexo}, procedente de {@Procedencia}, ingresa el {@Fecha de ingreso} a las {@Hora de ingreso}.
Análisis por problemas
# DIAGNÓSTICOS DE INGRESO
*
$_conciliacion
$_seguridad
$_cierre''',
  'Evolución diaria hospitalaria':
      '''
$_identificacionBreve
$_diagnosticos
$_comentario24
$_vitales
$_examen
$_dispositivos
$_sistemas
$_paraclinicos
# ANÁLISIS
*
$_seguridad
$_cierre''',
  'Egreso hospitalario':
      '''
# IDENTIFICACIÓN
$_persona
Fecha de ingreso; Fecha de egreso; Hora de egreso; Días de hospitalización
# DIAGNÓSTICOS
De ingreso
De egreso
# RESUMEN DE LA ESTANCIA (Por problemas y en orden cronológico)
*
# PROCEDIMIENTOS Y COMPLICACIONES
Procedimientos (Fecha y resultado); Transfusiones; Complicaciones
$_vitales
Peso al egreso [kg]
$_examen
$_paraclinicos
# RESULTADOS PENDIENTES AL EGRESO (Examen, dónde se reclama y quién lo revisa)
*
# CONDICIÓN AL EGRESO
Estado clínico; Funcionalidad; Vía oral; Requerimiento de oxígeno
Destino {Domicilio/Hospitalización en casa/Otra institución/Retiro voluntario/Fallecimiento}
$_conciliacion
# FÓRMULA DE EGRESO (Medicamento, dosis, vía, frecuencia y duración)
*
# RECOMENDACIONES
Dieta; Actividad; Cuidados en casa; Incapacidad
= Se explican los signos de alarma para consultar de inmediato a urgencias:
= - Dificultad para respirar o dolor en el pecho.
= - Desmayo, confusión, convulsiones o somnolencia inusual.
= - Debilidad súbita, dificultad para hablar o desviación de la cara.
= - Fiebre persistente o escalofrío.
= - Vómito que no permite comer, beber o tomar los medicamentos.
= - Sangrado que no se detiene, vómito con sangre o deposiciones negras.
= - Empeoramiento o reaparición de los síntomas que motivaron la hospitalización.
# CONTROLES
Especialidad y fecha; Exámenes de control
$_final''',
  'Historia clínica de ingreso pediátrico':
      '''
# IDENTIFICACIÓN
$_persona
Fecha de ingreso; Hora de ingreso; Fecha de atención; Hora de atención
Madre; Padre; Acudiente; Teléfono; Dirección; Ciudad
$_motivo
# ESTADO PREVIO A LA CONSULTA
Ingesta; Diuresis; Deposiciones; Actividad
$_pediatricos
$_antecedentes
$_vitales
$_antropometria
$_examen
Fontanela (Si aplica por edad); Signos de deshidratación
$_paraclinicos
# COMENTARIO
~ Paciente de {@Edad}, sexo {@Sexo}, con peso de {@Peso} kg, procedente de {@Procedencia}, ingresa el {@Fecha de ingreso} a las {@Hora de ingreso}.
Análisis por problemas
# DIAGNÓSTICOS DE INGRESO
*
# SEGURIDAD
Peso usado para dosis [kg]; Riesgo de caídas; Aislamiento
Acompañante permanente; Signos de maltrato o negligencia
$_cierre''',
  'Evolución diaria pediátrica':
      '''
$_identificacionBreve
Peso anterior [kg]; Peso actual [kg]; Peso usado para dosis [kg]
$_diagnosticos
$_comentario24
$_vitales
$_examen
$_dispositivos
$_sistemas
# LÍQUIDOS Y NUTRICIÓN
Ingesta por vía oral; Líquidos intravenosos (Tipo y velocidad); Diuresis por kilo [ml/kg/hora]
$_paraclinicos
# ANÁLISIS
*
$_cierre''',
};
