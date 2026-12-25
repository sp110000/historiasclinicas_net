// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import '../ihce/reloj.dart';
import '../utils/ids.dart';
import 'agenda/agenda.dart';
import 'caja/caja.dart';
import 'inventario/inventario.dart';
import 'verificar/verificar.dart';
import 'almacen/almacen.dart';
import 'almacen/navegador.dart';
import 'documentos/documentos.dart';
import 'documentos/lectura_adjuntos.dart';
import 'imagenes/imagenes.dart';
import 'peso/programas.dart';
import 'procedimientos/procedimientos.dart';
import 'seguimiento/seguimiento.dart';
import 'indice/indice_pacientes.dart';
import '../models/paciente.dart';
import 'modelos/registro_historia.dart';
import 'modelos/configuracion.dart';
import 'repositorio/bitacora.dart';
import 'repositorio/migraciones.dart';
import 'repositorio/repositorio.dart';
import 'respaldo/paquete.dart';
import 'respaldo/respaldo.dart';
import 'seguridad/boveda.dart';
import 'seguridad/llavero.dart';
import 'seguridad/motor_aes.dart';
import 'sincronizacion/combinador.dart';
import 'sincronizacion/equipos.dart';
import 'sincronizacion/espacio.dart';
import 'sincronizacion/segmento.dart';
import 'sincronizacion/sincronizador.dart';
import 'sincronizacion/version.dart';

/// El consultorio ya está abierto en otra pestaña de este navegador.
class OtraPestanaAbierta implements Exception {
  const OtraPestanaAbierta();

  @override
  String toString() => 'OtraPestanaAbierta';
}

/// Historia guardada o abierta con el consultorio bloqueado: se registra
/// en el índice al desbloquearlo. Solo vive en memoria (nunca se escribe en
/// claro); si se cierra la pestaña antes, el PDF se puede importar.
class HistoriaPendiente {
  const HistoriaPendiente({
    required this.datos,
    required this.revision,
    required this.origen,
    this.nombreArchivo = '',
    this.bytesPdf,
  });

  final Map<String, Object?> datos;
  final int revision;
  final OrigenArchivo origen;
  final String nombreArchivo;
  final Uint8List? bytesPdf;
}

/// Receta emitida con el consultorio bloqueado: se registra al
/// desbloquearlo. Solo en memoria, como [HistoriaPendiente].
class RecetaPendiente {
  const RecetaPendiente({
    required this.recetaId,
    required this.paciente,
    required this.fecha,
    required this.bytesPdf,
    this.numero,
    this.historiaId = '',
    this.items = const [],
    this.indicaciones = '',
    this.nombreArchivo = '',
  });

  final String recetaId;
  final Paciente paciente;
  final DateTime fecha;
  final Uint8List bytesPdf;
  final String? numero;
  final String historiaId;
  final List<String> items;
  final String indicaciones;
  final String nombreArchivo;
}

/// Punto de entrada del consultorio, sin interfaz: bóveda, repositorio,
/// migraciones, ajustes, bitácora y respaldo.
class ServicioConsultorio {
  ServicioConsultorio({
    required AlmacenConsultorio almacen,
    required this.motor,
    required CandadoPestanas candado,
    FabricaLlavero? fabrica,
    this.reloj = const RelojSistema(),
    this.versionApp = '',
  }) : _candado = candado,
       _fabrica = fabrica ?? FabricaLlavero(motor) {
    boveda = Boveda(
      almacen: almacen,
      motor: motor,
      fabrica: _fabrica,
      reloj: reloj,
    );
    repositorio = RepositorioConsultorio(boveda)
      ..instante = () => reloj.ahora().millisecondsSinceEpoch;
    indice = IndicePacientes(repositorio, reloj: reloj);
    documentos = DocumentosConsultorio(repositorio, indice, reloj: reloj);
    seguimiento = SeguimientoConsultorio(
      repositorio,
      indice,
      documentos,
      reloj: reloj,
    );
    peso = ProgramasPeso(repositorio, indice, reloj: reloj);
    inventario = InventarioConsultorio(repositorio, reloj: reloj);
    verificaciones = VerificacionesConsultorio(repositorio, reloj: reloj);
    procedimientos = ProcedimientosConsultorio(
      repositorio,
      indice,
      seguimiento,
      documentos,
      configuracion: () => _configuracion,
      inventario: inventario,
      reloj: reloj,
    );
    agenda = AgendaConsultorio(
      repositorio,
      indice,
      procedimientos,
      reloj: reloj,
    );
    caja = CajaConsultorio(
      repositorio,
      indice,
      procedimientos,
      serie: () => documentos.serie,
      inventario: inventario,
      reloj: reloj,
    );
    imagenes = ImagenesConsultorio(
      repositorio,
      indice,
      serie: () => documentos.serie,
      reloj: reloj,
    );
  }

