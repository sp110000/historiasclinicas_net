// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../app/tema.dart';
import '../../../core/consultorio/agenda/cita.dart';
import '../../../core/consultorio/agenda/festivos.dart';
import '../../../core/consultorio/agenda/horario.dart';
import '../../../core/consultorio/caja/catalogo.dart';
import '../../../core/consultorio/reglas/agenda.dart';
import '../../../core/consultorio/reglas/estetica.dart';
import '../../../core/utils/fechas.dart';
import '../estado/consultorio_provider.dart';
import '../estado/pacientes_provider.dart';
import '../estado/presentacion_provider.dart';
import '../caja/dialogo_cobro.dart';
import '../widgets/comunes.dart';
import 'acciones_cita.dart';
import 'dialogo_cita.dart';
import 'estilo_cita.dart';
import '../widgets/texto_normativo.dart';
import '../../../core/widgets/ilustraciones.dart';
import '../../../core/widgets/tarjeta_seccion.dart' show sombraTarjeta;

enum _Vista { dia, semana }

/// La agenda (5.5): la pantalla de inicio con la bandera encendida
/// (pregunta 51). Vista de día y de semana; en móvil, solo de día,
/// deslizando entre días.
class AgendaPage extends ConsumerStatefulWidget {
  const AgendaPage({super.key});

  @override
  ConsumerState<AgendaPage> createState() => _AgendaPageState();
}

class _AgendaPageState extends ConsumerState<AgendaPage> {
  late DateTime _dia = _hoy;
  var _vista = _Vista.dia;

  DateTime get _hoy {
    final a = ref.read(servicioConsultorioProvider).reloj.ahora();
    return DateTime(a.year, a.month, a.day);
  }

  DateTime get _lunes =>
      DateTime(_dia.year, _dia.month, _dia.day - (_dia.weekday - 1));

  void _mover(int pasos) => setState(() {
    final d = _vista == _Vista.semana ? 7 * pasos : pasos;
    _dia = DateTime(_dia.year, _dia.month, _dia.day + d);
  });

  Future<void> _nueva() async {
    final c = await editarCita(context, dia: _dia);
    if (c == null || !mounted) return;
    ref.read(versionIndiceProvider.notifier).cambio();
    setState(
      () => _dia = DateTime(c.inicio.year, c.inicio.month, c.inicio.day),
    );
    mostrarMensaje(
      context,
      'Cita agendada: ${diaYFecha(c.inicio)} a las ${horaTexto(c.inicio.hour * 60 + c.inicio.minute)}.',
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(versionIndiceProvider);
    final s = ref.read(servicioConsultorioProvider);
    final ancho = MediaQuery.sizeOf(context).width;
    final movil = ancho < 700;
    final vista = movil ? _Vista.dia : _vista;
    final vencidos = s.indice.controlesVencidos;
    final pendientes = s.agenda.pendientesRecordatorio();
    final esHoy = _dia == _hoy;
    final titulo = vista == _Vista.dia
        ? diaYFecha(_dia)
        : 'Semana del ${formatoFecha(_lunes)} al '
              '${formatoFecha(DateTime(_lunes.year, _lunes.month, _lunes.day + 6))}';
    final cuerpo = vista == _Vista.dia
        ? _VistaDia(dia: _dia)
        : _VistaSemana(
            lunes: _lunes,
            alElegirDia: (d) => setState(() {
              _dia = d;
              _vista = _Vista.dia;
            }),
          );
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Agenda',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        actions: [
          if (!movil)
            TextButton.icon(
              onPressed: () => context.go('/pacientes?vencidos=1'),
              icon: const Icon(Icons.alarm),
              label: Text('Controles vencidos ($vencidos)'),
            ),
          const SizedBox(width: 8),
          FilledButton.icon(
            onPressed: _nueva,
            icon: const Icon(Icons.add),
            label: const Text('Cita'),
          ),
          const SizedBox(width: 12),
        ],
      ),
      body: GestureDetector(
        // En móvil se desliza entre días. El gesto no cambia al cruzar el
        // corte y queda fuera del árbol de accesibilidad (los lectores usan
        // «‹» y «›»): si cambiara, el motor web convertía el área en
        // desplazable con la semántica activa y lanzaba «Null check…».
        excludeFromSemantics: true,
        onHorizontalDragEnd: (d) {
          if (MediaQuery.sizeOf(context).width >= 700) return;
          final v = d.primaryVelocity ?? 0;
          if (v.abs() > 300) _mover(v < 0 ? 1 : -1);
        },
        child: CuerpoConsultorio(
          // La semana usa todo el ancho (siete columnas); el día, el habitual.
          anchoMaximo: vista == _Vista.semana ? 1400 : 900,
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                IconButton(
                  tooltip: vista == _Vista.dia
                      ? 'Día anterior'
                      : 'Semana anterior',
                  onPressed: () => _mover(-1),
                  icon: const Icon(Icons.chevron_left),
                ),
                OutlinedButton(
                  onPressed: esHoy && vista == _Vista.dia
                      ? null
                      : () => setState(() => _dia = _hoy),
                  child: const Text('Hoy'),
                ),
                IconButton(
                  tooltip: vista == _Vista.dia
                      ? 'Día siguiente'
                      : 'Semana siguiente',
                  onPressed: () => _mover(1),
                  icon: const Icon(Icons.chevron_right),
                ),
                Text(
                  titulo,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                if (!movil)
                  SegmentedButton<_Vista>(
                    segments: const [
                      ButtonSegment(value: _Vista.dia, label: Text('Día')),
                      ButtonSegment(
                        value: _Vista.semana,
                        label: Text('Semana'),
                      ),
                    ],
                    selected: {_vista},
                    showSelectedIcon: false,
                    onSelectionChanged: (v) => setState(() => _vista = v.first),
                  ),
                if (movil)
                  TextButton.icon(
                    onPressed: () => context.go('/pacientes?vencidos=1'),
                    icon: const Icon(Icons.alarm),
                    label: Text('Controles vencidos ($vencidos)'),
                  ),
              ],
            ),
            if (pendientes.isNotEmpty) ...[
              const SizedBox(height: 12),
              _Recordatorios(citas: pendientes),
            ],
            const _AvisoInventario(),
            const SizedBox(height: 12),
            cuerpo,
          ],
        ),
      ),
    );
  }
}

