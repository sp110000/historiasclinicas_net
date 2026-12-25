// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Los caminos por donde se ponen al día los equipos: Google Drive, carpeta y
// conexión directa, con el controlador y las pantallas.
import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:historiasclinicas_net/app/tema.dart';
import 'package:historiasclinicas_net/core/consultorio/modelos/ficha_paciente.dart';
import 'package:historiasclinicas_net/core/consultorio/respaldo/automatico.dart';
import 'package:historiasclinicas_net/core/consultorio/sincronizacion/directo.dart';
import 'package:historiasclinicas_net/core/consultorio/sincronizacion/enlace.dart';
import 'package:historiasclinicas_net/core/consultorio/sincronizacion/equipos.dart';
import 'package:historiasclinicas_net/core/consultorio/sincronizacion/espacio_carpeta.dart';
import 'package:historiasclinicas_net/core/consultorio/sincronizacion/espacio_drive.dart';
import 'package:historiasclinicas_net/core/consultorio/sincronizacion/sincronizador.dart';
import 'package:historiasclinicas_net/core/storage/preferencias.dart';
import 'package:historiasclinicas_net/features/consultorio/equipos/cambios_por_revisar.dart';
import 'package:historiasclinicas_net/features/consultorio/equipos/equipos_provider.dart';
import 'package:historiasclinicas_net/features/consultorio/estado/consultorio_provider.dart';
import 'package:historiasclinicas_net/features/consultorio/estado/pacientes_provider.dart';
import 'package:historiasclinicas_net/features/consultorio/rutas_consultorio.dart';
import 'package:historiasclinicas_net/features/medico/medico_provider.dart';
import 'package:historiasclinicas_net/features/receta/estado/receta_controller.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../ejemplos.dart';
import 'ayudas_consultorio.dart';

/// Un Google de mentira: canje de la academia y Drive.
class GoogleFalso {
  final archivos = <String, (String, Uint8List)>{};
  var _id = 0;
  var canjes = 0;
  var caducados = <String>{};
  var sinInternet = false;
  var permisoQuitado = false;
  final _subidas = <String, (String?, String)>{};

  late final cliente = MockClient((p) async {
    if (sinInternet) throw http.ClientException('sin red');
    http.Response json(Object m, [int c = 200, Map<String, String>? h]) =>
        http.Response(jsonEncode(m), c, headers: {...?h});
    if (p.url.host == 'academia.historiasclinicas.net') {
      if (p.method == 'GET') return json({'cliente': 'id-publico'});
      if (permisoQuitado) return json({'error': 'reconectar'}, 401);
      canjes++;
      return json({
        'acceso': 'acceso$canjes',
        'segundos': 3600,
        'renovar': 'renovar',
        'permisos': permisoDrive,
      });
    }
    expect(p.url.host, 'www.googleapis.com');
    if (caducados.contains(p.headers['Authorization'])) {
      return http.Response('', 401);
    }
    final id = p.url.pathSegments.last;
    if (p.url.path.startsWith('/upload/')) {
      final nuevo = p.method == 'POST';
      if (p.url.queryParameters['uploadType'] == 'resumable') {
        final n = 's${++_id}';
        _subidas[n] = (
          nuevo ? null : id,
          '${(jsonDecode(p.body) as Map)['name']}',
        );
        return json({}, 200, {
          'location': 'https://www.googleapis.com/sesion/$n',
        });
      }
      // multipart: metadatos y contenido, entre los cortes.
      final corte = '--${p.headers['Content-Type']!.split('boundary=')[1]}';
      final texto = latin1.decode(p.bodyBytes);
      final partes = texto.split(corte);
      String cuerpo(String x) =>
          x.substring(x.indexOf('\r\n\r\n') + 4, x.length - 2);
      final bytes = Uint8List.fromList(latin1.encode(cuerpo(partes[2])));
      final meta = jsonDecode(cuerpo(partes[1])) as Map;
      if (nuevo) expect(meta['parents'], ['appDataFolder']);
      return _guardar(nuevo ? null : id, '${meta['name']}', bytes);
    }
    if (p.url.path.startsWith('/sesion/')) {
      final (previo, nombre) = _subidas.remove(id)!;
      return _guardar(previo, nombre, p.bodyBytes);
    }
    if (p.method == 'DELETE') {
      archivos.remove(id);
      return http.Response('', 204);
    }
    if (p.url.queryParameters['alt'] == 'media') {
      final a = archivos[id];
      return a == null
          ? http.Response('', 404)
          : http.Response.bytes(a.$2, 200);
    }
    expect(p.url.queryParameters['spaces'], 'appDataFolder');
    // De a dos por página.
    final todos = archivos.entries.toList();
    final desde = int.parse(p.url.queryParameters['pageToken'] ?? '0');
    return json({
      'files': [
        for (final e in todos.skip(desde).take(2))
          {'id': e.key, 'name': e.value.$1},
      ],
      if (desde + 2 < todos.length) 'nextPageToken': '${desde + 2}',
    });
  });

