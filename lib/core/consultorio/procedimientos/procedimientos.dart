// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:typed_data';

import '../../ihce/reloj.dart';
import '../../models/medico.dart';
import '../../pais/perfil_pais.dart';
import '../../pdf/fuentes_pdf.dart';
import '../../utils/fechas.dart';
import '../../utils/ids.dart';
import '../../utils/numeros.dart';
import '../documentos/documento.dart';
import '../documentos/documento_pdf.dart';
import '../documentos/documentos.dart';
import '../documentos/plantillas.dart';
import '../indice/indice_pacientes.dart';
import '../indice/sellar_evolucion.dart';
import '../inventario/inventario.dart';
import '../modelos/configuracion.dart';
import '../modelos/ficha_paciente.dart';
import '../modelos/medicion.dart';
import '../reglas/estetica.dart';
import '../reglas/sesion.dart';
import '../repositorio/bitacora.dart';
import '../repositorio/repositorio.dart';
import '../seguimiento/seguimiento.dart';
import 'certificacion.dart';
import 'plan_tratamiento.dart';
import 'plantilla_procedimiento.dart';
import 'protocolo_pdf.dart';
import 'sesion.dart';
import 'valoracion.dart';

/// Plantillas de procedimiento, valoraciones (y, desde la 5.3c, el
/// consentimiento y las sesiones), descifradas mientras está abierto.
class ProcedimientosConsultorio {
  ProcedimientosConsultorio(
    this._repo,
    this._indice,
    this._seguimiento,
    this._documentos, {
    required ConfiguracionConsultorio Function() configuracion,
    InventarioConsultorio? inventario,
    this.reloj = const RelojSistema(),
  }) : _configuracion = configuracion,
       _inventario = inventario;

  final RepositorioConsultorio _repo;
  final IndicePacientes _indice;
  final SeguimientoConsultorio _seguimiento;
  final DocumentosConsultorio _documentos;
  final ConfiguracionConsultorio Function() _configuracion;

  /// Sugiere el lote, revisa las existencias y descuenta al sellar (5.7).
  final InventarioConsultorio? _inventario;
  final Reloj reloj;

  final _plantillas = <String, PlantillaProcedimiento>{};
  final _valoraciones = <String, Valoracion>{};
  final _certificaciones = <String, Certificacion>{};
  final _sesiones = <String, Sesion>{};

  Future<void> cargar() async {
    final p = await _repo.leerColeccionTolerante(
      PlantillaProcedimiento.coleccion,
    );
    final v = await _repo.leerColeccionTolerante(Valoracion.coleccion);
    final c = await _repo.leerColeccionTolerante(Certificacion.coleccion);
    final ss = await _repo.leerColeccionTolerante(Sesion.coleccion);
    olvidar();
    for (final e in c.registros.entries) {
      try {
        _certificaciones[e.key] = Certificacion.desdeMapa(e.key, e.value);
      } on Object {
        // Ilegible: se ignora (el respaldo conserva el original).
      }
    }
    for (final e in ss.registros.entries) {
      try {
        _sesiones[e.key] = Sesion.desdeMapa(e.key, e.value);
      } on Object {
        // Ídem.
      }
    }
    for (final e in p.registros.entries) {
      try {
        _plantillas[e.key] = PlantillaProcedimiento.desdeMapa(e.key, e.value);
      } on Object {
        // Ilegible: se ignora (el respaldo conserva el original).
      }
    }
    for (final e in v.registros.entries) {
      try {
        _valoraciones[e.key] = Valoracion.desdeMapa(e.key, e.value);
      } on Object {
        // Ídem.
      }
    }
  }

  void olvidar() {
    _plantillas.clear();
    _valoraciones.clear();
    _certificaciones.clear();
    _sesiones.clear();
  }

  // ─────────────────────────── Plantillas ───────────────────────────

  List<PlantillaProcedimiento> get plantillas => [
    for (final b in plantillasProcedimientoBase) _plantillas[b.id] ?? b,
    for (final p in _plantillas.values)
      if (!plantillasProcedimientoBase.any((b) => b.id == p.id)) p,
  ];

  PlantillaProcedimiento? plantilla(String id) =>
      plantillas.where((p) => p.id == id).firstOrNull;

  PlantillaProcedimiento _plantilla(String id) {
    final p = plantilla(id);
    if (p == null) throw StateError('No existe el procedimiento.');
    return p;
  }

