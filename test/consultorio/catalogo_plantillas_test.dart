import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/catalogo.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/documento.dart';
import 'package:historiasclinicas_net/core/consultorio/notas/formatos.dart';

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
  test('Catálogo y campos únicos en todos los formatos de cada tema', () {
    expect(catalogo.length, 217);
    expect(catalogo.map((f) => f.nombre).toSet().length, 217);
    expect(catalogo.map((f) => f.area).toSet().length, 24);
    for (final f in catalogo) {
      expect(f.campos.length, greaterThanOrEqualTo(2));
      for (var i = 0; i < formatosDe(f).length; i++) {
        final lineas = secciones(f, i);
        expect(lineas, containsAll(f.campos));
        final d = leerDocumento(lineas);
        expect(d.repetidas, isFalse, reason: f.nombre);
        final claves = d.campos.map((c) => c.clave).toList();
        expect(claves.toSet().length, claves.length, reason: f.nombre);
        for (final c in d.campos) {
          expect(c.etiqueta, isNot(matches(r'[\[\]{}@;#]')), reason: f.nombre);
        }
        // Todos cierran como el modelo: con la firma.
        expect(d.secciones.last.titulo, 'FIRMA', reason: f.nombre);
        // Y se pueden adaptar como plantilla personal.
        expect(esquema('Copia', lineas.join('\n')), isNotNull);
      }
    }
  });

  Ficha tema(String nombre) => catalogo.singleWhere((f) => f.nombre == nombre);

  test('Cada tema ofrece solo los formatos que tienen sentido', () {
    expect(formatosDe(tema('Dolor torácico')), [
      'Valoración',
      'Evolución',
      'Remisión',
    ]);
    for (final f in catalogo.where((f) => f.area == 'Procedimientos')) {
      expect(formatosDe(f), ['Procedimiento']);
    }
    for (final f in catalogo.where((f) => f.area == 'Documentación clínica')) {
      expect(formatosDe(f), ['Registro']);
      expect(secciones(f, 0).join(), isNot(contains('ENFERMEDAD ACTUAL')));
    }
    expect(formatosDe(tema('Epicrisis')), ['Epicrisis']);
    expect(tituloNota(tema('Epicrisis'), 0), 'Epicrisis');
    expect(tituloNota(tema('Dolor torácico'), 2), 'Remisión · Dolor torácico');
  });

  test('Los temas con formato propio existen en el catálogo', () {
    for (final n in [
      'Epicrisis',
      'Evolución SOAP',
      'Revaloración',
      'Remisión',
      'Entrega de turno',
      'Interconsulta',
      'Alta de urgencias',
    ]) {
      expect(formatosDe(tema(n)), hasLength(1), reason: n);
    }
    expect(atajos.keys.map(tema), hasLength(atajos.length));
  });

  group('Formatos de recién nacido', () {
    String nota(
      String nombre,
      Map<String, String> escrito, {
      bool fijos = false,
    }) {
      final d = leerDocumento(secciones(tema(nombre), 0));
      final valores = {
        for (final MapEntry(:key, :value) in escrito.entries)
          d.campos.firstWhere((c) => c.etiqueta == key).clave: value,
      };
      return redactarDocumento(nombre, d, valores, {
        if (fijos)
          for (final s in d.secciones)
            for (final l in s.lineas)
              if (l is LineaFija) l.clave,
      });
    }

    test('toda frase que repite una casilla la encuentra', () {
      for (final f in catalogo.where(esNivel4)) {
        final d = leerDocumento(f.campos);
        final etiquetas = d.campos.map((c) => c.etiqueta.toLowerCase());
        for (final m in RegExp(
          r'\{@([^}]+)\}',
        ).allMatches(f.campos.join('\n'))) {
          expect(
            etiquetas.where((e) => e == m[1]!.toLowerCase()),
            hasLength(1),
            reason: '${f.nombre}: ${m[1]}',
          );
        }
      }
    });

    test('vacío: huecos a la vista y ningún hallazgo ni acto afirmado', () {
      for (final f in catalogo.where(esNivel4)) {
        final t = nota(f.nombre, {});
        expect(t, contains(vacio));
        expect(t, isNot(contains('Se aplica')));
        expect(t, isNot(contains('Se entrega')));
        expect(t, isNot(contains('Alojamiento conjunto')));
      }
      expect(
        nota('Valoración del recién nacido', {}),
        contains('CAVIDAD ORAL: Hallazgos: ____; Paladar íntegro: ____'),
      );
    });

    test('valoración: las frases se arman con lo escrito una sola vez', () {
      final t = nota('Valoración del recién nacido', {
        'Sexo': 'femenino',
        'Hora de nacimiento': '08:15',
        'Semanas de edad gestacional': '39',
        'Vía del nacimiento': 'parto',
        'Peso': '3200',
        'Moro': 'simétrico',
        'Peso para la edad gestacional': 'adecuado',
      }, fijos: true);
      expect(
        t,
        contains(
          'Recién nacido de sexo femenino, producto de embarazo ____, de 39 '
          'semanas de edad gestacional, nace por parto.',
        ),
      );
      expect(t, contains('Nace a las 08:15 horas'));
      expect(t, contains('Peso: 3200 g; Percentil de peso: ____'));
      expect(t, contains('Moro: simétrico'));
      expect(t, contains('semanas, peso adecuado para la edad gestacional.'));
      expect(t, contains('- Cuidados del cordón umbilical.\n- Tomar'));
    });

    test('egreso: evolución, bilicheck e información a la familia', () {
      final t = nota('Egreso del recién nacido', {
        'Evolución clínica': 'adecuada',
        'Horas de observación': '48',
        'PENDIENTE': 'NADA',
        'Temperatura': 'No evaluado',
      }, fijos: true);
      expect(t, contains('Recién nacido con adecuada evolución clínica.'));
      expect(t, contains('Completa 48 horas de observación médica.'));
      expect(t, contains('PENDIENTE: NADA'));
      expect(t, contains('Temperatura: No evaluado\n'));
      expect(t, contains('- Llanto inconsolable.'));
    });
  });

  test(
    'Maternidad y quirófano: frase, cálculos y alarmas solo si se marcan',
    () {
      String nota(String n, Map<String, String> escrito, Set<String> fijos) {
        final d = leerDocumento(secciones(tema(n), 0));
        return redactarDocumento(n, d, {
          for (final MapEntry(:key, :value) in escrito.entries)
            d.campos.firstWhere((c) => c.etiqueta == key).clave: value,
        }, fijos);
      }

      expect(
        nota('Historia clínica de ingreso obstétrico', {
          'Edad': '30 años',
          'Grávida': '2',
          'Partos': '1',
          'Edad gestacional': '38+2',
          'Método de datación': 'ecografía',
        }, {}),
        contains(
          'Paciente de 30 años, G 2 P 1 C ____ A ____, con embarazo de 38+2 '
          'semanas por ecografía.',
        ),
      );
      final d = leerDocumento(secciones(tema('Egreso obstétrico'), 0));
      final fijas = [
        for (final s in d.secciones)
          for (final l in s.lineas)
            if (l is LineaFija) l.clave,
      ];
      expect(fijas, hasLength(1));
      expect(nota('Egreso obstétrico', {}, {}), isNot(contains('alarma')));
      expect(
        nota('Egreso obstétrico', {}, {...fijas}),
        contains('- Convulsiones, desmayo o confusión.'),
      );
      expect(
        nota('Atención en sala de reanimación', {}, {}),
        allOf(contains('Presenciado: ____'), isNot(contains('Negado'))),
      );
      expect(nota('Egreso hospitalario', {}, {}), isNot(contains('alarma')));
      // Los recuentos nunca se dan por completos.
      expect(
        nota('Nota operatoria', {}, {}),
        contains('Compresas completas: ____; Agujas completas: ____'),
      );
    },
  );

  test('Nivel 4: todos los formatos completos y solo ellos', () {
    final nivel4 = catalogo.where(esNivel4).toList();
    expect(nivel4.map((f) => f.nombre).toSet(), modelosNivel4.keys.toSet());
    expect(nivel4.map((f) => f.area).toSet(), {
      'Neonatología',
      'Cuidado intensivo',
      'Maternidad',
      'Quirófano',
      'Urgencias',
      'Hospitalización',
      'Pediatría',
    });
    // Los de UCI conservan lo propio de la evolución neonatal de nivel 4.
    for (final n in [
      'Evolución diaria UCI de adultos',
      'Evolución diaria UCI pediátrica',
    ]) {
      final titulos = leerDocumento(
        secciones(tema(n), 0),
      ).secciones.map((s) => s.titulo);
      expect(
        titulos,
        containsAll([
          'DIAGNÓSTICOS',
          'COMENTARIO',
          'REVISIÓN POR SISTEMAS',
          'DISPOSITIVOS',
          'JUSTIFICACIÓN',
          'PENDIENTE',
        ]),
      );
    }
  });
}
