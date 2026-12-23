# Borradores clínicos en el dispositivo

En una historia nueva, abre **Motivo → Borrador con IA local**. Pega las notas o una transcripción en texto. Si el profesional indicó un plan, escríbelo detrás de `Plan:` (en su propia línea o al final de una frase). La IA nunca guarda, firma ni emite nada: solo propone texto que el médico revisa y marca campo por campo.

## Modelos

- **Biblioteca del navegador.** El botón de descarga junto a «Modelo GGUF» copia un archivo `.gguf` del equipo (hasta 2 GB) al almacenamiento privado del navegador (OPFS, carpeta `hc-modelos`). Desde entonces se elige de la lista, sin volver a buscarlo. La papelera lo quita. Si la copia falla no quedan restos (ni el temporal `.crswap` de Chromium).
- **Archivo suelto.** «Elegir un archivo en cada uso» mantiene el flujo original: el GGUF se elige en cada redacción y se descarga de memoria al terminar.
- **Memoria.** En Chromium se rechaza un modelo mayor que ~45 % de la memoria que informa el navegador. Usa modelos de 0,5–1,5 B en Q4 en equipos modestos.
- **Reutilización segura.** El motor (pesos del modelo) se mantiene cargado solo entre redacciones de **la misma historia** y con el mismo modelo de la biblioteca. llama.cpp conserva en su contexto el último prompt y wllama no permite borrarlo, así que al cambiar de historia el motor se descarga entero. También se descarga al bloquear el consultorio, al cancelar, ante un error, al cerrar la pestaña y tras 10 minutos sin uso.
- **Descargas.** La aplicación no descarga modelos de internet. Usa modelos de una fuente de confianza.

## Qué comprueba el filtro (y qué no)

El filtro (`lib/features/historia/ia/borrador.dart`) no entiende medicina. Comprueba de forma conservadora que el texto del modelo salga de las notas. Ante la duda, descarta el campo y lo explica en «Revisión obligatoria».

- **Palabras.** Toda palabra con contenido del motivo o la enfermedad actual debe estar en las notas, admitiendo plural y género («dolores»/«dolor»). Así se descartan «tos» → «tus», «toso» o «toxina». Algunas palabras de redacción («paciente», «refiere», «presenta»…) se admiten sin estar en las notas.
- **Cifras.** No puede aparecer una cifra nueva («12 días» si las notas dicen 5) ni cambiar su unidad («5 semanas» por «5 días»). Los números en letras («tres días») cuentan como cifras.
- **Negaciones.** «Niega fiebre» no puede convertirse en «fiebre», ni lo afirmado en negado. Una lista negada («niega fiebre y vómito») sigue negada en todos sus elementos.
- **Plan.** El modelo nunca redacta el plan: se copia literal de cada `Plan:` escrito por el profesional. Sin `Plan:` no hay plan, aunque el modelo proponga uno.
- **Inyección.** Las notas viajan como datos JSON. Se descartan los valores con restos de la estructura de la respuesta (nombres de campo, `":`, llaves) y se avisa si las notas contienen texto con forma de orden para la IA («ignora las instrucciones», «escribe en plan_sugerido»…).
- **Omisiones y contradicciones.** Se avisa de cada cifra («3 días», «6/10») y negación de las notas que no llegó al borrador, y de lo que las notas afirman y niegan a la vez.
- **Trazabilidad.** Debajo de cada campo aceptado se muestra la frase de las notas de la que sale («Fuente: …»), para comparar original y borrador.

Límites: puede rechazar paráfrasis válidas. No detecta un cambio de sentido hecho con palabras que sí están en las notas (por ejemplo, atribuir un síntoma a otra persona). «Dudas o faltantes» es texto del modelo sin verificar y nunca se incorpora. **Revisa siempre cada frase contra las notas** y marca solo lo verificado.

## Incorporación y seguridad

- Solo se incorporan los campos marcados y vacíos en la historia. Los ya escritos se conservan. Si la historia cambió mientras el diálogo estaba abierto (otro paciente), el borrador se descarta.
- Al bloquear el consultorio (por inactividad o a mano) se cierran los diálogos, se cancela la inferencia y se descarga el modelo con las notas. El bloqueo por inactividad usa la hora real: tras suspender el equipo, la primera interacción bloquea si ya pasó el plazo.
- Si el motor no carga, falla o falta, la historia sigue funcionando igual.

## Ejecución y sin conexión

El motor (wllama 4.1.0, llama.cpp en WebAssembly) corre en la pestaña. El prompt de sistema está en `web/ia_clinica.js`. No hay servidor de inferencia, credenciales ni telemetría. Los archivos del motor (`ia-motor/`) los guarda el service worker la primera vez que se usan o al importar un modelo a la biblioteca. Desde entonces, la redacción funciona sin conexión. La caché del motor se renueva cuando cambian esos archivos.

El límite de entrada es de 6000 caracteres y se verifica también el contexto tokenizado (4096 tokens). La inferencia es de un hilo y tiene un tope de 4 minutos.

### Mediciones (Chromium sin GPU, un hilo, notas ficticias)

| Modelo (Q4_K_M) | Tamaño | Tiempo por borrador | Observaciones |
|---|---|---|---|
| Qwen2.5-0.5B-Instruct | 469 MB | 22–27 s (7 s con el motor ya cargado) | «tos» → «toxina»/«toso»; omite duraciones. El filtro descarta y avisa. |
| Llama-3.2-1B-Instruct | 770 MB | 45–60 s (un caso agotó los 4 min) | Inventa planes y obedece una instrucción incrustada; el plan literal y el filtro de estructura lo bloquean. |
| Qwen2.5-1.5B-Instruct | 1,07 GB | 55–63 s | Inventó el diagnóstico «Influenza» y copió al plan una instrucción incrustada; ambos se descartan. |

Memoria de Chromium (todo el navegador) durante las pruebas: ~1,2 GB con 0.5B y ~2,6 GB con 1.5B.

Son mediciones de una máquina de integración, no de equipos de consultorio. La precisión clínica de los modelos queda sin validar.

## Desarrollo

Compila con Flutter y Node.js 22 mediante `./tool/construir_web.sh --csp-en-html`. El script instala las dependencias fijadas en `tool/ia/package-lock.json` con npm y copia los recursos a la salida web. El comando básico de Flutter por sí solo omite este paso.

- `flutter test test/historia/ia_local_test.dart test/historia/ia_fidelidad_test.dart`: contrato, revisión, escritura y fidelidad. `test/historia/fixtures/ia_salidas_reales.json` guarda respuestas reales de modelos con pacientes ficticios. Cada error nuevo observado se añade allí como caso de regresión.
- El flujo de GitHub Actions «IA clínica local» descarga el GGUF de prueba, verifica su SHA-256 y ejecuta `tool/e2e/ia_local.mjs` en Chromium con las solicitudes externas bloqueadas: biblioteca, reutilización por historia, liberación, cancelación y contrato.

## Pendiente

- **Dictado por voz local.** No se usa la Web Speech API: en Chrome envía el audio a servidores externos. wllama 4 ya admite transcripción con modelos GGUF de audio (`createTranscription`), pero los disponibles superan hoy 1,5 GB. Queda pendiente de elegir y validar un modelo pequeño.
- **Descarga verificada de modelos** desde un catálogo con SHA-256. Requiere decidir el catálogo y ampliar la CSP solo para esa descarga.
