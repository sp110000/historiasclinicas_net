// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'catalogo.dart';

/// Lo que se puede escribir de un toque en una casilla vacía, para no
/// confundir lo negado con lo que nadie preguntó o nadie sabe.
const estadosCampo = ['Negado', 'Desconocido', 'No evaluado'];

const _generales = ['Valoración', 'Evolución', 'Remisión'];

/// Temas que ya son un tipo de nota: ofrecerles las tres modalidades daba
/// combinaciones sin sentido («Remisión · Epicrisis»).
const _propios = {
  'Epicrisis': 'Epicrisis',
  'Evolución SOAP': 'SOAP',
  'Revaloración': 'Evolución',
  'Remisión': 'Remisión',
  'Entrega de turno': 'Entrega',
  'Interconsulta': 'Interconsulta',
  'Alta de urgencias': 'Alta',
};

/// Formatos de nota que admite [f], el primero por defecto.
List<String> formatosDe(Ficha f) => switch (f.area) {
  personales => const ['Personal'],
  'Neonatología' => const ['Formato'],
  'Procedimientos' => const ['Procedimiento'],
  'Documentación clínica' => const ['Registro'],
  _ => switch (_propios[f.nombre]) {
    final propio? => [propio],
    null => _generales,
  },
};

/// Título de la nota: el formato solo se antepone cuando se pudo elegir.
String tituloNota(Ficha f, int formato) {
  final formatos = formatosDe(f);
  return formatos.length == 1 ? f.nombre : '${formatos[formato]} · ${f.nombre}';
}

// Bloques comunes, con la forma de modelos_neonatales.dart.
const _identificacion = [
  '# IDENTIFICACIÓN',
  'Nombre; Documento',
  'Fecha de nacimiento; Edad; Sexo {femenino/masculino/indeterminado}',
  'Fecha de atención; Hora de atención; Entidad',
  'Teléfono; Dirección; Ciudad',
  'Acompañante; Fuente de la información',
];
const _identificacionBreve = [
  '# IDENTIFICACIÓN',
  'Nombre; Documento; Edad; Sexo {femenino/masculino/indeterminado}',
  'Fecha de atención; Hora de atención',
];
const _motivo = ['# MOTIVO DE CONSULTA (En palabras del paciente)', '*'];
const _enfermedad = [
  '# ENFERMEDAD ACTUAL (Inicio, secuencia, intensidad e impacto, en orden cronológico)',
  '*',
];
const _antecedentes = [
  '# ANTECEDENTES',
  'Patológicos; Quirúrgicos',
  'Farmacológicos; Alérgicos (Reacción presentada)',
  'Tóxicos; Familiares',
];
const _obstetricos = [
  '# ANTECEDENTES OBSTÉTRICOS',
  'Grávida; Partos; Cesáreas; Abortos; Mortinatos',
  'FUM; Edad gestacional [semanas]; Método de datación; FPP',
  'Semana de inicio del control prenatal; Número de controles prenatales',
  'Grupo sanguíneo; RH',
];
const _pediatricos = [
  '# ANTECEDENTES PEDIÁTRICOS',
  'Edad gestacional al nacer [semanas]; Peso al nacer [g]',
  'Vacunación; Alimentación; Desarrollo',
];
const _vitales = [
  '# SIGNOS VITALES',
  'Tensión arterial [mmHg]; Frecuencia cardíaca [lpm]; Frecuencia respiratoria [rpm]',
  'Temperatura [°C]; Saturación de oxígeno [%]; Glucometría [mg/dl]',
  'Peso [kg]; Talla [cm]',
];
const _examen = [
  '# EXAMEN FÍSICO (Lo que no se exploró queda «No evaluado»)',
  'GENERAL',
  'NEUROLÓGICO',
  'CABEZA',
  'CUELLO',
  'OJOS',
  'OÍDOS',
  'NARIZ',
  'CAVIDAD ORAL',
  'TÓRAX: Dificultad respiratoria {sí/no}; Murmullo vesicular',
  'CARDIOVASCULAR: Ruidos; Soplos; Pulsos; Llenado capilar',
  'ABDOMEN: Distensión; Dolor; Masas; Megalias',
  'COLUMNA',
  'GÉNITO-URINARIO',
  'PIEL',
  'EXTREMIDADES: Movilidad; Edema; Alteraciones',
];
const _mental = [
  '# EXAMEN MENTAL',
  'Apariencia y actitud; Conciencia y orientación',
  'Lenguaje; Afecto; Pensamiento; Sensopercepción',
  'Juicio e introspección; Conducta motora',
];
const _paraclinicos = [
  '# PARACLÍNICOS E IMÁGENES (Anotar fecha y resultado)',
  '*',
];
const _diagnosticos = ['# DIAGNÓSTICOS', '*'];
const _comentario = [
  '# COMENTARIO (Análisis por problemas: sustento, alternativas e incertidumbres)',
  '*',
];
const _plan = ['# PLAN DE MANEJO', '*'];
const _pendiente = [
  '# PENDIENTE (Lo que falta, quién responde y cuándo se revalora. Si no hay nada, «NADA»)',
  '* {NADA}',
];
const _informacion = [
  '# INFORMACIÓN AL PACIENTE Y LA FAMILIA (Recomendaciones y signos de alarma explicados)',
  '*',
];
const _justificacion = [
  '# JUSTIFICACIÓN',
  'Nivel de atención; Justificación del nivel de atención',
];
const _firma = ['# FIRMA', '*'];

