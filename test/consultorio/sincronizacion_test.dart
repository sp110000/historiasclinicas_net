// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:historiasclinicas_net/core/consultorio/almacen/almacen.dart';
import 'package:historiasclinicas_net/core/consultorio/caja/movimientos.dart';
import 'package:historiasclinicas_net/core/consultorio/modelos/ficha_paciente.dart';
import 'package:historiasclinicas_net/core/consultorio/modelos/medicion.dart';
import 'package:historiasclinicas_net/core/consultorio/modelos/registro_historia.dart';
import 'package:historiasclinicas_net/core/consultorio/repositorio/repositorio.dart';
import 'package:historiasclinicas_net/core/consultorio/seguridad/llavero.dart';
import 'package:historiasclinicas_net/core/consultorio/servicio.dart';
import 'package:historiasclinicas_net/core/consultorio/sincronizacion/equipos.dart';
import 'package:historiasclinicas_net/core/consultorio/sincronizacion/espacio.dart';
import 'package:historiasclinicas_net/core/consultorio/sincronizacion/reglas_union.dart';
import 'package:historiasclinicas_net/core/consultorio/sincronizacion/sincronizador.dart';
import 'package:historiasclinicas_net/core/consultorio/sincronizacion/version.dart';

import '../ejemplos.dart';
import 'ayudas_consultorio.dart';
import 'ayudas_historias.dart';

FichaPaciente ficha(String doc, String nombre, {String telefono = ''}) =>
    FichaPaciente(
      id: '',
      clave: '',
      creado: DateTime(2026),
      actualizado: DateTime(2026),
      tipoDocumento: 'CC',
      numeroDocumento: doc,
      nombres: nombre,
      primerApellido: 'Prueba',
      telefono: telefono,
    );

/// Todo lo que guarda un equipo, descifrado y en orden.
Future<String> contenido(BancoConsultorio b) async {
  final repo = b.servicio.repositorio;
  final r = <String, Object?>{};
  for (final e in (await b.almacen.leerTodo(
    Deposito.registros,
  )).entries.toList()) {
    r[e.key] = await repo.descifrarSobre(e.key, e.value);
  }
  for (final e in (await b.almacen.leerTodo(Deposito.binarios)).entries) {
    r['bin ${e.key}'] = base64Encode(
      await repo.boveda.cifrado.descifrar(
        e.value,
        RepositorioConsultorio.aadBinario(e.key),
      ),
    );
  }
  return const JsonEncoder.withIndent(' ').convert(jsonDecode(canonico(r)));
}

Future<ResultadoSincronizacion> sincronizar(
  BancoConsultorio b,
  EspacioCompartido e,
) => b.servicio.sincronizar(e, nombreEquipo: 'Equipo');