  /// Un procedimiento nuevo, con su versión 1 en borrador: en blanco o
  /// copiando la última versión de [copiarDe] (sin su aprobación). Lanza
  /// [StateError] sin nombre o si ya hay uno con ese nombre.
  Future<PlantillaProcedimiento> crearPlantilla({
    required String nombre,
    String familia = '',
    bool usaAnestesico = true,
    bool usaSolucion = true,
    String? copiarDe,
  }) async {
    final n = nombre.trim();
    if (n.isEmpty) throw StateError('Escribe el nombre del procedimiento.');
    String clave(String t) => t.trim().toLowerCase();
    if (plantillas.any((p) => clave(p.nombre) == clave(n))) {
      throw StateError('Ya hay un procedimiento «$n».');
    }
    final base = copiarDe == null
        ? const DefinicionProcedimiento(nombre: '')
        : _plantilla(copiarDe).ultima.definicion;
    final d = base.copyWith(
      nombre: n,
      familia: familia.trim(),
      usaAnestesico: usaAnestesico,
      usaSolucion: usaSolucion,
    );
    final p = PlantillaProcedimiento(
      id: 'proc-${nuevoUuid()}',
      versiones: [VersionProcedimiento(version: 1, definicion: d)],
    );
    await _repo.guardar(PlantillaProcedimiento.coleccion, p.id, p.aMapa());
    _plantillas[p.id] = p;
    await registrarEnBitacora(
      _repo,
      AccionBitacora.crearProcedimiento,
      fecha: reloj.ahora(),
    );
    return p;
  }

  Future<PlantillaProcedimiento> guardarBorrador(
    String id,
    DefinicionProcedimiento d,
  ) async {
    if (d.nombre.trim().isEmpty) throw StateError('Escribe el nombre.');
    final nueva = _plantilla(id).conBorrador(d);
    await _repo.guardar(PlantillaProcedimiento.coleccion, id, nueva.aMapa());
    _plantillas[id] = nueva;
    return nueva;
  }

  /// Aprueba el borrador. Lanza [StateError] si le falta algo del
  /// protocolo (ver [DefinicionProcedimiento.faltantes]).
  Future<PlantillaProcedimiento> aprobar(String id) async {
    final nueva = _plantilla(id).aprobada(reloj.ahora());
    await _repo.guardar(PlantillaProcedimiento.coleccion, id, nueva.aMapa());
    _plantillas[id] = nueva;
    return nueva;
  }

  // ─────────────────── Impresión y consentimientos ───────────────────

  /// La versión [version] de [id] (la vigente, una anterior o el borrador).
  VersionProcedimiento versionDe(String id, int version) {
    final v = _plantilla(id).version(version);
    if (v == null) throw StateError('No existe esa versión.');
    return v;
  }

  /// El protocolo de la versión [version] de [id] en PDF, con su estado
  /// (un borrador sale marcado) y la fecha de impresión.
  Future<Uint8List> protocoloPdf(
    String id, {
    required int version,
    required Medico medico,
    required Pais pais,
    FuentesPdf? fuentes,
  }) {
    final v = versionDe(id, version);
    final d = v.definicion;
    final copia = instantaneaMedico(medico, pais: pais);
    return generarPdfDocumento(
      ContenidoDocumentoPdf(
        titulo: 'Protocolo de ${d.nombre}',
        cuerpo: textoProtocolo(d),
        fechaHora: reloj.ahora(),
        version: v.version,
        filas: [
          (
            'Versión',
            v.aprobada
                ? 'v${v.version}, aprobada el ${formatoFecha(v.aprobadaEn!)}'
                : 'v${v.version} · BORRADOR – sin aprobar: no se usa con '
                      'pacientes',
          ),
          (
            'Familia de técnicas',
            d.familia.trim().isEmpty ? '—' : d.familia.trim(),
          ),
          (
            'Lleva',
            [
              d.usaAnestesico ? 'anestésico local' : 'sin anestésico',
              d.usaSolucion ? 'solución por zona' : 'sin solución',
            ].join(' · '),
          ),
        ],
        medico: medico.configurado ? Autor.desdeMapa(copia.autor) : null,
        recursos: copia.recursos,
        conFirmaPaciente: false,
      ),
      fuentes: fuentes,
    );
  }

  /// La hoja de la lista de verificación previa de la versión [version].
  Future<Uint8List> listaVerificacionPdf(
    String id, {
    required int version,
    required Medico medico,
    required Pais pais,
    FuentesPdf? fuentes,
  }) {
    final v = versionDe(id, version);
    final copia = instantaneaMedico(
      medico,
      pais: pais,
      logo: false,
      firma: false,
      sello: false,
    );
    return generarPdfListaVerificacion(
      procedimiento: v.definicion.nombre,
      version: v.version,
      borrador: !v.aprobada,
      items: v.definicion.listaVerificacion,
      impresa: reloj.ahora(),
      medico: medico.configurado ? Autor.desdeMapa(copia.autor) : null,
      fuentes: fuentes,
    );
  }

