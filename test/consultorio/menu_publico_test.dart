// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Enlaces públicos del menú: se abren con y sin token, en escritorio
// y en celular, cada una en su dirección. Lo demás sigue pidiendo el token.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/app/tema.dart';
import 'package:historiasclinicas_net/core/consultorio/acceso/token_acceso.dart';
import 'package:historiasclinicas_net/core/storage/preferencias.dart';
import 'package:historiasclinicas_net/features/consultorio/acceso/acceso_provider.dart';
import 'package:historiasclinicas_net/features/consultorio/estado/consultorio_provider.dart';
import 'package:historiasclinicas_net/features/consultorio/estado/pacientes_provider.dart';
import 'package:historiasclinicas_net/features/consultorio/rutas_consultorio.dart';
import 'package:historiasclinicas_net/features/consultorio/shell/contenedor_consultorio.dart';
import 'package:historiasclinicas_net/features/receta/estado/receta_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ejemplos.dart';
import 'ayudas_consultorio.dart';

const _academia = 'https://academia.historiasclinicas.net/';
const _escritorio = Size(1440, 1200);
const _celular = Size(390, 1600);

/// Monta la app y devuelve las direcciones que abre el menú.
Future<List<String>> _montar(
  WidgetTester t, {
  required bool conToken,
  required Size tamano,
}) async {
  t.view
    ..physicalSize = tamano
    ..devicePixelRatio = 1;
  addTearDown(t.view.reset);
  SharedPreferences.setMockInitialValues({Claves.pais: 'CO'});
  final prefs = await SharedPreferences.getInstance();
  final abiertas = <String>[];
  final router = crearRouterConsultorio(ubicacionInicial: '/inicio');
  addTearDown(router.dispose);
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        preferenciasProvider.overrideWithValue(prefs),
        rasterizadorProvider.overrideWithValue(rasterizadorDePrueba),
        servicioConsultorioProvider.overrideWithValue(
          BancoConsultorio().servicio,
        ),
        // Sin venta configurada, la app se comporta como con el token puesto.
        configAccesoProvider.overrideWithValue(
          conToken ? null : ConfigAcceso(clavePublica: 'a' * 64),
        ),
        tokenDeRegresoProvider.overrideWithValue(null),
        abrirEnlaceProvider.overrideWithValue(abiertas.add),
      ],
      child: MaterialApp.router(
        theme: temaClaro(),
        routerConfig: router,
        locale: const Locale('es'),
        supportedLocales: const [Locale('es')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
      ),
    ),
  );
  await t.pumpAndSettle();
  return abiertas;
}

Future<void> _elegir(WidgetTester t, String etiqueta, Size tamano) async {
  if (tamano == _celular) {
    await t.tap(find.byTooltip('Menú del consultorio'));
    await t.pumpAndSettle();
  }
  await t.ensureVisible(find.text(etiqueta));
  await t.tap(find.text(etiqueta), warnIfMissed: false);
  await t.pumpAndSettle();
}

bool _difuminado(WidgetTester t, Finder f) => find
    .ancestor(of: f, matching: find.byType(ImageFiltered))
    .evaluate()
    .isNotEmpty;

/// Lo que sin token sale difuminado, con candado y no se abre.
final _conCandado = [
  for (final d in destinosConsultorio)
    if (d.externo && !d.publico) d.etiqueta,

  'Plantillas',
  'Ajustes',
];

