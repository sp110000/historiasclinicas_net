// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'catalogo.dart';
import 'documento.dart';
import 'formatos.dart';

/// Formatos que se usan seguidos con el mismo paciente.
const _recorridos = [
  [
    'Valoración del recién nacido',
    'Historia clínica de ingreso neonatal',
    'Evolución diaria neonatal',
    'Egreso del recién nacido',
  ],
  [
    'Ingreso a UCI de adultos',
    'Evolución diaria UCI de adultos',
    'Egreso o traslado desde UCI',
  ],
  [
    'Ingreso a UCI pediátrica',
    'Evolución diaria UCI pediátrica',
    'Egreso o traslado desde UCI',
  ],
  [
    'Historia clínica de ingreso obstétrico',
    'Evolución diaria obstétrica',
    'Atención del parto o la cesárea',
    'Egreso obstétrico',
  ],
  [
    'Valoración preanestésica completa',
    'Nota operatoria',
    'Recuperación posanestésica',
    'Evolución posoperatoria diaria',
  ],
  [
    'Historia clínica de urgencias',
    'Atención en sala de reanimación',
    'Evolución en observación de urgencias',
    'Historia clínica de ingreso hospitalario',
    'Evolución diaria hospitalaria',
    'Egreso hospitalario',
  ],
  [
    'Historia clínica de urgencias',
    'Historia clínica de ingreso pediátrico',
    'Evolución diaria pediátrica',
    'Egreso hospitalario',
  ],
];

/// Lo único que pasa de un formato a otro: quién es el paciente y datos que
/// no cambian de un día a otro. Signos, examen, soportes, diagnósticos y plan
/// se escriben cada vez: copiarlos es como se arrastran errores de una nota a
/// la siguiente.
const _estables = {
  'Nombre',
  'Documento',
  'Certificado nacido vivo',
  'Registro civil',
  'Cédula materna',
  'Fecha de nacimiento',
  'Hora de nacimiento',
  'Sexo',
  'Entidad',
  'Madre',
  'Padre',
  'Acudiente',
  'Religión',
  'Teléfono',
  'Dirección',
  'Ciudad',
  'Procedencia',
  'Hospital que remite',
  'Fecha de ingreso',
  'Fecha de ingreso al hospital',
  'Fecha de ingreso a la unidad',
  'Hora de ingreso',
  'Edad materna',
  'Edad gestacional',
  'FUM',
  'FPP',
  'Método de datación',
  'Grupo sanguíneo materno',
  'Grupo sanguíneo paterno',
};

/// La misma información con otro nombre en otro formato.
const _equivalentes = {
  'Semanas de edad gestacional': 'Edad gestacional',
  'Hemoclasificación materna': 'Grupo sanguíneo materno',
  'Hemoclasificación paterna': 'Grupo sanguíneo paterno',
};

String _comun(String etiqueta) => _equivalentes[etiqueta] ?? etiqueta;

/// Formatos con los que se puede seguir desde [f].
List<Ficha> siguientesDe(Ficha f) {
  if (!esNivel4(f)) return const [];
  final nombres = {
    for (final r in _recorridos)
      if (r.contains(f.nombre)) ...r,
  }..remove(f.nombre);
  return [for (final n in nombres) catalogo.singleWhere((x) => x.nombre == n)];
}

/// Valores con los que empieza [hacia], tomados de lo escrito en [desde].
Map<String, String> traspasar(
  Ficha desde,
  Map<String, String> valores,
  Ficha hacia,
) {
  final conocidos = <String, String>{};
  for (final c in leerDocumento(secciones(desde, 0)).campos) {
    final t = valores[c.clave]?.trim() ?? '';
    final e = _comun(c.etiqueta);
    // La del recién nacido es la del nacimiento; la del embarazo avanza.
    if (e == 'Edad gestacional' && desde.area == 'Maternidad') continue;
    if (t.isNotEmpty && _estables.contains(e)) {
      conocidos.putIfAbsent(e, () => t);
    }
  }
  return {
    for (final c in leerDocumento(secciones(hacia, 0)).campos)
      c.clave: ?conocidos[_comun(c.etiqueta)],
  };
}