  /// Consentimiento informado de muestra de [id]: el texto con su
  /// procedimiento, riesgos y alternativas, y lo del paciente (zonas,
  /// fecha, nombre) en blanco. Para leerlo antes; se firma en la ficha.
  Future<Uint8List> consentimientoMuestraPdf(
    String id, {
    required Medico medico,
    required Pais pais,
    FuentesPdf? fuentes,
  }) {
    final p = _plantilla(id);
    final d = (p.vigente ?? p.ultima).definicion;
    final c = _configuracion();
    return _documentos.muestraPdf(
      TipoPlantilla.consentimientoInformado,
      valoresExtra: {
        'procedimiento': d.nombre,
        'zonas': '',
        'sesiones': d.numeroSesiones == null ? '' : '${d.numeroSesiones}',
        'producto': d.usaSolucion ? d.componentes.join(', ') : '',
        'riesgos': d.riesgos,
        'alternativas': sinPuntoFinal(d.alternativas),
        'codigoReps': c.codigoReps,
        'habilitacion': c.habilitacion,
        'poliza': c.textoPoliza,
        'certificacion': certificacionPara(d.familia),
      },
      filas: [
        if (!p.usable)
          ('Procedimiento', '${d.nombre} en borrador: sin aprobar todavía'),
      ],
      medico: medico,
      pais: pais,
      fuentes: fuentes,
    );
  }

  /// Los consentimientos informados firmados de todos los pacientes, del
  /// más reciente al más viejo.
  List<DocumentoConsultorio> get consentimientosFirmados =>
      _documentos.documentosDeTipo(TipoPlantilla.consentimientoInformado);

  /// La definición vigente de [id]. Lanza [StateError] si no está
  /// aprobada (una plantilla sin aprobar no se usa).
  VersionProcedimiento vigente(String id) {
    final p = _plantilla(id);
    final v = p.vigente;
    if (v == null) {
      throw StateError(
        'La plantilla «${p.nombre}» no está aprobada: escribe tu protocolo '
        'y apruébala en Procedimientos.',
      );
    }
    return v;
  }

  // ─────────────────────────── Valoraciones ───────────────────────────

  Valoracion? valoracion(String id) => _valoraciones[id];

  /// Las de la ficha (y de las unidas a ella), de la más vieja a la más
  /// reciente.
  List<Valoracion> valoracionesDe(String pacienteId) {
    final ids = _indice.idsUnidos(pacienteId);
    return [
      for (final v in _valoraciones.values)
        if (ids.contains(v.pacienteId)) v,
    ]..sort((a, b) => a.fecha.compareTo(b.fecha));
  }

  /// Borrador de una valoración nueva con la plantilla vigente: los ítems
  /// sin responder y el peso y la talla de la última medición. Lanza
  /// [StateError] si la plantilla no está aprobada o por la edad.
  Valoracion nuevaValoracion(FichaPaciente ficha, String plantillaId) {
    final ahora = reloj.ahora();
    final bloqueo = bloqueoPorEdad(ficha, ahora);
    if (bloqueo != null) throw StateError(bloqueo);
    final v = vigente(plantillaId);
    final d = v.definicion;
    double? ultimo(double? Function(Medicion m) campo) {
      for (final m in _seguimiento.medicionesDe(ficha.id).reversed) {
        final x = campo(m);
        if (x != null) return x;
      }
      return null;
    }

    return Valoracion(
      id: '',
      pacienteId: ficha.id,
      plantillaId: plantillaId,
      version: v.version,
      fecha: ahora,
      creado: ahora,
      edad: edadConFechaNacimiento(ficha, ahora),
      peso: ultimo((m) => m.peso),
      talla: ultimo((m) => m.talla),
      respuestas: [for (final i in d.items) RespuestaValoracion(item: i)],
      tamizajes: [
        for (final t in d.tamizajes)
          TamizajeAplicado(
            instrumento: t,
            respuestas: List<int?>.filled(t.numeroItems, null),
          ),
      ],
    );
  }

