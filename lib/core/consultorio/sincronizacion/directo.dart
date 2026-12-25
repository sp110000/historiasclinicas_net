// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Lo que se dicen dos equipos conectados directamente. Es simétrico: los
/// dos hacen lo mismo, salvo que uno sea nuevo y tome la llave del otro.
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import '../seguridad/boveda.dart';
import '../servicio.dart';
import 'sincronizador.dart';

/// Mensajes enteros y en orden entre los dos equipos.
abstract interface class CanalDirecto {
  Future<void> enviar(Uint8List mensaje);

  /// Espera el siguiente. Lanza si el otro se fue.
  Future<Uint8List> recibir();

  /// Espera a que salga todo lo enviado.
  Future<void> vaciar();
}

enum _Tipo { hola, consultorio, inventario, cambios, fin, listo, error }

/// El otro equipo no pudo seguir.
class ErrorDelOtroEquipo implements Exception {
  const ErrorDelOtroEquipo(this.mensaje);

  final String mensaje;

  @override
  String toString() => mensaje;
}

class Cancelado implements Exception {
  const Cancelado();

  @override
  String toString() => 'Se canceló.';
}

/// Pone al día los dos equipos. En uno nuevo, [entrar] recibe el
/// `consultorio.json`, pide la frase y abre el consultorio (o lanza
/// [Cancelado]).
Future<ResultadoSincronizacion> conversar(
  CanalDirecto canal,
  ServicioConsultorio s, {
  required String nombreEquipo,
  required Future<void> Function(Uint8List consultorio) entrar,
  Future<void> Function()? antesDeAcabar,
  void Function(int recibidos)? alRecibir,
}) async {
  Future<void> decir(_Tipo t, [List<int> cuerpo = const []]) => canal.enviar(
    Uint8List(cuerpo.length + 1)
      ..[0] = t.index
      ..setAll(1, cuerpo),
  );
  Future<(_Tipo, Uint8List)> oir() async {
    final m = await canal.recibir();
    if (m.isEmpty || m[0] >= _Tipo.values.length) {
      throw const FormatException('Mensaje desconocido.');
    }
    final t = _Tipo.values[m[0]];
    final cuerpo = Uint8List.sublistView(m, 1);
    if (t == _Tipo.error) throw ErrorDelOtroEquipo(utf8.decode(cuerpo));
    return (t, cuerpo);
  }

  Future<Uint8List> esperar(_Tipo tipo) async {
    final (t, cuerpo) = await oir();
    if (t != tipo) throw const FormatException('Mensaje fuera de lugar.');
    return cuerpo;
  }

  try {
    final nuevo = await s.estado() == EstadoBoveda.sinConfigurar;
    await decir(_Tipo.hola, [if (nuevo) 1 else 0]);
    final otroNuevo = (await esperar(_Tipo.hola)).firstOrNull == 1;
    if (nuevo && otroNuevo) {
      throw StateError(
        'Ninguno de los dos equipos tiene un consultorio todavía.',
      );
    }
    if (otroNuevo) {
      await decir(_Tipo.consultorio, await s.consultorioCompartido());
    }
    if (nuevo) await entrar(await esperar(_Tipo.consultorio));

    await decir(_Tipo.inventario, await s.inventarioDirecto(nombreEquipo));
    final suyo = await esperar(_Tipo.inventario);
    // Se manda mientras se recibe: el canal guarda lo que llega.
    final envio = () async {
      await for (final lote in s.faltantesPara(suyo)) {
        await decir(_Tipo.cambios, lote);
      }
      await decir(_Tipo.fin);
    }();
    final lotes = <Uint8List>[];
    Future<void> recepcion() async {
      while (true) {
        final (t, cuerpo) = await oir();
        if (t == _Tipo.fin) return;
        if (t != _Tipo.cambios) {
          throw const FormatException('Mensaje fuera de lugar.');
        }
        lotes.add(cuerpo);
        alRecibir?.call(lotes.length);
      }
    }

    await Future.wait([envio, recepcion()], eagerError: true);
    final r = await s.recibirDirecto(lotes, nombreEquipo: nombreEquipo);
    await antesDeAcabar?.call();
    await decir(_Tipo.listo);
    await esperar(_Tipo.listo);
    await canal.vaciar();
    return r;
  } on ErrorDelOtroEquipo {
    rethrow;
  } catch (e) {
    try {
      await decir(
        _Tipo.error,
        utf8.encode(
          e is StateError
              ? e.message
              : e is Cancelado
              ? 'Se canceló en el otro equipo.'
              : 'El otro equipo no pudo terminar: $e',
        ),
      );
      await canal.vaciar();
    } on Object {
      // Ya no hay a quién avisar.
    }
    rethrow;
  }
}
