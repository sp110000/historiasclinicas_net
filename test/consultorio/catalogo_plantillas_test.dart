import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/features/consultorio/plantillas_page.dart';

void main() {
  test(
    'Los esquemas personales conservan el orden y excluyen campos duplicados',
    () {
      expect(esquema('', 'Campo'), isNull);
      expect(esquema('Formato', '  '), isNull);
      expect(esquema('Formato', 'Evolución\nevolucion'), isNull);
      final f = esquema(' Prueba ', ' Motivo\n\nPlan')!;
      expect(f.nombre, 'Prueba');
      expect(secciones(f, 0), ['Motivo', 'Plan']);
    },
  );
  test('Catálogo y campos únicos en los tres formatos', () {
    expect(catalogo.length, 192);
    expect(catalogo.map((f) => f.nombre).toSet().length, 192);
    expect(catalogo.map((f) => f.area).toSet().length, 20);
    for (final f in catalogo) {
      expect(f.campos.length, greaterThanOrEqualTo(2));
      for (var i = 0; i < modos.length; i++) {
        final campos = secciones(f, i);
        expect(campos.toSet().length, campos.length);
        expect(campos, containsAll(f.campos));
      }
    }
  });
}
