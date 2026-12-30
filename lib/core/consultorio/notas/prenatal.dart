// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import '../../clinica/gestacion.dart';
import '../../utils/fechas.dart';
import '../../utils/numeros.dart';
import '../../widgets/campos.dart' show leerFecha;

/// Tema del catálogo que tiene redacción automática.
const temaPrenatal = 'Control prenatal';

/// Síntomas del tema «Control prenatal», uno por uno.
const sintomasPrenatal = [
  'movimientos fetales',
  'contracciones',
  'sangrado vaginal',
  'pérdida de líquido',
  'cefalea',
  'síntomas visuales',
  'epigastralgia',
  'síntomas urinarios',
];

/// Respuesta a un síntoma. Sin respuesta, la nota lo dice: «Sin registrar».
const respuestasPrenatal = ['Refiere', 'Niega', 'Desconocido', 'No evaluado'];

/// Datos del control tal como se escribieron.
enum DatoPrenatal {
  atencion('Fecha de la atención', fecha: true),
  fum('FUM', fecha: true),
  ecoFecha('Fecha de la ecografía de datación', fecha: true),
  ecoSemanas('Semanas en esa ecografía'),
  ecoDias('Días en esa ecografía (0 a 6)'),
  datacion('Datación adoptada y fundamento'),
  sistolica('TA sistólica (mmHg)'),
  diastolica('TA diastólica (mmHg)'),
  peso('Peso (kg)'),
  alturaUterina('Altura uterina (cm)'),
  fcf('FCF (lpm)'),
  presentacion('Presentación'),
  estudios('Estudios y resultados con fecha'),
  analisis('Análisis'),
  plan('Plan, próximo control y barreras'),
  alarmas('Información y señales de alarma comunicadas');

  const DatoPrenatal(this.etiqueta, {this.fecha = false});
  final String etiqueta;
  final bool fecha;

  bool get largo => index >= estudios.index || this == datacion;
  bool get numero => !fecha && !largo && this != presentacion;
}

/// [errores]: datos imposibles o que se contradicen; mientras haya alguno no
/// hay [texto]. [avisos]: lo que conviene mirar, sin impedir la nota.
typedef RedaccionPrenatal = ({
  String texto,
  List<String> errores,
  List<String> avisos,
});

