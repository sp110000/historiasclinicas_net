// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../app/tema.dart';
import '../../../core/models/historia.dart';
import '../estado/borrador_provider.dart';
import '../estado/historia_controller.dart';
import '../estado/validacion.dart';

/// Índice lateral (escritorio) con el avance de cada sección.
class IndiceLateral extends ConsumerWidget {
  const IndiceLateral({
    super.key,
    required this.activa,
    required this.alElegir,
  });

  final SeccionHistoria activa;
  final ValueChanged<SeccionHistoria> alElegir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(historiaProvider);
    final h = estado.historia;
    final conAvance = [
      for (final s in SeccionHistoria.values)
        if (s != SeccionHistoria.firma && s != SeccionHistoria.evoluciones) s,
    ];
    final completas = conAvance
        .where((s) => avanceSeccion(s, h) == Avance.completa)
        .length;
    return Container(
      width: 276,
      decoration: const BoxDecoration(
        color: ColoresMarca.fondo,
        border: Border(right: BorderSide(color: ColoresMarca.borde)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 22, 24, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  estado.abierta ? 'HISTORIA ABIERTA' : 'HISTORIA NUEVA',
                  style: const TextStyle(
                    fontSize: 12,
                    letterSpacing: 0.9,
                    fontWeight: FontWeight.w600,
                    color: ColoresMarca.textoSuave,
                  ),
                ),
                const SizedBox(height: 6),
                if (estado.abierta)
                  const Text(
                    'Secciones 1 a 10 selladas. Los controles van en '
                    'Evoluciones.',
                    style: TextStyle(
                      fontSize: 13,
                      height: 1.4,
                      color: ColoresMarca.tintaSuave,
                    ),
                  )
                else ...[
                  Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '$completas de ${conAvance.length}',
                          style: const TextStyle(
                            fontWeight: FontWeight.w600,
                            color: ColoresMarca.tinta,
                          ),
                        ),
                        const TextSpan(text: ' secciones completas'),
                      ],
                    ),
                    style: const TextStyle(
                      fontSize: 13.5,
                      color: ColoresMarca.tintaSuave,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: RadiosMarca.pildora,
                    child: LinearProgressIndicator(
                      value: completas / conAvance.length,
                      minHeight: 7,
                      color: ColoresMarca.marca,
                      backgroundColor: ColoresMarca.borde,
                    ),
                  ),
                ],
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 4, 12, 12),
              children: [
                for (final s in SeccionHistoria.values)
                  _ElementoIndice(
                    seccion: s,
                    titulo: s == SeccionHistoria.signos
                        ? h.perfil.etiquetaSignosVitales
                        : s.tituloCorto,
                    activa: s == activa,
                    estado: _estadoElemento(
                      s,
                      estado.abierta,
                      h,
                      estado.evolucionesSelladas.length +
                          estado.evolucionesNuevas.length,
                    ),
                    alPulsar: () => alElegir(s),
                  ),
                if (!estado.abierta) ...[
                  const SizedBox(height: 14),
                  _ListaParaFinalizar(
                    pendientes: pendientesParaFinalizar(h),
                    alElegir: alElegir,
                  ),
                ],
              ],
            ),
          ),
          const Divider(height: 1),
          const _EstadoBorrador(),
        ],
      ),
    );
  }
}

/// Índice horizontal (tablet).
class IndiceHorizontal extends ConsumerWidget {
  const IndiceHorizontal({
    super.key,
    required this.activa,
    required this.alElegir,
  });

  final SeccionHistoria activa;
  final ValueChanged<SeccionHistoria> alElegir;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final estado = ref.watch(historiaProvider);
    final h = estado.historia;
    return Container(
      height: 54,
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(bottom: BorderSide(color: ColoresMarca.borde)),
      ),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
        children: [
          for (final s in SeccionHistoria.values)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                selected: s == activa,
                showCheckmark: false,
                avatar: _IconoEstado(
                  _estadoElemento(s, estado.abierta, h, 0),
                  pequeno: true,
                ),
                label: Text(
                  '${s.numero}. ${s == SeccionHistoria.signos ? h.perfil.etiquetaSignosVitales : s.tituloCorto}',
                ),
                onSelected: (_) => alElegir(s),
              ),
            ),
        ],
      ),
    );
  }
}

enum _EstadoElemento { vacia, parcial, completa, bloqueada, activa }

class _InfoElemento {
  const _InfoElemento(this.estado, [this.contador]);

  final _EstadoElemento estado;
  final int? contador;
}

_InfoElemento _estadoElemento(
  SeccionHistoria s,
  bool abierta,
  HistoriaClinica h,
  int evoluciones,
) {
  if (s == SeccionHistoria.evoluciones) {
    return _InfoElemento(
      abierta ? _EstadoElemento.activa : _EstadoElemento.vacia,
      abierta ? evoluciones : null,
    );
  }
  if (abierta) return const _InfoElemento(_EstadoElemento.bloqueada);
  return _InfoElemento(switch (avanceSeccion(s, h)) {
    Avance.vacia => _EstadoElemento.vacia,
    Avance.parcial => _EstadoElemento.parcial,
    Avance.completa => _EstadoElemento.completa,
  });
}

class _ElementoIndice extends StatelessWidget {
  const _ElementoIndice({
    required this.seccion,
    required this.titulo,
    required this.activa,
    required this.estado,
    required this.alPulsar,
  });

  final SeccionHistoria seccion;
  final String titulo;
  final bool activa;
  final _InfoElemento estado;
  final VoidCallback alPulsar;

