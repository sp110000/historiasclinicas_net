// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Un formato clínico escrito línea por línea:
///
/// ```text
/// # EXAMEN FÍSICO (ayuda)            sección
/// *                                  texto libre de la sección (admite {…})
/// Peso [kg]; Talla [cm]              casillas en la misma línea
/// CABEZA: Fontanelas; Suturas        casillas con un rótulo delante
/// Moro {simétrico/asimétrico}        respuestas de un toque
/// Embarazo (patologías, manejo)      ayuda: se ve, no se copia
/// ~ Nace de {Semanas} semanas, {@Sexo}   frase; «@» repite otra casilla
/// = Se dan recomendaciones           texto fijo: solo si se marca
/// ```
library;

/// Lo que queda en la nota donde no se escribió nada.
const vacio = '____';

class Casilla {
  const Casilla(
    this.clave,
    this.etiqueta, {
    this.unidad = '',
    this.ayuda = '',
    this.opciones = const [],
  });

  /// Única en el documento: la misma etiqueta puede estar en dos secciones.
  final String clave;
  final String etiqueta;
  final String unidad;
  final String ayuda;
  final List<String> opciones;
}

sealed class Linea {
  const Linea();
}

/// Casillas seguidas. [libre]: el texto de la sección, sin etiqueta propia.
class LineaCasillas extends Linea {
  const LineaCasillas(this.casillas, {this.rotulo = '', this.libre = false});
  final List<Casilla> casillas;
  final String rotulo;
  final bool libre;
}

/// Frase con huecos: cada parte es un texto o la clave de una casilla.
class LineaFrase extends Linea {
  const LineaFrase(this.partes, this.nuevas);
  final List<({String texto, String? clave})> partes;

  /// Las que se escriben aquí; las demás repiten otra casilla.
  final List<Casilla> nuevas;
}

class LineaFija extends Linea {
  const LineaFija(this.clave, this.texto);
  final String clave;
  final String texto;
}

class Seccion {
  Seccion(this.titulo, this.ayuda);
  final String titulo;
  final String ayuda;
  final lineas = <Linea>[];
}

class Documento {
  const Documento(this.secciones, this.repetidas);
  final List<Seccion> secciones;

  /// Hay dos casillas iguales en la misma sección y con el mismo rótulo.
  final bool repetidas;

  Iterable<Casilla> get campos => secciones
      .expand((s) => s.lineas)
      .expand(
        (l) => switch (l) {
          LineaCasillas(:final casillas) => casillas,
          LineaFrase(:final nuevas) => nuevas,
          LineaFija() => const <Casilla>[],
        },
      );
}

String _plano(String s) {
  const con = 'áéíóúü', sin = 'aeiouu';
  var t = s.toLowerCase().trim();
  for (var i = 0; i < con.length; i++) {
    t = t.replaceAll(con[i], sin[i]);
  }
  return t;
}

final _ayudaFinal = RegExp(r'^(.*?)\s*\((.+)\)$');
final _unidad = RegExp(r'\s*\[([^\]]+)\]');
final _opciones = RegExp(r'\s*\{([^}]+)\}');
final _rotulo = RegExp(r'^([^:;(\[{]+): (.+;.+)$');
final _hueco = RegExp(r'\{((?:[^{}]|\{[^}]*\})+)\}');