/// Convierte lo escrito en una nota. Reglas fijas: cada frase sale de un dato
/// escrito o de una resta de fechas, y no califica nada como normal o anormal
/// ni propone diagnósticos o conductas.
RedaccionPrenatal redactarPrenatal(
  Map<DatoPrenatal, String> datos,
  Map<String, String> sintomas, {
  required DateTime hoy,
}) {
  final errores = <String>[];
  final avisos = <String>[];
  String? v(DatoPrenatal d) {
    final t = datos[d]?.trim() ?? '';
    return t.isEmpty ? null : t;
  }

  DateTime? fecha(DatoPrenatal d) {
    final t = v(d);
    if (t == null) return null;
    final f = leerFecha(t);
    if (f == null) {
      errores.add('${d.etiqueta}: «$t» no es una fecha válida (dd/mm/aaaa).');
    } else if (f.isAfter(hoy)) {
      errores.add('${d.etiqueta}: es posterior a hoy.');
    }
    return f;
  }

  double? numero(DatoPrenatal d) {
    final t = v(d);
    if (t == null) return null;
    final n = leerNumero(t);
    if (n == null || !n.isFinite || n <= 0) {
      errores.add('${d.etiqueta}: «$t» no es un número mayor que cero.');
      return null;
    }
    return n;
  }

  final atencion = fecha(DatoPrenatal.atencion);
  final fum = fecha(DatoPrenatal.fum);
  final ecoFecha = fecha(DatoPrenatal.ecoFecha);
  if ((fum != null || ecoFecha != null) && v(DatoPrenatal.atencion) == null) {
    avisos.add('Sin fecha de atención no se calcula la edad gestacional.');
  }

  // Datación por FUM.
  EdadGestacional? porFum;
  if (fum != null && atencion != null) {
    porFum = edadGestacional(fum, atencion);
    if (porFum == null) {
      errores.add(
        fum.isAfter(atencion)
            ? 'La FUM es posterior a la atención.'
            : 'La FUM da más de 45 semanas en la fecha de atención.',
      );
    }
  }

  // Datación por ecografía: la edad informada más los días transcurridos.
  final semanas = int.tryParse(v(DatoPrenatal.ecoSemanas) ?? '');
  final dias = v(DatoPrenatal.ecoDias) == null
      ? 0
      : int.tryParse(v(DatoPrenatal.ecoDias)!);
  if (v(DatoPrenatal.ecoSemanas) != null &&
      (semanas == null || semanas < 0 || semanas > 45)) {
    errores.add('Las semanas de la ecografía van de 0 a 45, sin decimales.');
  }
  if (dias == null || dias < 0 || dias > 6) {
    errores.add('Los días de la ecografía van de 0 a 6.');
  }
  final partesEco = [
    v(DatoPrenatal.ecoFecha),
    v(DatoPrenatal.ecoSemanas),
  ].nonNulls.length;
  if (partesEco == 1 || (partesEco == 0 && v(DatoPrenatal.ecoDias) != null)) {
    avisos.add('La ecografía necesita la fecha y las semanas para datar.');
  }
  if (ecoFecha != null && atencion != null && ecoFecha.isAfter(atencion)) {
    errores.add('La ecografía es posterior a la atención.');
  }
  if (ecoFecha != null && fum != null && ecoFecha.isBefore(fum)) {
    errores.add('La ecografía es anterior a la FUM.');
  }
  EdadGestacional? porEco;
  if (errores.isEmpty &&
      ecoFecha != null &&
      semanas != null &&
      dias != null &&
      atencion != null) {
    // FUM equivalente: la fecha en la que esa ecografía habría dado 0 días.
    porEco = edadGestacional(
      DateTime(
        ecoFecha.year,
        ecoFecha.month,
        ecoFecha.day - semanas * 7 - dias,
      ),
      atencion,
    );
    if (porEco == null) {
      errores.add('La ecografía da más de 45 semanas en la fecha de atención.');
    }
  }
  if (porFum != null && porEco != null) {
    final diferencia =
        ((porFum.semanas - porEco.semanas) * 7 + porFum.dias - porEco.dias)
            .abs();
    if (diferencia > 0) {
      avisos.add(
        'La FUM y la ecografía difieren $diferencia '
        '${diferencia == 1 ? 'día' : 'días'}. Escribe cuál adoptas y por qué.',
      );
    }
  }

  final sistolica = numero(DatoPrenatal.sistolica);
  final diastolica = numero(DatoPrenatal.diastolica);
  if (sistolica != null && diastolica != null && diastolica >= sistolica) {
    errores.add('La TA diastólica no puede igualar ni superar la sistólica.');
  }
  if ((v(DatoPrenatal.sistolica) == null) !=
      (v(DatoPrenatal.diastolica) == null)) {
    avisos.add('Falta una de las dos cifras de la TA.');
  }
  for (final d in [
    DatoPrenatal.peso,
    DatoPrenatal.alturaUterina,
    DatoPrenatal.fcf,
  ]) {
    numero(d);
  }

  if (errores.isNotEmpty) return (texto: '', errores: errores, avisos: avisos);

  final parrafos = <String>[
    v(DatoPrenatal.atencion) == null
        ? 'Control prenatal.'
        : 'Control prenatal del ${v(DatoPrenatal.atencion)}.',
  ];

  parrafos.add(
    [
      if (fum != null)
        'FUM: ${formatoFecha(fum)}'
            '${porFum == null ? '' : '; edad gestacional por FUM: ${porFum.texto}'}'
            '; FPP por FUM: ${formatoFecha(fechaProbableParto(fum))}.',
      if (partesEco > 0)
        'Ecografía de datación: '
            '${v(DatoPrenatal.ecoFecha) ?? '[fecha sin registrar]'}, con '
            '${semanas == null ? '[semanas sin registrar]' : EdadGestacional(semanas, dias!).texto}'
            '${porEco == null ? '' : '; edad gestacional por ecografía en la atención: ${porEco.texto}'}.',
      if (v(DatoPrenatal.datacion) case final t?) 'Datación adoptada: $t',
    ].join(' '),
  );

  String grupo(String respuesta) =>
      sintomasPrenatal.where((s) => sintomas[s] == respuesta).join(', ');
  parrafos.add(
    [
      for (final (respuesta, rotulo) in [
        ('Refiere', 'Refiere'),
        ('Niega', 'Niega'),
        ('Desconocido', 'Se desconoce'),
        ('No evaluado', 'No se evaluó'),
      ])
        if (grupo(respuesta).isNotEmpty) '$rotulo: ${grupo(respuesta)}.',
    ].join(' '),
  );

  parrafos.add(
    [
      if (sistolica != null || diastolica != null)
        'TA: ${v(DatoPrenatal.sistolica) ?? '[sin registrar]'}/'
            '${v(DatoPrenatal.diastolica) ?? '[sin registrar]'} mmHg.',
      if (v(DatoPrenatal.peso) case final t?) 'Peso: $t kg.',
      if (v(DatoPrenatal.alturaUterina) case final t?) 'Altura uterina: $t cm.',
      if (v(DatoPrenatal.fcf) case final t?) 'FCF: $t lpm.',
      if (v(DatoPrenatal.presentacion) case final t?)
        'Presentación: ${t.endsWith('.') ? t : '$t.'}',
    ].join(' '),
  );

  for (final (d, rotulo) in [
    (DatoPrenatal.estudios, 'Estudios'),
    (DatoPrenatal.analisis, 'Análisis'),
    (DatoPrenatal.plan, 'Plan'),
    (DatoPrenatal.alarmas, 'Información comunicada'),
  ]) {
    if (v(d) case final t?) parrafos.add('$rotulo: $t');
  }

  final faltan = [
    for (final d in DatoPrenatal.values)
      // Los días de la ecografía son opcionales; la TA y la ecografía a
      // medias ya se señalan en su frase.
      if (d != DatoPrenatal.ecoDias && v(d) == null) d.etiqueta,
    for (final s in sintomasPrenatal)
      if (!respuestasPrenatal.contains(sintomas[s])) s,
  ];
  if (faltan.isNotEmpty) parrafos.add('Sin registrar: ${faltan.join('; ')}.');

  return (
    texto: parrafos.where((p) => p.isNotEmpty).join('\n\n'),
    errores: errores,
    avisos: avisos,
  );
}