  /// Sella la valoración como evolución en la historia más reciente de la
  /// ficha (pregunta 29) y la guarda. Lanza [StateError] si algo no
  /// cuadra (edad, plantilla, respuestas, resultado o motivo).
  Future<(Valoracion, EvolucionSellada)> sellarValoracion(
    Valoracion v,
    FichaPaciente ficha, {
    required Medico medico,
    required Pais pais,
    FuentesPdf? fuentes,
  }) async {
    if (v.sellada) throw StateError('La valoración ya está sellada.');
    final ahora = reloj.ahora();
    final bloqueo = bloqueoPorEdad(ficha, ahora);
    if (bloqueo != null) throw StateError(bloqueo);
    final version = vigente(v.plantillaId);
    if (version.version != v.version) {
      throw StateError(
        'La plantilla cambió de versión: empieza la valoración de nuevo.',
      );
    }
    final problemas = problemasValoracion(v);
    if (problemas.isNotEmpty) throw StateError(problemas.first);
    final d = version.definicion;
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final lista = v.copyWith(
      fecha: ahora,
      edad: edadConFechaNacimiento(ficha, ahora),
      vigenteHasta: v.resultado == ResultadoValoracion.apto
          ? hoy.add(Duration(days: d.vigenciaDias))
          : null,
    );
    final sellada = await sellarEvolucionEnHistoria(
      _indice,
      pacienteId: ficha.id,
      texto: textoValoracion(lista, d, version: version.version),
      medico: medico,
      pais: pais,
      ahora: ahora,
      fuentes: fuentes,
    );
    final id = nuevoUuid();
    final guardada = lista.copyWith(
      id: id,
      historiaId: sellada.historiaId,
      revision: sellada.revision,
      huellaEvolucion: sellada.huella,
    );
    await _repo.guardar(Valoracion.coleccion, id, guardada.aMapa());
    _valoraciones[id] = guardada;
    return (guardada, sellada);
  }

  // ──────────────────── Consentimiento informado ────────────────────

  /// Los consentimientos informados de la ficha para [plantillaId], del
  /// más viejo al más reciente.
  List<DocumentoConsultorio> consentimientosDe(
    String pacienteId,
    String plantillaId,
  ) => [
    for (final d in _documentos.documentosDe(pacienteId))
      if (d.tipo == TipoPlantilla.consentimientoInformado &&
          d.plan?.plantillaId == plantillaId)
        d,
  ]..sort((a, b) => a.fechaHora.compareTo(b.fechaHora));

  /// El consentimiento vigente (sin revocar ni anular) más reciente.
  DocumentoConsultorio? consentimientoVigente(
    String pacienteId,
    String plantillaId,
  ) => consentimientosDe(
    pacienteId,
    plantillaId,
  ).where((d) => d.vigente).lastOrNull;

  /// Un plan para empezar: las zonas de la última valoración, el número de
  /// sesiones del protocolo y sus componentes como producto.
  PlanTratamiento planSugerido(String pacienteId, String plantillaId) {
    final v = vigente(plantillaId);
    final d = v.definicion;
    final ultima = ultimaValoracion(valoracionesDe(pacienteId), plantillaId);
    return PlanTratamiento(
      plantillaId: plantillaId,
      version: v.version,
      procedimiento: d.nombre,
      zonas: [
        for (final z in ultima?.zonas ?? const <ZonaValorada>[])
          if (d.zonas.contains(z.zona)) z.zona,
      ],
      sesiones: d.numeroSesiones ?? 1,
      producto: d.usaSolucion ? d.componentes.join(', ') : '',
    );
  }

  /// Valores de los marcadores del consentimiento para [plan].
  Map<String, String> valoresConsentimiento(PlanTratamiento plan) {
    final d = vigente(plan.plantillaId).definicion;
    final c = _configuracion();
    return {
      'procedimiento': plan.procedimiento,
      'zonas': plan.textoZonas,
      'sesiones': '${plan.sesiones}',
      'producto': plan.producto,
      'riesgos': d.riesgos,
      'alternativas': sinPuntoFinal(d.alternativas),
      'codigoReps': c.codigoReps,
      'habilitacion': c.habilitacion,
      'poliza': c.textoPoliza,
      'certificacion': certificacionPara(d.familia),
    };
  }

  /// Texto de la certificación vigente en la técnica para el
  /// consentimiento; vacío si no hay.
  String certificacionPara(String familia) {
    final c = certificacionVigente(familia);
    if (c == null) return '';
    return '${c.familia}, ${c.entidad}, desde el ${formatoFecha(c.fecha)}'
        '${c.vigenteHasta == null ? '' : ' (vigente hasta el ${formatoFecha(c.vigenteHasta!)})'}';
  }

  // ─────────────────────────── Certificaciones ───────────────────────────

