// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Token de acceso (docs/ACCESO.md): verificación sin conexión, compra en
// la academia, regreso, ayuda y a quién no se le pide.
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/app/tema.dart';
import 'package:historiasclinicas_net/core/consultorio/acceso/token_acceso.dart';
import 'package:historiasclinicas_net/core/storage/preferencias.dart';
import 'package:historiasclinicas_net/features/consultorio/acceso/acceso_provider.dart';
import 'package:historiasclinicas_net/features/consultorio/estado/consultorio_provider.dart';
import 'package:historiasclinicas_net/features/consultorio/rutas_consultorio.dart';
import 'package:historiasclinicas_net/features/historia/historia_page.dart';
import 'package:historiasclinicas_net/features/receta/estado/receta_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ejemplos.dart';
import 'ayudas_consultorio.dart';

// Firmado con WebCrypto, como web/emitir.js, con la llave de prueba.
const _equipo = '0123456789abcdef';
const _publica =
    '03713308e6b3e32bfd7338c28252d13d7f05be3fb57519451584177d85e9cd2c';
const _token =
    'a3c511602008ffa848295bbf81342d8154cf1eb927122ebc20305882735f493c'
    '646b262d80d74db8e00954c1cf4445935c3b8cae074b7d0b7667509e3579dd0a';
const _config = ConfigAcceso(whatsapp: '573000000000', clavePublica: _publica);

class _Banco {
  final consultorio = BancoConsultorio();
  final pagos = <String>[];
  final mensajes = <String>[];
  late SharedPreferences prefs;

  Future<void> montar(
    WidgetTester t, {
    Map<String, Object> guardado = const {},
    ConfigAcceso? config = _config,
    String ruta = '/inicio',
    Size tamano = const Size(1440, 1000),
    String? deRegreso,
    bool conexion = true,
  }) async {
    t.view
      ..physicalSize = tamano
      ..devicePixelRatio = 1;
    addTearDown(t.view.reset);
    SharedPreferences.setMockInitialValues({
      Claves.pais: 'CO',
      Claves.accesoEquipo: _equipo,
      ...guardado,
    });
    prefs = await SharedPreferences.getInstance();
    final router = crearRouterConsultorio(ubicacionInicial: ruta);
    addTearDown(router.dispose);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          preferenciasProvider.overrideWithValue(prefs),
          rasterizadorProvider.overrideWithValue(rasterizadorDePrueba),
          servicioConsultorioProvider.overrideWithValue(consultorio.servicio),
          configAccesoProvider.overrideWithValue(config),
          irAlPagoProvider.overrideWithValue(pagos.add),
          abrirWhatsAppProvider.overrideWithValue(mensajes.add),
          tokenDeRegresoProvider.overrideWithValue(deRegreso),
          hayConexionProvider.overrideWithValue(() => conexion),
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
  }
}

final _pantalla = find.text('Acceso con token');
Finder _campo(String e) =>
    find.ancestor(of: find.text(e), matching: find.byType(TextField));

Future<void> _pulsar(WidgetTester t, String texto) async {
  await t.ensureVisible(find.text(texto));
  await t.tap(find.text(texto));
  await t.pumpAndSettle();
}

