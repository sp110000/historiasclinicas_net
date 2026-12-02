// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/consultorio/respaldo/carpeta_respaldo.dart';
import '../../../core/consultorio/respaldo/automatico.dart';
import '../estado/consultorio_provider.dart';

/// La carpeta del navegador. Las pruebas la sustituyen por un doble.
final carpetaRespaldoProvider = Provider<CarpetaRespaldo>(
  (ref) => crearCarpetaRespaldo(),
);

class EstadoRespaldoAutomatico {
  const EstadoRespaldoAutomatico({
    this.disponible = false,
    this.puedeCompartir = false,
    this.carpeta,
    this.permiso = PermisoCarpeta.sinCarpeta,
    this.ultimo,
    this.error,
    this.trabajando = false,
  });

  /// El navegador permite guardar solo en una carpeta.
  final bool disponible;

  /// El equipo tiene hoja de «Compartir» con archivos (celulares).
  final bool puedeCompartir;

  /// Nombre de la carpeta elegida.
  final String? carpeta;
  final PermisoCarpeta permiso;

  /// Último respaldo automático que quedó en la carpeta.
  final DateTime? ultimo;
  final String? error;
  final bool trabajando;

  /// Guardando solo, sin pedir nada.
  bool get activo => carpeta != null && permiso == PermisoCarpeta.concedido;

  /// Hay carpeta pero el navegador pide volver a autorizarla (un toque).
  bool get enPausa => carpeta != null && permiso != PermisoCarpeta.concedido;

  EstadoRespaldoAutomatico copyWith({
    String? carpeta,
    bool borrarCarpeta = false,
    PermisoCarpeta? permiso,
    DateTime? ultimo,
    bool borrarUltimo = false,
    String? error,
    bool borrarError = false,
    bool? trabajando,
  }) => EstadoRespaldoAutomatico(
    disponible: disponible,
    puedeCompartir: puedeCompartir,
    carpeta: borrarCarpeta ? null : carpeta ?? this.carpeta,
    permiso: permiso ?? this.permiso,
    ultimo: borrarUltimo ? null : ultimo ?? this.ultimo,
    error: borrarError ? null : error ?? this.error,
    trabajando: trabajando ?? this.trabajando,
  );
}

/// Respaldo automático a una carpeta (Chrome y Edge de escritorio): cada
/// [intervaloRespaldoAutomatico] mientras el consultorio está abierto, al
/// abrirlo si toca y al bloquearlo si el último tiene más de
/// [intervaloAlBloquear]. Comprueba lo escrito y conserva los últimos
/// [respaldosConservados]. En los demás navegadores no hace nada: ahí el
/// respaldo es de un toque (ver `respaldarYDescargar`).
class ControladorRespaldoAutomatico extends Notifier<EstadoRespaldoAutomatico> {
  CarpetaRespaldo get _c => ref.read(carpetaRespaldoProvider);
  Timer? _reloj;
  Future<void>? _enCurso;

  @override
  EstadoRespaldoAutomatico build() {
    final c = _c;
    ref.listen(consultorioProvider.select((e) => e.desbloqueado), (
      antes,
      ahora,
    ) {
      if (ahora && antes != true) {
        unawaited(actualizar().then((_) => respaldarSiToca()));
      }
    });
    ref.onDispose(
      ref.read(consultorioProvider.notifier).alBloquear(antesDeBloquear),
    );
    // Solo donde hay carpeta: en los demás navegadores (y en las pruebas)
    // no queda ningún temporizador vivo.
    if (c.disponible) {
      _reloj = Timer.periodic(
        const Duration(minutes: 10),
        (_) => unawaited(respaldarSiToca()),
      );
      ref.onDispose(() => _reloj?.cancel());
      // Después de construir: `actualizar` lee el estado.
      unawaited(Future.microtask(actualizar));
    }
    return EstadoRespaldoAutomatico(
      disponible: c.disponible,
      puedeCompartir: c.puedeCompartir,
    );
  }