  final MotorAes motor;
  final CandadoPestanas _candado;
  final FabricaLlavero _fabrica;
  final Reloj reloj;
  final String versionApp;

  late final Boveda boveda;
  late final RepositorioConsultorio repositorio;

  /// Fichas e historias descifradas; vacío mientras está bloqueado.
  late final IndicePacientes indice;

  /// Plantillas y documentos firmados; vacío mientras está bloqueado.
  late final DocumentosConsultorio documentos;

  /// Mediciones y fotos; vacío mientras está bloqueado.
  late final SeguimientoConsultorio seguimiento;

  /// Programas de peso, catálogo GLP-1 y plantillas de plan.
  late final ProgramasPeso peso;

  /// Plantillas de procedimiento, valoraciones y sesiones.
  late final ProcedimientosConsultorio procedimientos;

  /// Citas, horario y bloqueos (5.5).
  late final AgendaConsultorio agenda;

  /// Catálogo, cobros, recibos, paquetes, créditos y cierres (5.6).
  late final CajaConsultorio caja;

  /// Estudios de imágenes (informes ecográficos).
  late final ImagenesConsultorio imagenes;

  /// Insumos, lotes y movimientos (5.7).
  late final InventarioConsultorio inventario;

  /// Notas «VERIFICAR» marcadas como verificadas (5.8, pregunta 50).
  late final VerificacionesConsultorio verificaciones;

  final _pendientes = <HistoriaPendiente>[];
  final _recetasPendientes = <RecetaPendiente>[];

  /// Historias y recetas que esperan a que se desbloquee el consultorio.
  int get historiasPendientes => _pendientes.length;
  int get recetasPendientes => _recetasPendientes.length;

  ConfiguracionConsultorio _configuracion = const ConfiguracionConsultorio();

  ConfiguracionConsultorio get configuracion => _configuracion;

  AlmacenConsultorio get almacen => boveda.almacen;

  Future<EstadoBoveda> estado() => boveda.leerEstado();

  Future<InfoRespaldo?> infoRespaldo() => leerInfoRespaldo(almacen);

  /// Toma el candado, migra el esquema y carga los ajustes. Si algo falla,
  /// vuelve a bloquear.
  Future<void> _alAbrir(AccionBitacora accion) async {
    try {
      if (!await _candado.tomar()) throw const OtraPestanaAbierta();
      repositorio
        ..olvidarVersiones()
        ..equipo = await _identidad();
      await migrar(repositorio);
      await _cargarTodo();
      documentos.serie = await _serie();
      await registrarEnBitacora(repositorio, accion, fecha: reloj.ahora());
    } catch (_) {
      _cerrarSesion();
      rethrow;
    }
    await _registrarPendientes();
  }

  Future<void> _cargarTodo() async {
    final c = await repositorio.leer(
      ConfiguracionConsultorio.coleccion,
      ConfiguracionConsultorio.id,
    );
    _configuracion = c == null
        ? const ConfiguracionConsultorio()
        : ConfiguracionConsultorio.desdeMapa(c);
    await indice.cargar();
    await documentos.cargar();
    await seguimiento.cargar();
    await peso.cargar();
    await procedimientos.cargar();
    await agenda.cargar();
    await caja.cargar();
    await inventario.cargar();
    await verificaciones.cargar();
    await imagenes.cargar();
  }