  @override
  Widget build(BuildContext context) {
    // Rediseño ERP: marca de estado a la izquierda, la sección actual con
    // fondo naranja suave; el número se conserva (los avisos lo citan).
    return Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Material(
        color: activa ? ColoresMarca.tinte : Colors.transparent,
        borderRadius: RadiosMarca.control,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: alPulsar,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 8),
            child: Row(
              children: [
                _IconoEstado(estado, activa: activa),
                const SizedBox(width: 10),
                Expanded(
                  child: Text.rich(
                    TextSpan(
                      children: [
                        TextSpan(
                          text: '${seccion.numero}  ',
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: ColoresMarca.pista,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                        TextSpan(text: titulo),
                      ],
                    ),
                    semanticsLabel: '${seccion.numero}. $titulo',
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: activa ? FontWeight.w600 : FontWeight.w400,
                      color: activa
                          ? ColoresMarca.tinteTexto
                          : ColoresMarca.tintaSuave,
                    ),
                  ),
                ),
                if (estado.contador != null && estado.contador! > 0)
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 7,
                      vertical: 1,
                    ),
                    decoration: BoxDecoration(
                      color: ColoresMarca.tinte,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '${estado.contador}',
                      style: const TextStyle(
                        color: ColoresMarca.tinteTexto,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _IconoEstado extends StatelessWidget {
  const _IconoEstado(this.info, {this.pequeno = false, this.activa = false});

  final _InfoElemento info;
  final bool pequeno;

  /// Sección actual: punto naranja (salvo que ya esté completa).
  final bool activa;

  @override
  Widget build(BuildContext context) {
    final tam = pequeno ? 16.0 : 18.0;
    final (IconData icono, Color color, String ayuda) = switch (info.estado) {
      _EstadoElemento.vacia when activa => (
        Icons.radio_button_checked,
        ColoresMarca.marca,
        'Sin datos',
      ),
      _EstadoElemento.vacia => (
        Icons.radio_button_unchecked,
        ColoresMarca.bordeCampo,
        'Sin datos',
      ),
      _EstadoElemento.parcial => (
        Icons.pending,
        ColoresMarca.aviso,
        'Incompleta',
      ),
      _EstadoElemento.completa => (
        Icons.check_circle,
        ColoresMarca.estadoOk,
        'Completa',
      ),
      _EstadoElemento.bloqueada => (
        Icons.lock_outline,
        ColoresMarca.textoSuave,
        'Solo lectura',
      ),
      _EstadoElemento.activa => (
        Icons.edit_outlined,
        ColoresMarca.primario,
        'Zona activa',
      ),
    };
    return Tooltip(
      message: ayuda,
      child: Icon(icono, size: tam, color: color),
    );
  }
}

/// Recuadro bajo el índice: lo que falta para finalizar (ámbar, cada dato
/// lleva a su sección) o «Lista para finalizar» (verde).
class _ListaParaFinalizar extends StatelessWidget {
  const _ListaParaFinalizar({required this.pendientes, required this.alElegir});

  final List<Pendiente> pendientes;
  final ValueChanged<SeccionHistoria> alElegir;

  @override
  Widget build(BuildContext context) {
    final lista = pendientes.isEmpty;
    const maximo = 5;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      decoration: BoxDecoration(
        color: lista ? ColoresMarca.estadoOkFondo : ColoresMarca.avisoFondo,
        borderRadius: RadiosMarca.control,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                lista ? Icons.check_circle : Icons.info_outline,
                size: 18,
                color: lista ? ColoresMarca.estadoOk : ColoresMarca.aviso,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  lista ? 'Lista para finalizar' : 'Para finalizar falta',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: lista
                        ? ColoresMarca.estadoOk
                        : ColoresMarca.avisoTexto,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          if (lista)
            const Text(
              'Todo lo obligatorio está completo.',
              style: TextStyle(fontSize: 13, color: ColoresMarca.tintaSuave),
            )
          else ...[
            for (final p in pendientes.take(maximo))
              InkWell(
                onTap: () => alElegir(p.seccion),
                borderRadius: RadiosMarca.control,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Text(
                    '${p.seccion.numero} · ${p.campo}',
                    style: const TextStyle(
                      fontSize: 13,
                      height: 1.35,
                      color: ColoresMarca.avisoTexto,
                    ),
                  ),
                ),
              ),
            if (pendientes.length > maximo)
              Text(
                'y ${pendientes.length - maximo} más',
                style: const TextStyle(
                  fontSize: 13,
                  color: ColoresMarca.avisoTexto,
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _EstadoBorrador extends ConsumerWidget {
  const _EstadoBorrador();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = ref.watch(borradorProvider);
    final texto = b.desactivado
        ? 'Borrador desactivado en este equipo'
        : b.guardadoEn == null
        ? 'Sin borrador guardado'
        : 'Borrador guardado ${horaCorta(b.guardadoEn!)}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 12, 14),
      child: Row(
        children: [
          Icon(
            b.desactivado ? Icons.cloud_off_outlined : Icons.save_outlined,
            size: 18,
            color: ColoresMarca.textoSuave,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              texto,
              style: const TextStyle(
                fontSize: 12.5,
                color: ColoresMarca.textoSuave,
              ),
            ),
          ),
          if (b.guardadoEn != null)
            IconButton(
              onPressed: () => ref.read(borradorProvider.notifier).borrar(),
              icon: const Icon(Icons.delete_outline, size: 19),
              tooltip: 'Borrar el borrador de este navegador',
            ),
        ],
      ),
    );
  }
}

/// "10:42"
String horaCorta(DateTime f) =>
    '${f.hour.toString().padLeft(2, '0')}:${f.minute.toString().padLeft(2, '0')}';