void main() {
  test('la dirección sale de TELEMEDICINA_URL, o de este mismo sitio', () {
    expect(urlTelemedicina(''), 'telemedicina.html');
    expect(urlTelemedicina('  '), 'telemedicina.html');
    expect(urlTelemedicina('telemedicina'), 'telemedicina.html');
    expect(urlTelemedicina('javascript:alert(1)'), 'telemedicina.html');
    expect(
      urlTelemedicina('https://telemedicina.historiasclinicas.net/'),
      'https://telemedicina.historiasclinicas.net/',
    );
  });

  test('orden de las herramientas públicas', () {
    final etiquetas = [for (final d in destinosConsultorio) d.etiqueta];
    expect(
      etiquetas.indexOf('Telemedicina'),
      etiquetas.indexOf('Academia') - 1,
    );
    expect(
      etiquetas.indexOf('Calculadoras'),
      etiquetas.indexOf('Academia') + 1,
    );
    expect(
      [
        for (final d in destinosConsultorio)
          if (d.publico) d.etiqueta,
      ],
      ['Telemedicina', 'Academia', 'Calculadoras', 'Sello Digital', 'Tienda'],
    );
  });

  for (final (tamano, donde) in [
    (_escritorio, 'escritorio'),
    (_celular, 'celular'),
  ]) {
    for (final conToken in [true, false]) {
      final caso = '$donde, ${conToken ? 'con' : 'sin'} token';

      testWidgets('$caso: los enlaces públicos abren lo suyo', (t) async {
        final abiertas = await _montar(t, conToken: conToken, tamano: tamano);
        await _elegir(t, 'Telemedicina', tamano);
        expect(abiertas, [urlTelemedicina()]);
        await _elegir(t, 'Academia', tamano);
        expect(abiertas, [urlTelemedicina(), _academia]);
        await _elegir(t, 'Calculadoras', tamano);
        expect(abiertas, [urlTelemedicina(), _academia, 'calculadoras/']);
        await _elegir(t, 'Sello Digital', tamano);
        expect(abiertas.last, 'https://sello.historiasclinicas.net/');
        expect(find.textContaining('Ingresa con tu token'), findsNothing);
      });

      testWidgets('$caso: título del grupo, letra e ícono', (t) async {
        await _montar(t, conToken: conToken, tamano: tamano);
        if (tamano == _celular) {
          await t.tap(find.byTooltip('Menú del consultorio'));
          await t.pumpAndSettle();
        }
        expect(find.text('sp110000'), findsOneWidget);
        expect(find.byType(TazaCafe), findsOneWidget);
        double y(String s) => t.getTopLeft(find.text(s)).dy;
        // «Herramientas», una sola vez y antes de Telemedicina.
        expect(find.text('Herramientas'), findsOneWidget);
        expect(y('Inventario'), lessThan(y('Herramientas')));
        expect(y('Herramientas'), lessThan(y('Telemedicina')));
        expect(y('Telemedicina'), lessThan(y('Academia')));
        expect(y('Academia'), lessThan(y('Calculadoras')));

        TextStyle estilo(String s) => t
            .widget<RichText>(
              find.descendant(
                of: find.text(s),
                matching: find.byType(RichText),
              ),
            )
            .text
            .style!;
        expect(estilo('Telemedicina'), estilo('Academia'));

        final icono = find.byKey(const ValueKey('icono-telemedicina'));
        expect(icono, findsWidgets);
        expect(
          t.getSize(icono.first),
          Size.square(tamano == _celular ? 24 : 20),
        );
        for (final s in ['Telemedicina', 'Academia', 'Calculadoras']) {
          expect(_difuminado(t, find.text(s)), isFalse, reason: s);
        }
        expect(_difuminado(t, icono.first), isFalse);
        for (final e in _conCandado) {
          expect(_difuminado(t, find.text(e)), !conToken, reason: e);
        }
        expect(
          find.descendant(
            of: find.byType(
              tamano == _celular ? NavigationDrawer : MenuEscritorio,
            ),
            matching: find.byIcon(Icons.lock_outline),
          ),
          conToken
              ? (tamano == _celular ? findsNothing : findsOneWidget)
              : findsNWidgets(3),
        );
      });
    }

    testWidgets('$donde, sin token: lo que tiene candado pide el token', (
      t,
    ) async {
      final abiertas = await _montar(t, conToken: false, tamano: tamano);
      for (final e in _conCandado) {
        await _elegir(t, e, tamano);
        expect(
          find.textContaining('Ingresa con tu token'),
          findsOneWidget,
          reason: e,
        );
        await t.pump(const Duration(seconds: 10));
        await t.pumpAndSettle();
      }
      expect(abiertas, isEmpty);
    });

    testWidgets('$donde, el crédito abre el GitHub del autor', (t) async {
      final abiertas = await _montar(t, conToken: false, tamano: tamano);
      await _elegir(t, 'sp110000', tamano);
      expect(abiertas, ['https://github.com/sp110000']);
    });

    testWidgets('$donde, tienda sin token protege las apps', (t) async {
      final abiertas = await _montar(t, conToken: false, tamano: tamano);
      await _elegir(t, 'Tienda', tamano);
      expect(find.text('Ver descargas'), findsNothing);
      expect(find.text('Ingresar con token'), findsNWidgets(5));
      await t.tap(find.byTooltip('Guardar Lili en favoritas'));
      await t.pumpAndSettle();
      await t.tap(find.text('Favoritas'));
      await t.pumpAndSettle();
      expect(find.text('VideoScope'), findsNothing);
      expect(find.byTooltip('Quitar Lili de favoritas'), findsOneWidget);
      await t.tap(find.byKey(const ValueKey('abrir-vierordt/')));
      await t.pumpAndSettle();
      expect(abiertas, isEmpty);
    });
    testWidgets('$donde, con token: VideoScope abre lo suyo', (t) async {
      final abiertas = await _montar(t, conToken: true, tamano: tamano);

      expect(find.text('VideoScope'), findsNothing);
      await _elegir(t, 'Tienda', tamano);
      final boton = find.byKey(const ValueKey('abrir-videoscope/'));
      await t.ensureVisible(boton);
      await t.tap(boton);
      await t.pumpAndSettle();
      expect(abiertas, ['https://videoscope.historiasclinicas.net/']);
    });
  }
}