  /// Las certificaciones (también las retiradas), de la más reciente a la
  /// más vieja.
  List<Certificacion> get certificaciones =>
      _certificaciones.values.toList()
        ..sort((a, b) => b.fecha.compareTo(a.fecha));

  /// La certificación vigente hoy para [familia], o `null`.
  Certificacion? certificacionVigente(String familia) {
    final clave = claveFamilia(familia);
    final hoy = reloj.ahora();
    return certificaciones
        .where((c) => claveFamilia(c.familia) == clave && c.vigenteEn(hoy))
        .firstOrNull;
  }

  /// Registra una certificación (sin [Certificacion.id]) con su soporte
  /// opcional (PDF o foto, cifrado).
  Future<Certificacion> guardarCertificacion(
    Certificacion c, {
    Uint8List? soporte,
    String? tipoSoporte,
  }) async {
    if (c.familia.trim().isEmpty) throw StateError('Escribe la técnica.');
    if (c.entidad.trim().isEmpty) throw StateError('Escribe la entidad.');
    if (c.vigenteHasta != null && c.vigenteHasta!.isBefore(c.fecha)) {
      throw StateError('La vigencia termina antes de la fecha.');
    }
    final id = c.id.isEmpty ? nuevoUuid() : c.id;
    if (soporte != null) {
      await _repo.guardarBinario(Certificacion.tipoBinario, id, soporte);
    }
    final guardada = c.copyWith(
      id: id,
      soporte: soporte == null ? c.soporte : tipoSoporte,
    );
    await _repo.guardar(Certificacion.coleccion, id, guardada.aMapa());
    _certificaciones[id] = guardada;
    await registrarEnBitacora(
      _repo,
      AccionBitacora.guardarCertificacion,
      fecha: reloj.ahora(),
    );
    return guardada;
  }

  Future<Uint8List?> soporteCertificacion(String id) =>
      _repo.leerBinario(Certificacion.tipoBinario, id);

  /// La retira (no se borra; queda con fecha).
  Future<void> retirarCertificacion(String id) async {
    final c = _certificaciones[id];
    if (c == null || c.retiradaEn != null) return;
    final r = c.copyWith(retiradaEn: reloj.ahora());
    await _repo.guardar(Certificacion.coleccion, id, r.aMapa());
    _certificaciones[id] = r;
    await registrarEnBitacora(
      _repo,
      AccionBitacora.retirarCertificacion,
      fecha: reloj.ahora(),
    );
  }

  // ─────────────────────────── Sesiones ───────────────────────────

  Sesion? sesion(String id) => _sesiones[id];

  /// Las sesiones selladas de la ficha (y de las unidas), de la más vieja
  /// a la más reciente.
  /// Todas las sesiones y valoraciones (para el volumen por técnica).
  Iterable<Sesion> get todasLasSesiones => _sesiones.values;
  Iterable<Valoracion> get todasLasValoraciones => _valoraciones.values;

  List<Sesion> sesionesDe(String pacienteId, {String? plantillaId}) {
    final ids = _indice.idsUnidos(pacienteId);
    return [
      for (final s in _sesiones.values)
        if (ids.contains(s.pacienteId) &&
            (plantillaId == null || s.plantillaId == plantillaId))
          s,
    ]..sort((a, b) => a.fecha.compareTo(b.fecha));
  }