/// «viernes 20/11/2026»
String diaYFecha(DateTime d) => '${nombreDia(d)} ${formatoFecha(d)}';

/// Lo del inventario que pide atención hoy: lotes vencidos con existencias,
/// bajo el mínimo y por vencer (pregunta 49).
class _AvisoInventario extends ConsumerWidget {
  const _AvisoInventario();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.read(servicioConsultorioProvider).inventario.alertas();
    final partes = [
      if (a.vencidos.isNotEmpty)
        '${a.vencidos.length} ${a.vencidos.length == 1 ? 'lote vencido' : 'lotes vencidos'}',
      if (a.bajoMinimo.isNotEmpty) '${a.bajoMinimo.length} bajo el mínimo',
      if (a.porVencer.isNotEmpty) '${a.porVencer.length} por vencer',
    ];
    if (partes.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Container(
        padding: const EdgeInsets.fromLTRB(14, 6, 6, 6),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: RadiosMarca.tarjeta,
          border: Border.all(color: ColoresMarca.borde),
        ),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            const Icon(
              Icons.inventory_2_outlined,
              size: 18,
              color: ColoresMarca.aviso,
            ),
            Text(
              'Inventario: ${partes.join(' · ')}',
              style: const TextStyle(color: ColoresMarca.aviso),
            ),
            TextButton(
              onPressed: () => context.go('/inventario'),
              child: const Text('Ver el inventario'),
            ),
          ],
        ),
      ),
    );
  }
}

class _Recordatorios extends ConsumerWidget {
  const _Recordatorios({required this.citas});

