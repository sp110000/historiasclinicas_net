// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/consultorio/acceso/token_acceso.dart';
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

/// Transacción que Wompi agrega a la dirección al volver del pago.
final transaccionDeRegresoProvider = Provider<String?>(
  (ref) => Uri.base.queryParameters['id'],
);

enum FaseAcceso { verificando, sinAcceso, conAcceso }

class EstadoAcceso {
  const EstadoAcceso(this.fase, {this.celular});
  final FaseAcceso fase;

  /// Celular con el que se fue a pagar: hay una compra en curso.
  final String? celular;
}

/// Acceso con token, sin servidor: el pago lo cobra Wompi, el token llega por
/// WhatsApp y se verifica en este equipo, sin conexión, en cada arranque.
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
    final token = p.getString(Claves.accesoToken);
    if (token == null) return _sinAcceso();
    unawaited(_verificar(token, config));
    return const EstadoAcceso(FaseAcceso.verificando);
  }

  EstadoAcceso _sinAcceso() => EstadoAcceso(
    FaseAcceso.sinAcceso,
    celular: ref.read(preferenciasProvider).getString(Claves.accesoCelular),
  );

  Future<bool> _valido(String token, ConfigAcceso config) =>
      tokenValido(token, equipo: equipo, clavePublica: config.clavePublica);

  Future<void> _verificar(String token, ConfigAcceso config) async {
    final ok = await _valido(token, config);
    if (!ref.mounted) return;
    state = ok ? const EstadoAcceso(FaseAcceso.conAcceso) : _sinAcceso();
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

  Future<void> comprar(String celular) async {
    // Se guarda antes de salir: al volver, la app ofrece pedir el token.
    await ref
        .read(preferenciasProvider)
        .setString(Claves.accesoCelular, celular);
    state = EstadoAcceso(state.fase, celular: celular);
    ref.read(irAlPagoProvider)(ref.read(configAccesoProvider)!.enlaceWompi);
  }

  /// Abre WhatsApp con el mensaje listo. emitir.html lee estas líneas.
  void pedirToken(String celular) {
    final tx = ref.read(transaccionDeRegresoProvider);
    final texto = [
      'Hola. Ya pagué el token de historiasclinicas.net.',
      'Celular: $celular',
      'Equipo: $equipo',
      if (tx != null) 'Transacción: $tx',
    ].join('\n');
    ref.read(abrirWhatsAppProvider)(
      'https://wa.me/${ref.read(configAccesoProvider)!.whatsapp}'
      '?text=${Uri.encodeComponent(texto)}',
    );
  }

  /// Activa este equipo. `false` si el token no es para él.
  Future<bool> ingresar(String token) async {
    if (!await _valido(token, ref.read(configAccesoProvider)!)) return false;
    final p = ref.read(preferenciasProvider);
    await p.setString(Claves.accesoToken, token);
    await p.remove(Claves.accesoCelular);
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
