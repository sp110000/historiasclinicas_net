// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Formatos de cuidado intensivo e intermedio, con la estructura de la
/// evolución y el ingreso neonatales de nivel 4 (modelos_neonatales.dart):
/// comentario de 24 horas, revisión por sistemas, dispositivos y
/// justificación del nivel de atención. Borradores redactados para esta
/// biblioteca, no aportados por una institución: pendientes de revisión.
library;

const _vitales = '''
# SIGNOS VITALES
Tensión arterial [mmHg]; Presión arterial media [mmHg]; Frecuencia cardíaca [lpm]
Frecuencia respiratoria [rpm]; Temperatura [°C]; Saturación de oxígeno [%]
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
ABDOMEN: Distensión; Ruidos intestinales; Dolor; Masas; Megalias
COLUMNA
GÉNITO-URINARIO
PIEL: Perfusión; Lesiones por presión; Otras lesiones
EXTREMIDADES: Edema; Movilidad; Signos de trombosis''';

const _soportes = '''
VENTILATORIO: Soporte (Dispositivo o modo, y desde cuándo); FiO2 [%]; PEEP [cmH2O]; Volumen corriente [ml]; Presión meseta [cmH2O]; Frecuencia programada [rpm]
HEMODINÁMICO: Vasoactivos e inotrópicos (Medicamento, dosis y tendencia); Otro soporte hemodinámico
RENAL: Terapia de reemplazo renal (Modalidad y ultrafiltración)
SEDACIÓN Y ANALGESIA: Medicamentos y dosis; Meta de sedación; Escala actual''';

const _dispositivos = '''
# DISPOSITIVOS (Sitio, fecha de inserción y si aún se necesita)
Vía aérea; Catéter venoso central; Catéter arterial
Sonda vesical; Sonda enteral; Drenes y otros''';

const _sistemas = '''
# REVISIÓN POR SISTEMAS (Todos los detalles de las ÚLTIMAS 24 horas: más de lo referido en el comentario)
NEUROLÓGICO: Hallazgos; Delirium (Escala usada y resultado)
CARDIOVASCULAR: Hallazgos; Lactato [mmol/L]; Ecocardiograma (Fecha y resultado)
RESPIRATORIO: Hallazgos; Gases arteriales (Hora y resultado); PaO2/FiO2
RADIOLÓGICO
METABÓLICO: Hallazgos; Electrolitos; Rango de glucometrías
GASTROINTESTINAL: Hallazgos; Nutrición (Vía, aporte y tolerancia); Deposiciones
RENAL: Hallazgos; Creatinina [mg/dl]; Diuresis [ml/kg/hora]; Balance de 24 horas [ml]; Balance acumulado [ml]
HEMATOLÓGICO: Hallazgos; Hemoglobina [g/dl]; Plaquetas; Coagulación; Transfusiones
INFECCIOSO: Hallazgos; Cultivos (Muestra, fecha y resultado); Antimicrobianos (Medicamento, dosis y día de tratamiento)
SOCIAL: Red de apoyo; Comunicación con la familia''';

const _prevencion = '''
# PREVENCIÓN Y SEGURIDAD (Qué se decidió hoy, o por qué no aplica)
Tromboprofilaxis; Profilaxis de úlcera por estrés
Posición de la cabecera; Prevención de lesiones por presión
Interrupción de la sedación; Prueba de ventilación espontánea
Movilización; Aislamiento''';

const _cierre = '''
# JUSTIFICACIÓN (Nivel de atención y justificación definidos con el intensivista en la revista)
Nivel de atención {UCI/Intermedio/Hospitalización}
Justificación
# OBJETIVOS DE CUIDADO
Objetivos acordados; Decisiones de adecuación del esfuerzo terapéutico; Con quién se acordaron
# PLAN DE MANEJO
*
# PENDIENTE (Lo que falta, quién responde y cuándo se revalora. Si no hay nada, «NADA»)
* {NADA}
# FIRMA
*''';

const _identificacion = '''
Nombre; Documento
Fecha de nacimiento; Edad; Sexo {femenino/masculino/indeterminado}
Fecha de ingreso al hospital; Fecha de ingreso a la unidad; Hora de ingreso
Entidad; Procedencia; Hospital que remite''';

const _ingreso = '''
# MOTIVO DE INGRESO A LA UNIDAD
*
# ENFERMEDAD ACTUAL (En orden cronológico de aparición de los problemas, con las intervenciones antes del ingreso y su respuesta)
*''';

const _gravedad = '''
# GRAVEDAD AL INGRESO
Escala usada; Puntaje; Fecha y hora del cálculo''';

const _paraclinicos = '''
# PARACLÍNICOS E IMÁGENES (Anotar fecha y resultado)
*''';