/// Un equipo nuevo que entra por el espacio con la misma frase.
Future<BancoConsultorio> equipoNuevo(
  EspacioMemoria e, {
  DateTime? ahora,
}) async {
  final b = BancoConsultorio(ahora: ahora);
  await b.servicio.unirse(e.archivos[nombreConsultorio]!, fraseDePrueba);
  await sincronizar(b, e);
  return b;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<(BancoConsultorio, BancoConsultorio, EspacioMemoria)> dos() async {
    final e = EspacioMemoria();
    final a = BancoConsultorio();
    await a.servicio.crear(fraseDePrueba);
    await a.servicio.indice.crearFicha(ficha('1', 'José'));
    await sincronizar(a, e);
    final b = await equipoNuevo(e, ahora: DateTime(2026, 11, 21, 10));
    await sincronizar(a, e);
    return (a, b, e);
  }

  test('un equipo nuevo entra con la misma frase y recibe todo', () async {
    final e = EspacioMemoria();
    final a = BancoConsultorio();
    await a.servicio.crear(fraseDePrueba);
    await a.servicio.registrarHistoria(
      HistoriaPendiente(
        datos: historiaSintetica(),
        revision: 1,
        origen: OrigenArchivo.importado,
        bytesPdf: Uint8List.fromList(utf8.encode('PDF de prueba')),
      ),
    );
    await sincronizar(a, e);
    for (final b in e.archivos.values) {
      for (final t in ['José', 'pacientes/', 'historias/', fraseDePrueba]) {
        expect(contieneTexto(b, t), isFalse, reason: 'todo va cifrado: $t');
      }
    }
    final b = BancoConsultorio();
    await expectLater(
      b.servicio.unirse(e.archivos[nombreConsultorio]!, 'otra frase larga'),
      throwsA(isA<SecretoIncorrecto>()),
    );
    await b.servicio.unirse(e.archivos[nombreConsultorio]!, fraseDePrueba);
    await sincronizar(b, e);
    final h = b.servicio.indice.historiasDe(
      b.servicio.indice.fichasActivas.single.id,
    );
    expect(h, hasLength(1));
    expect(
      await b.servicio.repositorio.leerBinario('pdf', h.single.id),
      utf8.encode('PDF de prueba'),
    );
    await sincronizar(a, e);
    await sincronizar(b, e);
    expect(await contenido(a), await contenido(b));
    // Sin cambios no se escribe nada.
    final n = e.archivos.length;
    final r = await sincronizar(a, e);
    expect((r.recibidos, r.enviados), (0, 0));
    expect(e.archivos, hasLength(n));
  });

  test('cada equipo numera con su propia serie', () async {
    final (a, b, _) = await dos();
    expect(a.servicio.documentos.serie, '');
    expect(b.servicio.documentos.serie, matches(r'^[A-Z]{2}$'));
    expect(
      (await a.servicio.equipos()).map((x) => x.serie).toSet(),
      hasLength(2),
    );
  });

  test('ficha cambiada en los dos: se une dato por dato', () async {
    final (a, b, e) = await dos();
    final id = a.servicio.indice.fichasActivas.single.id;
    final fa = a.servicio.indice.ficha(id)!;
    await a.servicio.indice.guardarFicha(
      fa.copyWith(telefono: '300', etiquetas: ['x']),
    );
    await b.servicio.indice.guardarFicha(
      fa.copyWith(correo: 'j@x.co', etiquetas: ['y']),
    );
    await sincronizar(a, e);
    await sincronizar(b, e);
    await sincronizar(a, e);
    for (final s in [a.servicio, b.servicio]) {
      final f = s.indice.ficha(id)!;
      expect((f.telefono, f.correo), ('300', 'j@x.co'));
      expect(f.etiquetas, ['x', 'y']);
      expect(await s.porRevisar(), isEmpty);
    }
    expect(await contenido(a), await contenido(b));
  });

  test('el mismo dato con dos valores se deja por revisar, sin perder '
      'ninguno', () async {
    final (a, b, e) = await dos();
    final id = a.servicio.indice.fichasActivas.single.id;
    final f = a.servicio.indice.ficha(id)!;
    await a.servicio.indice.guardarFicha(f.copyWith(telefono: '300'));
    b.reloj.avanzar(const Duration(minutes: 5));
    await b.servicio.indice.guardarFicha(f.copyWith(telefono: '311'));
    await sincronizar(a, e);
    expect((await sincronizar(b, e)).porRevisar, 1);
    await sincronizar(a, e);
    expect(a.servicio.indice.ficha(id)!.telefono, '311', reason: 'lo último');
    final c = (await a.servicio.porRevisar()).single;
    expect(c.otra['telefono'], '300');
    await a.servicio.resolver(c, usarOtra: true);
    await sincronizar(a, e);
    await sincronizar(b, e);
    expect(b.servicio.indice.ficha(id)!.telefono, '300');
    expect(await b.servicio.porRevisar(), isEmpty);
    expect(await contenido(a), await contenido(b));
  });

  test('la misma persona creada en los dos queda en una sola ficha', () async {
    final (a, b, e) = await dos();
    final fa = await a.servicio.indice.crearFicha(ficha('77', 'Ana'));
    b.reloj.avanzar(const Duration(minutes: 1));
    final fb = await b.servicio.indice.crearFicha(ficha('77', 'Ana'));
    await b.servicio.seguimiento.guardarMedicion(
      Medicion(
        id: '',
        pacienteId: fb.id,
        fecha: b.reloj.ahora(),
        creado: b.reloj.ahora(),
        peso: 60,
      ),
    );
    await sincronizar(a, e);
    await sincronizar(b, e);
    await sincronizar(a, e);
    await sincronizar(b, e);
    for (final s in [a.servicio, b.servicio]) {
      expect(s.indice.fichasActivas, hasLength(2));
      expect(s.indice.fichaActiva(fb.id)!.id, fa.id);
      expect(s.seguimiento.medicionesDe(fa.id), hasLength(1));
      expect(await s.porRevisar(), isEmpty);
    }
  });

  test('evoluciones distintas de una misma historia: se conservan las dos '
      'con su PDF', () async {
    final e = EspacioMemoria();
    final a = BancoConsultorio();
    await a.servicio.crear(fraseDePrueba);
    final base = historiaSintetica();
    HistoriaPendiente con(String texto, int rev) => HistoriaPendiente(
      datos: {...base, 'nota': texto},
      revision: rev,
      origen: OrigenArchivo.importado,
      bytesPdf: Uint8List.fromList(utf8.encode('PDF $texto')),
    );
    await a.servicio.registrarHistoria(con('base', 1));
    await sincronizar(a, e);
    final b = await equipoNuevo(e);
    await a.servicio.registrarHistoria(con('de A', 2));
    b.reloj.avanzar(const Duration(minutes: 3));
    await b.servicio.registrarHistoria(con('de B', 2));
    await sincronizar(a, e);
    await sincronizar(b, e);
    await sincronizar(a, e);
    expect(await contenido(a), await contenido(b));
    final id = base['id']! as String;
    final pdfs = [
      for (final k in await a.almacen.leerClaves(Deposito.binarios))
        if (k.startsWith('pdf/$id'))
          utf8.decode(
            (await a.servicio.repositorio.leerBinario('pdf', k.substring(4)))!,
          ),
    ];
    expect(pdfs.toSet(), {'PDF de A', 'PDF de B'});
    // El PDF y los datos que quedaron son del mismo equipo.
    final datos = utf8.decode(
      (await a.servicio.repositorio.leerBinario('datos', id))!,
    );
    final pdf = utf8.decode(
      (await a.servicio.repositorio.leerBinario('pdf', id))!,
    );
    expect(datos, contains(pdf.substring(4)));
  });

  test('borrar en uno y cambiar en otro: gana conservar', () async {
    final (a, b, e) = await dos();
    final ra = a.servicio.repositorio;
    final rb = b.servicio.repositorio;
    await ra.guardar('mediciones', 'm1', {'peso': 1});
    await ra.guardar('mediciones', 'm2', {'peso': 1});
    await sincronizar(a, e);
    await sincronizar(b, e);
    await ra.guardarVarios([
      const Escritura('mediciones', 'm1', null),
      const Escritura('mediciones', 'm2', null),
    ]);
    await rb.guardar('mediciones', 'm1', {'peso': 2});
    for (final x in [a, b, a]) {
      await sincronizar(x, e);
    }
    expect(await ra.leer('mediciones', 'm1'), {'peso': 2});
    expect(await rb.leer('mediciones', 'm2'), isNull, reason: 'se borró');
  });

  test('dos sesiones de un paquete usadas en equipos distintos cuentan '
      'las dos', () {
    Map<String, Object?> p(String fecha) => {
      'nombre': 'P',
      'sesiones': 5,
      'usos': [
        {'fecha': '2026-01-01T00:00:00Z'},
        {'fecha': fecha},
      ],
    };
    const v1 = VersionRegistro({'a': 2}, 10);
    const v2 = VersionRegistro({'a': 1, 'b': 1}, 20);
    final x = unirRegistro(
      Paquete.coleccion,
      (datos: p('2026-02-01T00:00:00Z'), version: v1),
      (datos: p('2026-03-01T00:00:00Z'), version: v2),
    );
    final y = unirRegistro(
      Paquete.coleccion,
      (datos: p('2026-03-01T00:00:00Z'), version: v2),
      (datos: p('2026-02-01T00:00:00Z'), version: v1),
    );
    expect(x.datos['usos'], hasLength(3));
    expect(x.otra, isNull);
    expect(canonico(x.datos), canonico(y.datos));
  });

  test('lo sellado manda sobre un borrador posterior', () {
    final u = unirRegistro(
      'sesiones',
      (
        datos: {'huellaEvolucion': 'AB', 'numero': 1},
        version: const VersionRegistro({'a': 1}, 10),
      ),
      (datos: {'numero': 2}, version: const VersionRegistro({'b': 1}, 99)),
    );
    expect(u.datos['huellaEvolucion'], 'AB');
    expect(u.otra, {'numero': 2});
  });

  test('cambiar la frase en un equipo la cambia en los demás', () async {
    final (a, b, e) = await dos();
    await a.servicio.cambiarFrase(fraseDePrueba, 'una frase nueva y larga');
    await sincronizar(a, e);
    await sincronizar(b, e);
    await b.servicio.bloquear();
    await expectLater(
      b.servicio.desbloquear(fraseDePrueba),
      throwsA(isA<SecretoIncorrecto>()),
    );
    await b.servicio.desbloquear('una frase nueva y larga');
  });

  test('máximo de equipos, y un equipo quitado ya no sincroniza', () async {
    final e = EspacioMemoria();
    final a = BancoConsultorio();
    await a.servicio.crear(fraseDePrueba);
    await sincronizar(a, e);
    late BancoConsultorio ultimo;
    for (var i = 1; i < maximoEquipos; i++) {
      ultimo = await equipoNuevo(e);
    }
    await expectLater(equipoNuevo(e), throwsA(isA<DemasiadosEquipos>()));
    await sincronizar(a, e);
    final q = (await a.servicio.equipos()).firstWhere(
      (x) => x.id == ultimo.servicio.idEquipo,
    );
    await a.servicio.guardarEquipo(q.copyWith(retirado: true));
    await sincronizar(a, e);
    await expectLater(sincronizar(ultimo, e), throwsA(isA<EquipoRetirado>()));
    await equipoNuevo(e);
  });

  test('una carpeta con otro consultorio no se toca', () async {
    final (_, _, e) = await dos();
    final otro = BancoConsultorio();
    await otro.servicio.crear('la frase de otro doctor');
    final antes = e.archivos.keys.toSet();
    await expectLater(
      sincronizar(otro, e),
      throwsA(isA<EspacioDeOtroConsultorio>()),
    );
    expect(e.archivos.keys.toSet(), antes);
  });

  test('un archivo a medias se espera; vaciar la carpeta no pierde nada; '
      'lo viejo se compacta', () async {
    final (a, b, e) = await dos();
    await a.servicio.repositorio.guardar('mediciones', 'x', {'peso': 5});
    final antes = e.archivos.keys.toSet();
    await sincronizar(a, e);
    final nuevo = e.archivos.keys.toSet().difference(antes).single;
    final completo = e.archivos[nuevo]!;
    e.archivos[nuevo] = completo.sublist(0, completo.length ~/ 2);
    expect((await sincronizar(b, e)).incompletos, 1);
    e.archivos[nuevo] = completo;
    await sincronizar(b, e);
    expect(await b.servicio.repositorio.leer('mediciones', 'x'), {'peso': 5});

    e.archivos.clear();
    await sincronizar(a, e);
    await sincronizar(b, e);
    expect(await contenido(await equipoNuevo(e)), contains('"peso": 5'));

    for (var i = 0; i < 50; i++) {
      await a.servicio.repositorio.guardar('mediciones', 'y', {'peso': i});
      await sincronizar(a, e);
    }
    final deA = e.archivos.keys.where(
      (n) => n.startsWith(a.servicio.idEquipo) && n.endsWith('r.hcsinc'),
    );
    expect(deA.length, lessThanOrEqualTo(41));
    await sincronizar(b, e);
    expect(await b.servicio.repositorio.leer('mediciones', 'y'), {'peso': 49});
  });

  test('conexión directa: los dos quedan iguales', () async {
    final (a, b, _) = await dos();
    await a.servicio.indice.crearFicha(ficha('10', 'De A'));
    await b.servicio.indice.crearFicha(ficha('20', 'De B'));
    final ia = await a.servicio.inventarioDirecto('A');
    final ib = await b.servicio.inventarioDirecto('B');
    final deA = await a.servicio.faltantesPara(ib).toList();
    final deB = await b.servicio.faltantesPara(ia).toList();
    await a.servicio.recibirDirecto(deB, nombreEquipo: 'A');
    await b.servicio.recibirDirecto(deA, nombreEquipo: 'B');
    expect(a.servicio.indice.fichasActivas, hasLength(3));
    expect(b.servicio.indice.fichasActivas, hasLength(3));
  });

  test('datos de antes de las versiones, cambiados en dos copias del mismo '
      'respaldo', () async {
    final a = BancoConsultorio();
    await a.servicio.crear(fraseDePrueba);
    final id = (await a.servicio.indice.crearFicha(ficha('1', 'José'))).id;
    // Como los dejaba la app anterior: sin versión.
    final repo = a.servicio.repositorio;
    final quien = repo.equipo;
    repo.equipo = null;
    for (final k in await a.almacen.leerClaves(Deposito.registros)) {
      final i = k.indexOf('/');
      final (c, d) = (k.substring(0, i), k.substring(i + 1));
      await repo.guardar(c, d, (await repo.leer(c, d))!);
    }
    final respaldo = await a.servicio.respaldar();
    final b = BancoConsultorio();
    await b.servicio.restaurar(
      await b.servicio.verificar(respaldo.bytes, fraseDePrueba),
    );
    b.servicio.repositorio.equipo = null;
    final f = a.servicio.indice.ficha(id)!;
    await a.servicio.indice.guardarFicha(f.copyWith(telefono: '300'));
    await b.servicio.indice.guardarFicha(f.copyWith(correo: 'b@x.co'));
    repo.equipo = quien;
    b.servicio.repositorio.equipo = 'equipob';
    a.servicio.repositorio.olvidarVersiones();
    b.servicio.repositorio.olvidarVersiones();
    final e = EspacioMemoria();
    for (final x in [a, b, a]) {
      await sincronizar(x, e);
    }
    for (final s in [a.servicio, b.servicio]) {
      expect(s.indice.ficha(id)!.telefono, '300');
      expect(s.indice.ficha(id)!.correo, 'b@x.co');
    }
  });

  test('azar: cuatro equipos escriben, borran y sincronizan en cualquier '
      'orden, y terminan idénticos sin perder nada', () async {
    for (var semilla = 0; semilla < 25; semilla++) {
      final azar = Random(semilla);
      final e = EspacioMemoria();
      final a = BancoConsultorio();
      await a.servicio.crear(fraseDePrueba);
      await sincronizar(a, e);
      final todos = [a, for (var i = 0; i < 3; i++) await equipoNuevo(e)];
      final unicos = <String>{};
      for (var paso = 0; paso < 80; paso++) {
        final x = todos[azar.nextInt(4)];
        x.reloj.avanzar(Duration(seconds: azar.nextInt(400)));
        final r = x.servicio.repositorio;
        final id = 'k${azar.nextInt(6)}';
        switch (azar.nextInt(8)) {
          case 0 || 1:
            await r.guardar('mediciones', id, {'peso': paso});
          case 2:
            await r.guardar('citas', id, {'motivo': 'm$paso'});
          case 3:
            await r.guardarVarios([Escritura('mediciones', id, null)]);
          case 4:
            await r.guardarBinario('foto', id, Uint8List.fromList([paso]));
          case 5:
            await r.borrarBinarios([('foto', id)]);
          case 6:
            await r.guardar('recibos', 'u$paso', {'valor': paso});
            unicos.add('u$paso');
          default:
            await sincronizar(x, e);
        }
      }
      for (var vuelta = 0; vuelta < 3; vuelta++) {
        for (final x in todos) {
          await sincronizar(x, e);
        }
      }
      final esperado = await contenido(a);
      for (final x in todos.skip(1)) {
        expect(await contenido(x), esperado, reason: 'semilla $semilla');
      }
      final recibos = await a.servicio.repositorio.leerColeccion('recibos');
      expect(recibos.keys.toSet(), unicos, reason: 'semilla $semilla');
      // Y estable: otra vuelta no mueve nada.
      for (final x in todos) {
        final r = await sincronizar(x, e);
        expect((r.recibidos, r.enviados), (0, 0), reason: 'semilla $semilla');
      }
    }
  });
}
