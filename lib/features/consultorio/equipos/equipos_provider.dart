// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../../core/consultorio/respaldo/automatico.dart';
import '../../../core/consultorio/respaldo/carpeta_respaldo.dart';
import '../../../core/consultorio/seguridad/boveda.dart';
import '../../../core/consultorio/sincronizacion/combinador.dart';
import '../../../core/consultorio/sincronizacion/directo.dart';
import '../../../core/consultorio/sincronizacion/enlace.dart';
import '../../../core/consultorio/sincronizacion/equipos.dart';
import '../../../core/consultorio/sincronizacion/espacio.dart';
import '../../../core/consultorio/sincronizacion/espacio_carpeta.dart';
import '../../../core/consultorio/sincronizacion/espacio_drive.dart';
import '../../../core/consultorio/sincronizacion/sincronizador.dart';
import '../estado/consultorio_provider.dart';
import '../estado/pacientes_provider.dart';
import 'perfil.dart';

/// Lo que depende del navegador. Las pruebas lo sustituyen.
final carpetaEquiposProvider = Provider<CarpetaRespaldo>(
  (ref) => crearCarpetaEquipos(),
);
final cuentaGoogleProvider = Provider<CuentaGoogle>((ref) => CuentaGoogle());
final ventanaGoogleProvider = Provider<VentanaGoogle>(
  (ref) => crearVentanaGoogle(),
);
final enlaceDirectoProvider = Provider<EnlaceDirecto>(
  (ref) => crearEnlaceDirecto(),
);

/// Id público de la app ante Google; `null` sin internet o si el Drive
/// todavía no está activo (docs/SINCRONIZACION.md).
final clienteGoogleProvider = FutureProvider<String?>((ref) async {
  if (!hayInternet()) return null;
  try {
    return await ref.read(cuentaGoogleProvider).clienteId();
  } on Object {
    return null;
  }
}, retry: (_, _) => null);

/// Lista de equipos y cambios por revisar, al día con el índice.
final equiposProvider = FutureProvider<List<EquipoConsultorio>>((ref) async {
  ref.watch(versionIndiceProvider);
  ref.watch(sincronizacionProvider.select((e) => e.ultima));
  if (!ref.watch(consultorioProvider.select((e) => e.desbloqueado))) return [];
  return ref.read(servicioConsultorioProvider).equipos();
});

final porRevisarProvider = FutureProvider<List<CambioPorRevisar>>((ref) async {
  ref.watch(versionIndiceProvider);
  ref.watch(sincronizacionProvider.select((e) => e.ultima));
  if (!ref.watch(consultorioProvider.select((e) => e.desbloqueado))) return [];
  return ref.read(servicioConsultorioProvider).porRevisar();
});

class EstadoSincronizacion {
  const EstadoSincronizacion({
    this.drive = false,
    this.carpeta,
    this.permiso = PermisoCarpeta.sinCarpeta,
    this.trabajando = false,
    this.uniendo = false,
    this.ultima,
    this.error,
    this.sinInternet = false,
    this.reconectarDrive = false,
    this.faltanPorUnir = false,
  });

  final bool drive;
  final String? carpeta;
  final PermisoCarpeta permiso;
  final bool trabajando;

  /// Se está escribiendo lo de otros equipos: la pantalla no recibe toques.
  final bool uniendo;
  final DateTime? ultima;
  final String? error;
  final bool sinInternet;
  final bool reconectarDrive;

  /// Hay cambios de otro equipo esperando a que se cierre lo que está
  /// abierto en pantalla.
  final bool faltanPorUnir;

  bool get carpetaEnPausa =>
      carpeta != null && permiso != PermisoCarpeta.concedido;

  /// Se sincroniza solo, sin que el médico haga nada.
  bool get activa => drive || carpeta != null;