Documento leerDocumento(List<String> lineas) {
  final secciones = <Seccion>[];
  final claves = <String>{};
  final porEtiqueta = <String, String>{};
  var repetidas = false;
  Seccion actual() {
    if (secciones.isEmpty) secciones.add(Seccion('', ''));
    return secciones.last;
  }

  Casilla casilla(String texto, [String rotulo = '']) {
    var t = texto.trim();
    var ayuda = '', unidad = '';
    var opciones = const <String>[];
    if (_ayudaFinal.firstMatch(t) case final m? when m[1]!.isNotEmpty) {
      t = m[1]!;
      ayuda = m[2]!;
    }
    if (_unidad.firstMatch(t) case final m?) {
      unidad = m[1]!;
      t = t.replaceFirst(_unidad, '');
    }
    if (_opciones.firstMatch(t) case final m?) {
      opciones = m[1]!.split('/');
      t = t.replaceFirst(_opciones, '');
    }
    final clave = '${secciones.length}/${_plano(rotulo)}/${_plano(t)}';
    if (!claves.add(clave)) repetidas = true;
    porEtiqueta.putIfAbsent(_plano(t), () => clave);
    return Casilla(clave, t, unidad: unidad, ayuda: ayuda, opciones: opciones);
  }

  for (final cruda in lineas) {
    final l = cruda.trim();
    if (l.isEmpty) continue;
    if (l.startsWith('#')) {
      final t = l.substring(1).trim();
      final m = _ayudaFinal.firstMatch(t);
      secciones.add(Seccion(m?[1] ?? t, m?[2] ?? ''));
    } else if (l == '*' || l.startsWith('* ')) {
      final s = actual();
      s.lineas.add(
        LineaCasillas([casilla('${s.titulo}${l.substring(1)}')], libre: true),
      );
    } else if (l.startsWith('=')) {
      final s = actual();
      final t = l.substring(1).trim();
      // Las líneas fijas seguidas son un solo texto, con una sola marca.
      if (s.lineas.lastOrNull case final LineaFija previa) {
        s.lineas.last = LineaFija(previa.clave, '${previa.texto}\n$t');
      } else {
        s.lineas.add(LineaFija('${secciones.length}=${s.lineas.length}', t));
      }
    } else if (l.startsWith('~')) {
      final t = l.substring(1).trim();
      final s = actual();
      final partes = <({String texto, String? clave})>[];
      final nuevas = <Casilla>[];
      var desde = 0;
      for (final m in _hueco.allMatches(t)) {
        partes.add((texto: t.substring(desde, m.start), clave: null));
        desde = m.end;
        final nombre = m[1]!;
        var clave = nombre.startsWith('@')
            ? porEtiqueta[_plano(nombre.substring(1))]
            : null;
        if (clave == null) {
          final c = casilla(
            nombre.startsWith('@') ? nombre.substring(1) : nombre,
          );
          nuevas.add(c);
          clave = c.clave;
        }
        partes.add((texto: '', clave: clave));
      }
      partes.add((texto: t.substring(desde), clave: null));
      s.lineas.add(LineaFrase(partes, nuevas));
    } else {
      final s = actual();
      final m = _rotulo.firstMatch(l);
      s.lineas.add(
        LineaCasillas([
          for (final c in (m?[2] ?? l).split(';'))
            if (c.trim().isNotEmpty) casilla(c, m?[1] ?? ''),
        ], rotulo: m?[1] ?? ''),
      );
    }
  }
  return Documento(secciones, repetidas);
}

/// La nota de una sección con lo escrito en [valores] y los textos fijos
/// marcados en [incluidos].
String redactarSeccion(
  Seccion s,
  Map<String, String> valores,
  Set<String> incluidos,
) {
  String v(String clave) {
    final t = valores[clave]?.trim() ?? '';
    return t.isEmpty ? vacio : t;
  }

  String una(Casilla c) {
    final t = v(c.clave);
    // La unidad no se repite si ya se escribió, ni va tras «No evaluado».
    final unidad = c.unidad.isNotEmpty && RegExp(r'^[\d.,/+ ]+$').hasMatch(t);
    return '${c.etiqueta}: $t${unidad ? ' ${c.unidad}' : ''}';
  }

  final lineas = <String>[
    for (final l in s.lineas)
      switch (l) {
        LineaCasillas(libre: true, :final casillas) => v(casillas.single.clave),
        LineaCasillas(:final rotulo, :final casillas) =>
          '${rotulo.isEmpty ? '' : '$rotulo: '}'
              '${casillas.map(una).join('; ')}',
        LineaFrase(:final partes) =>
          partes.map((p) => p.clave == null ? p.texto : v(p.clave!)).join(),
        LineaFija(:final clave, :final texto) =>
          incluidos.contains(clave) ? texto : '',
      },
  ].where((l) => l.isNotEmpty).toList();
  if (s.titulo.isEmpty) return lineas.join('\n');
  if (s.lineas case [LineaCasillas(libre: true)]) {
    return '${s.titulo}: ${lineas.single}';
  }
  return lineas.isEmpty ? '' : '${s.titulo}\n${lineas.join('\n')}';
}

String redactarDocumento(
  String titulo,
  Documento d,
  Map<String, String> valores,
  Set<String> incluidos,
) => [
  titulo.toUpperCase(),
  for (final s in d.secciones) redactarSeccion(s, valores, incluidos),
].where((t) => t.isNotEmpty).join('\n\n');