  http.Response _guardar(String? id, String nombre, Uint8List b) {
    final clave = id ?? 'f${(++_id).toString().padLeft(5, '0')}';
    archivos[clave] = (id == null ? nombre : archivos[id]!.$1, b);
    return http.Response(jsonEncode({'id': clave}), 200);
  }
}

class VentanaFalsa implements VentanaGoogle {
  Uri? url;

  @override
  Future<String?> abrir(Uri url, String estado) async {
    this.url = url;
    expect(url.queryParameters['state'], estado);
    return 'codigo';
  }

  @override
  void cancelar() {}
}

class CarpetaFalsa implements CarpetaRespaldo {
  CarpetaFalsa(this.archivos, {this.elegida});

  final Map<String, Uint8List> archivos;
  String? elegida;
  var permisoActual = PermisoCarpeta.concedido;

  @override
  bool get disponible => true;
  @override
  bool get puedeCompartir => false;
  @override
  Future<String?> elegir() async => elegida = 'Consultorio';
  @override
  Future<String?> nombre() async => elegida;
  @override
  Future<PermisoCarpeta> permiso() async => permisoActual;
  @override
  Future<PermisoCarpeta> pedirPermiso() async =>
      permisoActual = PermisoCarpeta.concedido;
  @override
  Future<void> olvidar() async => elegida = null;
  @override
  Future<String> escribir(String nombre, List<int> bytes) async {
    archivos[nombre] = Uint8List.fromList(bytes);
    return sha256.convert(bytes).toString();
  }

  @override
  Future<List<String>> listar(String prefijo) async => archivos.keys.toList();
  @override
  Future<void> borrar(String nombre) async => archivos.remove(nombre);
  @override
  Future<Uint8List?> leer(String nombre) async => archivos[nombre];
  @override
  Future<bool> compartir(String nombre, List<int> bytes) async => false;
}

/// Dos extremos unidos en memoria.
class CanalFalso implements CanalDirecto {
  final _llega = StreamController<Uint8List>();
  late final _cola = StreamIterator(_llega.stream);
  late CanalFalso otro;
  var bytes = <int>[];

  static (CanalFalso, CanalFalso) par() {
    final (a, b) = (CanalFalso(), CanalFalso());
    a.otro = b;
    b.otro = a;
    return (a, b);
  }

  @override
  Future<void> enviar(Uint8List m) async {
    bytes.addAll(m);
    otro._llega.add(Uint8List.fromList(m));
  }

  @override
  Future<Uint8List> recibir() async =>
      await _cola.moveNext() ? _cola.current : throw StateError('cerrado');
  @override
  Future<void> vaciar() async {}
}

FichaPaciente ficha(String doc, String nombre) => FichaPaciente(
  id: '',
  clave: '',
  creado: DateTime(2026),
  actualizado: DateTime(2026),
  tipoDocumento: 'CC',
  numeroDocumento: doc,
  nombres: nombre,
  primerApellido: 'Prueba',
);