  final List<Cita> citas;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agenda = ref.read(servicioConsultorioProvider).agenda;
    final n = citas.length;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ColoresMarca.avisoFondo,
        borderRadius: RadiosMarca.tarjeta,
        border: Border.all(color: ColoresMarca.avisoBorde),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Mañana: $n ${n == 1 ? 'cita' : 'citas'} sin recordatorio',
            style: const TextStyle(
              fontWeight: FontWeight.w600,
              color: ColoresMarca.avisoTexto,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 12,
            runSpacing: 6,
            children: [
              for (final c in citas)
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // El nombre se parte en pantallas angostas.
                    Flexible(
                      child: Text(
                        '${agenda.fichaDe(c)?.nombreCompleto ?? 'Sin ficha'} · '
                        '${horaTexto(c.inicio.hour * 60 + c.inicio.minute)}',
                        style: const TextStyle(color: ColoresMarca.avisoTexto),
                      ),
                    ),
                    const SizedBox(width: 4),
                    TextButton(
                      onPressed: () => enviarRecordatorio(context, ref, c),
                      child: const Text('Enviar'),
                    ),
                  ],
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _VistaDia extends ConsumerWidget {
  const _VistaDia({required this.dia});

  final DateTime dia;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agenda = ref.read(servicioConsultorioProvider).agenda;
    final h = agenda.horario;
    final citas = agenda.citasDelDia(dia);
    final fin = DateTime(dia.year, dia.month, dia.day + 1);
    final bloqueos = [
      for (final b in h.bloqueos)
        if (b.cruza(dia, fin)) b,
    ];
    final franjas = h.franjasDe(dia.weekday);
    final nombreFestivo = festivo(dia);
    // La siguiente por atender (si el día es hoy) va resaltada.
    final ahora = ref.read(servicioConsultorioProvider).reloj.ahora();
    final siguiente = citas
        .where((c) => !c.estado.cerrada && c.fin.isAfter(ahora))
        .firstOrNull;
    final entradas = <(DateTime, Widget)>[
      for (final c in citas)
        (c.inicio, TarjetaCita(cita: c, destacada: c.id == siguiente?.id)),
      for (final b in bloqueos)
        (b.inicio.isBefore(dia) ? dia : b.inicio, _TarjetaBloqueo(bloqueo: b)),
    ]..sort((a, b) => a.$1.compareTo(b.$1));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        TextoNormativo(
          [
            if (nombreFestivo != null) 'Festivo: $nombreFestivo (VERIFICAR)',
            franjas.isEmpty
                ? 'Sin atención en tu horario'
                : 'Horario: ${franjas.map((f) => f.texto).join(', ')}',
            '${citas.where((c) => c.estado.ocupa).length} '
                '${citas.where((c) => c.estado.ocupa).length == 1 ? 'cita' : 'citas'}',
          ].join(' · '),
          style: TextStyle(
            color: nombreFestivo != null
                ? ColoresMarca.aviso
                : ColoresMarca.textoSuave,
          ),
        ),
        const SizedBox(height: 10),
        if (entradas.isEmpty)
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: RadiosMarca.tarjeta,
              border: Border.all(color: ColoresMarca.borde),
            ),
            child: const Center(
              child: EstadoVacio(
                ilustracion: Ilustracion.agendaLibre,
                titulo: 'Sin citas este día.',
                alto: 96,
              ),
            ),
          ),
        for (final (_, w) in entradas) ...[w, const SizedBox(height: 10)],
      ],
    );
  }
}

class _TarjetaBloqueo extends ConsumerWidget {
  const _TarjetaBloqueo({required this.bloqueo});

  final BloqueoAgenda bloqueo;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final b = bloqueo;
    final mismoDia =
        b.inicio.year == b.fin.year &&
        b.inicio.month == b.fin.month &&
        b.inicio.day == b.fin.day;
    String hora(DateTime f) => horaTexto(f.hour * 60 + f.minute);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: ColoresMarca.bloqueado,
        borderRadius: RadiosMarca.tarjeta,
        border: Border.all(color: ColoresMarca.borde),
      ),
      child: Row(
        children: [
          const Icon(Icons.block, color: ColoresMarca.textoSuave, size: 20),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Bloqueado${b.motivo.isEmpty ? '' : ': ${b.motivo}'} · '
              '${mismoDia ? '${hora(b.inicio)}–${hora(b.fin)}' : '${formatoFechaHora(b.inicio)} a ${formatoFechaHora(b.fin)}'}',
              style: const TextStyle(color: ColoresMarca.textoSuave),
            ),
          ),
        ],
      ),
    );
  }
}

/// Una cita con su estado y sus acciones.
class TarjetaCita extends ConsumerWidget {
  const TarjetaCita({
    super.key,
    required this.cita,
    this.conFecha = false,
    this.destacada = false,
  });

  /// La siguiente cita por atender: franja naranja y fondo con tinte.
  final bool destacada;

  final Cita cita;

