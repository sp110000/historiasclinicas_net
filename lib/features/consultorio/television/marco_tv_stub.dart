// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'package:flutter/widgets.dart';

bool hayInternetTv() => true;

Widget marcoTv(String canal) => const SizedBox.expand();

final _favoritos = <String>[];

List<String> leerFavoritos() => List.of(_favoritos);

void guardarFavoritos(List<String> ids) => _favoritos
  ..clear()
  ..addAll(ids);