  DateTime _ahora() => ref.read(servicioConsultorioProvider).reloj.ahora();

  /// Vuelve a leer la carpeta, el permiso y el último respaldo.
  Future<void> actualizar() async {
    if (!state.disponible) return;
    try {
      final nombre = await _c.nombre();
      final permiso = await _c.permiso();
      final ultimo = permiso == PermisoCarpeta.concedido
          ? ultimoRespaldoAutomatico(await _c.listar(prefijoAutomatico))
          : null;
      state = EstadoRespaldoAutomatico(
        disponible: state.disponible,
        puedeCompartir: state.puedeCompartir,
        carpeta: nombre,
        permiso: permiso,
        ultimo: ultimo,
        error: state.error,
      );
    } catch (e) {
      state = state.copyWith(error: '$e');
    }
  }

  /// Abre el selector de carpetas y respalda enseguida.
  Future<bool> elegirCarpeta() async {
    final nombre = await _c.elegir();
    if (nombre == null) return false;
    state = state.copyWith(
      carpeta: nombre,
      permiso: PermisoCarpeta.concedido,
      borrarError: true,
    );
    await actualizar();
    await respaldarSiToca(forzar: true);
    return true;
  }

  /// El navegador pidió volver a autorizar la carpeta (tras reiniciarlo).
  Future<void> reanudar() async {
    final p = await _c.pedirPermiso();
    state = state.copyWith(permiso: p);
    if (p == PermisoCarpeta.concedido) {
      await actualizar();
      await respaldarSiToca();
    }
  }

  Future<void> desactivar() async {
    await _c.olvidar();
    state = state.copyWith(
      borrarCarpeta: true,
      borrarUltimo: true,
      borrarError: true,
      permiso: PermisoCarpeta.sinCarpeta,
      trabajando: false,
    );
  }

  /// Antes de bloquear (la llave hace falta para sellar el respaldo).
  Future<void> antesDeBloquear() =>
      respaldarSiToca(intervalo: intervaloAlBloquear);

  /// Respalda en la carpeta si está activa y toca (o si [forzar]).
  Future<void> respaldarSiToca({
    Duration intervalo = intervaloRespaldoAutomatico,
    bool forzar = false,
  }) {
    final enCurso = _enCurso;
    if (enCurso != null) return enCurso;
    final f = _respaldar(intervalo, forzar);
    _enCurso = f;
    return f.whenComplete(() => _enCurso = null);
  }

  Future<void> _respaldar(Duration intervalo, bool forzar) async {
    if (!state.activo || !ref.read(consultorioProvider).desbloqueado) return;
    final ahora = _ahora();
    if (!forzar && !debeRespaldar(state.ultimo, ahora, intervalo)) return;
    state = state.copyWith(trabajando: true);
    try {
      final archivo = await ref.read(consultorioProvider.notifier).respaldar();
      final huella = await _c.escribir(
        nombreRespaldoAutomatico(ahora),
        archivo.bytes,
      );
      if (huella != archivo.info.huella) {
        throw StateError(
          'El respaldo guardado en la carpeta no coincide al releerlo.',
        );
      }
      for (final n in respaldosQueSobran(await _c.listar(prefijoAutomatico))) {
        await _c.borrar(n);
      }
      state = state.copyWith(ultimo: ahora, borrarError: true);
    } catch (e) {
      if ('$e'.contains('PERMISO')) {
        state = state.copyWith(permiso: PermisoCarpeta.pendiente);
      } else {
        state = state.copyWith(error: 'No se pudo guardar el respaldo: $e');
      }
    } finally {
      state = state.copyWith(trabajando: false);
    }
  }
}

final respaldoAutomaticoProvider =
    NotifierProvider<ControladorRespaldoAutomatico, EstadoRespaldoAutomatico>(
      ControladorRespaldoAutomatico.new,
    );