  /// Muestra también el día (en la ficha).
  final bool conFecha;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.read(servicioConsultorioProvider);
    final c = cita;
    final ficha = s.agenda.fichaDe(c);
    final tipo = estiloTipo(c.tipo);
    final estado = estiloEstado(c.estado);
    final ahora = s.reloj.ahora();
    final inasistencias = ficha == null ? 0 : s.agenda.inasistencias(ficha.id);
    final plantilla = c.plantillaId == null
        ? null
        : s.procedimientos.plantilla(c.plantillaId!);
    final estados = [
      for (final e in EstadoCita.values)
        if (problemaCambioEstado(c, e, ahora) == null) e,
    ];
    // Modo presentación: sin el motivo (es solo para ti) ni el cobro.
    final presentacion = ref.watch(modoPresentacionProvider);
    final cobros = s.caja.cobrosDeCita(c.id);
    final saldoCita = cobros.fold(0, (a, x) => a + s.caja.saldo(x));
    final cobrado = cobros.isEmpty
        ? null
        : saldoCita > 0
        ? 'Saldo ${formatoPesos(saldoCita)}'
        : 'Cobrada';
    // En una sesión: si hay «apto» vigente ese día y consentimiento. (En
    // una valoración no: es la que da el «apto».)
    String? estetica;
    if (ficha != null && c.plantillaId != null && c.tipo == TipoCita.sesion) {
      final v = ultimaValoracion(
        s.procedimientos.valoracionesDe(ficha.id),
        c.plantillaId!,
      );
      final ev = estadoValoracion(v, c.inicio);
      final ci = s.procedimientos.consentimientoVigente(
        ficha.id,
        c.plantillaId!,
      );
      estetica = [
        ev == EstadoValoracion.vigente
            ? '✓ apto hasta ${formatoFecha(v!.vigenteHasta!)}'
            : '⚠ sin «apto» vigente',
        ci == null ? '⚠ sin consentimiento' : '✓ consentimiento ${ci.numero}',
      ].join(' · ');
    }
    return Container(
      decoration: BoxDecoration(
        color: destacada ? ColoresMarca.tinte : Colors.white,
        borderRadius: RadiosMarca.tarjeta,
        border: Border.all(
          color: destacada
              ? ColoresMarca.marca.withValues(alpha: 0.35)
              : ColoresMarca.separador,
        ),
        boxShadow: destacada ? null : sombraTarjeta,
      ),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              width: 5,
              color: destacada ? ColoresMarca.marca : Colors.transparent,
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 12, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Wrap(
                      spacing: 10,
                      runSpacing: 4,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text(
                          [
                            if (conFecha) diaYFecha(c.inicio),
                            rangoHoras(c),
                          ].join(' · '),
                          style: const TextStyle(fontWeight: FontWeight.w600),
                        ),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(tipo.icono, size: 18, color: tipo.color),
                            const SizedBox(width: 4),
                            Flexible(
                              child: Text(
                                [
                                  c.tipo.etiqueta,
                                  ?plantilla?.nombre,
                                ].join(' · '),
                              ),
                            ),
                          ],
                        ),
                        EtiquetaEstado(
                          icono: estado.icono,
                          texto: c.estado.etiqueta,
                          color: estado.color,
                        ),
                        if (cobrado != null && !presentacion)
                          EtiquetaEstado(
                            icono: Icons.point_of_sale,
                            texto: cobrado,
                            color: cobrado.startsWith('Saldo')
                                ? ColoresMarca.aviso
                                : ColoresMarca.estadoOk,
                          ),
                        if (c.recordatorioEnviado != null)
                          const EtiquetaEstado(
                            icono: Icons.chat_outlined,
                            texto: 'Recordatorio enviado',
                            color: ColoresMarca.textoSuave,
                          ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      ficha?.nombreCompleto ?? 'Ficha no encontrada',
                      style: const TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      [
                        if (ficha != null && ficha.documentoTexto.isNotEmpty)
                          ficha.documentoTexto,
                        if (ficha != null && ficha.telefono.isNotEmpty)
                          ficha.telefono,
                        if (inasistencias > 0)
                          '$inasistencias ${inasistencias == 1 ? 'inasistencia' : 'inasistencias'}',
                      ].join(' · '),
                      style: const TextStyle(color: ColoresMarca.textoSuave),
                    ),
                    if (c.motivo.trim().isNotEmpty && !presentacion)
                      Text(
                        'Motivo: ${c.motivo.trim()}',
                        style: const TextStyle(color: ColoresMarca.textoSuave),
                      ),
                    if (estetica != null)
                      Text(
                        estetica,
                        style: TextStyle(
                          color: estetica.contains('⚠')
                              ? ColoresMarca.aviso
                              : ColoresMarca.estadoOk,
                        ),
                      ),
                    if (c.estado == EstadoCita.cancelada &&
                        c.historial.isNotEmpty &&
                        c.historial.last.motivo.isNotEmpty)
                      Text(
                        'Cancelada: ${c.historial.last.motivo}',
                        style: const TextStyle(color: ColoresMarca.textoSuave),
                      ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        if (estados.isNotEmpty)
                          MenuAnchor(
                            menuChildren: [
                              for (final e in estados)
                                MenuItemButton(
                                  leadingIcon: Icon(estiloEstado(e).icono),
                                  onPressed: () =>
                                      cambiarEstadoCita(context, ref, c, e),
                                  child: Text(switch (e) {
                                    EstadoCita.agendada => 'Volver a agendada',
                                    EstadoCita.confirmada => 'Confirmada',
                                    EstadoCita.atendida => 'Atendida',
                                    EstadoCita.noAsistio => 'No asistió',
                                    EstadoCita.cancelada => 'Cancelar…',
                                  }),
                                ),
                            ],
                            builder: (context, menu, _) => OutlinedButton.icon(
                              onPressed: () =>
                                  menu.isOpen ? menu.close() : menu.open(),
                              icon: const Icon(Icons.arrow_drop_down),
                              label: const Text('Estado'),
                            ),
                          ),
                        if (!c.estado.cerrada) ...[
                          OutlinedButton.icon(
                            onPressed: () =>
                                enviarRecordatorio(context, ref, c),
                            icon: const Icon(Icons.chat_outlined),
                            label: const Text('WhatsApp'),
                          ),
                          OutlinedButton.icon(
                            onPressed: () => descargarIcs(ref, c),
                            icon: const Icon(Icons.event_outlined),
                            label: const Text('.ics'),
                          ),
                        ],
                        if (ficha != null && !conFecha)
                          OutlinedButton.icon(
                            onPressed: () =>
                                context.go('/pacientes/${ficha.id}'),
                            icon: const Icon(Icons.badge_outlined),
                            label: const Text('Ficha'),
                          ),
                        if (!c.estado.cerrada) ...[
                          OutlinedButton.icon(
                            onPressed: () async {
                              final g = await editarCita(context, cita: c);
                              if (g != null) {
                                ref
                                    .read(versionIndiceProvider.notifier)
                                    .cambio();
                              }
                            },
                            icon: const Icon(Icons.edit_calendar_outlined),
                            label: const Text('Reprogramar'),
                          ),
                          FilledButton.icon(
                            onPressed: () => atenderCita(context, ref, c),
                            icon: const Icon(Icons.play_arrow_rounded),
                            label: const Text('Atender'),
                          ),
                        ],
                        if (ficha != null &&
                            c.estado != EstadoCita.cancelada &&
                            c.estado != EstadoCita.noAsistio)
                          OutlinedButton.icon(
                            onPressed: () => abrirCobro(context, ref, cita: c),
                            icon: const Icon(Icons.point_of_sale),
                            label: const Text('Cobrar'),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Semana en cuadrícula horaria (rediseño ERP, design/erp/DISENO.md §6.2):
/// horas a la izquierda, un día por columna, citas colocadas por hora y
/// duración, fuera de horario en gris, bloqueos rayados, el día de hoy con
/// fondo suave y una línea naranja en la hora actual. Tocar el encabezado de
/// un día o una cita abre ese día.
class _VistaSemana extends ConsumerWidget {
  const _VistaSemana({required this.lunes, required this.alElegirDia});

  final DateTime lunes;
  final ValueChanged<DateTime> alElegirDia;

  /// Alto de media hora.
  static const _altoMedia = 44.0;
  static double get _porMinuto => _altoMedia / 30;
  static const _anchoHoras = 56.0;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.read(servicioConsultorioProvider);
    final agenda = s.agenda;
    final ahora = s.reloj.ahora();
    final dias = [
      for (var i = 0; i < 7; i++)
        DateTime(lunes.year, lunes.month, lunes.day + i),
    ];
    final citas = {for (final d in dias) d: agenda.citasDelDia(d)};

    // Rango de horas: el del horario y el de las citas, redondeado a la hora.
    var desde = 24 * 60, hasta = 0;
    for (final d in dias) {
      for (final f in agenda.horario.franjasDe(d.weekday)) {
        desde = math.min(desde, f.inicio);
        hasta = math.max(hasta, f.fin);
      }
      for (final c in citas[d]!) {
        desde = math.min(desde, c.inicio.hour * 60 + c.inicio.minute);
        final fin = c.fin.day == c.inicio.day
            ? c.fin.hour * 60 + c.fin.minute
            : 24 * 60;
        hasta = math.max(hasta, fin);
      }
    }
    if (desde >= hasta) (desde, hasta) = (8 * 60, 18 * 60);
    desde = (desde ~/ 60) * 60;
    hasta = math.min(24 * 60, ((hasta + 59) ~/ 60) * 60);
    final alto = (hasta - desde) * _porMinuto;

    bool esHoy(DateTime d) =>
        d.year == ahora.year && d.month == ahora.month && d.day == ahora.day;

    return LayoutBuilder(
      builder: (context, cons) {
        final anchoColumna = ((cons.maxWidth - _anchoHoras) / 7).clamp(
          120.0,
          400.0,
        );
        final ancho = _anchoHoras + anchoColumna * 7;
        final rejilla = SizedBox(
          width: ancho,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Encabezados de los días.
              Row(
                children: [
                  const SizedBox(width: _anchoHoras),
                  for (final d in dias)
                    SizedBox(
                      width: anchoColumna,
                      child: _EncabezadoDia(
                        dia: d,
                        hoy: esHoy(d),
                        bloqueado: agenda.horario.bloqueos.any(
                          (b) =>
                              b.cruza(d, DateTime(d.year, d.month, d.day + 1)),
                        ),
                        alElegir: () => alElegirDia(d),
                      ),
                    ),
                ],
              ),
              Container(
                height: alto,
                decoration: const BoxDecoration(
                  border: Border(top: BorderSide(color: ColoresMarca.borde)),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _ColumnaHoras(desde: desde, hasta: hasta),
                    for (final d in dias)
                      SizedBox(
                        width: anchoColumna,
                        child: _ColumnaDia(
                          dia: d,
                          citas: citas[d]!,
                          desde: desde,
                          hasta: hasta,
                          hoy: esHoy(d),
                          ahora: ahora,
                          alElegir: () => alElegirDia(d),
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        );
        return ancho > cons.maxWidth
            ? SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: rejilla,
              )
            : rejilla;
      },
    );
  }
}

class _EncabezadoDia extends StatelessWidget {
  const _EncabezadoDia({
    required this.dia,
    required this.hoy,
    required this.bloqueado,
    required this.alElegir,
  });

  final DateTime dia;
  final bool hoy;
  final bool bloqueado;
  final VoidCallback alElegir;

  @override
  Widget build(BuildContext context) {
    final nombreFestivo = festivo(dia);
    return InkWell(
      onTap: alElegir,
      borderRadius: RadiosMarca.control,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 6, 8, 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${nombreDia(dia)} ${dia.day}',
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: hoy ? FontWeight.w600 : FontWeight.w500,
                color: hoy ? ColoresMarca.primario : ColoresMarca.tinta,
              ),
            ),
            if (nombreFestivo != null)
              const Text(
                'Festivo',
                style: TextStyle(fontSize: 12, color: ColoresMarca.aviso),
              ),
            if (bloqueado)
              const Text(
                'Con bloqueo',
                style: TextStyle(fontSize: 12, color: ColoresMarca.textoSuave),
              ),
          ],
        ),
      ),
    );
  }
}

