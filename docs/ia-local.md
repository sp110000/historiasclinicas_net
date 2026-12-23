# Borradores clínicos en el dispositivo

En una historia nueva, abre **Motivo → Borrador con IA local**. Pega las notas o una transcripción en texto. Si el profesional indicó un plan, escríbelo en una línea aparte que empiece por `Plan:`. Pulsa **Elegir GGUF y redactar** y selecciona un archivo de conversación compatible de hasta 2 GB en tu equipo. Usa modelos de una fuente de confianza. La prueba de integración usa Qwen2.5-0.5B-Instruct Q4_K_M con datos ficticios para comprobar el funcionamiento técnico. La precisión clínica de los modelos queda sin validar.

El filtro descarta el motivo o la enfermedad actual si detecta cifras nuevas o frases sin ninguna palabra de tres o más letras en común con la fuente. Puede rechazar paráfrasis válidas y dejar pasar errores de significado. Compara el resultado con la fuente, incluidas negaciones, dosis y fechas. La IA puede inventar u omitir información. Descarta el borrador si es incorrecto o marca únicamente los campos verificados y pulsa **Incorporar lo revisado**. Desde ese momento se aplica el guardado habitual de la historia. Los campos ocupados, las dudas y las marcas de ausencia quedan fuera de la incorporación.

## Ejecución

El motor corre en el navegador mediante WebAssembly. El prompt de sistema está en `web/ia_clinica.js`. La aplicación solicita los recursos estáticos del propio sitio al usar la función. No requiere credenciales ni un servidor de inferencia. El módulo no persiste la transcripción, el modelo ni la respuesta. El archivo GGUF se selecciona en cada generación. La primera carga del motor requiere acceso al sitio. El uso sin conexión depende de la caché del navegador.

El límite de entrada es de 6000 caracteres y se verifica también el contexto tokenizado. Usa un modelo pequeño en equipos con poca memoria. Si el navegador agota la memoria puede cerrar la pestaña. Prueba antes con datos ficticios.

## Desarrollo

Compila con Flutter y Node.js 22 mediante `./tool/construir_web.sh --csp-en-html`. El script instala las dependencias fijadas en `tool/ia/package-lock.json` con npm y copia los recursos a la salida web. El comando básico de Flutter por sí solo omite este paso.

Ejecuta `flutter test test/historia/ia_local_test.dart` para comprobar el contrato, el flujo de revisión y las restricciones de escritura. El flujo de GitHub Actions «IA clínica local» descarga el GGUF de prueba, verifica su SHA-256 y ejecuta Chromium con las solicitudes externas bloqueadas.