  /// Borrador de una sesión nueva: el plan del consentimiento vigente (sus
  /// zonas y el número de la sesión), el protocolo (componentes,
  /// anestésico, indicaciones y control), el último peso y la póliza.
  /// Lanza [StateError] si la plantilla no está aprobada.
  Sesion nuevaSesion(FichaPaciente ficha, String plantillaId) {
    final v = vigente(plantillaId);
    final d = v.definicion;
    final ahora = reloj.ahora();
    final hoy = DateTime(ahora.year, ahora.month, ahora.day);
    final consentimiento = consentimientoVigente(ficha.id, plantillaId);
    final plan = consentimiento?.plan;
    final hechas = consentimiento == null
        ? 0
        : sesionesDe(
            ficha.id,
            plantillaId: plantillaId,
          ).where((s) => s.consentimientoId == consentimiento.id).length;
    final valoracion = ultimaValoracion(valoracionesDe(ficha.id), plantillaId);
    Medicion? conPeso;
    for (final m in _seguimiento.medicionesDe(ficha.id).reversed) {
      if (m.peso != null) {
        conPeso = m;
        break;
      }
    }
    final a = d.usaAnestesico ? d.anestesicos.firstOrNull : null;
    final borrador = Sesion(
      id: '',
      pacienteId: ficha.id,
      plantillaId: plantillaId,
      version: v.version,
      fecha: ahora,
      numero: hechas + 1,
      sesionesPlan: plan?.sesiones ?? d.numeroSesiones ?? 1,
      valoracionId: valoracion?.id,
      consentimientoId: consentimiento?.id,
      consentimientoNumero: consentimiento?.numero ?? '',
      verificacion: {for (final i in d.listaVerificacion) i: false},
      zonas: [
        for (final z in plan?.zonas ?? const <String>[]) ZonaSesion(zona: z),
      ],
      componentes: [
        if (d.usaSolucion)
          for (final c in d.componentes) ComponenteSesion(nombre: c),
      ],
      anestesico: a == null
          ? null
          : AnestesicoSesion(
              nombre: a.nombre,
              concentracionMgMl: a.concentracionMgMl ?? 0,
              maximoMgKg: a.maximoMgKg ?? 0,
            ),
      pesoKg: conPeso?.peso,
      fechaPeso: conPeso == null
          ? null
          : DateTime(
              conPeso.fecha.year,
              conPeso.fecha.month,
              conPeso.fecha.day,
            ),
      indicaciones: d.indicacionesPosteriores,
      control: d.diasControl == null
          ? null
          : hoy.add(Duration(days: d.diasControl!)),
      poliza: _configuracion().textoPoliza,
    );
    return _inventario?.sugerirLotes(borrador) ?? borrador;
  }

  /// Aplica las reglas a [s] (ver [evaluarSesion]) y las del inventario.
  EvaluacionSesion evaluar(Sesion s, FichaPaciente ficha) {
    final p = plantilla(s.plantillaId);
    if (p == null) {
      return const EvaluacionSesion(
        bloqueos: ['No existe el procedimiento.'],
        avisos: [],
      );
    }
    final familia = (p.vigente ?? p.ultima).definicion.familia;
    final e = evaluarSesion(
      s: s,
      ficha: ficha,
      plantilla: p,
      valoracion: ultimaValoracion(valoracionesDe(ficha.id), s.plantillaId),
      consentimientos: consentimientosDe(ficha.id, s.plantillaId),
      anterior: sesionesDe(ficha.id, plantillaId: s.plantillaId).lastOrNull,
      certificada: certificacionVigente(familia) != null,
      ahora: reloj.ahora(),
    );
    final inv = _inventario?.evaluarSesion(s);
    if (inv == null) return e;
    return EvaluacionSesion(
      bloqueos: [...e.bloqueos, ...inv.bloqueos],
      avisos: [...e.avisos, ...inv.avisos],
    );
  }

  /// Sella la sesión como evolución en la historia (pregunta 35) y la
  /// guarda. Con [registrarPeso], el peso de hoy queda como medición.
  /// Lanza [StateError] con el primer bloqueo. Sin certificación vigente,
  /// el aviso queda en la sesión y en la bitácora (pregunta 36).
  Future<(Sesion, EvolucionSellada)> sellarSesion(
    Sesion s,
    FichaPaciente ficha, {
    required Medico medico,
    required Pais pais,
    bool registrarPeso = false,
    FuentesPdf? fuentes,
  }) async {
    if (s.sellada) throw StateError('La sesión ya está sellada.');
    final e = evaluar(s, ficha);
    if (!e.permiteSellar) throw StateError(e.bloqueos.first);
    final ahora = reloj.ahora();
    final version = vigente(s.plantillaId);
    if (version.version != s.version) {
      throw StateError(
        'La plantilla cambió de versión: empieza la sesión de nuevo.',
      );
    }
    final certificada =
        certificacionVigente(version.definicion.familia) != null;
    final lista = s.copyWith(fecha: ahora, avisos: e.avisos);
    if (registrarPeso && s.pesoKg != null) {
      await _seguimiento.guardarMedicion(
        Medicion(
          id: '',
          pacienteId: ficha.id,
          fecha: ahora,
          creado: ahora,
          peso: s.pesoKg,
          notas: 'Tomado para la ${s.titulo.toLowerCase()}',
        ),
      );
    }
    final sellada = await sellarEvolucionEnHistoria(
      _indice,
      pacienteId: ficha.id,
      texto: textoSesion(lista, version.definicion, version: version.version),
      medico: medico,
      pais: pais,
      ahora: ahora,
      proximoControl: s.control,
      fuentes: fuentes,
    );
    final id = nuevoUuid();
    final guardada = lista.copyWith(
      id: id,
      historiaId: sellada.historiaId,
      revision: sellada.revision,
      huellaEvolucion: sellada.huella,
    );
    await _repo.guardar(Sesion.coleccion, id, guardada.aMapa());
    _sesiones[id] = guardada;
    await _inventario?.descontarSesion(guardada);
    await registrarEnBitacora(
      _repo,
      certificada
          ? AccionBitacora.sellarSesion
          : AccionBitacora.sesionSinCertificacion,
      fecha: ahora,
      resumen: certificada ? '' : version.definicion.familia,
    );
    return (guardada, sellada);
  }