  Future<void> _registrarPendientes() async {
    while (_recetasPendientes.isNotEmpty && boveda.desbloqueada) {
      try {
        await _registrarReceta(_recetasPendientes.removeAt(0));
      } on Object {
        // Sin paciente reconocible: la receta sigue en su PDF.
      }
    }
    while (_pendientes.isNotEmpty && boveda.desbloqueada) {
      final p = _pendientes.removeAt(0);
      try {
        await indice.registrarHistoria(
          p.datos,
          revision: p.revision,
          origen: p.origen,
          nombreArchivo: p.nombreArchivo,
          bytesPdf: p.bytesPdf,
        );
      } on Object {
        // Datos que no son una historia: no hay nada que registrar.
      }
    }
  }

  /// Registra en el índice una historia que se guardó o se abrió. Con el
  /// consultorio bloqueado la deja pendiente y devuelve `null`.
  Future<ResultadoRegistro?> registrarHistoria(HistoriaPendiente h) async {
    if (!boveda.desbloqueada) {
      _pendientes
        ..removeWhere(
          (p) => p.datos['id'] == h.datos['id'] && p.revision <= h.revision,
        )
        ..add(h);
      return null;
    }
    return indice.registrarHistoria(
      h.datos,
      revision: h.revision,
      origen: h.origen,
      nombreArchivo: h.nombreArchivo,
      bytesPdf: h.bytesPdf,
    );
  }

  /// Registra una receta emitida. Con el consultorio bloqueado la deja
  /// pendiente y devuelve `null`; si no, devuelve la ficha.
  Future<String?> registrarReceta(RecetaPendiente r) async {
    if (!boveda.desbloqueada) {
      _recetasPendientes
        ..removeWhere((p) => p.recetaId == r.recetaId)
        ..add(r);
      return null;
    }
    return _registrarReceta(r);
  }

  Future<String> _registrarReceta(RecetaPendiente r) => indice.registrarReceta(
    recetaId: r.recetaId,
    paciente: r.paciente,
    fecha: r.fecha,
    bytesPdf: r.bytesPdf,
    numero: r.numero,
    historiaId: r.historiaId,
    items: r.items,
    indicaciones: r.indicaciones,
    nombreArchivo: r.nombreArchivo,
  );

  void _cerrarSesion() {
    indice.olvidar();
    documentos.olvidar();
    seguimiento.olvidar();
    peso.olvidar();
    procedimientos.olvidar();
    agenda.olvidar();
    caja.olvidar();
    inventario.olvidar();
    verificaciones.olvidar();
    imagenes.olvidar();
    repositorio.olvidarVersiones();
    boveda.bloquear();
    _candado.soltar();
    _configuracion = const ConfiguracionConsultorio();
  }

  /// Primera vez: crea la frase. Devuelve el código de recuperación.
  Future<String> crear(String frase) async {
    final codigo = await boveda.crear(frase);
    await _alAbrir(AccionBitacora.crearFrase);
    return codigo;
  }

  /// Lanza [SecretoIncorrecto] u [OtraPestanaAbierta].
  Future<void> desbloquear(String frase) async {
    await boveda.desbloquear(frase);
    await _alAbrir(AccionBitacora.desbloquear);
  }

  /// Con el código de recuperación y una frase nueva.
  Future<void> recuperar(String codigo, String nuevaFrase) async {
    await boveda.recuperar(codigo, nuevaFrase);
    await _alAbrir(AccionBitacora.recuperar);
    await _anotarLlavero();
  }

  Future<void> cambiarFrase(String actual, String nueva) async {
    await boveda.cambiarFrase(actual, nueva);
    await _anotarLlavero();
    await registrarEnBitacora(
      repositorio,
      AccionBitacora.cambiarFrase,
      fecha: reloj.ahora(),
    );
  }

  /// El código anterior deja de servir. Lanza [SecretoIncorrecto].
  Future<String> regenerarCodigo(String frase) async {
    final codigo = await boveda.regenerarCodigo(frase);
    await _anotarLlavero();
    await registrarEnBitacora(
      repositorio,
      AccionBitacora.regenerarCodigo,
      fecha: reloj.ahora(),
    );
    return codigo;
  }

  Future<void> bloquear({bool automatico = false}) async {
    if (!boveda.desbloqueada) return;
    try {
      await registrarEnBitacora(
        repositorio,
        automatico ? AccionBitacora.bloqueoAutomatico : AccionBitacora.bloquear,
        fecha: reloj.ahora(),
      );
      await repositorio.esperarEscrituras();
    } finally {
      _cerrarSesion();
    }
  }