  EstadoSincronizacion copyWith({
    bool? drive,
    String? carpeta,
    bool sinCarpeta = false,
    PermisoCarpeta? permiso,
    bool? trabajando,
    bool? uniendo,
    DateTime? ultima,
    String? error,
    bool sinError = false,
    bool? sinInternet,
    bool? reconectarDrive,
    bool? faltanPorUnir,
  }) => EstadoSincronizacion(
    drive: drive ?? this.drive,
    carpeta: sinCarpeta ? null : carpeta ?? this.carpeta,
    permiso: permiso ?? this.permiso,
    trabajando: trabajando ?? this.trabajando,
    uniendo: uniendo ?? this.uniendo,
    ultima: ultima ?? this.ultima,
    error: sinError ? null : error ?? this.error,
    sinInternet: sinInternet ?? this.sinInternet,
    reconectarDrive: reconectarDrive ?? this.reconectarDrive,
    faltanPorUnir: faltanPorUnir ?? this.faltanPorUnir,
  );
}

/// Mantiene este equipo al día con los otros del médico: al abrir el
/// consultorio, poco después de cada cambio, cada pocos minutos y antes de
/// bloquear. Lo de los otros solo entra cuando no hay nada abierto en
/// pantalla que se pudiera guardar encima ([esMomentoSeguro]).
class ControladorSincronizacion extends Notifier<EstadoSincronizacion> {
  static const cada = Duration(minutes: 3);
  static const trasCambio = Duration(seconds: 15);

  Timer? _reloj;
  Timer? _cambio;
  Future<void>? _enCurso;
  int? _escrituras;
  var _forzarUnion = false;

  /// Lo pone el contenedor de pantallas.
  bool Function() esMomentoSeguro = () => true;

  CarpetaRespaldo get _carpeta => ref.read(carpetaEquiposProvider);
  CuentaGoogle get _google => ref.read(cuentaGoogleProvider);
  PerfilSincronizado get _perfil => PerfilSincronizado(ref);
  bool get _abierto => ref.read(consultorioProvider).desbloqueado;

  @override
  EstadoSincronizacion build() {
    ref.listen(consultorioProvider.select((e) => e.desbloqueado), (
      antes,
      ahora,
    ) {
      if (ahora) {
        if (antes != true) unawaited(_alAbrir());
      } else {
        _parar();
        // El permiso de Google solo está en memoria con el consultorio
        // abierto.
        _google.olvidar();
        _escrituras = null;
      }
    }, fireImmediately: true);
    ref.listen(versionIndiceProvider, (_, _) => _huboCambio());
    ref.onDispose(
      ref.read(consultorioProvider.notifier).alBloquear(_antesDeBloquear),
    );
    ref.onDispose(_parar);
    return const EstadoSincronizacion();
  }

  void _parar() {
    _reloj?.cancel();
    _cambio?.cancel();
    _reloj = _cambio = null;
  }

  Future<void> _alAbrir() async {
    // Después de construir: lee y cambia el estado.
    await Future<void>.value();
    if (!ref.mounted) return;
    try {
      final s = ref.read(servicioConsultorioProvider);
      if (_google.renovar case final permiso?) {
        await s.guardarDelEquipo(ClavesMeta.google, permiso);
      } else {
        _google.renovar = await s.leerDelEquipo(ClavesMeta.google);
      }
      await _leerModos();
    } on Object catch (e) {
      if (ref.mounted) state = state.copyWith(error: '$e');
      return;
    }
    await sincronizar();
  }

  Future<void> _leerModos() async {
    final c = _carpeta;
    final nombre = c.disponible ? await c.nombre() : null;
    final permiso = nombre == null
        ? PermisoCarpeta.sinCarpeta
        : await c.permiso();
    if (!ref.mounted || !_abierto) return;
    state = state.copyWith(
      drive: _google.conectada,
      carpeta: nombre,
      sinCarpeta: nombre == null,
      permiso: permiso,
    );
    _reloj?.cancel();
    _reloj = state.activa
        ? Timer.periodic(cada, (_) => unawaited(sincronizar()))
        : null;
  }

