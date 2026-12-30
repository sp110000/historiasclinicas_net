import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/catalogo.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/documento.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/formatos.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/traspaso.dart';

void main() {
  Ficha tema(String n) => catalogo.singleWhere((f) => f.nombre == n);

  /// Todas las casillas de [desde] llenas: ¿cuáles llegan a [hacia]?
  Map<String, String> pasar(String desde, String hacia) {
    final valores = {
      for (final c in leerDocumento(secciones(tema(desde), 0)).campos)
        c.clave: 'de ${c.etiqueta}',
    };
    final r = traspasar(tema(desde), valores, tema(hacia));
    return {
      for (final c in leerDocumento(secciones(tema(hacia), 0)).campos)
        c.etiqueta: ?r[c.clave],
    };
  }

  test('de la valoración al ingreso, con las equivalencias', () {
    final r = pasar(
      'Valoración del recién nacido',
      'Historia clínica de ingreso neonatal',
    );
    expect(r['Nombre'], 'de Nombre');
    expect(r['Edad gestacional'], 'de Semanas de edad gestacional');
    expect(r['Grupo sanguíneo materno'], 'de Grupo sanguíneo materno');
  });

  test('nunca pasan signos, examen, diagnósticos, soportes ni plan', () {
    for (final f in catalogo.where(esNivel4)) {
      for (final o in siguientesDe(f)) {
        final r = pasar(f.nombre, o.nombre);
        for (final e in [
          'Temperatura',
          'Frecuencia cardíaca',
          'Peso',
          'Peso actual',
          'Edad',
          'GENERAL',
          'DIAGNÓSTICOS',
          'PLAN DE MANEJO',
          'PENDIENTE',
          'FIRMA',
          'Soporte',
          'Hallazgos',
          'Alergias',
          'Partos',
          'Procedimiento realizado',
          'Lado o sitio',
        ]) {
          expect(r, isNot(contains(e)), reason: '${f.nombre} → ${o.nombre}');
        }
      }
    }
  });

  test('obstetricia: pasa la FUM, no la edad gestacional de otro día', () {
    final r = pasar(
      'Historia clínica de ingreso obstétrico',
      'Evolución diaria obstétrica',
    );
    expect(r['FUM'], 'de FUM');
    expect(r['FPP'], 'de FPP');
    expect(r, isNot(contains('Edad gestacional')));
  });

  test('de urgencias a piso: la llegada no se vuelve fecha de ingreso', () {
    final r = pasar(
      'Historia clínica de urgencias',
      'Historia clínica de ingreso hospitalario',
    );
    expect(r['Documento'], 'de Documento');
    expect(r, isNot(contains('Fecha de ingreso')));
    expect(r, isNot(contains('Alérgicos')));
    expect(
      pasar(
        'Historia clínica de ingreso hospitalario',
        'Egreso hospitalario',
      )['Fecha de ingreso'],
      'de Fecha de ingreso',
    );
  });

  test('cada formato de nivel 4 sigue con otros y los demás temas no', () {
    for (final f in catalogo) {
      expect(siguientesDe(f).isNotEmpty, esNivel4(f), reason: f.nombre);
      expect(siguientesDe(f), isNot(contains(f)));
    }
  });
}
