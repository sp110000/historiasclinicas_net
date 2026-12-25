// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
// Respaldo automático a carpeta: reglas (nombres, cuándo toca, qué se
// borra) y el controlador con una carpeta falsa en memoria.
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:historiasclinicas_net/core/consultorio/respaldo/automatico.dart';
import 'package:historiasclinicas_net/core/storage/preferencias.dart';
import 'package:historiasclinicas_net/features/consultorio/estado/consultorio_provider.dart';
import 'package:historiasclinicas_net/features/consultorio/respaldo/respaldo_automatico_provider.dart';

import 'ayudas_consultorio.dart';

class _CarpetaFalsa implements CarpetaRespaldo {
  _CarpetaFalsa({this.disponible = true});

  @override
  final bool disponible;
  final archivos = <String, List<int>>{};
  String? elegida;
  var permisoActual = PermisoCarpeta.concedido;
  var corromper = false;

  /// Llamadas al navegador; en los equipos sin carpeta debe quedarse en 0.
  var llamadas = 0;

  @override
  bool get puedeCompartir => false;
  @override
  Future<String?> elegir() async => elegida = 'Google Drive';
  @override
  Future<String?> nombre() async {
    llamadas++;
    return elegida;
  }

  @override
  Future<PermisoCarpeta> permiso() async {
    llamadas++;
    return elegida == null ? PermisoCarpeta.sinCarpeta : permisoActual;
  }

  @override
  Future<PermisoCarpeta> pedirPermiso() async =>
      permisoActual = PermisoCarpeta.concedido;
  @override
  Future<void> olvidar() async => elegida = null;
  @override
  Future<String> escribir(String nombre, List<int> bytes) async {
    if (permisoActual != PermisoCarpeta.concedido) throw StateError('PERMISO');
    archivos[nombre] = corromper ? [...bytes, 0] : bytes;
    return sha256.convert(archivos[nombre]!).toString();
  }

  @override
  Future<List<String>> listar(String prefijo) async {
    llamadas++;
    return archivos.keys.where((n) => n.startsWith(prefijo)).toList();
  }

  @override
  Future<void> borrar(String nombre) async => archivos.remove(nombre);
  @override
  Future<Uint8List?> leer(String nombre) async {
    final b = archivos[nombre];
    return b == null ? null : Uint8List.fromList(b);
  }

  @override
  Future<bool> compartir(String nombre, List<int> bytes) async => false;
}