  /// Problemas del plan antes de firmar. Vacía: se puede.
  List<String> problemasPlan(PlanTratamiento plan) {
    final d = vigente(plan.plantillaId).definicion;
    return [
      if (plan.zonas.isEmpty) 'Elige al menos una zona.',
      for (final z in plan.zonas)
        if (!d.zonas.contains(z)) 'La zona «$z» no está en el protocolo.',
      if (plan.sesiones < 1) 'Indica el número de sesiones.',
      if (d.numeroSesiones != null && plan.sesiones > d.numeroSesiones!)
        'El protocolo permite hasta ${d.numeroSesiones} sesiones.',
      if (plan.producto.trim().isEmpty) 'Escribe el producto o la solución.',
    ];
  }

  /// Firma el consentimiento informado de [plan] (pregunta 39). Lanza
  /// [StateError] por la edad, la plantilla o el plan.
  Future<DocumentoFirmado> firmarConsentimiento({
    required FichaPaciente ficha,
    required PlanTratamiento plan,
    required Uint8List firmaPng,
    required Medico medico,
    required Pais pais,
    bool incluirFirma = true,
    bool incluirSello = true,
    FuentesPdf? fuentes,
  }) {
    final bloqueo = bloqueoPorEdad(ficha, reloj.ahora());
    if (bloqueo != null) throw StateError(bloqueo);
    final problemas = problemasPlan(plan);
    if (problemas.isNotEmpty) throw StateError(problemas.first);
    return _documentos.firmarDocumento(
      TipoPlantilla.consentimientoInformado,
      ficha: ficha,
      firmaPng: firmaPng,
      medico: medico,
      pais: pais,
      valoresExtra: valoresConsentimiento(plan),
      datosExtra: {'plan': plan.aMapa()},
      incluirFirma: incluirFirma,
      incluirSello: incluirSello,
      fuentes: fuentes,
    );
  }
}

String _zona(ZonaValorada z) => [
  z.zona,
  z.pinzable
      ? 'grasa pinzable ${formatoNumero(z.pinzableCm ?? 0)} cm'
      : 'sin grasa pinzable',
  'elasticidad ${z.elasticidad.etiqueta.toLowerCase()}',
  'flacidez ${z.flacidez}',
].join(', ');

/// Texto que se sella como evolución (todo lo clínico de la valoración).
String textoValoracion(
  Valoracion v,
  DefinicionProcedimiento d, {
  required int version,
}) {
  final contra = [
    for (final r in v.respuestas)
      if (r.si == true && r.item.efecto != EfectoItem.precaucion)
        '${r.item.texto} (${r.item.efecto.etiqueta.toLowerCase()})'
            '${r.nota.trim().isEmpty ? '' : ': ${r.nota.trim()}'}',
  ];
  final precauciones = [
    for (final r in v.respuestas)
      if (r.si == true && r.item.efecto == EfectoItem.precaucion)
        '${r.item.texto}: ${r.nota.trim()}',
  ];
  final imc = v.imc;
  final r = v.resultado!;
  return [
    'Valoración para ${d.nombre} (plantilla v$version).',
    if (v.edad != null) 'Edad ${v.edad} años.',
    [
      if (v.peso != null) 'Peso ${formatoNumero(v.peso!)} kg',
      if (v.talla != null) 'talla ${formatoNumero(v.talla!)} cm',
      if (imc != null) 'IMC ${formatoNumero(imc, decimales: 1)}',
    ].join(', ').let((s) => s.isEmpty ? '' : '$s.'),
    'Zonas: ${v.zonas.map(_zona).join('; ')}.',
    'Expectativas ${v.expectativasRealistas! ? 'realistas' : 'no realistas'}'
        '${v.notaExpectativas.trim().isEmpty ? '' : ' (${v.notaExpectativas.trim()})'}.',
    'Contraindicaciones: ${contra.isEmpty ? 'ninguna' : contra.join('; ')}.',
    if (precauciones.isNotEmpty) 'Precauciones: ${precauciones.join('; ')}.',
    if (v.tamizajes.isNotEmpty)
      'Tamizaje: ${v.tamizajes.map((t) => t.texto).join('; ')}.',
    'Resultado: ${r.etiqueta.toUpperCase()}'
        '${v.vigenteHasta == null ? '' : ' (vigente hasta el ${formatoFecha(v.vigenteHasta!)})'}.',
    if (v.motivo.trim().isNotEmpty) 'Motivo: ${v.motivo.trim()}.',
    if (v.recomendacion.trim().isNotEmpty)
      'Recomendación: ${v.recomendacion.trim()}.',
  ].where((s) => s.isNotEmpty).join(' ');
}