const _evolucionBreve = '''
# IDENTIFICACIÓN
Nombre; Documento; Edad; Sexo {femenino/masculino/indeterminado}
Fecha; Hora; Días en la unidad''';

const _comentario = '''
# COMENTARIO (Resumen muy concreto de lo sucedido en las ÚLTIMAS 24 horas)
*''';

const modelosUci = {
  'Ingreso a UCI de adultos':
      '''
# IDENTIFICACIÓN
$_identificacion
Acompañante; Teléfono
$_ingreso
# ANTECEDENTES
Patológicos; Quirúrgicos
Farmacológicos; Alérgicos (Reacción presentada)
Tóxicos; Familiares
Funcionalidad y estado basal; Voluntades anticipadas
$_gravedad
$_vitales
Peso [kg]; Talla [cm]
$_examen
# SOPORTES AL INGRESO
$_soportes
$_dispositivos
$_paraclinicos
# COMENTARIO
~ Paciente de {@Edad}, sexo {@Sexo}, procedente de {@Procedencia}, ingresa a la unidad el {@Fecha de ingreso a la unidad} a las {@Hora de ingreso}.
Análisis por problemas
# DIAGNÓSTICOS DE INGRESO
*
$_prevencion
$_cierre''',
  'Evolución diaria UCI de adultos':
      '''
$_evolucionBreve
Peso anterior [kg]; Peso actual [kg]
# DIAGNÓSTICOS
*
$_comentario
$_vitales
$_examen
# SOPORTES ACTUALES
$_soportes
$_dispositivos
$_sistemas
$_prevencion
$_cierre''',
  'Ingreso a UCI pediátrica':
      '''
# IDENTIFICACIÓN
$_identificacion
Madre; Padre; Acudiente; Teléfono
$_ingreso
# ANTECEDENTES
PERINATALES: Edad gestacional al nacer [semanas]; Peso al nacer [g]; Hospitalización neonatal
Patológicos; Quirúrgicos
Farmacológicos; Alérgicos (Reacción presentada)
Vacunación; Alimentación; Desarrollo
Familiares; Contexto social
$_gravedad
$_vitales
Peso [kg] (Medido o estimado, y con qué método); Percentil de peso; Talla [cm]; Percentil de talla; Perímetro cefálico [cm]
$_examen
Fontanela (Si aplica por edad)
# SOPORTES AL INGRESO
$_soportes
$_dispositivos
$_paraclinicos
# COMENTARIO
~ Paciente de {@Edad}, sexo {@Sexo}, con peso de {@Peso} kg, procedente de {@Procedencia}, ingresa a la unidad el {@Fecha de ingreso a la unidad} a las {@Hora de ingreso}.
Análisis por problemas
# DIAGNÓSTICOS DE INGRESO
*
$_prevencion
$_cierre''',
  'Evolución diaria UCI pediátrica':
      '''
$_evolucionBreve
Peso anterior [kg]; Peso actual [kg]; Peso usado para dosis [kg]
# DIAGNÓSTICOS
*
$_comentario
$_vitales
$_examen
# SOPORTES ACTUALES
$_soportes
$_dispositivos
$_sistemas
$_prevencion
$_cierre''',
  'Egreso o traslado desde UCI':
      '''
# IDENTIFICACIÓN
$_identificacion
Fecha de egreso de la unidad; Hora de egreso; Días en la unidad
# DIAGNÓSTICOS
De ingreso
De egreso
# RESUMEN DE LA ESTANCIA (Por problemas y en orden cronológico)
*
# SOPORTES RECIBIDOS (Fechas de inicio y retiro)
Ventilación mecánica; Vasoactivos; Terapia de reemplazo renal
Procedimientos; Transfusiones; Complicaciones
# INFECCIOSO
Cultivos (Muestra, fecha y resultado)
Antimicrobianos (Medicamento, dosis, día de tratamiento y duración prevista)
Aislamiento
$_vitales
$_examen
$_dispositivos
$_paraclinicos
# CONCILIACIÓN DE MEDICAMENTOS
Continúa; Suspendidos y motivo; Se reinician y cuándo
# ESTADO FUNCIONAL Y NUTRICIONAL
Movilidad; Deglución; Nutrición; Estado mental
# DESTINO
Servicio o institución que recibe; Quién acepta; Hora de aceptación
Transporte; Soporte durante el traslado; Acompañante del traslado
Motivos para avisar o reingresar
# OBJETIVOS DE CUIDADO
Objetivos acordados; Con quién se acordaron
# PLAN DE MANEJO
*
# PENDIENTE (Lo que falta, quién responde y cuándo se revalora. Si no hay nada, «NADA»)
* {NADA}
# INFORMACIÓN A LA FAMILIA
*
# FIRMA
*''',
};