  void _huboCambio() {
    if (!state.activa || !_abierto || state.trabajando) return;
    if (ref.read(servicioConsultorioProvider).repositorio.escriturasPropias ==
        _escrituras) {
      return;
    }
    _cambio?.cancel();
    _cambio = Timer(trasCambio, () => unawaited(sincronizar()));
  }

  /// Cambió la pantalla: si había algo esperando, puede que ya se pueda.
  void alNavegar() {
    if (state.faltanPorUnir && _seguro()) unawaited(sincronizar());
  }

  bool _seguro() => _forzarUnion || esMomentoSeguro();

  Future<void> _antesDeBloquear() async {
    _cambio?.cancel();
    if (!state.activa) return;
    await (_enCurso ?? sincronizar()).timeout(
      const Duration(seconds: 20),
      onTimeout: () {},
    );
  }

  /// Pone al día este equipo por Drive y por la carpeta, si están.
  Future<void> sincronizar() {
    final f = _enCurso;
    if (f != null) return f;
    return _enCurso = _sincronizar().whenComplete(() => _enCurso = null);
  }

  Future<void> _sincronizar() async {
    if (!_abierto || !state.activa) return;
    final espacios = <EspacioCompartido>[
      if (_google.conectada) EspacioDrive(_google),
      if (state.carpeta case final n?
          when state.permiso == PermisoCarpeta.concedido)
        EspacioCarpeta(_carpeta, n),
    ];
    if (espacios.isEmpty) return;
    state = state.copyWith(trabajando: true, sinError: true);
    var faltan = false;
    var alguno = false;
    String? error;
    var sinInternet = false;
    var reconectar = false;
    final s = ref.read(servicioConsultorioProvider);
    for (final e in espacios) {
      try {
        await _perfil.subir();
        final r = await s.sincronizar(
          e,
          nombreEquipo: nombreDeEsteEquipo(),
          unir: _seguro(),
          antesDeUnir: () {
            if (!_seguro()) return false;
            state = state.copyWith(uniendo: true);
            return true;
          },
          antesDePublicar: _trasUnir,
        );
        alguno = true;
        faltan |= r.faltanPorUnir;
      } on EquipoRetirado catch (x) {
        await _olvidarTodo();
        error = '$x';
        break;
      } on PermisoDriveVencido {
        reconectar = true;
      } on http.ClientException {
        sinInternet = true;
      } on Object catch (x) {
        if ('$x'.contains('PERMISO')) {
          state = state.copyWith(permiso: PermisoCarpeta.pendiente);
        } else {
          error = x is StateError ? x.message : '$x';
        }
      } finally {
        if (ref.mounted) state = state.copyWith(uniendo: false);
      }
    }
    if (!ref.mounted) return;
    _forzarUnion = false;
    if (!_abierto) {
      // Se bloqueó a la mitad: lo que falte va la próxima vez.
      state = state.copyWith(trabajando: false);
      return;
    }
    _escrituras = s.repositorio.escriturasPropias;
    state = state.copyWith(
      trabajando: false,
      ultima: alguno ? s.reloj.ahora() : null,
      error: error,
      sinInternet: sinInternet,
      reconectarDrive: reconectar,
      faltanPorUnir: faltan,
    );
  }

  Future<void> _trasUnir() async {
    await _perfil.bajar();
    if (!state.uniendo) return;
    ref.read(versionIndiceProvider.notifier).cambio();
    state = state.copyWith(uniendo: false);
  }

  Future<void> _olvidarTodo() async {
    _google.olvidar();
    await ref
        .read(servicioConsultorioProvider)
        .guardarDelEquipo(ClavesMeta.google, null);
    if (_carpeta.disponible) await _carpeta.olvidar();
    await _leerModos();
  }

  Future<void> resolver(CambioPorRevisar c, {required bool usarOtra}) async {
    await ref.read(servicioConsultorioProvider).resolver(c, usarOtra: usarOtra);
    if (c.coleccionDato == coleccionPerfil) await _perfil.bajar();
    ref.read(versionIndiceProvider.notifier).cambio();
  }