  Future<void> guardarConfiguracion(ConfiguracionConsultorio c) async {
    await repositorio.guardar(
      ConfiguracionConsultorio.coleccion,
      ConfiguracionConsultorio.id,
      c.aMapa(),
    );
    _configuracion = c;
    await registrarEnBitacora(
      repositorio,
      AccionBitacora.cambiarAjustes,
      fecha: reloj.ahora(),
    );
  }

  Future<ArchivoRespaldo> respaldar() async {
    await registrarEnBitacora(
      repositorio,
      AccionBitacora.respaldar,
      fecha: reloj.ahora(),
    );
    await repositorio.esperarEscrituras();
    return exportarRespaldo(
      boveda,
      ahora: reloj.ahora(),
      versionApp: versionApp,
    );
  }

  Future<VerificacionRespaldo> verificar(
    Uint8List bytes,
    String secreto, {
    bool esCodigo = false,
  }) => verificarRespaldo(
    bytes,
    secreto,
    motor: motor,
    esCodigo: esCodigo,
    fabrica: _fabrica,
  );

  /// Reemplaza todo por el respaldo y deja el consultorio abierto con él.
  Future<void> restaurar(
    VerificacionRespaldo v, {
    bool aceptarParcial = false,
  }) async {
    await repositorio.esperarEscrituras();
    if (!boveda.desbloqueada && !await _candado.tomar()) {
      throw const OtraPestanaAbierta();
    }
    await restaurarRespaldo(
      boveda,
      v,
      aceptarParcial: aceptarParcial,
      ahora: reloj.ahora(),
    );
    await _alAbrir(AccionBitacora.restaurar);
  }

  Future<List<EntradaBitacora>> bitacora() => leerBitacora(repositorio);

  /// Importa PDF de la app: historias, documentos (`documento.json`) y
  /// recetas (`receta.json`). Cada documento o receta se verifica con su
  /// huella y, si ya estaba, contra el registrado. Nunca lanza: el
  /// resultado dice qué pasó con cada archivo.
  Future<List<ResultadoImportacion>> importarArchivos(
    List<({String nombre, Uint8List bytes})> archivos, {
    void Function(int hechos, int total)? alAvanzar,
  }) async {
    final resultados = <ResultadoImportacion>[];
    for (final (i, a) in archivos.indexed) {
      final adjunto = leerAdjuntoConsultorio(a.bytes);
      resultados.add(switch (adjunto?.clase) {
        ClaseAdjunto.documento => await documentos.importarPdf(
          a.bytes,
          nombre: a.nombre,
          datos: adjunto!.datos,
          integro: adjunto.integro,
        ),
        ClaseAdjunto.receta => await indice.importarReceta(
          a.bytes,
          nombre: a.nombre,
          datos: adjunto!.datos,
          integra: adjunto.integro,
        ),
        null => await indice.importarPdf(a.bytes, nombre: a.nombre),
      });
      alAvanzar?.call(i + 1, archivos.length);
      await Future<void>.delayed(Duration.zero);
    }
    final importados = resultados.where((r) => r.importada).length;
    await registrarEnBitacora(
      repositorio,
      AccionBitacora.importarPdf,
      fecha: reloj.ahora(),
      resumen: '$importados de ${archivos.length} archivos',
    );
    return resultados;
  }

  // ─────────────────────── Equipo secundario ───────────────────────

  Future<bool> esEquipoSecundario() async {
    final b = await almacen.leer(Deposito.meta, ClavesMeta.rolEquipo);
    return b != null && utf8.decode(b) == 'secundario';
  }

  /// Cuándo se restauró aquí un respaldo (el paquete lleva lo de después).
  Future<DateTime?> restauradoEn() => leerRestauradoEn(almacen);

  Future<void> cambiarEquipoSecundario(bool secundario) async {
    await almacen.aplicar([
      if (secundario)
        Cambio(
          Deposito.meta,
          ClavesMeta.rolEquipo,
          Uint8List.fromList(utf8.encode('secundario')),
        )
      else
        Cambio.borrar(Deposito.meta, ClavesMeta.rolEquipo),
    ]);
    documentos.serie = await _serie();
  }

