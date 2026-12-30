import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/calculos.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/catalogo.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/documento.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/formatos.dart';

// Fechas ficticias.
void main() {
  Map<String, String> calcular(String tema, Map<String, String> escrito) {
    final d = leerDocumento(
      secciones(catalogo.singleWhere((f) => f.nombre == tema), 0),
    );
    Casilla casilla(String e) => d.campos.firstWhere((c) => c.etiqueta == e);
    final r = proponerCalculos(d, {
      for (final MapEntry(:key, :value) in escrito.entries)
        casilla(key).clave: value,
    }, hoy: DateTime(2026, 12, 30, 9));
    return {for (final c in d.campos) c.etiqueta: ?r[c.clave]};
  }

  test('Evolución neonatal: edad y edad gestacional corregida', () {
    for (final eg in ['32+4', '32 4/7', '32 + 4']) {
      expect(
        calcular('Evolución diaria neonatal', {
          'Fecha de nacimiento': '20/12/2026',
          'Edad gestacional': eg,
        }),
        {
          'Edad': '10',
          'Edad gestacional corregida': '34',
          'Días de edad corregida': '0',
        },
        reason: eg,
      );
    }
  });

  test('Lo ambiguo, lo imposible y lo que falta no dan propuesta', () {
    const n = 'Evolución diaria neonatal';
    expect(calcular(n, {}), isEmpty);
    expect(calcular(n, {'Fecha de nacimiento': '31/12/2026'}), isEmpty);
    expect(calcular(n, {'Fecha de nacimiento': '31/02/2026'}), isEmpty);
    for (final eg in ['32.4', '32,4', '32+7', '60', 'a término']) {
      expect(
        calcular(n, {
          'Fecha de nacimiento': '20/12/2026',
          'Edad gestacional': eg,
        }).keys,
        ['Edad'],
        reason: eg,
      );
    }
    expect(
      calcular('Historia clínica de ingreso neonatal', {
        'Fecha de nacimiento': '20/12/2026',
        'Fecha de ingreso': '19/12/2026',
      }),
      isEmpty,
    );
  });

  test('Edad en años, meses o días, a la fecha de atención', () {
    String? edad(String nacimiento, String atencion) => calcular(
      'Dolor torácico',
      {'Fecha de nacimiento': nacimiento, 'Fecha de atención': atencion},
    )['Edad'];
    expect(edad('31/12/1980', '30/12/2026'), '45 años');
    expect(edad('30/12/1980', '30/12/2026'), '46 años');
    expect(edad('15/11/2025', '30/12/2026'), '13 meses');
    expect(edad('29/12/2026', '30/12/2026'), '1 día');
    expect(edad('30/12/2026', '29/12/2026'), isNull);
    expect(edad('30/12/1980', '99/99/2026'), isNull);
  });

  test('Obstetricia: edad gestacional y FPP por FUM', () {
    final r = calcular('Ingreso prenatal', {
      'FUM': '01/07/2026',
      'Fecha de atención': '01/12/2026',
    });
    expect(r['Edad gestacional'], '21+6');
    expect(r['FPP'], '07/04/2027');
  });
}