/// [t] sin espacios a los lados ni punto final: en el consentimiento la
/// plantilla pone el punto («{{alternativas}}. También puedo…»), y así no
/// queda «..».
String sinPuntoFinal(String t) =>
    t.trim().replaceFirst(RegExp(r'[\s.;]+$'), '');

/// [t] sin espacios a los lados y con un solo punto final (el médico suele
/// escribirlo; así no queda «..» en el texto sellado).
String _frase(String t) {
  final limpio = t.trim().replaceFirst(RegExp(r'[\s.;]+$'), '');
  return limpio.isEmpty ? '' : '$limpio.';
}

String _lote(LoteSesion l) =>
    'lote ${l.lote.trim()}, vence ${l.vence == null ? '—' : formatoFecha(l.vence!)}';

/// Texto que se sella como evolución: todo lo clínico de la sesión
/// (pregunta 35), porque el PDF es el registro legal.
String textoSesion(
  Sesion s,
  DefinicionProcedimiento d, {
  required int version,
}) {
  final a = s.anestesico;
  final marcados = s.verificacion.values.where((v) => v).length;
  return [
    '${s.titulo} de ${d.nombre} (plantilla v$version).',
    if (s.consentimientoNumero.isNotEmpty)
      'Consentimiento ${s.consentimientoNumero}.',
    'Lista de verificación previa completa ($marcados/${s.verificacion.length}).',
    if (d.usaSolucion)
      'Zonas: ${s.zonas.map((z) => '${z.zona} ${formatoNumero(z.volumenMl ?? 0)} mL').join('; ')} '
          '(total ${formatoNumero(s.volumenTotalMl)} mL).'
    else
      'Zonas: ${s.zonas.map((z) => z.zona).join('; ')}.',
    if (s.componentes.isNotEmpty)
      'Solución: ${s.componentes.map((c) => '${c.nombre} (${_lote(c.lote)})').join('; ')}.',
    if (a != null)
      'Anestésico: ${a.nombre} ${formatoNumero(a.concentracionMgMl)} mg/mL, '
          '${formatoNumero(a.volumenMl ?? 0)} mL (${_lote(a.lote)}): '
          '${textoDosis(a, s.pesoKg)} con peso de ${formatoNumero(s.pesoKg ?? 0)} kg '
          'del ${s.fechaPeso == null ? '—' : formatoFecha(s.fechaPeso!)}; máximo del protocolo '
          '${formatoNumero(a.maximoMgKg)} mg/kg.',
    if (!s.equipo.vacio)
      'Equipo: ${[if (s.equipo.nombre.trim().isNotEmpty) s.equipo.nombre.trim(), if (s.equipo.serie.trim().isNotEmpty) 'serie ${s.equipo.serie.trim()}', if (s.equipo.registroInvima.trim().isNotEmpty) 'Invima ${s.equipo.registroInvima.trim()}', if (s.equipo.parametros.trim().isNotEmpty) 'parámetros: ${s.equipo.parametros.trim()}'].join(', ')}.',
    if (s.insumos.isNotEmpty)
      'Insumos: ${s.insumos.map((i) => '${i.nombre} × ${formatoNumero(i.cantidad)} (${_lote(i.lote)})').join('; ')}.',
    'Duración: ${s.duracionMin} min.',
    'Eventos adversos: ${_frase(s.eventosAdversos)}',
    if (s.indicaciones.trim().isNotEmpty)
      'Indicaciones: ${_frase(s.indicaciones.replaceAll('\n', '; '))}',
    if (s.poliza.trim().isNotEmpty) 'Póliza: ${_frase(s.poliza)}',
    for (final a in s.avisos) 'Aviso: $a',
    if (s.control != null) 'Control: ${formatoFecha(s.control!)}.',
  ].join(' ');
}

extension _Let<T> on T {
  R let<R>(R Function(T) f) => f(this);
}