  /// Paquete con lo creado en este equipo desde que se restauró en él el
  /// respaldo del principal. Lanza [StateError] si nunca se restauró.
  Future<ArchivoRespaldo> exportarPaqueteSecundario() async {
    final desde = await restauradoEn();
    if (desde == null) {
      throw StateError(
        'Este equipo no se configuró restaurando un respaldo del equipo '
        'principal: no hay un paquete que exportar.',
      );
    }
    await repositorio.esperarEscrituras();
    final p = await exportarPaquete(
      boveda,
      repositorio,
      desde: desde,
      ahora: reloj.ahora(),
    );
    await registrarEnBitacora(
      repositorio,
      AccionBitacora.exportarPaquete,
      fecha: reloj.ahora(),
    );
    return p;
  }

  /// Verifica un paquete con la llave de este consultorio. Lanza
  /// [FormatException] con el motivo.
  Future<PaqueteVerificado> verificarPaqueteSecundario(Uint8List bytes) =>
      verificarPaquete(bytes, boveda);

  /// Combina el paquete (sin duplicar) y recarga lo descifrado.
  Future<ResultadoPaquete> combinarPaqueteSecundario(
    PaqueteVerificado p,
  ) async {
    final r = await combinarPaquete(
      p,
      repositorio,
      indice,
      ahora: reloj.ahora(),
    );
    repositorio.olvidarVersiones();
    await _cargarTodo();
    await registrarEnBitacora(
      repositorio,
      AccionBitacora.combinarPaquete,
      fecha: reloj.ahora(),
      resumen: '${r.totalAgregados} agregados, ${r.yaEstaban} ya estaban',
    );
    return r;
  }

  // ───────────────────────── Mis equipos ─────────────────────────

  Future<String?> _meta(String clave) async {
    final b = await almacen.leer(Deposito.meta, clave);
    return b == null ? null : utf8.decode(b);
  }

  Future<void> _ponerMeta(String clave, String valor) => almacen.aplicar([
    Cambio(Deposito.meta, clave, Uint8List.fromList(utf8.encode(valor))),
  ]);

  Future<String> _identidad() async {
    final ya = await _meta(ClavesMeta.equipo);
    if (ya != null) return ya;
    final id = nuevoUuid().replaceAll('-', '').substring(0, 12);
    await _ponerMeta(ClavesMeta.equipo, id);
    return id;
  }

  Future<String> _serie() async =>
      await _meta(ClavesMeta.serie) ?? (await esEquipoSecundario() ? 'S' : '');

  String get idEquipo => repositorio.equipo!;

  static const _coleccionLlavero = 'llavero';

  Future<void> _anotarLlavero() async => repositorio.guardar(
    _coleccionLlavero,
    'actual',
    (await boveda.leerLlavero())!.aMapa(),
  );

  Future<List<EquipoConsultorio>> equipos() async {
    final r = await repositorio.leerColeccion(EquipoConsultorio.coleccion);
    return [
      for (final e in r.entries) EquipoConsultorio.desdeMapa(e.key, e.value),
    ]..sort((a, b) => a.creado.compareTo(b.creado));
  }

  Future<void> guardarEquipo(EquipoConsultorio e) =>
      repositorio.guardar(EquipoConsultorio.coleccion, e.id, e.aMapa());

  /// Antes de compartir nada: lo que se guardó sin versión recibe una y el
  /// llavero queda anotado.
  Future<void> _prepararSincronizacion() async {
    await repositorio.versionarLoAnterior();
    if (await repositorio.leer(_coleccionLlavero, 'actual') == null) {
      await _anotarLlavero();
    }
  }