List<String> nombres(BancoConsultorio b) =>
    [for (final f in b.servicio.indice.fichasActivas) f.nombres]..sort();

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<BancoConsultorio> conPaciente(String doc, String nombre) async {
    final b = BancoConsultorio();
    await b.servicio.crear(fraseDePrueba);
    await b.servicio.indice.crearFicha(ficha(doc, nombre));
    return b;
  }

  group('Google Drive', () {
    late GoogleFalso g;
    late CuentaGoogle cuenta;
    setUp(() {
      g = GoogleFalso();
      cuenta = CuentaGoogle(cliente: g.cliente)..renovar = 'renovar';
    });

    test('lee, escribe, reemplaza y borra; pequeño y grande', () async {
      final e = EspacioDrive(cuenta);
      await e.listar();
      final grande = Uint8List(6 * 1024 * 1024)..[9] = 200;
      await e.escribir('consultorio.json', Uint8List.fromList([1, 13, 10, 2]));
      await e.escribir('a.hcsinc', grande);
      await e.escribir('b.hcsinc', Uint8List.fromList([4]));
      await e.escribir('b.hcsinc', Uint8List.fromList([5]));
      final f = EspacioDrive(cuenta);
      expect(await f.listar(), ['consultorio.json', 'a.hcsinc', 'b.hcsinc']);
      expect(await f.leer('consultorio.json'), [1, 13, 10, 2]);
      expect(await f.leer('a.hcsinc'), grande);
      expect(await f.leer('b.hcsinc'), [5]);
      await f.borrar('a.hcsinc');
      expect(await f.leer('a.hcsinc'), isNull);
      expect(g.archivos, hasLength(2));
    });

    test('acceso caducado: renueva solo; permiso quitado: lo dice', () async {
      final e = EspacioDrive(cuenta);
      await e.listar();
      g.caducados.add('Bearer acceso1');
      await e.listar();
      expect(g.canjes, 2);
      g
        ..caducados.add('Bearer acceso2')
        ..permisoQuitado = true;
      await expectLater(e.listar(), throwsA(isA<PermisoDriveVencido>()));
    });

    test('dos equipos por el mismo Drive', () async {
      final a = await conPaciente('1', 'Ana');
      await a.servicio.sincronizar(EspacioDrive(cuenta), nombreEquipo: 'A');
      final b = BancoConsultorio();
      final e = EspacioDrive(cuenta);
      await e.listar();
      await b.servicio.unirse(
        (await e.leer(nombreConsultorio))!,
        fraseDePrueba,
      );
      await b.servicio.sincronizar(e, nombreEquipo: 'B');
      expect(nombres(b), ['Ana']);
      for (final x in g.archivos.values) {
        expect(contieneTexto(x.$2, 'Ana'), isFalse);
      }
    });

    test('si cambia la frase, un equipo nuevo entra con la nueva', () async {
      final a = await conPaciente('1', 'Ana');
      await a.servicio.sincronizar(EspacioDrive(cuenta), nombreEquipo: 'A');
      const nueva = 'otra frase larga de cuatro palabras';
      await a.servicio.cambiarFrase(fraseDePrueba, nueva);
      await a.servicio.sincronizar(EspacioDrive(cuenta), nombreEquipo: 'A');
      final e = EspacioDrive(cuenta);
      await e.listar();
      final b = BancoConsultorio();
      await b.servicio.unirse((await e.leer(nombreConsultorio))!, nueva);
    });

    test('PKCE: el reto es la huella del verificador', () {
      final p = PedidoGoogle('id');
      final q = p.url.queryParameters;
      expect(p.verificador, matches(RegExp(r'^[A-Za-z0-9_-]{64}$')));
      expect(
        q['code_challenge'],
        base64Url
            .encode(sha256.convert(ascii.encode(p.verificador)).bytes)
            .replaceAll('=', ''),
      );
      expect('${p.url}', isNot(contains(p.verificador)));
      expect(q['scope'], permisoDrive);
      expect(PedidoGoogle('id').estado, isNot(p.estado));
    });
  });

  group('conexión directa', () {
    Future<void> nunca(Uint8List _) async => fail('no es nuevo');

    test('equipo nuevo: recibe la llave, pide la frase y trae todo', () async {
      final a = await conPaciente('1', 'Ana');
      final b = BancoConsultorio();
      final (x, y) = CanalFalso.par();
      final r = await Future.wait([
        conversar(x, a.servicio, nombreEquipo: 'A', entrar: nunca),
        conversar(
          y,
          b.servicio,
          nombreEquipo: 'B',
          entrar: (c) => b.servicio.unirse(c, fraseDePrueba),
        ),
      ]);
      expect(nombres(b), ['Ana']);
      expect(r[1].recibidos, greaterThan(0));
      expect(contieneTexto(x.bytes, 'Ana'), isFalse);
    });

    test('dos con cambios: quedan iguales; otra vez no manda nada', () async {
      final a = await conPaciente('1', 'Ana');
      final b = BancoConsultorio();
      Future<List<ResultadoSincronizacion>> conectar() {
        final (x, y) = CanalFalso.par();
        return Future.wait([
          conversar(x, a.servicio, nombreEquipo: 'A', entrar: nunca),
          conversar(
            y,
            b.servicio,
            nombreEquipo: 'B',
            entrar: (c) => b.servicio.unirse(c, fraseDePrueba),
          ),
        ]);
      }

      await conectar();
      await a.servicio.indice.crearFicha(ficha('2', 'Beto'));
      await b.servicio.indice.crearFicha(ficha('3', 'Carla'));
      await conectar();
      expect(nombres(a), ['Ana', 'Beto', 'Carla']);
      expect(nombres(b), nombres(a));
      await conectar();
      expect((await conectar()).map((r) => r.recibidos), [0, 0]);
    });

    test('ninguno tiene consultorio, otro consultorio o se cancela', () async {
      Future<List<Object?>> probar(
        BancoConsultorio a,
        BancoConsultorio b,
        Future<void> Function(Uint8List) entrar,
      ) async {
        final (x, y) = CanalFalso.par();
        Future<Object?> f(CanalFalso c, BancoConsultorio s) => conversar(
          c,
          s.servicio,
          nombreEquipo: 'X',
          entrar: entrar,
        ).then<Object?>((_) => null, onError: (Object e) => e);
        return Future.wait([f(x, a), f(y, b)]);
      }

      expect(
        await probar(BancoConsultorio(), BancoConsultorio(), nunca),
        everyElement(isNotNull),
      );
      final a = await conPaciente('1', 'Ana');
      final otro = await conPaciente('2', 'Beto');
      expect(await probar(a, otro, nunca), everyElement(isNotNull));
      expect(nombres(a), ['Ana']);
      final r = await probar(
        a,
        BancoConsultorio(),
        (_) async => throw const Cancelado(),
      );
      expect('${r[0]}', 'Se canceló en el otro equipo.');
      expect(r[1], isA<Cancelado>());
    });
  });

  group('controlador', () {
    final contenedores = <ProviderContainer>[];
    tearDown(() {
      for (final c in contenedores) {
        c.dispose();
      }
      contenedores.clear();
    });

    /// Un navegador. SharedPreferences es global en las pruebas: cada
    /// equipo tiene las suyas porque se crean con valores propios.
    Future<ProviderContainer> navegador(
      BancoConsultorio b,
      Map<String, Uint8List> archivos, {
      GoogleFalso? google,
      Map<String, Object> prefs = const {},
      String? elegida,
    }) async {
      SharedPreferences.setMockInitialValues(prefs);
      final c = ProviderContainer(
        overrides: [
          servicioConsultorioProvider.overrideWithValue(b.servicio),
          preferenciasProvider.overrideWithValue(
            await SharedPreferences.getInstance(),
          ),
          carpetaEquiposProvider.overrideWithValue(
            CarpetaFalsa(archivos, elegida: elegida),
          ),
          cuentaGoogleProvider.overrideWithValue(
            CuentaGoogle(cliente: (google ?? GoogleFalso()).cliente),
          ),
          ventanaGoogleProvider.overrideWithValue(VentanaFalsa()),
        ],
      );
      contenedores.add(c);
      c.listen(sincronizacionProvider, (_, _) {});
      return c;
    }

    ControladorSincronizacion ctrl(ProviderContainer c) =>
        c.read(sincronizacionProvider.notifier);

    Future<void> hasta(bool Function() f) async {
      for (var i = 0; i < 400 && !f(); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 5));
      }
      expect(f(), isTrue);
    }

    test('perfil del médico y numeración de recetas en el nuevo', () async {
      final carpeta = <String, Uint8List>{};
      final a = await conPaciente('1', 'Ana');
      final ca = await navegador(a, carpeta);
      ca
          .read(medicoProvider.notifier)
          .actualizar((m) => m.copyWith(nombre: 'Dra. Prueba'));
      await ca.read(recetaStoreProvider).cambiarTitulo('Fórmula médica');
      await hasta(() => ca.read(consultorioProvider).desbloqueado);
      await ctrl(ca).elegirCarpeta();
      expect(ca.read(sincronizacionProvider).error, isNull);
      expect(carpeta, contains(nombreConsultorio));

      final b = BancoConsultorio(ahora: DateTime(2026, 11, 21, 12));
      final cb = await navegador(b, carpeta, prefs: {Claves.pais: 'ES'});
      await ctrl(cb).elegirCarpeta();
      final bytes = await ctrl(cb).consultorioDe(drive: false);
      await ctrl(cb).unirse(bytes!, fraseDePrueba);
      await hasta(() => cb.read(sincronizacionProvider).ultima != null);
      expect(cb.read(sincronizacionProvider).error, isNull);
      expect(nombres(b), ['Ana']);
      expect(cb.read(medicoProvider).nombre, 'Dra. Prueba');
      expect(cb.read(opcionesRecetaProvider).titulo, 'Fórmula médica');
      expect(
        cb.read(opcionesRecetaProvider).proximoNumero,
        matches(RegExp(r'^R-[A-Z]{2}000001$')),
      );
      expect(ca.read(opcionesRecetaProvider).proximoNumero, 'R-000001');

      // Cambia en el nuevo y vuelve al primero.
      cb
          .read(medicoProvider.notifier)
          .actualizar((m) => m.copyWith(nombre: 'Dra. Nueva'));
      await ctrl(cb).sincronizar();
      await ctrl(ca).sincronizar();
      expect(ca.read(medicoProvider).nombre, 'Dra. Nueva');
    });

    test('con algo abierto en pantalla no entra nada; después sí', () async {
      final carpeta = <String, Uint8List>{};
      final a = await conPaciente('1', 'Ana');
      await a.servicio.sincronizar(
        EspacioCarpeta(CarpetaFalsa(carpeta), 'x'),
        nombreEquipo: 'A',
      );
      final b = BancoConsultorio(ahora: DateTime(2026, 11, 21, 12));
      final cb = await navegador(b, carpeta);
      await ctrl(cb).elegirCarpeta();
      await ctrl(cb).unirse(carpeta[nombreConsultorio]!, fraseDePrueba);
      await hasta(() => cb.read(sincronizacionProvider).ultima != null);
      await a.servicio.indice.crearFicha(ficha('2', 'Beto'));
      await a.servicio.sincronizar(
        EspacioCarpeta(CarpetaFalsa(carpeta), 'x'),
        nombreEquipo: 'A',
      );
      ctrl(cb).esMomentoSeguro = () => false;
      await ctrl(cb).sincronizar();
      expect(nombres(b), ['Ana']);
      expect(cb.read(sincronizacionProvider).faltanPorUnir, isTrue);
      ctrl(cb).esMomentoSeguro = () => true;
      ctrl(cb).alNavegar();
      await hasta(() => !cb.read(sincronizacionProvider).faltanPorUnir);
      expect(nombres(b), ['Ana', 'Beto']);
      expect(cb.read(sincronizacionProvider).uniendo, isFalse);
    });

    test('Drive: queda conectado al bloquear y abrir; sin internet '
        'espera; al bloquear publica', () async {
      final g = GoogleFalso();
      final a = await conPaciente('1', 'Ana');
      final c = await navegador(a, {}, google: g);
      await hasta(() => c.read(consultorioProvider).desbloqueado);
      expect(await ctrl(c).conectarDrive('id-publico'), isTrue);
      expect(c.read(sincronizacionProvider).drive, isTrue);
      final antes = g.archivos.length;
      expect(antes, greaterThan(1));
      g.sinInternet = true;
      await ctrl(c).sincronizar();
      expect(c.read(sincronizacionProvider).sinInternet, isTrue);
      expect(c.read(sincronizacionProvider).error, isNull);
      g.sinInternet = false;
      await a.servicio.indice.crearFicha(ficha('2', 'Beto'));
      await c.read(consultorioProvider.notifier).bloquear();
      expect(g.archivos.length, greaterThan(antes));
      expect(c.read(cuentaGoogleProvider).conectada, isFalse);
      expect(contieneTexto(a.todosLosBytes, 'renovar'), isFalse);
      await c.read(consultorioProvider.notifier).desbloquear(fraseDePrueba);
      await hasta(() => c.read(cuentaGoogleProvider).conectada);
      g
        ..permisoQuitado = true
        ..caducados.addAll([for (var i = 0; i < 9; i++) 'Bearer acceso$i']);
      await hasta(() => !c.read(sincronizacionProvider).trabajando);
      await ctrl(c).sincronizar();
      expect(c.read(sincronizacionProvider).reconectarDrive, isTrue);
    });

    test('un equipo quitado deja de sincronizar y lo dice', () async {
      final carpeta = <String, Uint8List>{};
      final a = await conPaciente('1', 'Ana');
      final e = EspacioCarpeta(CarpetaFalsa(carpeta), 'x');
      await a.servicio.sincronizar(e, nombreEquipo: 'A');
      final b = BancoConsultorio(ahora: DateTime(2026, 11, 21, 12));
      final cb = await navegador(b, carpeta);
      await ctrl(cb).elegirCarpeta();
      await ctrl(cb).unirse(carpeta[nombreConsultorio]!, fraseDePrueba);
      await hasta(() => cb.read(sincronizacionProvider).ultima != null);
      await a.servicio.sincronizar(e, nombreEquipo: 'A');
      final suyo = (await a.servicio.equipos()).firstWhere(
        (x) => x.id == b.servicio.idEquipo,
      );
      await a.servicio.guardarEquipo(suyo.copyWith(retirado: true));
      await a.servicio.sincronizar(e, nombreEquipo: 'A');
      await ctrl(cb).sincronizar();
      final s = cb.read(sincronizacionProvider);
      expect(s.activa, isFalse);
      expect(s.error, '${const EquipoRetirado()}');
      expect(nombres(b), ['Ana']);
    });
  });

  test('diferencias legibles entre dos versiones', () {
    expect(
      diferencias(
        {'primerApellido': 'Ruiz', 'actualizado': '1', 'igual': 1},
        {'primerApellido': 'Ruíz', 'actualizado': '2', 'igual': 1, 'eps': 'X'},
      ),
      [('Primer apellido', 'Ruiz', 'Ruíz'), ('Eps', '(vacío)', 'X')],
    );
  });

  group('pantallas', () {
    Future<(ProviderContainer, GoRouter)> montar(
      WidgetTester t,
      BancoConsultorio b, {
      Size tamano = const Size(1440, 1000),
    }) async {
      t.view
        ..physicalSize = tamano
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      SharedPreferences.setMockInitialValues({Claves.pais: 'CO'});
      final prefs = await SharedPreferences.getInstance();
      final c = ProviderContainer(
        overrides: [
          preferenciasProvider.overrideWithValue(prefs),
          rasterizadorProvider.overrideWithValue(rasterizadorDePrueba),
          servicioConsultorioProvider.overrideWithValue(b.servicio),
          carpetaEquiposProvider.overrideWithValue(CarpetaFalsa({})),
          cuentaGoogleProvider.overrideWithValue(
            CuentaGoogle(cliente: GoogleFalso().cliente),
          ),
        ],
      );
      addTearDown(c.dispose);
      final router = crearRouterConsultorio(ubicacionInicial: '/ajustes');
      addTearDown(router.dispose);
      await t.pumpWidget(
        UncontrolledProviderScope(
          container: c,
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
      return (c, router);
    }

    for (final ancho in [1440.0, 320.0]) {
      testWidgets('Mis equipos y cambios por revisar a $ancho', (t) async {
        final a = await t.runAsync(() => conPaciente('1', 'Ana'));
        final f = a!.servicio.indice.fichasActivas.single;
        await t.runAsync(() async {
          await a.servicio.guardarEquipo(
            EquipoConsultorio(
              id: 'otro',
              nombre: 'Tableta Android',
              serie: 'KT',
              creado: DateTime(2026, 11, 20),
              visto: DateTime(2026, 11, 20),
            ),
          );
          await a.servicio.repositorio.guardar('porRevisar', 'x', {
            'clave': 'pacientes/${f.id}',
            'otra': {...f.aMapa(), 'telefono': '3001112233'},
            'fecha': '2026-11-21T10:00:00Z',
          });
        });
        final (c, _) = await montar(t, a, tamano: Size(ancho, 1000));
        c.read(versionIndiceProvider.notifier).cambio();
        await t.pumpAndSettle();
        expect(t.takeException(), isNull);
        expect(find.text('Un dato quedó distinto en dos equipos'), findsOne);
        expect(find.text('Tableta Android'), findsOneWidget);
        expect(find.text('Conectar Google Drive'), findsOneWidget);
        await t.tap(find.text('Revisar'));
        await t.pumpAndSettle();
        expect(find.text('La otra: 3001112233'), findsOneWidget);
        await t.ensureVisible(find.text('Usar la otra'));
        await t.tap(find.text('Usar la otra'));
        // La cola del repositorio nació fuera del reloj de la prueba.
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 50)),
        );
        await t.pumpAndSettle();
        expect(find.text('Todo está revisado.'), findsOneWidget);
        expect(a.servicio.indice.fichasActivas.single.telefono, '3001112233');
        expect(t.takeException(), isNull);
      });
    }

    testWidgets('solo entra lo de otros con una lista a la vista y sin '
        'diálogos', (t) async {
      final a = await t.runAsync(() => conPaciente('1', 'Ana'));
      final (c, router) = await montar(t, a!);
      bool seguro() =>
          c.read(sincronizacionProvider.notifier).esMomentoSeguro();
      expect(seguro(), isTrue);
      final id = a.servicio.indice.fichasActivas.single.id;
      router.go('/pacientes/$id');
      await t.pumpAndSettle();
      expect(seguro(), isFalse);
      router.go('/pacientes');
      await t.pumpAndSettle();
      expect(seguro(), isTrue);
      unawaited(
        showDialog<void>(
          context: router.routerDelegate.navigatorKey.currentContext!,
          builder: (_) => const AlertDialog(),
        ),
      );
      await t.pumpAndSettle();
      expect(seguro(), isFalse);
      router.go('/');
      await t.pumpAndSettle();
      expect(seguro(), isFalse);
    });
  });
}
