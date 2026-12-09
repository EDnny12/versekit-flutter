# Plan de trabajo de VerseKit

## 1. Resumen ejecutivo

VerseKit es una aplicación Flutter para explorar el catálogo público de Rick and Morty y llevar expedientes de investigación separados por persona. Permite consultar personajes, episodios y ubicaciones, conservar fichas en SQLite y registrar hallazgos con fecha, ubicación del dispositivo y una fotografía. La continuidad local permite volver a los datos guardados sin conexión. Atlas, Explorar y Archivo articulan el flujo principal. Perfil reúne la identidad local y las opciones de Astrolabio.

El producto se desarrolló por incrementos, con pruebas automatizadas, revisiones de código y comprobaciones en Android e iOS. La compilación definitiva seleccionada para distribución es `build/VerseKit.apk`, versión `1.0.0+1`. Incluye mejoras recientes de Astrolabio. El estado del módulo y sus pendientes se resumen en [Limitaciones y posibles mejoras](#12-limitaciones-y-posibles-mejoras). La compilación aprobada previa `build/VerseKit-verificado.apk` queda como referencia histórica. La [matriz de verificación](docs/VERIFICACION.md) documenta evidencia y alcance por compilación.

## 2. Objetivos y alcance

El objetivo original es una aplicación móvil en Flutter y Dart que facilite localizar información en la API pública de Rick and Morty, separar el trabajo de investigadores que comparten un dispositivo y mantener expedientes útiles ante interrupciones de conectividad. Los hallazgos relacionan una ficha con la fecha, la ubicación obtenida en primer plano y una foto capturada o elegida desde el equipo.

El reto integral de *Exploradores del Multiverso* estima entre 15 y 20 horas de dedicación. También especifica que no hacen falta backend propio, SMS real, GPS en segundo plano ni publicación en tiendas. Los requisitos se recogen en la sección de catálogo, expedientes y hallazgos de [VERIFICACION.md](docs/VERIFICACION.md#catálogo-expedientes-y-hallazgos).

## 3. Requisitos obligatorios y alcance adicional

| Alcance | Contenido |
| --- | --- |
| Obligatorio | Consultar personajes, episodios y ubicaciones desde la API, permitir búsqueda por nombre y comunicar carga, resultados vacíos y errores. |
| Obligatorio | Identificar al investigador mediante acceso simulado por teléfono, restaurar la sesión y mantener expedientes separados en el mismo dispositivo. |
| Obligatorio | Guardar fichas en SQLite, conservarlas al reiniciar y consultar y retirar expedientes sin conexión. |
| Obligatorio | Registrar un hallazgo ligado a una ficha con fecha, ubicación actual y fotografía tomada con cámara o elegida del equipo. Consultar el hallazgo y su evidencia offline. |
| Obligatorio | Gestionar permisos permitidos y denegados, cambios de permiso, ubicación desactivada y cancelación de cámara o selección sin cerrar inesperadamente la aplicación. |
| Obligatorio | Considerar Android e iOS y solicitar solo los permisos necesarios. Entregar repositorio, APK instalable, README con instrucciones y decisiones, y este plan con prioridades, estimaciones, decisiones, pruebas y pendientes. |
| Diferenciador | Atlas orbital, navegación adaptativa, caché de retratos, estados accesibles y pulido iterativo de interacciones para las plataformas. |
| Diferenciador | Astrolabio con respuestas por reglas, superficies A2UI, búsqueda en el archivo offline y modos opcionales en la nube o en el dispositivo. Su verificación depende del proveedor y de hardware elegible. |
| Fuera del alcance original | Backend propio, autenticación o SMS reales, seguimiento en segundo plano y publicación en tiendas. |

El detalle normativo corresponde al PDF integral del reto. Su título, fuente y requisitos están referenciados en la sección de catálogo, expedientes y hallazgos de [VERIFICACION.md](docs/VERIFICACION.md#catálogo-expedientes-y-hallazgos), y la matriz de aceptación amplía sus criterios allí mismo.

## 4. Plan inicial, prioridades y estimaciones

La tabla conserva las estimaciones de la planificación inicial. Son estimaciones de esfuerzo, no mediciones del tiempo invertido. Las tareas de inteligencia y algunos recorridos multiplataforma son adicionales al núcleo del reto.

| Prioridad inicial | Tarea | Estimación original | Clasificación |
| --- | --- | ---: | --- |
| P0 | Revisar requisitos, toolchain y dependencias de mayor riesgo | 1 h | Preparación compartida |
| P0 | Acceso local por celular, sesión persistente y cambio de perfil | 1.25 h | Núcleo obligatorio |
| P0 | Catálogo de personajes, episodios y ubicaciones, búsqueda, paginación y estados de error o vacío | 2.5 h | Núcleo obligatorio |
| P0 | Persistir expedientes y restaurar contexto individual | 2 h | Núcleo obligatorio |
| P0 | Registrar hallazgos con ubicación, fecha, foto y lectura offline | 3 h | Núcleo obligatorio |
| P0 | Permisos de ubicación y medios, servicio apagado y cancelaciones | 1.5 h | Núcleo obligatorio |
| P0–P1 | Interfaz de exploración, navegación adaptable y movimiento reducido | 0.75 h | Presentación compartida |
| P1 | Asistente determinista, comparación acotada y renderer A2UI | 1.5 h | Diferenciador |
| P1 | Router de motores, Genkit, Firebase AI Logic, consentimiento y App Check | 1.5 h | Diferenciador |
| P1 | Adaptadores de Gemini Nano en Android y Foundation Models en iOS | 3–6 h | Diferenciador, sujeto a dispositivos |
| P0–P1 | Pruebas, correcciones, compilación y documentación | 2.5 h, más 1–3 h para hardware | Cierre compartido |

Las cinco estimaciones específicas de trabajo funcional obligatorio suman **10.25 horas**. Preparación del entorno, presentación visual y cierre representan **4.25 horas** compartidas, más **1–3 horas** para hardware. Las funcionalidades de Astrolabio suman **6–9 horas**. Si se ejecutara todo el alcance estimado, el total sería **21.5–26.5 horas**, superior a las 15–20 horas de dedicación orientativa del reto. No se registraron horas reales para comparar esa proyección con el esfuerzo efectivo. La integración completa de los motores y sus pruebas se trató como diferenciador sujeto a acceso a Firebase y dispositivos compatibles.

## 5. Metodología y gestión del trabajo

El desarrollo avanzó de forma incremental. Primero se comprobó el entorno y se ejercitó el recorrido de catálogo, persistencia y separación de perfiles. Después se reforzaron contratos y operaciones locales, se añadieron capacidades híbridas y se pulieron interacciones mediante revisiones y pruebas dirigidas. Los documentos de verificación separan la evidencia de cada corte para no extrapolar un resultado de una compilación anterior a la actual. Los roles, gates y condiciones de revisión del proyecto se detallan en el [flujo de ingeniería](docs/engineering/workflow.md).

La priorización favoreció la continuidad del expediente, el aislamiento por investigador, los permisos y la recuperación de fallos antes de ampliar Astrolabio. Los hallazgos de revisiones motivaron iteraciones concretas, con prueba dirigida y una nueva comprobación del comportamiento afectado. Se ejecutaron formato, análisis estático, pruebas automatizadas y compilaciones; después se verificaron recorridos de producto en emulador Android y simulador iOS cuando estaban disponibles.

El historial local revisado contiene la rama `main` y mensajes que usan principalmente `fix:`, además de `feat:`, `chore:` y `docs:`. No aparecen ramas `develop`, `feature/*`, `release/*` o `hotfix/*`, ni etiquetas de versión locales. El [README](README.md) documenta Git Flow, Conventional Commits, pull requests y SemVer como guía para contribuciones futuras, sin atribuir esos procesos al historial existente.

La arquitectura se revisó contra los límites entre presentación, dominio y datos. Las revisiones de código comprobaron contratos, concurrencia, persistencia, navegación, accesibilidad y regresiones. La IA se utilizó como apoyo para investigar opciones, generar y revisar cambios; la aceptación se basó en pruebas y evidencia local del comportamiento, no en respuestas del modelo.

## 6. Decisiones técnicas y arquitectónicas

- **Capas por funcionalidad.** `main.dart` inicializa proveedores y `app.dart` compone la aplicación. `features/research/` separa presentación y controladores Riverpod, entidades y casos de uso, y repositorios, API y SQLite.
- **Persistencia local.** SQLite conserva identidad, preferencias por investigador, expedientes y hallazgos. Las escrituras se vinculan al perfil de origen. Las restricciones por perfil y las transacciones mantienen el aislamiento y la consistencia de cambios.
- **Catálogo y modo sin conexión.** HTTPS obtiene información pública de personajes, episodios y ubicaciones. El archivo permite consultar fichas guardadas. El modo sin conexión no implica que todo el catálogo público esté descargado.
- **Evidencia y permisos.** La ubicación se solicita en primer plano durante el registro. Cámara y biblioteca se abren por acción de la persona mediante los selectores del sistema. El detalle recupera la foto local ligada al hallazgo.
- **Interfaz nativa por plataforma.** iOS aplica Liquid Glass Widgets en navegación y encabezados compatibles, con tratamiento para reducción de transparencia. Android usa Material 3 Expressive donde lo permite la biblioteca instalada. Las funciones y los datos mantienen continuidad entre ambas plataformas.
- **Inteligencia con límites explícitos.** Astrolabio emplea reglas y datos validados para los flujos disponibles, usa A2UI para superficies controladas y contiene adaptadores de nube y modelos del dispositivo. Gemini en nube requiere configuración Firebase, App Check, conexión y consentimiento por perfil. Los modelos locales dependen de la disponibilidad del dispositivo. Las explicaciones naturales se acotan a ciertas consultas públicas resueltas y su estado por compilación se detalla en VERIFICACION.md.
- **Distribución de demostración.** La compilación entregable se firma para instalación de demostración. No equivale a una firma de publicación para tiendas. La configuración avanzada de Firebase se describe en [CONFIGURACION_FIREBASE.md](docs/CONFIGURACION_FIREBASE.md).

## 7. Bitácora por fases

La lista inicial tenía 44 entradas numeradas y varias ampliaciones sobre interfaz, Atlas y Astrolabio. Esta síntesis conserva el orden y los hitos técnicos principales. Las cifras de pruebas y observaciones de APK intermedios son evidencia histórica, no resultados acumulables ni sustitutos de la verificación del corte final.

### Fase A · Descubrimiento, entorno y núcleo local

Se cotejaron el reto, el PRD y las dependencias antes de integrar funcionalidades. La primera prueba del entorno compiló la aplicación existente y confirmó Flutter 3.50.1, Dart 3.14.0, Xcode 27.2 y disponibilidad de un emulador Android API 36. Los primeros APK intermedios comprobaron catálogo, guardado de una ficha, reapertura en modo avión y una biblioteca separada para un segundo perfil.

Una refactorización posterior separó casos de uso, contratos del dominio, fuentes de datos y DTOs. Las primeras revisiones detectaron problemas de validación de acceso, errores de contexto, escrituras parciales, paginación y vigencia de resultados. Se añadieron pruebas para resultados tardíos, transiciones entre pantallas y órdenes de concurrencia. Entre los primeros hitos de esta fase, los gates crecieron de 16 a 54 pruebas y se comprobó navegación en Android y en simulador iOS.

### Fase B · Persistencia y comportamiento multiplataforma

Se consolidó la identidad local, se añadieron migraciones SQLite y preferencias aisladas, y se verificaron compilaciones híbridas en Android y iOS. Las revisiones dirigieron correcciones a la paginación, la recuperación de contexto, la publicación de escrituras confirmadas, el teclado y los gestos de Atlas. Se añadieron recorridos sintéticos para permisos, accesibilidad, perfiles y errores del catálogo. El avance histórico pasó por gates de 63, 71, 76 y posteriores incrementos registrados en la matriz.

### Fase C · Atlas, archivo e inteligencia

Atlas evolucionó mediante pruebas de encuadre, objetivos accesibles, gestos y permanencia de posiciones. La caché de retratos se distinguió de la copia local de expediente, y se comprobó su lectura en modo avión. Perfil reunió los modos de Astrolabio. Se incorporaron reglas, A2UI y adaptadores de Gemini, Gemini Nano y Foundation Models. Las pruebas cubrieron desambiguación, comparación con datos locales, consentimiento, revocación, datos tardíos y respaldo. La inferencia en Firebase y en hardware compatible quedó condicionada a servicios y equipos que no forman parte del entorno verificado.

### Fase D · Pulido final de flujos y resultados

Las revisiones de Atlas, Explorar, Archivo, Perfil y Astrolabio llevaron a corregir encabezados, traducciones, etiquetas accesibles, contexto de ficha, filtros, teclado, gestos y estados de persistencia. Los cambios más recientes documentados incluyen consulta de ubicación y fecha en el editor y detalle del hallazgo, cancelación del selector sin pérdida de estado, actualización y paginación coherentes con la plataforma, orden de Archivo y presentación de respuestas con contexto más claro.

El código con el que se compiló el APK más reciente, `build/VerseKit.apk`, pasó formato, análisis estático y 465 pruebas automatizadas. La revisión identificó aspectos por pulir en Astrolabio, descritos en [Limitaciones y posibles mejoras](#12-limitaciones-y-posibles-mejoras). Se selecciona este APK para distribución. La compilación aprobada anterior, `build/VerseKit-verificado.apk`, se conserva como referencia histórica. El hash, las pruebas y el alcance de cada corte están separados en VERIFICACION.md.

## 8. Dificultades y soluciones

| Dificultad | Solución aplicada | Estado y evidencia |
| --- | --- | --- |
| Incompatibilidad entre las versiones disponibles de `genkit_a2ui` y `a2ui_core` | Se adoptó el adaptador de salida estructurada previsto en el PRD y se mantuvo un catálogo de componentes controlado por la app. | La decisión y los paquetes se registran en [INVESTIGACION_Y_DECISIONES.md](docs/INVESTIGACION_Y_DECISIONES.md). |
| Carreras de búsqueda, paginación, navegación y escrituras SQLite | Se aislaron operaciones por ejecución y perfil, se usaron escrituras confirmadas por transacción y se añadieron pruebas para respuestas tardías y errores parciales. | Pruebas de repositorio, controladores y navegación en la suite actual. |
| Gestos y objetivos de Atlas difíciles de descubrir o mantener visibles | Se ajustaron límites, encuadre, accesibilidad de nodos y coordinación entre mapa y desplazamiento de la pantalla. | Verificación manual en Android y pruebas de tamaños y textos ampliados descritas en VERIFICACION.md. |
| Permisos y operaciones multimedia pueden cambiar o cancelarse durante el selector | El flujo revalida el permiso y conserva el estado de la operación ante cancelación; los selectores permanecen delegados al sistema. | Cobertura automatizada y recorridos manuales de emulador. La muerte real del proceso durante la recuperación de foto sigue pendiente. |
| Motores de IA dependen de configuración, servicios, cuotas y hardware | Los motores exponen estados y respaldo, y el modo de reglas conserva la consulta del catálogo o archivo según conectividad y datos disponibles. | Pruebas sintéticas y compilaciones de integración. La inferencia real conectada y en hardware compatible no se declara verificada. |
| Distintos cortes de Android contienen distinto alcance de Astrolabio | Se identificó cada compilación por nombre y SHA-256, y se documentaron las diferencias y el pendiente de pulido. | Hashes y datos del APK en la sección 11 y en VERIFICACION.md. |

## 9. Estrategia de pruebas y validación

La [matriz de verificación](docs/VERIFICACION.md) es la fuente detallada de comandos, compilaciones, métricas, criterios AC y limitaciones. Los resultados se interpretan por el código y el entorno concretos.

- **Automatizadas.** `./scripts/check.sh --base d4265d78a7cc3d1a4613a937bb3a0932ef5c461d all` pasó formato, análisis estático y 465 pruebas. Una revalidación posterior de `./scripts/check.sh --base HEAD flutter` también pasó con 465 pruebas y análisis sin problemas. La comprobación de formato revisó 67 archivos Dart sin cambios de formato. La suite cubre contratos, controladores, SQLite, migraciones, errores, aislamiento, persistencia, permisos simulados, routing de motores, A2UI y regresiones de UI. Una compilación aprobada previa pasó 458 pruebas. Los conteos corresponden a estados distintos del repositorio.
- **Android.** En el emulador Android 16/API 36 se instalaron compilaciones de prueba. Se verificó catálogo, expedientes tras reiniciar en modo avión, aislamiento entre perfiles, ubicación simulada y desactivada, denegación y concesión de permiso, apertura de cámara virtual, cancelación de galería y lectura offline del hallazgo con foto sintética. Los recorridos descritos no acreditan GPS ni cámara físicos.
- **iOS.** Dos pruebas de integración de navegación adaptativa pasaron en el simulador iPhone 17 con iOS 27.2. El flujo manual guardó y reabrió un hallazgo con JPEG, ubicación simulada y acceso en uso. La compilación y el simulador no demuestran la cámara física, HEIC ni inferencia en un iPhone real.
- **Offline y perfiles.** Se cerró y reabrió la app en modo avión para leer expedientes y hallazgos guardados. Se usaron perfiles sintéticos distintos para confirmar aislamiento. El detalle del catálogo no descargado previamente sigue requiriendo conectividad.
- **Motores.** Pruebas de proveedor simulado cubren selección, límites, consentimiento, revocación y fallos de nube. Firebase conectado, App Check real e inferencia de Gemini Nano o Foundation Models en hardware apto permanecen sin ejecutar.

## 10. Matriz de cumplimiento del reto

Estados de implementación a partir de la [matriz AC](docs/VERIFICACION.md). “PASS” puede sustentarse en pruebas automatizadas o en una evidencia de emulador documentada. No implica que todos los escenarios se hayan repetido en el APK definitivo ni en hardware físico.

| Requisito original | Estado | Comprobación registrada |
| --- | --- | --- |
| Catálogo de personajes, episodios y ubicaciones mediante la API pública | PASS | Tres colecciones consultadas; fichas, paginación, vacío, errores y reintento cubiertos entre pruebas y emulador. |
| Búsqueda de personajes por nombre | PASS | Búsqueda y estados vacíos cubiertos en pruebas y compilaciones intermedias Android. |
| Acceso simulado, sesión persistente y separación por investigador | PASS | Pruebas de normalización, restauración y cambio de perfil; emulador con perfiles sintéticos. No se envían SMS. |
| Guardar fichas y consultarlas sin conexión tras reiniciar | PASS | SQLite y pruebas de migración; recorridos Android en modo avión, con evidencia por corte en VERIFICACION.md. |
| Retirar una ficha sin afectar a otras personas | PASS | Pruebas de transacción y recorrido offline con dos perfiles sintéticos. |
| Vincular hallazgo a ficha con fecha y ubicación actual | PASS | Pruebas del almacenamiento y UI; Android e iOS simulados con ubicación simulada. No se acredita GPS físico. |
| Capturar foto y elegir foto existente | PASS en pruebas de demo | Suites con cámara/galería simuladas y recorrido Android con cámara virtual y galería. iOS simulador validó JPEG. Cámara iOS física y HEIC en hardware siguen pendientes. |
| Consultar hallazgo y foto sin conexión | PASS | Lectura tras reinicio en modo avión en Android; pruebas locales de persistencia. |
| Permiso concedido o denegado, ubicación desactivada y cancelación | PASS en escenarios probados | Pruebas y recorridos Android cubren permiso simulado, ubicación apagada y cancelación. Se probaron cambios de permiso durante una operación en pruebas automatizadas. |
| Considerar Android e iOS y pedir permisos mínimos | PASS en compilación e integración | Manifiesto Android sin cámara, almacenamiento ni ubicación en segundo plano; solo ubicación aproximada y precisa para registro. Info.plist solicita ubicación en uso, cámara y biblioteca. Pruebas de integración en simulador iOS. |
| Repositorio, APK instalable, README y plan | PASS | Repositorio local, README, este documento y APK `VerseKit.apk` seleccionado para distribución. El APK se entrega aparte del código Git. |
| Backend, SMS real, GPS en segundo plano y publicación | Fuera de alcance | El reto los excluye. La solución usa datos locales, identidad de demostración y ubicación solicitada en primer plano. |

## 11. Resultados y entregables

| Entregable o resultado | Estado |
| --- | --- |
| Repositorio | Código fuente y configuración del proyecto Flutter en el repositorio Git. El historial local consultado permanece en `main`. |
| APK definitivo de distribución | `build/VerseKit.apk`, versión `1.0.0+1`, paquete `com.ednny.versekit`, mínimo Android 8/API 26, destino API 36 y arquitecturas arm64-v8a, armeabi-v7a y x86_64. SHA-256 `93f42b23ef9b7c5fdbe06d4152e494be2dc37b028b67ffd20c1ae86c48a81b83`. Firma de demostración APK v2, certificado SHA-256 `8612f3539e13557de64845739972fd0fa08377d4d65c2b79797ef1ef696f5c76`. |
| Compilación aprobada anterior | `build/VerseKit-verificado.apk`, versión `1.0.0+1`, SHA-256 `dbf1d941ebcd3f9a99c6521cbdd11be2a0e59ea19c1af93cfaed8056975f4941`. Conservada como registro de la aprobación de un estado previo. |
| README | Instrucciones de instalación y acceso de demostración, arquitectura, decisiones, consideraciones de iOS, funcionamiento y límites. |
| Plan de trabajo | Este documento preserva estimaciones históricas, metodología, bitácora, estrategia de validación y estado de aceptación. |

Los dos APK muestran la misma versión visible `1.0.0+1`. Para instalación elige **`VerseKit.apk`**, identificado por su SHA-256 en la tabla. Los artefactos se entregan aparte del repositorio Git.

## 12. Limitaciones y posibles mejoras

- **Pendiente de Astrolabio.** Al cambiar de una explicación contextual a resultados de Explorar, a un resumen de ficha o a episodios, puede permanecer visible el texto anterior. Corregir y volver a probar estas transiciones antes de considerar completo el módulo. El APK seleccionado incluye las explicaciones contextuales, y la revisión del corte registró este aspecto por pulir en [VERIFICACION.md](docs/VERIFICACION.md).
- **Servicios y hardware no disponibles en esta verificación.** Probar Firebase AI Logic con un proyecto autorizado y App Check real. Probar la descarga e inferencia de modelos locales en un Android compatible con AICore y un iPhone compatible con Apple Intelligence. No se reportan como completadas.
- **Pruebas físicas.** Repetir cámara, ubicación real, HEIC y permisos en iPhone físico, y GPS y cámara en Android físico. La evidencia actual de ubicación usa simulaciones.
- **Recuperación multimedia ante terminación de proceso.** La asociación de una captura Android interrumpida con su perfil y personaje requiere prueba de muerte real de proceso y reanudación. Los tests y recorridos actuales no equivalen a esa condición.
- **Respaldo iOS.** La base local puede incluirse en el respaldo del sistema. No se ha excluido porque requiere una migración segura de SQLite y archivos auxiliares. Android excluye la base de nuevas copias y transferencias según sus reglas.
- **Experiencia de Astrolabio.** Ampliar preguntas naturales sobre atributos solo después de verificar fidelidad, ambigüedad y procedencia. Actualmente las respuestas generadas están acotadas y las fichas del catálogo o archivo son la fuente consultable.

Estas mejoras deben priorizarse según necesidad del producto y acceso a los entornos de verificación.

## 13. Conclusiones

El trabajo resolvió el flujo solicitado de catálogo, expedientes separados y hallazgos con evidencia local, y lo respaldó con pruebas automatizadas, recorridos de simulación y verificación documentada por compilación. La arquitectura separa presentación, dominio y datos, y la interfaz adapta los componentes a cada sistema. Astrolabio amplía la aplicación mediante reglas, vistas A2UI y motores opcionales, con dependencias y límites explicitados.

La entrega instala el APK definitivo identificado en la sección 11. Astrolabio aporta capacidades adicionales y su estado actual está descrito en [Limitaciones y posibles mejoras](#12-limitaciones-y-posibles-mejoras). La [matriz de verificación](docs/VERIFICACION.md) conserva la evidencia detallada y el [README](README.md) guía la instalación y el recorrido de la aplicación.