  /// Se anota en la lista de equipos (ya unida con la de los demás) y toma
  /// una serie que nadie más use, para que dos equipos nunca den el mismo
  /// número a un recibo o a un documento.
  Future<void> _anotarEquipo(String nombre) async {
    final todos = await equipos();
    final yo = todos.where((e) => e.id == idEquipo).firstOrNull;
    if (yo?.retirado ?? false) throw const EquipoRetirado();
    final otros = todos.where((e) => e.id != idEquipo).toList();
    if (yo == null && otros.where((e) => !e.retirado).length >= maximoEquipos) {
      throw const DemasiadosEquipos();
    }
    var serie = await _serie();
    // Si coinciden, cede el que llegó después (los dos deciden lo mismo).
    final choca = otros.any(
      (e) =>
          e.serie == serie &&
          (yo == null ||
              e.creado.isBefore(yo.creado) ||
              (e.creado.isAtSameMomentAs(yo.creado) &&
                  e.id.compareTo(yo.id) < 0)),
    );
    if (choca) {
      const letras = 'ABCDEFGHJKMNPQRTUVWXYZ';
      final azar = Random.secure();
      final usadas = {for (final e in otros) e.serie};
      do {
        serie =
            letras[azar.nextInt(letras.length)] +
            letras[azar.nextInt(letras.length)];
      } while (usadas.contains(serie));
    }
    if (await _meta(ClavesMeta.serie) != serie) {
      await _ponerMeta(ClavesMeta.serie, serie);
      documentos.serie = serie;
    }
    // Dos computadores iguales: «Computador», «Computador 2».
    final nombres = {for (final e in otros) e.nombre};
    var propio = nombre;
    for (var n = 2; nombres.contains(propio); n++) {
      propio = '$nombre $n';
    }
    final ahora = reloj.ahora();
    final nuevo =
        (yo ??
                EquipoConsultorio(
                  id: idEquipo,
                  nombre: propio,
                  serie: serie,
                  creado: ahora,
                  visto: ahora,
                ))
            .copyWith(serie: serie);
    final mismoDia =
        yo != null && ahora.difference(yo.visto) < const Duration(hours: 20);
    if (yo == null || yo.serie != serie || !mismoDia) {
      await guardarEquipo(nuevo.copyWith(visto: ahora));
    }
  }

  /// Lo que hay que hacer después de unir y antes de publicar.
  Future<void> _trasUnir(ResultadoCombinar r, String nombreEquipo) async {
    if (r.claves.isNotEmpty) {
      final l = await repositorio.leer(_coleccionLlavero, 'actual');
      final mio = await boveda.leerLlavero();
      if (l != null && jsonEncode(l) != jsonEncode(mio!.aMapa())) {
        await boveda.reemplazarLlavero(Llavero.desdeMapa(l));
      }
      await _cargarTodo();
      await indice.unirRepetidas();
    }
    await _anotarEquipo(nombreEquipo);
  }

  /// Pone al día este equipo con los demás. Ver [Sincronizador.sincronizar].
  Future<ResultadoSincronizacion> sincronizar(
    EspacioCompartido espacio, {
    required String nombreEquipo,
    bool unir = true,
    bool Function()? antesDeUnir,
    Future<void> Function()? antesDePublicar,
  }) async {
    await _prepararSincronizacion();
    return Sincronizador(repositorio).sincronizar(
      espacio,
      unir: unir,
      antesDeUnir: antesDeUnir,
      alUnir: (r) async {
        await _trasUnir(r, nombreEquipo);
        await antesDePublicar?.call();
      },
    );
  }

  /// Un equipo nuevo (sin consultorio) toma la llave de los demás con la
  /// misma frase. Lanza [SecretoIncorrecto] si no es la correcta. Después
  /// hay que sincronizar para traer los datos.
  Future<void> unirse(
    Uint8List consultorio,
    String secreto, {
    bool esCodigo = false,
  }) async {
    if (await boveda.leerLlavero() != null) {
      throw StateError('Este navegador ya tiene un consultorio.');
    }
    final c = ConsultorioCompartido.desde(consultorio);
    final llave = await boveda.abrirLlavero(
      c.llavero,
      secreto,
      esCodigo: esCodigo,
    );
    await almacen.aplicar([
      Cambio(Deposito.meta, ClavesMeta.llavero, c.llavero.aBytes()),
      Cambio(
        Deposito.meta,
        ClavesMeta.esquema,
        Uint8List.fromList(utf8.encode('${c.esquema}')),
      ),
    ]);
    await boveda.adoptarLlave(llave);
    await _alAbrir(AccionBitacora.agregarEquipo);
  }

  static const _aadSecreto = 'hcc1|equipo|';

  /// Guarda algo de este equipo, cifrado, que no viaja; `null` lo borra.
  Future<void> guardarDelEquipo(String clave, String? valor) async =>
      almacen.aplicar([
        valor == null
            ? Cambio.borrar(Deposito.meta, clave)
            : Cambio(
                Deposito.meta,
                clave,
                await boveda.cifrado.cifrar(
                  Uint8List.fromList(utf8.encode(valor)),
                  '$_aadSecreto$clave',
                ),
              ),
      ]);