class _ColumnaHoras extends StatelessWidget {
  const _ColumnaHoras({required this.desde, required this.hasta});

  final int desde;
  final int hasta;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: _VistaSemana._anchoHoras,
    child: Stack(
      clipBehavior: Clip.none,
      children: [
        for (var m = desde; m < hasta; m += 30)
          Positioned(
            top: (m - desde) * _VistaSemana._porMinuto - 7,
            right: 8,
            child: Text(
              horaTexto(m),
              style: const TextStyle(
                fontSize: 12,
                color: ColoresMarca.pista,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
      ],
    ),
  );
}

class _ColumnaDia extends ConsumerWidget {
  const _ColumnaDia({
    required this.dia,
    required this.citas,
    required this.desde,
    required this.hasta,
    required this.hoy,
    required this.ahora,
    required this.alElegir,
  });

  final DateTime dia;
  final List<Cita> citas;
  final int desde;
  final int hasta;
  final bool hoy;
  final DateTime ahora;
  final VoidCallback alElegir;

  double _y(int minuto) => (minuto - desde) * _VistaSemana._porMinuto;

  int _min(DateTime f) =>
      f.year == dia.year && f.month == dia.month && f.day == dia.day
      ? f.hour * 60 + f.minute
      : (f.isBefore(dia) ? 0 : 24 * 60);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final agenda = ref.read(servicioConsultorioProvider).agenda;
    final franjas = festivo(dia) != null
        ? const <Franja>[]
        : agenda.horario.franjasDe(dia.weekday);
    final finDia = DateTime(dia.year, dia.month, dia.day + 1);
    final bloqueos = [
      for (final b in agenda.horario.bloqueos)
        if (b.cruza(dia, finDia)) b,
    ];

    // Carriles para las citas que se solapan (una al lado de la otra).
    final ordenadas = [...citas]..sort((a, b) => a.inicio.compareTo(b.inicio));
    final carril = <Cita, int>{};
    final finCarril = <DateTime>[];
    for (final c in ordenadas) {
      var i = finCarril.indexWhere((f) => !f.isAfter(c.inicio));
      if (i < 0) {
        finCarril.add(c.fin);
        i = finCarril.length - 1;
      } else {
        finCarril[i] = c.fin;
      }
      carril[c] = i;
    }
    final carriles = math.max(1, finCarril.length);

    return LayoutBuilder(
      builder: (context, cons) {
        final w = cons.maxWidth;
        return Container(
          decoration: BoxDecoration(
            color: hoy ? ColoresMarca.tinteSuave : ColoresMarca.bloqueado,
            border: const Border(left: BorderSide(color: ColoresMarca.borde)),
          ),
          child: Stack(
            clipBehavior: Clip.hardEdge,
            children: [
              // Horario de atención en blanco (fuera de él, gris).
              for (final f in franjas)
                if (f.fin > desde && f.inicio < hasta)
                  Positioned(
                    top: _y(math.max(f.inicio, desde)),
                    height:
                        _y(math.min(f.fin, hasta)) -
                        _y(math.max(f.inicio, desde)),
                    left: 0,
                    right: 0,
                    child: ColoredBox(
                      color: hoy ? ColoresMarca.tinteSuave : Colors.white,
                    ),
                  ),
              // Líneas de cada media hora.
              for (var m = desde + 30; m < hasta; m += 30)
                Positioned(
                  top: _y(m),
                  left: 0,
                  right: 0,
                  child: Container(
                    height: 1,
                    color: m % 60 == 0
                        ? ColoresMarca.borde
                        : ColoresMarca.separador,
                  ),
                ),
              // Bloqueos, rayados.
              for (final b in bloqueos)
                Positioned(
                  top: _y(math.max(_min(b.inicio), desde)),
                  height: math.max(
                    0,
                    _y(math.min(_min(b.fin), hasta)) -
                        _y(math.max(_min(b.inicio), desde)),
                  ),
                  left: 0,
                  right: 0,
                  child: Tooltip(
                    message: b.motivo.isEmpty ? 'Bloqueo' : b.motivo,
                    child: const CustomPaint(painter: _Rayado()),
                  ),
                ),
              for (final c in ordenadas)
                if (_min(c.fin) > desde && _min(c.inicio) < hasta)
                  Positioned(
                    top: _y(math.max(_min(c.inicio), desde)) + 1,
                    height: math.max(
                      24,
                      _y(math.min(_min(c.fin), hasta)) -
                          _y(math.max(_min(c.inicio), desde)) -
                          2,
                    ),
                    left: 3 + (w - 6) / carriles * carril[c]!,
                    width: (w - 6) / carriles - 2,
                    child: _BloqueCita(
                      cita: c,
                      nombre: agenda.fichaDe(c)?.nombreCompleto ?? '—',
                      alTocar: alElegir,
                    ),
                  ),
              // Hora actual.
              if (hoy) ...[
                if (_min(ahora) >= desde && _min(ahora) <= hasta)
                  Positioned(
                    top: _y(_min(ahora)) - 1,
                    left: 0,
                    right: 0,
                    child: Semantics(
                      label: 'Hora actual',
                      child: Row(
                        children: [
                          Container(
                            width: 8,
                            height: 8,
                            decoration: const BoxDecoration(
                              color: ColoresMarca.marca,
                              shape: BoxShape.circle,
                            ),
                          ),
                          Expanded(
                            child: Container(
                              height: 2,
                              color: ColoresMarca.marca,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ],
          ),
        );
      },
    );
  }
}

/// Rayado diagonal de los bloqueos.
class _Rayado extends CustomPainter {
  const _Rayado();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = ColoresMarca.bloqueado,
    );
    final p = Paint()
      ..color = ColoresMarca.bordeCampo
      ..strokeWidth = 1;
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    for (var x = -size.height; x < size.width; x += 8) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Rayado old) => false;
}

/// Borde punteado (cita sin confirmar).
class _BordePunteado extends CustomPainter {
  const _BordePunteado();

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius(
      (Offset.zero & size).deflate(0.5),
      const Radius.circular(8),
    );
    final p = Paint()
      ..color = ColoresMarca.bordeCampo
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final camino = Path()..addRRect(r);
    for (final m in camino.computeMetrics()) {
      for (var d = 0.0; d < m.length; d += 7) {
        canvas.drawPath(m.extractPath(d, math.min(d + 4, m.length)), p);
      }
    }
  }

  @override
  bool shouldRepaint(_BordePunteado old) => false;
}

class _BloqueCita extends StatelessWidget {
  const _BloqueCita({
    required this.cita,
    required this.nombre,
    required this.alTocar,
  });

  final Cita cita;
  final String nombre;
  final VoidCallback alTocar;

  /// Sesiones, ecografías y valoraciones: «procedimiento» (fondo naranja
  /// claro); las demás, consultas (borde).
  bool get _procedimiento => switch (cita.tipo) {
    TipoCita.sesion ||
    TipoCita.ecografia ||
    TipoCita.valoracionEstetica => true,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final t = estiloTipo(cita.tipo);
    final atendida = cita.estado == EstadoCita.atendida;
    final anulada = !cita.estado.ocupa;
    final sinConfirmar = cita.estado == EstadoCita.agendada;
    final fondo = atendida || anulada
        ? ColoresMarca.neutroFondo
        : _procedimiento
        ? ColoresMarca.tinte
        : Colors.white;
    final texto = atendida || anulada ? ColoresMarca.pista : ColoresMarca.tinta;
    final borde = _procedimiento && !atendida && !anulada
        ? ColoresMarca.sobreBlanco(ColoresMarca.marca, 0.35)
        : ColoresMarca.bordeCampo;
    final contenido = Padding(
      padding: const EdgeInsets.fromLTRB(6, 3, 6, 3),
      // En las citas cortas no caben las tres líneas: se recorta lo que
      // sobra (sin aviso de desborde).
      child: ClipRect(
        child: OverflowBox(
          alignment: Alignment.topLeft,
          minHeight: 0,
          maxHeight: double.infinity,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    atendida ? Icons.check : t.icono,
                    size: 13,
                    color: atendida ? ColoresMarca.pista : t.color,
                  ),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      rangoHoras(cita),
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: texto,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ),
                ],
              ),
              Text(
                nombre,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  color: texto,
                  decoration: anulada ? TextDecoration.lineThrough : null,
                ),
              ),
              Text(
                '${cita.tipo.etiqueta} · ${cita.estado.etiqueta}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11,
                  color: ColoresMarca.textoSuave,
                ),
              ),
            ],
          ),
        ),
      ),
    );
    // Citas cortas (menos de ~30 min): una sola línea, hora y nombre.
    final compacta = Padding(
      padding: const EdgeInsets.symmetric(horizontal: 6),
      child: Row(
        children: [
          Icon(
            atendida ? Icons.check : t.icono,
            size: 13,
            color: atendida ? ColoresMarca.pista : t.color,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              rangoHoras(cita),
              maxLines: 1,
              overflow: TextOverflow.clip,
              softWrap: false,
              style: TextStyle(
                fontSize: 11.5,
                color: texto,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              nombre,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: texto,
                decoration: anulada ? TextDecoration.lineThrough : null,
              ),
            ),
          ),
        ],
      ),
    );
    final cuerpo = LayoutBuilder(
      builder: (_, c) => c.maxHeight < 46
          ? Semantics(
              label:
                  '${rangoHoras(cita)} $nombre, ${cita.tipo.etiqueta}, '
                  '${cita.estado.etiqueta}',
              excludeSemantics: true,
              child: Tooltip(
                message:
                    '${rangoHoras(cita)} · $nombre\n'
                    '${cita.tipo.etiqueta} · ${cita.estado.etiqueta}',
                child: compacta,
              ),
            )
          : contenido,
    );
    return Material(
      color: fondo,
      shape: sinConfirmar
          ? const RoundedRectangleBorder(
              borderRadius: BorderRadius.all(Radius.circular(8)),
            )
          : RoundedRectangleBorder(
              borderRadius: const BorderRadius.all(Radius.circular(8)),
              side: BorderSide(color: borde),
            ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: alTocar,
        child: sinConfirmar
            ? CustomPaint(
                foregroundPainter: const _BordePunteado(),
                child: cuerpo,
              )
            : cuerpo,
      ),
    );
  }
}
