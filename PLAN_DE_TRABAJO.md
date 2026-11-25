# Plan de trabajo de VerseKit

## Plan inicial

Fecha de inicio: 24 de noviembre de 2026. El [PDF del reto](docs/VerseKit/RetoFlutter.pdf) rige los requisitos del núcleo. El PRD y el prompt v3 amplían el alcance con inteligencia híbrida. La identidad aprobada es VerseKit. La API pública es el catálogo y SQLite es la fuente de verdad para el espacio de cada investigador.

| Prioridad | Problema y tarea | Estimación inicial | Criterio o evidencia |
| --- | --- | ---: | --- |
| P0 | Revisar requisitos, comprobar toolchain y resolver las dependencias de mayor riesgo | 1 h | SDK, build base y compatibilidad documentados |
| P0 | Identificación local por celular normalizado, sesión persistente y cambio de perfil | 1.25 h | AC02, AC03, AC09 y AC10 |
| P0 | Consumir catálogo real con fichas, búsqueda, filtros y paginación | 1.5 h | AC04, AC05, AC11 y AC12 |
| P0 | Persistir los expedientes y restaurar el contexto individual tras reiniciar | 2 h | AC06–AC10 y AC12 |
| P0–P1 | Diseñar el centro de operaciones y el lenguaje visual de exploración, con navegación adaptable y movimiento reducido | 0.75 h | AC13 y AC14 |
| P1 | Copilot determinista, comparación acotada y renderer A2UI con acciones verificables | 1.5 h | AC15–AC18 y AC23 |
| P1 | Router de motores y Genkit con Firebase AI Logic, consentimiento, controles de uso y App Check | 1.5 h | AC19, AC21–AC26 |
| P1 | Integrar ML Kit nativo en Android y Foundation Models en iOS | 3–6 h | AC27–AC31 |
| P0–P1 | Probar, corregir, empaquetar, medir y documentar | 2.5 h más 1–3 h para hardware | AC01, AC20, AC32 y matriz completa |

La estimación es de 12 h para núcleo, A2UI y nube, más 4–9 h para proveedores locales y verificación en hardware. Son estimaciones de alcance. La disponibilidad de Firebase y del hardware condiciona las verificaciones en vivo.

### Contratos de implementación

- Separar dominio y fuentes de datos, componer con Riverpod y usar Freezed para los valores y estados que se comparan o copian. La UI usa un ámbito de sesión local y revisa que sigue activo después de cada espera. Las escrituras se asocian al perfil de origen. Cada expediente tiene clave única de perfil y personaje.
- Recuperar datos de la API con HTTPS, validando su esquema y paginación. Priorizar SQLite para expedientes y continuidad. Conservar estados distintos para vacío, carga, indisponibilidad y fallo. Una imagen ausente deja disponible el texto persistido.
- Construir un centro de operaciones y cinco destinos con identidad propia. Mostrar fuente, alcance, lectura offline y acciones con etiquetas accesibles. Concentrar el movimiento espacial en superficies acotadas y respetar preferencias del sistema.
- En Copilot, resolver primero el alcance público o privado y limitar consultas, planes, proveedores y acciones. Los modelos proponen intención y una composición acotada. Dart valida, consulta repositorios y produce mensajes A2UI 1.0. Las mutaciones exigen un gesto y una coincidencia de perfil, superficie y personaje.
- Dejar la configuración pública de Firebase como entrada de compilación opcional. App Check se activa antes de inferir en una compilación conectada. Sin esa configuración, todas las rutas de datos y respaldo siguen operativas. Preferir ML Kit Direct Model Access, y aislar la disponibilidad de Apple Intelligence mediante el plugin de iOS.
- Entregar repositorio local, APK release firmado para demostración, README y este plan con bitácora. La publicación se gestiona aparte. Las notas privadas y los episodios compartidos tienen prioridad posterior a la verificación del núcleo.

### Puertas de validación

- Ejecutar generación, formato, análisis y pruebas con `scripts/check.sh --base bf77b71 all`. Cubrir identidad, desambiguación, almacenamiento real, carreras, fallos de catálogo, routing, privacidad y eventos de A2UI.
- Compilar e inspeccionar el APK, registrar versión, tamaño, huella del certificado y SHA‑256. Probar el APK con datos sintéticos en el emulador Android. Probar compilación iOS sin firma con Xcode si el entorno lo permite.
- Distinguir pruebas automatizadas, sideload de APK, pruebas de inferencia y hardware específico. Registrar AC01–AC32 con evidencia y reportar proveedores por separado. El flujo de Firebase en vivo se comprobará cuando se conecte el proyecto real.

## Bitácora

1. Se leyeron el PDF y los documentos v3. La base Git fue `bf77b71` en `main` y los tres archivos de entrada ya estaban presentes como archivos sin seguimiento. `flutter doctor -v` confirmó Flutter 3.50.1, Dart 3.14.0 y Xcode 27.2. El APK del proyecto inicial compiló en release y existe un emulador Android API 36 para validar VerseKit. Ese APK inicial sirve como comprobación del entorno.
2. El spike de Pub resolvió Genkit, Firebase AI Logic y A2UI Flutter. `genkit_a2ui 0.6.x` requiere una versión de `a2ui_core` incompatible con la del renderer seleccionado. El PRD prevé un adaptador de composición estructurada. El usuario confirmó que el proyecto Firebase se conectará más adelante. [Decisiones y fuentes](docs/INVESTIGACION_Y_DECISIONES.md)