/// Líneas del documento de [f] en el formato de índice [formato] de
/// [formatosDe], con la gramática de documento.dart.
List<String> secciones(Ficha f, int formato) {
  if (f.area == personales || f.area == 'Neonatología') return f.campos;
  final tema = ['# ${f.nombre.toUpperCase()}', ...f.campos];
  final examen = [if (f.area == 'Salud mental') ..._mental, ..._examen];
  return switch (formatosDe(f)[formato]) {
    'Valoración' => [
      ..._identificacion,
      ..._motivo,
      ..._enfermedad,
      ..._antecedentes,
      if (f.area == 'Obstetricia') ..._obstetricos,
      if (f.area == 'Pediatría') ..._pediatricos,
      ...tema,
      ..._vitales,
      ...examen,
      ..._paraclinicos,
      ..._diagnosticos,
      ..._comentario,
      ..._plan,
      ..._pendiente,
      ..._informacion,
      ..._firma,
    ],
    'Evolución' => [
      ..._identificacionBreve,
      ..._diagnosticos,
      '# COMENTARIO (Resumen muy concreto de lo sucedido desde la última nota)',
      '*',
      ...tema,
      ..._vitales,
      ...examen,
      ..._paraclinicos,
      '# INTERVENCIONES Y RESPUESTA',
      '*',
      '# ANÁLISIS',
      '*',
      ..._justificacion,
      ..._plan,
      ..._pendiente,
      ..._firma,
    ],
    'Remisión' => [
      ..._identificacion,
      '# MOTIVO DE REMISIÓN',
      'Servicio o especialidad requerida; Prioridad',
      'Pregunta o recurso que se necesita',
      '# RESUMEN DE LA ATENCIÓN (En orden cronológico)',
      '*',
      ..._antecedentes,
      if (f.area == 'Obstetricia') ..._obstetricos,
      if (f.area == 'Pediatría') ..._pediatricos,
      ...tema,
      ..._vitales,
      ...examen,
      ..._paraclinicos,
      ..._diagnosticos,
      '# TRATAMIENTO REALIZADO (Dosis, vía, hora y respuesta)',
      '*',
      ..._justificacion,
      // El tema «Remisión» ya trae estas casillas.
      if (f.nombre != 'Remisión') ...[
        '# TRASLADO',
        'Institución receptora; Quién acepta; Hora de aceptación',
        'Transporte; Soporte durante el traslado; Acompañante del traslado',
      ],
      '# DOCUMENTOS ENTREGADOS',
      '*',
      ..._pendiente,
      ..._firma,
    ],
    'Procedimiento' => [
      ..._identificacionBreve,
      ..._diagnosticos,
      '# PREPARACIÓN',
      'Indicación del procedimiento; Consentimiento informado {sí/no}',
      'Verificación de paciente y sitio {sí/no}; Alergias',
      'Medicamentos y anticoagulación; Hora de inicio; Hora final',
      ...tema,
      '# RESULTADO',
      'Incidencias; Tolerancia al procedimiento',
      ..._plan,
      ..._pendiente,
      ..._informacion,
      ..._firma,
    ],
    'Registro' => [
      ..._identificacion,
      ...tema,
      '# CONSTANCIA',
      'Personas presentes; Documentos anexos',
      'Observaciones',
      ..._firma,
    ],
    'Epicrisis' => [
      ..._identificacion,
      '# INGRESO',
      'Motivo de ingreso; Condición al ingresar',
      ..._antecedentes,
      ...tema,
      ..._paraclinicos,
      '# EGRESO',
      'Condición al egreso; Destino',
      ..._plan,
      ..._informacion,
      ..._firma,
    ],
    'Alta' => [
      ..._identificacionBreve,
      ..._motivo,
      '# RESUMEN DE LA ATENCIÓN',
      '*',
      ..._antecedentes,
      ...tema,
      ..._vitales,
      ...examen,
      ..._paraclinicos,
      ..._diagnosticos,
      ..._plan,
      ..._informacion,
      ..._firma,
    ],
    'Entrega' => [
      ..._identificacionBreve,
      ..._diagnosticos,
      ...tema,
      ..._vitales,
      '# RECIBO DEL TURNO',
      'Cambios esperados y motivos para avisar',
      'Quién recibe; Confirmación de lo entendido',
      ..._firma,
    ],
    'Interconsulta' => [
      ..._identificacionBreve,
      '# RESUMEN CLÍNICO',
      '*',
      ..._antecedentes,
      ...tema,
      ..._vitales,
      ...examen,
      ..._diagnosticos,
      ..._comentario,
      ..._plan,
      ..._firma,
    ],
    // SOAP
    _ => [
      ..._identificacionBreve,
      ..._diagnosticos,
      ...tema,
      ..._vitales,
      ...examen,
      ..._paraclinicos,
      '# ANÁLISIS',
      '*',
      ..._justificacion,
      ..._plan,
      ..._pendiente,
      ..._firma,
    ],
  };
}
