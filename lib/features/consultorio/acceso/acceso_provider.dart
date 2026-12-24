// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/consultorio/acceso/token_acceso.dart';
import '../../../core/consultorio/almacen/navegador.dart';
import '../../../core/consultorio/plataforma/enlaces.dart';
import '../../../core/storage/preferencias.dart';
import '../estado/consultorio_provider.dart';

final configAccesoProvider = Provider<ConfigAcceso?>(
  (ref) => ConfigAcceso.deCompilacion,
);

/// Ir al pago en esta pestaña y abrir WhatsApp en otra (las pruebas los
/// sustituyen).
final irAlPagoProvider = Provider<void Function(String url)>((ref) => irA);
final abrirWhatsAppProvider = Provider<void Function(String url)>(
  (ref) => abrirEnlaceExterno,
);

final hayConexionProvider = Provider<bool Function()>((ref) => hayConexion);

/// Token que trae la dirección al volver de la compra o desde el correo.
final tokenDeRegresoProvider = Provider<String?>(
  (ref) => extraerToken(Uri.base.queryParameters['token'] ?? ''),
);

enum FaseAcceso { verificando, sinAcceso, conAcceso }

class EstadoAcceso {
  const EstadoAcceso(this.fase, {this.celular, this.tokenAjeno = false});
  final FaseAcceso fase;

  /// Celular con el que se fue a pagar: hay una compra en curso.
  final String? celular;

  /// Se abrió un enlace con un token que es de otro navegador.
  final bool tokenAjeno;
}

/// Acceso con token. Internet solo hace falta para comprarlo: el token vuelve
/// en la dirección, se guarda y se verifica en este equipo, sin conexión, en
/// cada arranque.
class ControladorAcceso extends Notifier<EstadoAcceso> {
  @override
  EstadoAcceso build() {
    final config = ref.watch(configAccesoProvider);
    if (config == null) return const EstadoAcceso(FaseAcceso.conAcceso);
    final p = ref.read(preferenciasProvider);
    // Quien ya usaba la app sigue entrando: nunca se le cierran sus datos.
    // Se deja la marca porque el borrador, por ejemplo, después se borra.
    const deAntes = [
      Claves.medico,
      Claves.borrador,
      Claves.receta,
      Claves.medicamentos,
    ];
    if (p.getBool(Claves.accesoPrevio) ?? false) {
      return const EstadoAcceso(FaseAcceso.conAcceso);
    }
    if (deAntes.any(p.containsKey)) {
      unawaited(p.setBool(Claves.accesoPrevio, true));
      return const EstadoAcceso(FaseAcceso.conAcceso);
    }
    final guardado = p.getString(Claves.accesoToken);
    final deRegreso = ref.read(tokenDeRegresoProvider);
    if (guardado == null && deRegreso == null) return _sinAcceso();
    unawaited(_verificar(guardado, deRegreso));
    return const EstadoAcceso(FaseAcceso.verificando);
  }

  EstadoAcceso _sinAcceso({bool tokenAjeno = false}) => EstadoAcceso(
    FaseAcceso.sinAcceso,
    celular: ref.read(preferenciasProvider).getString(Claves.accesoCelular),
    tokenAjeno: tokenAjeno,
  );

  Future<bool> _valido(String token) => tokenValido(
    token,
    equipo: equipo,
    clavePublica: ref.read(configAccesoProvider)!.clavePublica,
  );

  Future<void> _verificar(String? guardado, String? deRegreso) async {
    if (guardado != null && await _valido(guardado)) {
      if (ref.mounted) state = const EstadoAcceso(FaseAcceso.conAcceso);
      return;
    }
    if (deRegreso != null && await ingresar(deRegreso)) return;
    if (ref.mounted) state = _sinAcceso(tokenAjeno: deRegreso != null);
  }

  /// Identificador al azar de este navegador: el token se firma para él.
  String get equipo {
    final p = ref.read(preferenciasProvider);
    final previo = p.getString(Claves.accesoEquipo);
    if (previo != null) return previo;
    final azar = Random.secure();
    final nuevo = [
      for (var i = 0; i < 8; i++)
        azar.nextInt(256).toRadixString(16).padLeft(2, '0'),
    ].join();
    unawaited(p.setString(Claves.accesoEquipo, nuevo));
    return nuevo;
  }

  /// Lleva a la compra. `false` sin internet.
  Future<bool> comprar(String celular) async {
    if (!ref.read(hayConexionProvider)()) return false;
    // Se guarda antes de salir: al volver, la app ofrece traer el token.
    await ref
        .read(preferenciasProvider)
        .setString(Claves.accesoCelular, celular);
    state = EstadoAcceso(state.fase, celular: celular);
    ref.read(irAlPagoProvider)('$_compra?equipo=$equipo#c=$celular');
    return true;
  }

  /// Trae el token de una compra ya hecha desde este navegador, por si algo
  /// se interrumpió al volver. `false` sin internet.
  bool traerToken() {
    if (!ref.read(hayConexionProvider)()) return false;
    ref.read(irAlPagoProvider)('$_compra/resultado?equipo=$equipo');
    return true;
  }

  String get _compra => ref.read(configAccesoProvider)!.compra;

  /// Abre WhatsApp con el mensaje listo. emitir.html lee estas líneas.
  void pedirAyuda(String celular) {
    final texto = [
      'Hola. Necesito ayuda con mi token de historiasclinicas.net.',
      'Celular: $celular',
      'Equipo: $equipo',
    ].join('\n');
    ref.read(abrirWhatsAppProvider)(
      'https://wa.me/${ref.read(configAccesoProvider)!.whatsapp}'
      '?text=${Uri.encodeComponent(texto)}',
    );
  }

  /// Activa este equipo. `false` si el token no es para él.
  Future<bool> ingresar(String token) async {
    if (!await _valido(token) || !ref.mounted) return false;
    final p = ref.read(preferenciasProvider);
    await p.setString(Claves.accesoToken, token);
    await p.remove(Claves.accesoCelular);
    // Que el navegador no borre el token si le falta espacio.
    unawaited(pedirPersistencia());
    if (!ref.mounted) return true;
    state = const EstadoAcceso(FaseAcceso.conAcceso);
    return true;
  }
}

final accesoProvider = NotifierProvider<ControladorAcceso, EstadoAcceso>(
  ControladorAcceso.new,
);

/// Lo que decide el contenedor. Un consultorio ya creado (o recién
/// restaurado) en este equipo siempre se puede abrir: la custodia de las
/// historias es del médico y no depende del token.
final faseAccesoProvider = Provider<FaseAcceso>((ref) {
  final acceso = ref.watch(accesoProvider.select((e) => e.fase));
  if (acceso == FaseAcceso.conAcceso) return acceso;
  return switch (ref.watch(consultorioProvider.select((e) => e.fase))) {
    FaseConsultorio.bloqueado ||
    FaseConsultorio.desbloqueado => FaseAcceso.conAcceso,
    FaseConsultorio.cargando => FaseAcceso.verificando,
    FaseConsultorio.sinConfigurar => acceso,
  };
});