void main() {
  group('reglas', () {
    test('nombre con fecha y hora, y se lee de vuelta', () {
      final f = DateTime(2026, 12, 2, 9, 5);
      final n = nombreRespaldoAutomatico(f);
      expect(n, 'Respaldo_consultorio_auto_2026-12-02_0905.hcrespaldo');
      expect(fechaDeRespaldoAutomatico(n), f);
      expect(fechaDeRespaldoAutomatico('otro.hcrespaldo'), isNull);
    });

    test('cuándo toca', () {
      final ahora = DateTime(2026, 12, 2, 12);
      expect(debeRespaldar(null, ahora, intervaloRespaldoAutomatico), isTrue);
      expect(
        debeRespaldar(
          ahora.subtract(const Duration(hours: 3)),
          ahora,
          intervaloRespaldoAutomatico,
        ),
        isFalse,
      );
      expect(
        debeRespaldar(
          ahora.subtract(const Duration(hours: 4)),
          ahora,
          intervaloRespaldoAutomatico,
        ),
        isTrue,
      );
    });

    test('conserva los 30 más nuevos y nunca toca otros archivos', () {
      final nombres = [
        for (var d = 1; d <= 32; d++)
          nombreRespaldoAutomatico(DateTime(2026, 11, d > 30 ? 30 : d, d)),
        'Respaldo_consultorio_2026-01-01.hcrespaldo',
        'mis_fotos.zip',
      ];
      final sobran = respaldosQueSobran(nombres);
      expect(sobran, hasLength(2));
      expect(sobran, everyElement(startsWith(prefijoAutomatico)));
      expect(sobran.first, contains('2026-11-01'));
      expect(respaldosQueSobran(nombres.take(5)), isEmpty);
    });
  });

  group('controlador', () {
    late BancoConsultorio banco;
    late _CarpetaFalsa carpeta;
    late ProviderContainer c;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      banco = BancoConsultorio();
      carpeta = _CarpetaFalsa();
      c = ProviderContainer(
        overrides: [
          servicioConsultorioProvider.overrideWithValue(banco.servicio),
          carpetaRespaldoProvider.overrideWithValue(carpeta),
          preferenciasProvider.overrideWithValue(prefs),
        ],
      );
      c.read(respaldoAutomaticoProvider);
      await c.read(consultorioProvider.notifier).crear(fraseDePrueba);
    });
    tearDown(() => c.dispose());

    ControladorRespaldoAutomatico ctrl() =>
        c.read(respaldoAutomaticoProvider.notifier);

    test('al elegir carpeta respalda enseguida y verificado', () async {
      expect(await ctrl().elegirCarpeta(), isTrue);
      final e = c.read(respaldoAutomaticoProvider);
      expect(e.activo, isTrue);
      expect(e.error, isNull);
      expect(carpeta.archivos.keys.single, startsWith(prefijoAutomatico));
      // Es un respaldo de verdad: otro equipo lo abre con la frase.
      final v = await BancoConsultorio().servicio.verificar(
        carpeta.archivos.values.single as dynamic,
        fraseDePrueba,
      );
      expect(v.integro, isTrue);
    });

    test('solo cada 4 horas; al bloquear, si pasó media hora', () async {
      await ctrl().elegirCarpeta();
      banco.reloj.avanzar(const Duration(hours: 1));
      await ctrl().respaldarSiToca();
      expect(carpeta.archivos, hasLength(1));
      banco.reloj.avanzar(const Duration(hours: 3));
      await ctrl().respaldarSiToca();
      expect(carpeta.archivos, hasLength(2));
      banco.reloj.avanzar(const Duration(minutes: 40));
      await c.read(consultorioProvider.notifier).bloquear();
      expect(carpeta.archivos, hasLength(3));
      expect(c.read(consultorioProvider).desbloqueado, isFalse);
    });

    test('conserva solo los últimos 30', () async {
      await ctrl().elegirCarpeta();
      for (var i = 0; i < 32; i++) {
        banco.reloj.avanzar(const Duration(hours: 5));
        await ctrl().respaldarSiToca();
      }
      expect(carpeta.archivos, hasLength(respaldosConservados));
    });

    test('si lo releído no coincide, avisa', () async {
      carpeta.corromper = true;
      await ctrl().elegirCarpeta();
      expect(c.read(respaldoAutomaticoProvider).error, contains('no coincide'));
    });

    test('sin permiso queda en pausa y «Reanudar» lo retoma', () async {
      await ctrl().elegirCarpeta();
      carpeta.permisoActual = PermisoCarpeta.pendiente;
      banco.reloj.avanzar(const Duration(hours: 5));
      await ctrl().respaldarSiToca();
      expect(c.read(respaldoAutomaticoProvider).enPausa, isTrue);
      await ctrl().reanudar();
      expect(c.read(respaldoAutomaticoProvider).activo, isTrue);
      expect(carpeta.archivos, hasLength(2));
    });

    test('desactivar olvida la carpeta y el último respaldo', () async {
      await ctrl().elegirCarpeta();
      expect(c.read(respaldoAutomaticoProvider).ultimo, isNotNull);
      await ctrl().desactivar();
      final e = c.read(respaldoAutomaticoProvider);
      expect(e.carpeta, isNull);
      expect(e.permiso, PermisoCarpeta.sinCarpeta);
      expect(e.ultimo, isNull);
      expect(e.activo, isFalse);
      expect(e.error, isNull);
    });
  });

  test('sin navegador con carpetas no toca nada', () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final banco = BancoConsultorio();
    final carpeta = _CarpetaFalsa(disponible: false);
    final c = ProviderContainer(
      overrides: [
        servicioConsultorioProvider.overrideWithValue(banco.servicio),
        carpetaRespaldoProvider.overrideWithValue(carpeta),
        preferenciasProvider.overrideWithValue(prefs),
      ],
    );
    addTearDown(c.dispose);
    c.read(respaldoAutomaticoProvider);
    await c.read(consultorioProvider.notifier).crear(fraseDePrueba);
    final control = c.read(respaldoAutomaticoProvider.notifier);
    expect(c.read(respaldoAutomaticoProvider).disponible, isFalse);
    await control.actualizar();
    await control.respaldarSiToca(forzar: true);
    expect(carpeta.llamadas, 0);
    expect(carpeta.archivos, isEmpty);
  });
}
