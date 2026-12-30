import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/prenatal.dart';

// Casos ficticios.
void main() {
  final hoy = DateTime(2026, 12, 30, 9);
  RedaccionPrenatal r(
    Map<DatoPrenatal, String> d, [
    Map<String, String> s = const {},
  ]) => redactarPrenatal(d, s, hoy: hoy);

  test('Vacía: no afirma nada y enumera lo que falta', () {
    final n = r({});
    expect(n.errores, isEmpty);
    expect(n.texto, startsWith('Control prenatal.\n\nSin registrar: '));
    for (final s in sintomasPrenatal) {
      expect(n.texto, contains(s));
    }
    expect(n.texto, isNot(contains('Niega')));
    expect(n.texto.toLowerCase(), isNot(contains('normal')));
  });

  test('Completa: cada frase sale de lo escrito', () {
    final n = r(
      {
        DatoPrenatal.atencion: '30/12/2026',
        DatoPrenatal.fum: '01/07/2026',
        DatoPrenatal.ecoFecha: '26/08/2026',
        DatoPrenatal.ecoSemanas: '8',
        DatoPrenatal.ecoDias: '2',
        DatoPrenatal.datacion: 'FUM, dato ficticio',
        DatoPrenatal.sistolica: '110',
        DatoPrenatal.diastolica: '70',
        DatoPrenatal.peso: '62,5',
        DatoPrenatal.alturaUterina: '25',
        DatoPrenatal.fcf: '140',
        DatoPrenatal.presentacion: 'cefálica',
        DatoPrenatal.estudios: 'E',
        DatoPrenatal.analisis: 'A',
        DatoPrenatal.plan: 'P',
        DatoPrenatal.alarmas: 'I',
      },
      {
        for (final s in sintomasPrenatal) s: 'Niega',
        'movimientos fetales': 'Refiere',
        'cefalea': 'No evaluado',
        'sangrado vaginal': 'Desconocido',
      },
    );
    expect(n.errores, isEmpty);
    expect(n.avisos.single, contains('difieren 2 días'));
    expect(
      n.texto,
      'Control prenatal del 30/12/2026.\n\n'
      'FUM: 01/07/2026; edad gestacional por FUM: 26 semanas; '
      'FPP por FUM: 07/04/2027. '
      'Ecografía de datación: 26/08/2026, con 8 semanas + 2 días; edad '
      'gestacional por ecografía en la atención: 26 semanas + 2 días. '
      'Datación adoptada: FUM, dato ficticio\n\n'
      'Refiere: movimientos fetales. Niega: contracciones, pérdida de '
      'líquido, síntomas visuales, epigastralgia, síntomas urinarios. '
      'Se desconoce: sangrado vaginal. No se evaluó: cefalea.\n\n'
      'TA: 110/70 mmHg. Peso: 62,5 kg. Altura uterina: 25 cm. FCF: 140 lpm. '
      'Presentación: cefálica.\n\n'
      'Estudios: E\n\nAnálisis: A\n\nPlan: P\n\nInformación comunicada: I',
    );
  });

  test('Datos imposibles o contradictorios: hay error y no hay nota', () {
    for (final d in <Map<DatoPrenatal, String>>[
      {DatoPrenatal.atencion: '31/12/2026'},
      {DatoPrenatal.atencion: '31/02/2026'},
      {DatoPrenatal.fum: '01/1'},
      {DatoPrenatal.atencion: '01/06/2026', DatoPrenatal.fum: '02/06/2026'},
      {DatoPrenatal.atencion: '30/12/2026', DatoPrenatal.fum: '01/01/2026'},
      {DatoPrenatal.fum: '01/07/2026', DatoPrenatal.ecoFecha: '30/06/2026'},
      {
        DatoPrenatal.atencion: '01/12/2026',
        DatoPrenatal.ecoFecha: '02/12/2026',
      },
      {
        DatoPrenatal.atencion: '30/12/2026',
        DatoPrenatal.ecoFecha: '01/06/2026',
        DatoPrenatal.ecoSemanas: '30',
      },
      {DatoPrenatal.ecoSemanas: '46'},
      {DatoPrenatal.ecoSemanas: '8,5'},
      {DatoPrenatal.ecoDias: '7'},
      {DatoPrenatal.sistolica: '70', DatoPrenatal.diastolica: '110'},
      {DatoPrenatal.sistolica: '90', DatoPrenatal.diastolica: '90'},
      {DatoPrenatal.peso: 'sesenta'},
      {DatoPrenatal.peso: 'NaN'},
      {DatoPrenatal.fcf: '0'},
    ]) {
      final n = r(d);
      expect(n.errores, isNotEmpty, reason: '$d');
      expect(n.texto, isEmpty, reason: '$d');
    }
  });

  test('A medias: se avisa y el hueco queda a la vista', () {
    final n = r({DatoPrenatal.sistolica: '110', DatoPrenatal.ecoSemanas: '8'});
    expect(n.errores, isEmpty);
    expect(n.avisos, hasLength(2));
    expect(n.texto, contains('TA: 110/[sin registrar] mmHg.'));
    expect(n.texto, contains('[fecha sin registrar], con 8 semanas'));
    expect(r({DatoPrenatal.fum: '01/07/2026'}).avisos, hasLength(1));
  });
}
