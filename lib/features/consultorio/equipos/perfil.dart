// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.
//
/// Los datos del médico y sus preferencias viven en el navegador, fuera del
/// consultorio cifrado (la historia y la receta funcionan sin él). Para que
/// estén en todos sus equipos, viajan como registros de [coleccionPerfil].
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/pais/pais_provider.dart';
import '../../../core/storage/preferencias.dart';
import '../../ihce/ihce_provider.dart';
import '../../medico/medico_provider.dart';
import '../../receta/estado/receta_controller.dart';
import '../estado/consultorio_provider.dart';

const coleccionPerfil = 'perfil';

const _claves = [
  Claves.medico,
  Claves.pais,
  Claves.recetaTitulo,
  Claves.recetaNumerar,
  Claves.medicamentos,
  Claves.ihcePrestador,
];

class PerfilSincronizado {
  PerfilSincronizado(this._ref);

  final Ref _ref;

  Object? _aqui(String clave) => _ref.read(preferenciasProvider).get(clave);
  Object? _ultimo(String clave) => _aqui('${Claves.perfil}$clave');

  Future<void> _poner(String clave, Object? valor) async {
    final p = _ref.read(preferenciasProvider);
    switch (valor) {
      case final String v:
        await p.setString(clave, v);
      case final bool v:
        await p.setBool(clave, v);
      default:
        await p.remove(clave);
    }
  }

  Future<void> _anotar(String clave, Object? valor) =>
      _poner('${Claves.perfil}$clave', valor);

  /// Equipo que se une: lo que tenga no le gana a lo de los demás.
  Future<void> alUnirse() async {
    for (final c in _claves) {
      await _anotar(c, _aqui(c));
    }
  }

  /// Lleva al consultorio lo que cambió en este equipo.
  Future<void> subir() async {
    await _ref.read(medicoProvider.notifier).guardarPendiente();
    final repo = _ref.read(servicioConsultorioProvider).repositorio;
    for (final c in _claves) {
      final aqui = _aqui(c);
      if (aqui == _ultimo(c)) continue;
      await repo.guardar(coleccionPerfil, c, {'valor': aqui});
      await _anotar(c, aqui);
    }
  }

  /// Trae lo que cambió en los otros.
  Future<void> bajar() async {
    final s = _ref.read(servicioConsultorioProvider);
    var cambio = false;
    for (final c in _claves) {
      final alla = await s.repositorio.leer(coleccionPerfil, c);
      final aqui = _aqui(c);
      if (alla == null) {
        if (aqui != null) {
          await s.repositorio.guardar(coleccionPerfil, c, {'valor': aqui});
        }
        continue;
      }
      if (alla['valor'] == aqui) continue;
      await _poner(c, alla['valor']);
      await _anotar(c, alla['valor']);
      cambio = true;
    }
    final serie = s.documentos.serie;
    if (serie != (_aqui(Claves.recetaSerie) ?? '')) {
      await _poner(Claves.recetaSerie, serie.isEmpty ? null : serie);
      cambio = true;
    }
    if (!cambio) return;
    _ref
      ..invalidate(medicoProvider)
      ..invalidate(paisProvider)
      ..invalidate(opcionesRecetaProvider)
      ..invalidate(misMedicamentosProvider)
      ..invalidate(prestadorIhceProvider);
  }
}