  Future<void> guardarEquipo(EquipoConsultorio e) async {
    await ref.read(servicioConsultorioProvider).guardarEquipo(e);
    ref.read(versionIndiceProvider.notifier).cambio();
  }

  // ───────────────────────── Google Drive ─────────────────────────

  /// Abre la ventana de Google. Hay que llamarla en un toque. `false` si el
  /// médico no dio el permiso.
  Future<bool> conectarDrive(String cliente) async {
    final pedido = PedidoGoogle(cliente);
    final codigo = await ref
        .read(ventanaGoogleProvider)
        .abrir(pedido.url, pedido.estado);
    if (codigo == null) return false;
    await _google.canjear(pedido, codigo);
    if (_abierto) {
      await ref
          .read(servicioConsultorioProvider)
          .guardarDelEquipo(ClavesMeta.google, _google.renovar);
      state = state.copyWith(reconectarDrive: false);
      await _leerModos();
      await sincronizar();
    }
    return true;
  }

  Future<void> desconectarDrive() async {
    _google.olvidar();
    await ref
        .read(servicioConsultorioProvider)
        .guardarDelEquipo(ClavesMeta.google, null);
    state = state.copyWith(reconectarDrive: false);
    await _leerModos();
  }

  // ─────────────────────────── Carpeta ───────────────────────────

  Future<bool> elegirCarpeta() async {
    if (await _carpeta.elegir() == null) return false;
    if (_abierto) {
      await _leerModos();
      await sincronizar();
    }
    return true;
  }

  Future<void> reanudarCarpeta() async {
    final p = await _carpeta.pedirPermiso();
    state = state.copyWith(permiso: p);
    await sincronizar();
  }

  Future<void> quitarCarpeta() async {
    await _carpeta.olvidar();
    await _leerModos();
  }

  // ───────────────────────── Equipo nuevo ─────────────────────────

  /// El consultorio que hay en el Drive o en la carpeta recién elegidos;
  /// `null` si no hay ninguno.
  Future<Uint8List?> consultorioDe({required bool drive}) async {
    final EspacioCompartido e = drive
        ? EspacioDrive(_google)
        : EspacioCarpeta(_carpeta, await _carpeta.nombre() ?? '');
    if (!(await e.listar()).contains(nombreConsultorio)) return null;
    return e.leer(nombreConsultorio);
  }

  /// Toma la llave con la frase. Lo demás llega al sincronizar, que empieza
  /// solo al quedar abierto.
  Future<void> unirse(
    Uint8List consultorio,
    String secreto, {
    bool esCodigo = false,
  }) async {
    _forzarUnion = true;
    try {
      await _perfil.alUnirse();
      await ref
          .read(consultorioProvider.notifier)
          .unirse(consultorio, secreto, esCodigo: esCodigo);
    } on Object {
      _forzarUnion = false;
      rethrow;
    }
  }

  /// Abandonó antes de unirse: no queda nada conectado.
  Future<void> abandonar() async {
    if (_abierto) return;
    _google.olvidar();
    if (_carpeta.disponible) await _carpeta.olvidar();
  }

  /// Dos equipos frente a frente, sin internet.
  Future<ResultadoSincronizacion> conversarPor(
    CanalDirecto canal, {
    required Future<void> Function(Uint8List consultorio) entrar,
    void Function(int recibidos)? alRecibir,
  }) async {
    if (_abierto) await _perfil.subir();
    try {
      return await conversar(
        canal,
        ref.read(servicioConsultorioProvider),
        nombreEquipo: nombreDeEsteEquipo(),
        entrar: entrar,
        antesDeAcabar: _perfil.bajar,
        alRecibir: alRecibir,
      );
    } finally {
      _forzarUnion = false;
      if (ref.mounted && _abierto) {
        ref.read(versionIndiceProvider.notifier).cambio();
        state = state.copyWith(
          ultima: ref.read(servicioConsultorioProvider).reloj.ahora(),
        );
      }
    }
  }
}

final sincronizacionProvider =
    NotifierProvider<ControladorSincronizacion, EstadoSincronizacion>(
      ControladorSincronizacion.new,
    );
