// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// La versión de un registro: cuántas veces lo escribió cada equipo.
///
/// Viaja **dentro** de lo cifrado, en dos campos que el repositorio pone y
/// quita (los modelos no la ven). Con ella se sabe si un cambio es posterior
/// a otro o si dos equipos cambiaron lo mismo sin verse.
library;

/// Campos reservados de la versión en el JSON de un registro.
const campoVector = '_v';
const campoInstante = '_t';

enum OrdenVersion { igual, anterior, posterior, simultanea }

class VersionRegistro {
  const VersionRegistro(this.vector, this.instante);

  static const cero = VersionRegistro({}, 0);

  /// Equipo → número de escrituras.
  final Map<String, int> vector;

  /// Milisegundos de la última escritura (solo desempata).
  final int instante;

  factory VersionRegistro.de(Map<String, Object?> m) => VersionRegistro({
    for (final e in ((m[campoVector] as Map?) ?? const {}).entries)
      '${e.key}': (e.value as num).toInt(),
  }, (m[campoInstante] as num?)?.toInt() ?? 0);

  Map<String, Object?> aMapa() => {
    campoVector: vector,
    campoInstante: instante,
  };

  VersionRegistro siguiente(String equipo, int ahora) => VersionRegistro({
    ...vector,
    equipo: (vector[equipo] ?? 0) + 1,
  }, ahora > instante ? ahora : instante + 1);

  /// Cómo queda **esta** frente a [otra].
  OrdenVersion frenteA(VersionRegistro otra) {
    var mayor = false;
    var menor = false;
    for (final k in {...vector.keys, ...otra.vector.keys}) {
      final a = vector[k] ?? 0;
      final b = otra.vector[k] ?? 0;
      if (a > b) mayor = true;
      if (a < b) menor = true;
    }
    if (mayor && menor) return OrdenVersion.simultanea;
    if (mayor) return OrdenVersion.posterior;
    if (menor) return OrdenVersion.anterior;
    return OrdenVersion.igual;
  }

  /// La que ya vio todo lo de las dos.
  VersionRegistro unida(VersionRegistro otra) => VersionRegistro({
    for (final k in {...vector.keys, ...otra.vector.keys})
      k: (vector[k] ?? 0) > (otra.vector[k] ?? 0)
          ? vector[k] ?? 0
          : otra.vector[k] ?? 0,
  }, instante > otra.instante ? instante : otra.instante);
}

/// El registro sin los campos de versión.
Map<String, Object?> sinVersion(Map<String, Object?> m) => {
  for (final e in m.entries)
    if (e.key != campoVector && e.key != campoInstante) e.key: e.value,
};