  Future<String?> leerDelEquipo(String clave) async {
    final b = await almacen.leer(Deposito.meta, clave);
    if (b == null) return null;
    try {
      return utf8.decode(
        await boveda.cifrado.descifrar(b, '$_aadSecreto$clave'),
      );
    } on Object {
      return null;
    }
  }

  /// `consultorio.json` para un equipo nuevo conectado directamente.
  Future<Uint8List> consultorioCompartido() async {
    await _prepararSincronizacion();
    return ConsultorioCompartido.crear(
      boveda,
      await leerVersionEsquema(almacen),
    );
  }

  // Conexión directa entre dos equipos: cada uno dice qué tiene, recibe lo
  // que le falta y lo une.

  static const _aadInventario = 'hcc1|sincronizacion|inventario';

  Future<Uint8List> inventarioDirecto(String nombreEquipo) async {
    await _prepararSincronizacion();
    final v = await repositorio.enExclusiva(repositorio.versiones);
    return boveda.cifrado.cifrar(
      Uint8List.fromList(
        utf8.encode(
          jsonEncode({for (final e in v.entries) e.key: e.value.aMapa()}),
        ),
      ),
      _aadInventario,
    );
  }

  /// Los lotes que le faltan a quien mandó [inventario].
  Stream<Uint8List> faltantesPara(Uint8List inventario) async* {
    final Map<String, Object?> m;
    try {
      m =
          (jsonDecode(
                    utf8.decode(
                      await boveda.cifrado.descifrar(
                        inventario,
                        _aadInventario,
                      ),
                    ),
                  )
                  as Map)
              .cast();
    } on Object {
      throw const EspacioDeOtroConsultorio();
    }
    final faltan = await repositorio.clavesQueFaltan({
      for (final e in m.entries)
        e.key: [VersionRegistro.de((e.value! as Map).cast())],
    });
    final esquema = await leerVersionEsquema(almacen);
    await for (final lote in Sincronizador(repositorio).lotes([
      ...faltan.where((c) => c.startsWith('r:')),
      ...faltan.where((c) => c.startsWith('b:')),
    ])) {
      yield await Segmento.cerrar(boveda.cifrado, lote, esquema: esquema);
    }
  }

  Future<ResultadoSincronizacion> recibirDirecto(
    List<Uint8List> segmentos, {
    required String nombreEquipo,
  }) async {
    final esquema = await leerVersionEsquema(almacen);
    final elementos = <ElementoSincronizado>[
      for (final s in segmentos)
        ...await Segmento.abrir(boveda.cifrado, s, esquema: esquema),
    ];
    final r = await repositorio.combinar(elementos);
    await _trasUnir(r, nombreEquipo);
    return ResultadoSincronizacion(
      recibidos: Sincronizador.contar(r.claves),
      porRevisar: r.porRevisar,
    );
  }

  /// Datos que dos equipos cambiaron distinto y faltan por revisar.
  Future<List<CambioPorRevisar>> porRevisar() async {
    final r = await repositorio.leerColeccion(CambioPorRevisar.coleccion);
    return [
        for (final e in r.entries) CambioPorRevisar.desdeMapa(e.key, e.value),
      ].where((c) => !c.resuelto).toList()
      ..sort((a, b) => b.fecha.compareTo(a.fecha));
  }

  /// Lo decide para todos los equipos. Con [usarOtra], la versión que no
  /// había quedado reemplaza a la de hoy, que se conserva en el cambio.
  Future<void> resolver(CambioPorRevisar c, {required bool usarOtra}) async {
    final actual = await repositorio.leer(c.coleccionDato, c.idDato);
    await repositorio.guardarVarios([
      if (usarOtra) Escritura(c.coleccionDato, c.idDato, c.otra),
      Escritura(CambioPorRevisar.coleccion, c.id, {
        ...c.aMapa(),
        if (usarOtra && actual != null) 'otra': actual,
        'resuelto': true,
      }),
    ]);
    if (usarOtra) await _cargarTodo();
  }
}