void main() {
  test(
    'el token solo vale en su equipo y con la clave de quien vende',
    () async {
      Future<bool> vale(
        String token, {
        String equipo = _equipo,
        String? clave,
      }) => tokenValido(token, equipo: equipo, clavePublica: clave ?? _publica);
      expect(await vale(_token), isTrue);
      expect(await vale(_token, equipo: 'f' * 16), isFalse);
      expect(await vale(_token, clave: 'a' * 64), isFalse);
      expect(await vale(_token, clave: '${'a' * 64},$_publica'), isTrue);
      expect(await vale('0' * 128), isFalse);
      expect(await vale('zz'), isFalse);
    },
  );

  test('el token se encuentra dentro del mensaje pegado', () {
    expect(extraerToken('Tu token:\n\n$_token\n'), _token);
    expect(extraerToken(_token.toUpperCase()), _token);
    expect(extraerToken('${_token}a'), isNull);
    expect(extraerToken('123456'), isNull);
  });

  test('sin clave pública válida no se pide token; WhatsApp es opcional', () {
    expect(ConfigAcceso.desde(clave: ''), isNull);
    expect(ConfigAcceso.desde(clave: 'xyz'), isNull);
    final c = ConfigAcceso.desde(
      clave: _publica,
      whatsapp: '+57 300 000 0000',
    )!;
    expect(c.whatsapp, '573000000000');
    expect(c.compra, 'https://academia.historiasclinicas.net/token');
    expect(ConfigAcceso.desde(clave: _publica)!.whatsapp, isNull);
  });

  testWidgets('comprar, traer el token, pedir ayuda e ingresar', (t) async {
    final b = _Banco();
    await b.montar(t);
    expect(_pantalla, findsOneWidget);
    // Descargas y Ajustes salen difuminados y con candado, y no se abren
    // (menu_publico_test.dart).
    expect(find.text('Ajustes'), findsOneWidget);

    await _pulsar(t, 'Comprar token');
    expect(
      find.textContaining('Escribe un celular de 10 dígitos.'),
      findsOneWidget,
    );
    expect(find.text('El token activa este navegador.'), findsOneWidget);
    expect(b.pagos, isEmpty);

    await t.enterText(_campo('Tu número de WhatsApp'), '+573001234567');
    await _pulsar(t, 'Comprar token');
    expect(find.text('300 123 4567'), findsOneWidget);
    const compra = 'https://academia.historiasclinicas.net/token';
    expect(b.pagos, ['$compra?equipo=$_equipo#c=3001234567']);
    await _pulsar(t, 'Ya pagué: traer mi token');
    expect(b.pagos.last, '$compra/resultado?equipo=$_equipo');

    await _pulsar(t, 'Ayuda');
    final u = Uri.parse(b.mensajes.single);
    expect('${u.host}${u.path}', 'wa.me/573000000000');
    expect(
      u.queryParameters['text'],
      endsWith('Celular: 3001234567\nEquipo: $_equipo'),
    );

    await t.enterText(_campo('Token de un solo uso'), '0' * 128);
    await _pulsar(t, 'Ingresar');
    expect(find.textContaining('no es para este equipo'), findsOneWidget);
    await t.enterText(_campo('Token de un solo uso'), 'Tu token: $_token');
    await _pulsar(t, 'Ingresar');
    expect(_pantalla, findsNothing);
    expect(find.text('Crea tu frase de acceso'), findsOneWidget);
    expect(b.prefs.getString(Claves.accesoToken), _token);
  });

  testWidgets('celular de otro país y precio para una clínica', (t) async {
    final b = _Banco();
    await b.montar(t);
    await t.enterText(_campo('Tu número de WhatsApp'), '+52 55 1234 5678');
    await t.pump();
    expect(find.text('+57'), findsNothing);
    await _pulsar(t, 'Comprar token');
    expect(b.pagos.single, endsWith('#c=+525512345678'));
    await _pulsar(t, 'Varios computadores');
    expect(find.textContaining('salarios mínimos legales'), findsOneWidget);
    await _pulsar(t, 'Cerrar');
    await _pulsar(t, 'Ya tengo token en otro equipo');
    expect(find.text('No necesitas pagar otro token.'), findsOneWidget);
    expect(find.text('Los equipos no se actualizan entre sí'), findsOneWidget);
    expect(find.text('Elegir el respaldo'), findsOneWidget);
  });

  testWidgets('al volver de la compra se activa sola, y queda guardado', (
    t,
  ) async {
    final b = _Banco();
    await b.montar(t, deRegreso: _token, conexion: false);
    expect(_pantalla, findsNothing);
    expect(b.prefs.getString(Claves.accesoToken), _token);
    await t.pumpWidget(const SizedBox());
    // El enlace abierto en otro navegador: lo explica y no entra.
    await _Banco().montar(
      t,
      deRegreso: _token,
      guardado: {Claves.accesoEquipo: 'f' * 16},
    );
    expect(find.textContaining('no es para este equipo'), findsOneWidget);
  });

  testWidgets('sin internet no sale de la app al comprar', (t) async {
    final b = _Banco();
    await b.montar(
      t,
      conexion: false,
      guardado: {Claves.accesoCelular: '3001234567'},
    );
    await _pulsar(t, 'Comprar token');
    expect(find.textContaining('Sin internet'), findsOneWidget);
    await _pulsar(t, 'Ya pagué: traer mi token');
    expect(b.pagos, isEmpty);
  });

  testWidgets('sin token no se llega a la historia ni al menú', (t) async {
    final b = _Banco();
    await b.montar(t, ruta: '/');
    expect(_pantalla, findsOneWidget);
    expect(find.byType(HistoriaPage), findsNothing);
    await t.tap(find.text('Pacientes'));
    await t.pumpAndSettle();
    expect(find.textContaining('Ingresa con tu token'), findsOneWidget);
    expect(_pantalla, findsOneWidget);
  });

  testWidgets(
    'con el token guardado entra directo; copiado de otro equipo, no',
    (t) async {
      await _Banco().montar(t, guardado: {Claves.accesoToken: _token});
      expect(_pantalla, findsNothing);
      await t.pumpWidget(const SizedBox());
      await _Banco().montar(
        t,
        guardado: {Claves.accesoToken: _token, Claves.accesoEquipo: 'f' * 16},
      );
      expect(_pantalla, findsOneWidget);
    },
  );

  testWidgets('todos necesitan token, salvo un consultorio ya creado', (
    t,
  ) async {
    // Quien solo usaba la historia también lo necesita; su borrador se queda.
    final c = _Banco();
    await c.montar(t, ruta: '/', guardado: {Claves.borrador: '{}'});
    expect(_pantalla, findsOneWidget);
    expect(find.byType(HistoriaPage), findsNothing);
    expect(c.prefs.getString(Claves.borrador), '{}');
    await _pulsar(t, 'Código de este equipo');
    expect(find.text('Equipo: $_equipo'), findsOneWidget);
    await t.pumpWidget(const SizedBox());
    // Historias de pacientes ya guardadas: se abren con su frase.
    final b = _Banco();
    await b.consultorio.servicio.crear(fraseDePrueba);
    await b.consultorio.servicio.bloquear();
    await b.montar(t);
    expect(find.text('El consultorio está bloqueado'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('sin configurar la venta, la app es la de siempre', (t) async {
    await _Banco().montar(t, config: null);
    expect(_pantalla, findsNothing);
    expect(find.text('Crea tu frase de acceso'), findsOneWidget);
  });

  testWidgets('cabe en 320 px, también con el menú abierto', (t) async {
    await _Banco().montar(t, tamano: const Size(320, 640));
    expect(_pantalla, findsOneWidget);
    await t.tap(find.byTooltip('Menú del consultorio'));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
