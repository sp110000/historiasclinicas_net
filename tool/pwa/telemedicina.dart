// Copyright (c) 2026 Santiago Polo Ballesteros. Todos los derechos reservados.
// Software propietario: ver el fichero LICENSE en la raíz del repositorio.

import 'dart:convert';
import 'dart:io';

/// La dirección de TELEMEDICINA_URL, o null si está vacía o no es https.
String? destinoTelemedicina(String url) {
  final u = Uri.tryParse(url.trim());
  return u != null && u.isScheme('https') && u.host.isNotEmpty ? '$u' : null;
}

/// La página que queda en `telemedicina.html` cuando el servicio ya tiene
/// dirección propia: lleva a [url] sin código.
String mudanza(String url) {
  final u = const HtmlEscape(HtmlEscapeMode.attribute).convert(url);
  return '''
<!DOCTYPE html>
<html lang="es">
<head>
  <meta charset="UTF-8">
  <meta http-equiv="Content-Security-Policy" content="default-src 'none'">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <meta http-equiv="refresh" content="0; url=$u">
  <link rel="canonical" href="$u">
  <title>Telemedicina</title>
</head>
<body><p><a href="$u">Ir a Telemedicina</a></p></body>
</html>
''';
}

/// En conoce.html, el texto deja de decir que está en preparación.
String conoceConDestino(String html, String url) => html
    .replaceAll(
      'Consulta con un médico por videollamada, desde el navegador. '
          'El servicio está en preparación.',
      'Consultas por videollamada con profesionales de la salud.',
    )
    .replaceAll(
      '<a href="telemedicina.html">Cómo funcionará la telemedicina</a>',
      '<a href="${const HtmlEscape(HtmlEscapeMode.attribute).convert(url)}">Ir a Telemedicina</a>',
    );

void main(List<String> args) {
  final url = destinoTelemedicina(
    Platform.environment['TELEMEDICINA_URL'] ?? '',
  );
  if (url == null) return;
  File('${args.single}/telemedicina.html').writeAsStringSync(mudanza(url));
  final conoce = File('${args.single}/conoce.html');
  conoce.writeAsStringSync(conoceConDestino(conoce.readAsStringSync(), url));
}
