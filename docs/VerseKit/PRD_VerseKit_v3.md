# VerseKit — Exploradores del Multiverso

**Product Requirements Document (PRD)** · v3.0 · 24 de noviembre de 2026  
**Plataforma objetivo:** Android (APK obligatorio), iOS (implementación del proveedor local y verificación condicionada), Flutter + Dart  
**Contexto:** reto técnico de MADD Systems · 72 horas naturales · dedicación orientativa de 10–12 horas  
**Estado:** especificación de producto para implementación; no evidencia de funcionalidades ya desarrolladas.
**Decisión vigente:** inteligencia híbrida desde esta entrega: Genkit Dart + Gemini mediante Firebase AI Logic, Gemini Nano nativo Android, Apple Intelligence mediante `flutter_foundation_models` en iOS y A2UI real; respaldo determinista obligatorio. Sustituye todas las versiones anteriores. No requiere backend propio ni cuentas del evaluador. La disponibilidad y verificación de los modelos locales dependen del dispositivo y toolchain; no son requisitos del empleador.

## 1. Visión y estrategia

VerseKit es una terminal portátil para investigadores interdimensionales. Permite localizar personajes, preparar expedientes y retomar una investigación en un dispositivo compartido, incluso cuando se pierde internet.

**Promesa:** «Explora el multiverso. Prepara tu misión. Continúa sin conexión».

No es un catálogo de Rick and Morty con favoritos y un chat añadido por moda. Su propuesta de valor es que una investigación pueda continuar en condiciones adversas. El diferencial principal es la preparación offline verificable; el segundo es VerseKit Copilot, un acceso alternativo a los mismos datos que puede construir interfaces interactivas adaptadas a la consulta.

### Objetivos

- Encontrar y entender rápidamente la información relevante de un personaje.
- Reconocer el investigador activo y conservar su contexto de trabajo.
- Garantizar que los expedientes guardados explícitamente sobrevivan a la pérdida de internet y al cierre del proceso.
- Comunicar los estados de la aplicación y ofrecer una acción de recuperación útil.
- Diferenciar la solución con creatividad útil, control del usuario y una experiencia memorable, sin sacrificar mantenibilidad ni capacidad de evaluación.

### Usuarios y trabajos a realizar

| Persona / situación | Trabajo que necesita realizar | Resultado esperado |
|---|---|---|
| Investigador preparando una misión | Encontrar un personaje entre muchos registros | Búsqueda precisa, ficha comprensible |
| Investigador en expedición | Consultar información conservada sin señal | Expediente local accesible y fiable |
| Investigador que comparte un dispositivo | Recuperar su espacio y no mezclarlo con el de otro | Identidad visible, contexto y datos separados |
| Investigador que formula una consulta compleja | Buscar o comparar personajes sin aprender filtros | Copilot ofrece resultados verificables y acciones directas |
| Evaluador técnico | Instalar y comprobar la solución rápidamente | APK autónomo, flujo claro, pruebas y documentación reproducible |

## 2. Fuente de verdad, alcance y prioridades

El PDF original `Reto_Tecnico_Flutter_Exploradores_del_Multiverso_Integral.pdf` prevalece sobre este PRD ante cualquier conflicto. Exige Flutter/Dart, API pública indicada, identificación por celular (verificación simulable), base de datos local para información conservada, recuperación offline y cuatro entregables: repositorio Git, APK Android, README y `PLAN_DE_TRABAJO.md`. También describe continuidad, aislamiento de investigadores, búsqueda por nombre y claridad ante fallos. El núcleo también comprende la consulta de episodios y ubicaciones, y el registro de hallazgos con personaje, fecha, ubicación del dispositivo y evidencia fotográfica disponible sin conexión.

- **P0 / imprescindible:** satisface el reto; debe funcionar sin credenciales de IA, backend propio ni servicios de pago.
- **P1 / diferenciador recomendado:** aumenta valor directo y debe incorporarse tras verificar P0. Puede recortarse si amenaza la entrega.
- **P2 / extras:** notas y relaciones avanzadas; recortar antes que las integraciones de inteligencia híbrida.
- **P1-EDGE / objetivo de esta implementación:** integrar realmente ambos proveedores locales, con Android como primera plataforma de validación e iOS como objetivo multiplataforma condicionado a Xcode, dispositivo y compatibilidad. No exigir hardware especial para P0 ni afirmar que un proveedor funciona sin evidencia. Si un proveedor bloquea el APK o el plazo, aislarlo y dejar su estado y motivo explícitos.
- **P1-IA / objetivo explícito de lanzamiento:** integrar y verificar Genkit + Gemini + A2UI reales en el APK desde el inicio del diseño. No relegar a una segunda fase. Es una mejora respecto al PDF, no requisito del empleador; su ejecución en vivo depende de proyecto Firebase autorizado, App Check y compatibilidad. Ante bloqueo real, preservar P0 y fallback, registrar estado y pasos pendientes, sin presentar simulaciones como IA real.

### Alcance de lanzamiento

| ID | Capacidad | Prioridad |
|---|---|---|
| F01 | Identificación por celular y verificación simulada | P0 |
| F02 | Sesión persistente, cambio de investigador y aislamiento | P0 |
| F03 | Exploración, búsqueda por nombre, paginación y ficha | P0 |
| F04 | Guardar/quitar expedientes en una base de datos local | P0 |
| F05 | Consultar expedientes y buscarlos offline tras reiniciar | P0 |
| F06 | Continuidad del contexto de investigación por perfil | P0 |
| F07 | Estados de carga, vacío, error, recuperación y accesibilidad básica | P0 |
| F08 | Centro de operaciones e indicador de preparación offline | P1 (representar disponibilidad real es P0) |
| F09 | Copilot local con consultas asistidas y superficies interactivas | P1 |
| F10 | A2UI real, catálogo controlado, productor local y productor asistido por modelo | P1-IA |
| F11 | Genkit Dart en Flutter + Gemini remoto por Firebase AI Logic, herramientas y composición generativa A2UI | P1-IA |
| F13 | Selección de modo, consentimiento informativo, App Check, control de consumo, recuperación local y distribución APK | P1-IA |
| F14 | Router de inteligencia, modos por perfil, estados de disponibilidad y privacidad | P1 |
| F15 | Gemini Nano mediante ML Kit GenAI Prompt API nativa Kotlin y puente Flutter propio | P1-EDGE (Android primero) |
| F16 | Apple Intelligence mediante `flutter_foundation_models` en iOS | P1-EDGE (iOS condicionado) |
| F12 | Comparación de dos personajes en Copilot; notas privadas y episodios compartidos como extras | P1 comparación; P2 extras |

Fuera de alcance: SMS real, recuperación remota de cuentas, sincronización multi-dispositivo, backend propio, Firestore, Firebase Authentication, Cloud Functions, publicación en tiendas, pagos, mapas complejos, gamificación, chat abierto sobre cualquier tema, reconocimiento de voz, descarga total de la API. No crear catálogos separados de episodios/ubicaciones salvo beneficio verificable y tiempo sobrante.

## 3. Experiencia y navegación

Experiencia en español; conservar los nombres propios tal como los devuelve la API. Identidad de producto provisional: VerseKit, estética de terminal científica futurista, jerarquía limpia, lenguaje humano. El diseño visual concreto puede evolucionar con las skills del agente. No copiar el aspecto de otra app, ni presentar el producto como oficial de Rick and Morty.

Navegación sugerida: **Inicio · Explorar · Copilot · Expedientes · Perfil**, con ajustes de inteligencia accesibles desde Copilot y Perfil. El agente puede ajustar la estructura sin perder accesibilidad de los flujos. No crear un botón sin funcionalidad.

### S01. Acceso y verificación (F01–F02)

- Campo de celular con código de país; validar un formato razonable, normalizarlo de forma consistente y mostrar errores junto al campo.
- Crear o recuperar el mismo perfil si se usa el mismo número normalizado. No duplicar por espacios, prefijos equivalentes u otros formatos válidos.
- Verificación local simulada, claramente marcada como demo. Permitir completar el flujo sin SMS ni red, con código de demostración visible o instrucciones inequívocas. Documentarlo en README.
- Mostrar el número enmascarado en la interfaz donde sea posible; no registrar números completos en logs ni enviarlos a servicios de IA.
- Al reiniciar con una sesión activa, acceder al espacio correcto sin repetir el login. Al cerrar sesión explícitamente, volver al acceso sin borrar expedientes.

**Regla:** identificación simulada no equivale a autenticación segura. El alcance es aislamiento lógico local, no protección contra otro usuario que conoce el celular o contra alguien con acceso privilegiado al dispositivo. Explicitar esta limitación.

### S02. Centro de operaciones (F06, F08)

- Identidad activa y acceso a cambio de investigador.
- Resumen de expedientes locales, enlace a la biblioteca, acceso a explorar y a Copilot si está habilitado.
- Estado operativo: conexión disponible/no disponible/no confirmada, con mensajes basados en hechos y no solamente en tipo de red.
- Acción «Continuar investigación» que abre el último contexto recuperable (búsqueda, filtros y/o último personaje). Si no puede recuperarlo online, conservar la referencia y ofrecer expedientes locales; no fingir que hay una ficha no guardada.
- Estado inicial útil para un usuario nuevo, sin métricas inventadas ni datos de otro perfil.

### S03. Explorador (F03, F07)

- Mostrar datos reales de la API `https://rickandmortyapi.com/` mediante búsqueda por nombre, paginación y detalle. Búsqueda con respuesta ágil, tolerancia a espacios y uso de filtros de estado; especie como mejora si no distrae.
- El campo puede limpiarse; actualizar resultados al escribir o confirmar según UX elegida. Evitar peticiones redundantes y que respuestas antiguas reemplacen la consulta actual.
- Tarjetas: retrato, nombre, estado vital, especie e indicador de guardado para el investigador activo. Seleccionar abre el detalle; guardar desde la tarjeta es opcional si la acción queda clara.
- Carga inicial y adicional diferenciadas. Si falla la siguiente página, conservar las ya cargadas y ofrecer reintentar. No duplicar IDs al paginar.
- Cuando la búsqueda no devuelve coincidencias, decirlo y permitir limpiar o modificar filtros. No confundir una respuesta sin resultados (incluido el 404 de búsqueda si la API lo utiliza) con un fallo de red o de servicio.
- Sin red: no prometer búsqueda global. Ofrecer cambiar a resultados guardados y señalar su alcance. Una caché no persistente nunca sustituye la biblioteca offline.

### S04. Ficha de investigación (F03–F05)

- Datos mínimos visibles: nombre, retrato si disponible, estado, especie, tipo si existe, género, origen y ubicación actual conocida. El ID se reserva para identificar el registro internamente. La participación en episodios puede resumirse con un conteo. Los nombres y detalles son opcionales. Si se muestran como parte de un expediente descargado, distinguir claramente lo que se guardó de lo que requiere internet.
- Mostrar valores desconocidos como «Desconocido» o «No disponible», sin inventar datos.
- Acción principal «Guardar expediente» / «Quitar expediente». Confirmar el guardado solo cuando la persistencia haya terminado correctamente. Evitar duplicados y acciones repetidas durante una operación en curso.
- Los expedientes guardados permanecen consultables sin conexión. La sección «Expediente» presenta la acción de guardar o quitar y, cuando aporte contexto, la fecha de guardado.
- Conservar retratos de los expedientes como mejora de alto valor: almacenamiento persistente, no una simple caché evictable. Si la descarga falla, mantener la ficha guardada y usar una imagen en caché o un placeholder sin interrumpir la consulta.
- Si una ficha guardada se abre offline, todos los datos básicos conservados deben ser legibles. Si se actualiza remotamente, no destruir la última copia válida ante un error.

### S05. Expedientes / Modo expedición (F04–F05, F08)

- Biblioteca personal persistente con búsqueda local por nombre, filtro de estado si está disponible en Explorador y acceso al detalle.
- Funciona con y sin conexión. No requiere llamada remota para consultar ni quitar un expediente. El cambio de conectividad no debe vaciar la pantalla.
- El modo expedición representa la disponibilidad local, no necesariamente un interruptor global: puede activarse automáticamente al fallar el acceso remoto y estar siempre accesible desde la biblioteca.
- Los datos y retratos guardados permanecen disponibles sin conexión; las consultas explícitas de preparación usan datos reales y distinguen imágenes pendientes. Cero expedientes no equivale a «misión lista».
- Mensaje vacío que explica cómo conservar el primer personaje. Quitar un expediente solo afecta al perfil activo; permitir deshacer o confirmar según UX.
- Opcional: notas privadas de investigación, persistentes por perfil/personaje, editables offline. No se envían al proveedor de IA.

### S06. Perfil / cambio de investigador (F02, F06)

- Mostrar identidad enmascarada y opción de cambiar de investigador o cerrar sesión.
- Cambio mediante nueva identificación simulada, o selector de perfiles previamente creados con verificación simulada y explicación de sus límites.
- Cerrar cualquier superficie Copilot anterior y cancelar/ignorar respuestas asíncronas del perfil anterior. No mostrar ni durante un instante sus búsquedas, historial, notas o expedientes.
- Guardar contexto individual: última búsqueda, filtros y último elemento consultado cuando corresponda. Restaurar al volver al mismo perfil, con un fallback claro si el destino ya no existe.

## 4. VerseKit Copilot — búsqueda asistida y Generative UI

### 4.1 Propósito

Copilot complementa el explorador, no lo reemplaza. Convierte peticiones naturales acotadas en consultas verificables de personajes y presenta superficies que facilitan una acción. No es un chatbot enciclopédico: sus hechos provienen únicamente de la API indicada o de los expedientes locales autorizados.

### 4.2 Estrategia de lanzamiento: cinco capacidades de un mismo producto

| Capacidad | Comportamiento | Evidencia necesaria |
|---|---|---|
| A — Respaldo local (P1) | Motor determinista interpreta intenciones conocidas; acceso a expedientes offline y a API con red | Pruebas sin IA, sin Firebase configurado y en modo avión |
| B — A2UI real (P1-IA) | Renderer oficial y catálogo de componentes controlados; mensajes locales válidos para fallback | Dos superficies distintas y una acción validada desde el renderer |
| C — IA real (P1-IA) | Genkit Dart ejecutado dentro de Flutter; Gemini remoto por `genkit_firebase_ai` interpreta y compone una superficie A2UI mediante herramientas | Consulta de lenguaje natural no codificada, inferencia real, herramientas con datos reales, mensajes A2UI producidos por el modelo o composición declarativa elegida por el modelo, acción validada en APK |

| D — Gemini Nano (P1-EDGE) | Inferencia Android nativa por ML Kit GenAI Prompt API; puente propio Kotlin/Dart | Consulta nueva en dispositivo físico compatible, modo avión, intención estructurada validada y superficie con datos locales |
| E — Apple Intelligence (P1-EDGE) | Inferencia on-device en iOS mediante `flutter_foundation_models` | Consulta nueva en dispositivo iOS compatible, modelo listo, modo avión y superficie validada |

A–E forman el objetivo de producto. Diseñar los contratos comunes y hacer un spike acotado de dependencias desde el arranque, completar P0 antes de desarrollar extensamente los agentes. Genkit orquesta Gemini remoto en Flutter con `genkit_firebase_ai`. Los proveedores de sistema operativo pueden usar adaptadores propios al contrato común de Copilot, sin forzar una dependencia Genkit nativa o un plugin comunitario no necesario. A2UI comparte catálogo, bindings y acciones entre todos los proveedores. No ejecutar código generado. Validar compatibilidad de `genkit_a2ui`, `a2ui_core` y `a2ui_flutter`; no mezclar APIs legacy incompatibles.

```mermaid
flowchart TD
  U[Flutter: explorador y Copilot] --> R[Router: intención, privacidad, capacidades]
  R --> G[Genkit Dart + Firebase AI Logic]
  G <-->|HTTPS| M[Gemini Cloud]
  R --> N[Kotlin + ML Kit GenAI / AICore]
  R --> I[flutter_foundation_models / iOS]
  R --> L[Motor determinista]
  G --> T[Contratos y herramientas validadas en Dart]
  N --> T
  I --> T
  L --> T
  T --> D[(SQLite por investigador)]
  T --> H[API Rick and Morty HTTPS si procede]
  T --> V[Composición y validación A2UI]
  V --> W[Renderer Flutter / catálogo VerseKit]
  W -->|Gesto explícito| T
```

Si el middleware directo no es viable, usar Genkit con salida estructurada validada que permita al modelo elegir componentes, orden y presentación, traducida a mensajes A2UI válidos por un adaptador local. Declarar exactamente qué compone el modelo y qué compone la aplicación. Un LLM que solo extrae filtros y una UI fija no equivale a composición generativa. No introducir backend propio como workaround sin aprobación. Si B bloquea el APK, usar componentes Flutter normales y dejar B como pendiente explícito; si C bloquea, conservar A/B y los proveedores locales verificables, documentar el impedimento y no reclamar éxito live.

### 4.3 Flujos y contratos funcionales

| Consulta de ejemplo | Intención | Superficie esperada | Datos/acción |
|---|---|---|---|
| «Busca a Rick» | Buscar por nombre | Lista de tarjetas con coincidencias | API / biblioteca local si offline; abrir y guardar |
| «Muéstrame a los Rick vivos» | Búsqueda con filtro | Tarjetas y chips de filtro activo | Nombre Rick y estado alive; modificar filtros |
| «Compara a Rick Sanchez y Morty Smith» | Comparar personajes | Tabla o tarjetas comparativas | Resolver IDs exactos o pedir aclaración; guardar individualmente |
| «Muéstrame mis expedientes» | Biblioteca personal | Lista o resumen interactivo | Solo datos persistidos del perfil activo |
| «¿Qué tengo disponible sin conexión?» | Preparación de misión | Resumen de disponibilidad | Recuento real; abrir expedientes |
| «Busca a Rick» sin internet | Búsqueda local | Tarjetas locales y aviso de alcance | No ejecutar peticiones remotas si se sabe que está offline; sugerir exploración al reconectar |
| Consulta ambigua, desconocida o fuera de alcance | Aclaración | Mensaje y sugerencias útiles | No inventar entidades, IDs, hechos o acciones |

Las frases son ejemplos de aceptación, no permiso para codificar respuestas fijas. Los resultados deben cambiar con la consulta y con los datos reales. El parser local puede limitarse a patrones documentados, ignorar acentos/mayúsculas cuando corresponda y pedir aclaración para lo no soportado. Debe aceptar sinónimos simples; no necesita entender lenguaje abierto. Para comparación, limitar a dos entidades inicialmente. Si existen varios candidatos, mostrar selección antes de comparar. No seleccionar silenciosamente el primer resultado ambiguo.

### 4.4 UX y control del usuario

- Entrada desde una acción visible «Preguntar a Copilot» y sugerencias de ejemplo; chat compacto con resultado, fuente, estado, acción y posibilidad de volver al explorador tradicional.
- Las superficies tienen acciones reales: abrir detalle, guardar, quitar con protección, aplicar filtros y comparar. El resultado de guardar se confirma por la misma lógica que usa el explorador. Mostrar el estado actualizado; no mantener una copia divergente.
- A2UI: usar componentes aprobados de un catálogo reducido (texto, tarjetas de personajes, listas, filtros, tabla comparativa, resumen offline, botones y estados). El productor decide la estructura en función de la intención; los datos se vinculan a IDs reales. No aceptar HTML, Dart ejecutable ni URLs arbitrarias. No hace falta inventar un protocolo propio si se usa A2UI.
- Rotular el modo activo: «Asistente por reglas», «Gemini Nano · en dispositivo», «Apple Intelligence · en dispositivo» o «Gemini · nube» según el motor realmente utilizado; indicar «API pública» / «Expedientes locales» según fuente. Comunicar limitaciones y dar una alternativa manual.
- El asistente no debe guardar, quitar ni modificar datos por iniciativa propia. Cualquier mutación requiere acción explícita del usuario y validación del perfil e ID en la lógica de negocio. Nunca usar un identificador de perfil proporcionado por el modelo como autoridad.
- El MVP de Copilot no requiere historial persistente de chat. Limpiar el contexto al cambiar de perfil. Si se persiste, aislar por perfil y no registrar información privada en servicios externos.

### 4.5 IA generativa real — comportamiento del agente

- Primer acceso a IA remota: explicar brevemente que Copilot puede enviar la consulta y datos públicos necesarios a Gemini mediante Firebase AI Logic; ofrecer «Activar IA» y «Usar asistente local». Preferencia por perfil, revocable. No iniciar llamadas remotas antes de habilitarlo; no confundirlo con consentimiento a compartir todo el dispositivo.
- En modo IA, aceptar frases naturales en español, hasta dos personajes para comparación y una aclaración breve cuando falten datos. Sugerencias contextuales, texto breve y superficies útiles; no responder como enciclopedia general. Sin búsqueda web externa, voz ni generación de imágenes.
- El modelo debe decidir qué herramienta de lectura invocar o devolver una intención estructurada validada y, cuando corresponda, qué componentes mostrar. La app ejecuta la consulta, verifica IDs y resuelve los datos visualizados desde repositorios. No confiar en hechos inventados por el modelo. Los textos generados no deben contradecir los datos verificados; si no puede verificarse una afirmación, no mostrarla como hecho.
- Estado «Consultando» con opción de cancelar; si se usa streaming, validar cada mensaje antes de renderizar, no exponer razonamiento interno ni JSON al usuario. Si falla una superficie parcial, reemplazarla por resultado confiable. No repetir mutaciones, ni reintentar indefinidamente.
- Seguir mostrando fuente, alcance, modo activo y si el resultado es parcial/paginado. No afirmar «todos» a partir de una página. En la transición al modo local, conservar solo contexto permitido y la consulta, avisar el cambio, volver a ejecutar únicamente lecturas idempotentes si es útil. Nunca simular respuesta del modelo.

#### Herramientas permitidas (contratos funcionales; nombres orientativos)

| Herramienta / acción | Entradas y resultado | Límites |
|---|---|---|
| `searchCharacters` | Nombre, estado y filtros admitidos; IDs y datos de una página | Límite de resultados, paginación explícita, sin URL arbitraria |
| `getCharacterDetails` | ID válido; ficha obtenida de fuente pública o copia local | Sin inventar ID; mostrar fuente y ausencia |
| `getSavedCharacters` | Filtros opcionales; expedientes del investigador activo | Perfil fijado por aplicación, no por el modelo; preferir ejecución/presentación local sin transmitir pertenencia |
| `compareCharacters` | Dos IDs validados; campos comparables | Pedir selección si hay ambigüedad, no suponer coincidencias |
| `getExpeditionReadiness` | Resumen real de preparación | Cálculo local; no transmitir datos personales |
| `openCharacter` / `saveCharacter` / `removeSavedCharacter` | Acción en componente aprobado con ID validado | Ejecutar únicamente tras gesto explícito del usuario, no como tool de escritura autónoma del modelo; confirmar eliminación si procede |
| `getSharedEpisodes` (P2) | Dos IDs; intersección de episodios con fuente | Extra solo tras verificar P0 y P1-IA |

Las herramientas de lectura personal pueden resolverse íntegramente en el dispositivo: para «mis expedientes» y preparación offline no es necesario enviar registros personales al modelo. Si una consulta mixta necesita razonamiento, enviar solo datos públicos mínimos con autorización contextual y sin indicar pertenencia a un perfil, o resolver localmente. No enviar celular, notas, ID de perfil, tokens, historial privado, pertenencias ni datos de terceros. Tratar entradas y datos externos como no confiables: no ejecutar instrucciones embebidas, código, URLs, SQL ni acciones no permitidas. Limitar componentes, profundidad, tamaño y cantidad de llamadas. Usar ámbito de sesión local y descartar eventos/streams tardíos tras logout o cambio de investigador.

### 4.6 Operación y distribución de IA sin backend propio

- Ruta elegida: Genkit Dart (familia estable compatible), `genkit_firebase_ai`, `firebase_core`, `firebase_ai`, `firebase_app_check`, y stack A2UI actual compatible (`a2ui_flutter`, `a2ui_core`, `genkit_a2ui` si funciona in-process). Son requisitos de integración/tecnologías objetivo, no versiones inventadas. Las demás decisiones técnicas se delegan a las SKILLS. Seleccionar Gemini Flash estable soportado por el proveedor, con modelo configurable sin claves privadas; documentar ID efectivo y cuotas.
- Configurar proyecto Firebase autorizado, registrar package/application ID Android, habilitar AI Logic, seleccionar Gemini Developer API o alternativa autorizada según disponibilidad/coste, configurar FlutterFire y App Check antes de la primera inferencia. Firebase no sustituye SQLite ni el acceso local; no necesita Auth/Firestore/Functions para este alcance. No crear recursos facturables sin aprobación ni prometer gratuidad ilimitada.
- App Check: la documentación oficial indica enforcement desde el 02-11-2026. Para distribución exclusivamente fuera de Google Play, registrar SHA-256 del certificado de firma del APK, vincular proyecto Cloud con Play Integrity mediante la consola según instrucciones oficiales (puede requerir titular/propietario y acceso a Play Console), y usar configuración recomendada para sideload: PLAY_RECOGNIZED y LICENSED no requeridos, integridad mínima Device integrity. Revalidar reglas a la fecha de ejecución. No equivale a publicar en tienda. Dispositivos no elegibles, configuración incorrecta y emuladores pueden fallar.
- Proveedor debug exclusivamente en builds de desarrollo, token registrado privadamente; jamás distribuir token/debug provider en release ni desactivar protección para hacer una demo. No incluir Gemini API key privada, service account, secretos, keystore o tokens en código, APK o `--dart-define`. Distinguir configuración pública de Firebase (no es secreto de modelo) y restringir uso según documentación. Mantener ejemplos de configuración reproducible sin credenciales privadas.
- Arranque sin Firebase configurado, sin red o con inicialización fallida: abrir la aplicación normalmente, con Copilot local y sin crashear. El APK configurado debe ofrecer IA en dispositivo elegible sin que el evaluador ingrese credenciales, instale servidor ni cree cuenta. Configuración del proyecto es responsabilidad del desarrollador, no del evaluador.
- Control de costes: límites por consulta (p. ej. 3 rondas de herramientas, tamaño de contexto y salida acotados, 1 consulta activa, timeout total razonable y cancelación), límites de proveedor/proyecto si existen, sin bucles de retry, alertas de presupuesto si se autoriza facturación (no son topes duros), y opción de apagar IA. No registrar contenido sensible ni publicar trazas del Developer UI; herramientas de observabilidad solo en desarrollo con datos sintéticos.
- Tratar errores de configuración, attestation, cuota, permisos, modelo retirado, desconexión, timeout, safety y mensajes inválidos con fallback local y explicación accionable. No intentar revalidar sin fin ni exponer detalles privados al usuario.
- Puerta de verificación: compilar e instalar APK release firmado en un Android compatible fuera de Play, ejecutar al menos una consulta Gemini real con datos de API, comprobar composición A2UI y acción de usuario, probar fallo de IA y repetir flujo offline. Una prueba debug o fake no demuestra que el evaluador pueda usar la IA en release. Si no hay proyecto autorizado o dispositivo elegible, documentar el bloqueo y entregar APK local; separar código implementado, prueba debug y prueba release real. Proporcionar una única entrega principal clara y, si fuera necesario, variante local reproducible; no distribuir builds con secretos.

### 4.7 Inteligencia híbrida: experiencia, privacidad y enrutamiento (F14)

El usuario utiliza un único Copilot. No necesita saber qué SDK corresponde a cada plataforma. En ajustes muestra el motor activo, modo elegido y estado real de cada proveedor: disponible, verificando, requiere preparación/descarga, descargando (progreso solo si medible), temporalmente no disponible, incompatible o desactivado. Explicar la razón y ofrecer una alternativa funcional. No ofrecer Apple en Android ni Nano en iOS. No presentar reglas como IA generativa ni etiquetar un resultado de nube como local. No requerir descargar un modelo al instalar o abrir la app. La preparación puede necesitar red, espacio y tiempo; pedir acción explícita antes de iniciarla.

| Modo por investigador | Política observable |
|---|---|
| Automático (predeterminado) | Intenciones simples conocidas y cálculos exactos: reglas. Consultas personales: proveedor local listo, o reglas; nunca enviar pertenencias ni historial. Consultas complejas públicas: Gemini Cloud si autorizado y operativo; si no, modelo nativo listo; si no, reglas o aclaración. Sin red: modelo local listo para consultas complejas, o reglas. |
| Solo IA local | Usar exclusivamente el modelo nativo preparado o reglas. Nunca pasar la consulta a un LLM remoto. La búsqueda del catálogo público puede usar HTTPS si hay red y se indica; en modo avión solo expedientes guardados. |
| IA en la nube | Gemini Cloud si el usuario autoriza y la consulta es apta para nube; si falla, ofrecer proveedor local listo o reglas y rotular el cambio. Las restricciones de datos personales prevalecen. |
| Sin IA generativa | Motor de reglas y explorador; no invocar modelos nativos ni remotos. |

Persistir preferencia y autorización remota revocable por perfil; predeterminar autorización remota a no. Separar «inferencia local» de «datos locales»: una intención local puede pedir buscar catálogo público con internet, pero jamás transmitir a la API texto libre privado, teléfono, notas ni pertenencias. Construir parámetros de búsqueda públicos validados, no reenviar el prompt. Un usuario sin red, sin Firebase y sin modelos debe completar el núcleo y las intenciones deterministas. No usar servicios remotos de Apple (Private Cloud Compute) en el modo local. No iniciar fallback a nube sin opt-in válido; no reenviar consultas privadas aunque exista autorización general.

Router común y capacidades explícitas: disponibilidad real, soporte de esquema, streaming, cancelación, límites de contexto, herramientas. Normalizar fallos sin fingir soporte. Si la intención es ambigua, pedir elegir; si la capacidad de generación estructurada no existe, permitir una salida pequeña validada o reglas, no aceptar JSON parcial ni datos inventados. El modelo decide intención y presentación compacta (p. ej. buscar, comparar, resumir; tarjetas/lista/tabla/resumen) y la app enlaza valores verificados a componentes autorizados. La inferencia local real y el ensamblaje determinista de A2UI son dos cosas distintas; informar cuál se verificó. Los modelos locales no necesitan producir el protocolo entero ni ejecutar herramientas autónomas. Unificar acciones y datos en Dart; los puentes nativos solo gestionan inferencia y estado.

### 4.8 Android: Gemini Nano mediante implementación nativa (F15)

**Decisión requerida:** Kotlin dentro de `android/` o módulo/plugin local propiedad del proyecto; API oficial ML Kit GenAI direct model access (Prompt API), dependencia `com.google.mlkit:genai-prompt` y `GenerativeModel` según la versión compatible vigente. No usar wrapper comunitario de Nano, API AICore privada, pesos incluidos en APK, MediaPipe/LiteRT con otro modelo como sustituto silencioso, ni ejemplos obsoletos. AICore gestiona pesos y aceleración. Revisar la skill oficial Android `ml-kit-genai-prompt-api` y documentación R23–R29. Evaluar APIs recientes, pero preferir la variante pública compatible con distribución normal: `genai-agent`/AgentRunner requiere Developer Preview según documentación consultada; no hacerlo requisito, ni usar thinking mode experimental como base. Registrar versión, madurez, minSdk y requisitos reales; si se eleva minSdk, justificar e impedir regresión de compatibilidad P0 (variante de build opcional si imprescindible).

- Verificar `checkStatus()` / API vigente antes de habilitar generación y al volver a primer plano; mapear `AVAILABLE`, `DOWNLOADABLE`, `DOWNLOADING`, `UNAVAILABLE` o equivalentes. No inferir disponibilidad por marca, versión Android o RAM únicamente. Dispositivo elegible, AICore y configuración/modelo descargado son condiciones independientes. No alterar AICore ni solicitar desbloquear bootloader. Mostrar instrucciones oficiales de recuperación si aplica.
- Descargar/preparar solo mediante flujo oficial y petición del usuario, con estados recuperables y cancelación cuando SDK la permita. No bloquear login ni arranque, no reintentar en bucle. Si falla la preparación, usar reglas o nube autorizada.
- Puente Dart/Kotlin propio, preferir Pigeon para contratos tipados; Platform Channels oficiales son alternativa si se justifica. Contrato mínimo conceptual: `getAvailability`, `prepare`, `generate`, `cancel`, `dispose`, eventos de estado/resultado vinculados a requestId; nombres libres. No devolver objetos nativos opacos ni permitir comandos arbitrarios. Mantener errores tipados, una respuesta terminal por solicitud, cancelación y limpieza al desconectar engine. Si streaming es útil y compatible, utilizar canal de eventos o mecanismo tipado oficial con backpressure/coalescing; no transmitir token a token reconstruyendo toda la pantalla.
- Kotlin: coroutines estructuradas y Flow según SDK, no bloquear hilo UI, vincular trabajos a ciclo de vida/engine, no usar GlobalScope, cancelar al salir de primer plano, cambio de perfil o cancelación. Si SDK no puede cancelar, invalidar requestId y descartar resultados. Respetar límites de inferencia foreground de AICore, una generación activa, timeouts, errores de cuota/binding/modelo/descarga y no mantener actividad o recursos innecesariamente. Warmup opcional únicamente tras habilitación/disponibilidad y medir beneficio; no precargar en arranque. Liberar recursos con API documentada, reutilizar cliente/sesión solo cuando sea seguro.
- Solicitudes cortas en español, contexto mínimo, presupuesto de tokens según modelo y `countTokens` si disponible, límites de salida, temperatura baja cuando proceda. Usar salida estructurada tipada si SDK/dispositivo la soporta; de lo contrario salida compacta validada estrictamente en Dart. Evitar razonamiento largo, loops de agentes, múltiples candidatos, imágenes y embeddings para este reto. No fijar un supuesto límite universal; documentación vigente indica ventana corta y cuotas por app. Las herramientas y SQLite quedan en Dart y solo se invocan tras validar intención.
- Calidad: fixture de consultas ES y ambiguas, medir exactitud de intención y esquema, manejar rechazo/safety y degradación. Usar APIs de Kotlin soportadas, Gradle/AGP/JDK compatibles, pruebas unitarias del mapeo de estados y contratos del puente; verificar release en Android compatible e incompatible y si posible emulador para fallback. Una prueba fake o emulador no prueba inferencia Nano. Medir con dispositivo real tiempo hasta primer resultado, total, arranque y comportamiento de memoria/CPU si herramientas permiten; documentar condiciones y valores reales, no prometer cifras. No usar inferencia en background ni enviar prompts a logs.

### 4.9 iOS: Apple Intelligence con `flutter_foundation_models` (F16)

Usar exactamente `flutter_foundation_models` de pub.dev (R30), no otro paquete con nombre parecido. Es un wrapper comunitario, no SDK oficial de Apple; validar código fuente, licencia, mantenimiento, requisitos de Xcode/Swift, API y deployment target antes de adoptarlo. Contrastar con Foundation Models de Apple. Usar exclusivamente `SystemLanguageModel` on-device/default apropiado y `LanguageModelSession` vía plugin, comprobando los nombres reales en su versión; no usar Private Cloud Compute ni otros modelos remotos para este proveedor. El paquete documenta iOS 26+/macOS 26+; se implementa iOS, no se requiere macOS. Apple Intelligence necesita hardware y región compatibles, habilitación, recursos descargados e idioma admitido. No afirmar soporte solo por versión de OS. Si el paquete impone target iOS 26, documentar esa decisión y mantener build Android independiente; si soporta versiones anteriores con guards, aprovecharlos. No llamar plugin en Android ni registrar un proveedor activo en plataforma incorrecta.

- Verificar disponibilidad del modelo y razones (p. ej. no elegible, deshabilitado, no listo), ofrecer alternativa y reconsultar tras volver de ajustes. El sistema gestiona los recursos; no inventar una API de descarga. Usar las APIs públicas reales de disponibilidad y sesiones; guardar contexto mínimo, una solicitud por sesión y reiniciar/limpiar en cambio de perfil. Cancelar o invalidar resultados cuando la API no exponga cancelación.
- Priorizar guided/structured generation con schema pequeño cuando el plugin lo permita; validar siempre los resultados. Limitar tokens, historial, tamaño de contexto y respuesta. Gestionar context overflow, errores de guardrails, idioma y concurrencia; no usar el modelo para cálculos o atributos que repositorios puedan resolver. No forzar herramientas nativas si las mismas operaciones existen en Dart. Usar streaming solo si resulta útil y con actualizaciones agrupadas. Medir en dispositivo físico si disponible con Instruments/Foundation Models, sin publicar trazas sensibles.
- Implementar adaptador funcional iOS en el código de esta entrega; ejecutar `flutter build ios --no-codesign` si entorno Mac/Xcode compatible, y prueba en dispositivo físico elegible con autorización/firma disponible. No se requiere IPA/App Store para el reto. Si no hay Xcode o hardware, separar código escrito, compilación no ejecutada e inferencia no verificada; no simular una integración ni romper el APK Android intentando compilar iOS.

## 5. Reglas de datos y continuidad

Modelo conceptual, no prescripción técnica:

| Entidad | Propósito |
|---|---|
| Investigador | Identificador local estable asociado al número normalizado, datos mínimos de identidad |
| Sesión activa | Referencia al perfil actual; ausencia tras logout |
| Personaje / snapshot | ID de la API, datos esenciales, fecha de obtención, referencia de imagen local si existe |
| Expediente personal | Relación única investigador–personaje, fecha de guardado, nota opcional |
| Contexto de trabajo | Perfil, última consulta/filtros y destino recuperable |

El catálogo público puede compartirse como caché técnica; pertenencia, historial, contexto, notas y cualquier dato personal no. Un perfil no debe quitar el expediente de otro aunque el snapshot público sea compartido. La UI del estado guardado se calcula para el perfil activo. Si se usa un archivo de imagen compartido, no eliminarlo mientras otros expedientes lo referencien.

- Persistencia real en base de datos local; no cumplir este requisito solo con preferencias, estado en memoria o caché de red.
- Guardado coherente e idempotente; si falla, informar y conservar el estado anterior. Separar éxito de persistencia textual y disponibilidad de imagen.
- Manejar carreras de sesión/peticiones: asociar operaciones al perfil que las inició e impedir que se apliquen o visualicen indebidamente tras un cambio de sesión.
- Eliminar un expediente no equivale a borrar la cuenta ni la caché de otro investigador. No se requiere sobrevivir a desinstalación o borrado de datos del sistema.

## 6. Estados, calidad y accesibilidad

| Estado | Respuesta observable |
|---|---|
| Carga inicial | Indicador/skeleton; navegación sigue siendo comprensible |
| Sin coincidencias | Mensaje específico y opción de editar/limpiar consulta |
| Biblioteca vacía | Explicar cómo preparar el primer expediente |
| Sin conexión / DNS / timeout | Explicar indisponibilidad y ofrecer biblioteca/reintento |
| Error del servidor / datos inválidos | Mensaje no técnico, preservar datos válidos y reintentar |
| Imagen no disponible | Placeholder y texto de disponibilidad honesto |
| Fallo de base local | No mostrar éxito falso; permitir recuperación o reintento |
| Cambio de perfil | Limpiar vista anterior antes de mostrar el nuevo espacio |
| Copilot no configurado / falla | Modo local o acceso al explorador, sin bloquear la app |
| Modelo nativo no compatible / no listo | Mostrar razón real, acción de preparación si procede y fallback sin bloquear |
| Modelo nativo ocupado / cancelado / cuota local | Cancelar o descartar resultado tardío, ofrecer alternativa sin bucles |
| Consulta ambigua en Copilot | Pedir elegir, reformular o aplicar filtros manualmente |

Diseño accesible: contraste legible (referencia WCAG AA para texto cuando aplique), no depender solo del color para estados, etiquetas semánticas en iconos y acciones, objetivos táctiles adecuados (orientativamente 48 dp en Android), soporte de aumento de texto y tamaños de pantalla habituales. Evitar saturación visual, animaciones obligatorias y esperas artificiales. Microinteracciones breves si respetan preferencias de movimiento reducido. Verificar teclado, scroll, back y navegación de Android.

Seguridad proporcional al demo: no secretos ni datos personales en logs/repositorio, no permisos innecesarios, HTTPS para API, límites de entradas y validación de acciones. El APK debe ser instalable por un evaluador sin abrir Android Studio, sin configurar servicios ni disponer de claves.

## 7. Criterios de aceptación verificables

P0 es condición de entrega. Los escenarios P1/P2 solo se marcan completos si se verificaron, nunca porque exista una pantalla o un mock.

| ID | Pri. | Escenario y resultado esperado |
|---|---|---|
| AC01 | P0 | APK instala y arranca en Android sin claves ni backend propio. |
| AC02 | P0 | Celular inválido muestra error; uno válido permite verificar localmente; código inválido no entra; formatos equivalentes recuperan el mismo perfil. |
| AC03 | P0 | Tras cerrar el proceso y abrir, se restaura la sesión A; tras logout no se entra automáticamente. |
| AC04 | P0 | Buscar «Rick» usando API real devuelve coincidencias y permite abrir un detalle; buscar un nombre inexistente muestra vacío, no error genérico. |
| AC05 | P0 | Paginación conserva resultados sin duplicados; búsqueda rápida consecutiva no muestra una respuesta obsoleta. |
| AC06 | P0 | Guardar un personaje persiste su ficha en base local; repetir guardado no duplica; un fallo de persistencia no confirma éxito. |
| AC07 | P0 | Guardar con red, activar modo avión, cerrar forzosamente, reabrir y consultar/buscar los expedientes de A sin peticiones imprescindibles. Datos básicos coinciden con copia persistida. |
| AC08 | P0 | Quitar un expediente sin conexión, reiniciar y comprobar que sigue eliminado. |
| AC09 | P0 | A guarda X; B inicia sesión y no ve X como suyo. B guarda X/Y; A vuelve y conserva solo sus propios registros. Quitar X en B no afecta a A. |
| AC10 | P0 | B no ve la búsqueda, contexto o notas de A; una respuesta asíncrona tardía de A no aparece en B. Volver a A restaura su contexto. |
| AC11 | P0 | Simular timeout, error remoto y desconexión; mensaje útil y recuperación. Si falla página adicional no se pierden las previas. |
| AC12 | P0 | Imagen rota no bloquea ficha; estado offline informa qué está realmente conservado. |
| AC13 | P0 | Interacción principal usable con tamaño de texto aumentado, navegación Android y estados que no dependen solo de color. |
| AC14 | P1 | Inicio informa el recuento real y permite retomar una investigación; biblioteca vacía no se anuncia como lista para expedición. |
| AC15 | P1 | Copilot local procesa nombre + estado y muestra datos reales; una tarjeta permite abrir o guardar y el cambio se refleja en biblioteca. |
| AC16 | P1 | Copilot en modo avión busca solo en expedientes del perfil activo, indica fuente, y funciona sin claves. Consulta no soportada propone alternativa. |
| AC17 | P1-IA | SDK A2UI real recibe mensajes generados localmente a partir de al menos dos intenciones y renderiza dos tipos de superficie; un botón ejecuta una acción validada. Si no se entrega, registrar motivo. |
| AC18 | P1 | Comparación usa datos reales, solicita selección ante ambigüedad y no inventa atributos. |
| AC19 | P1-IA | Genkit + Gemini real: una consulta natural no hardcodeada invoca herramientas de datos y produce una superficie A2UI con composición elegida por el modelo; interacción validada. Evidencia de inferencia real, fuente y dispositivo; distinguir debug de release. |
| AC20 | P0 | Repositorio, README, PLAN_DE_TRABAJO.md y APK entregables, con instrucciones reproducibles y resultados de verificaciones honestos. |
| AC21 | P1-IA | APK release instalado por sideload en dispositivo elegible supera App Check y responde con Gemini sin cuenta, clave ni configuración del evaluador. Si no se verifica, marcar bloqueo explícito. |
| AC22 | P1-IA | Sin configurar Firebase, sin conexión, con timeout/403/429 o App Check fallido: arranque y núcleo intactos, Copilot local identificado, sin éxito falso ni loops. |
| AC23 | P1-IA | Mensajes/esquemas inválidos, componentes desconocidos, IDs manipulados, prompt injection y mutación sin gesto se rechazan; un cambio de perfil cancela/descarta respuesta y acción tardía. |
| AC24 | P1-IA | IA remota opt-in, apagado funcional, datos personales no enviados, sin claves privadas ni token debug en release, límites de uso comprobados. |
| AC25 | P1-IA | Comparación desambiguada y resultado generativo con al menos dos tipos de superficie (resultados y comparación o resumen); comprobar datos con API/SQLite, sin afirmar catálogo completo si hay paginación. |

| AC26 | P1 | Router respeta plataforma, disponibilidad, privacidad y modos por perfil; local/sin IA nunca invocan LLM remoto; nube solo tras autorización; cambio de modo visible y fallback comprobado con fakes. |
| AC27 | P1-EDGE | Kotlin usa ML Kit oficial a través del puente propio; dispositivo incompatible o modelo no listo no bloquea APK; estados, preparación y errores se representan sin inventar progreso. |
| AC28 | P1-EDGE | Dispositivo Android físico compatible, modelo preparado, modo avión: consulta ES no codificada interpretada realmente por Gemini Nano, datos SQLite correctos y superficie A2UI/acción validada; demostrar motor efectivo y ausencia de llamadas remotas durante inferencia. |
| AC29 | P1-EDGE | Cancelación, background, timeout, cuota, esquema incorrecto y cambio de perfil no producen resultados tardíos ni crasheos; probar adaptadores/puente y registrar qué se verificó en hardware. |
| AC30 | P1-EDGE | iOS usa `flutter_foundation_models` con modelo on-device, availability real y fallback; build iOS comprobado cuando hay toolchain; reportar estado por separado. |
| AC31 | P1-EDGE | iPhone físico compatible y modelo listo: consulta no codificada, modo avión, intención estructurada y superficie con datos locales verificados; ausencia de nube; no marcar PASS con simulador/fake. |
| AC32 | P1 | Evaluación de consultas ES, ambigüedad y resultados inválidos; informe reproducible con versión, dispositivo, calidad, latencia y métricas de rendimiento efectivamente medidas; diferenciar mediciones reales de estimaciones y NOT RUN. |

### Indicadores de éxito propuestos (no medidos)

- 100% de criterios P0 verificados o limitaciones identificadas antes de entregar; no declarar cumplimiento total si hay un fallo.
- Cero fugas de datos entre perfiles en pruebas de aislamiento.
- Encontrar personaje por nombre, abrir ficha y guardar en un flujo corto sin pantallas innecesarias.
- Recuperación offline de todos los expedientes guardados correctamente; distinguir imágenes y datos.
- La persona evaluadora puede ejecutar el flujo principal sin instrucciones externas al README. Medir si es posible en una revisión rápida; no inventar tiempos ni estudios con usuarios.
- La búsqueda tradicional sigue disponible en todo momento aunque Copilot falle.

## 8. Diferenciación fundamentada y referencias

Estas fuentes orientan decisiones; no describen una rúbrica oficial de MADD Systems. La innovación es una hipótesis de producto, no una garantía de contratación.

| Referencia | Decisión derivada |
|---|---|
| Runco y Jaeger (2012), originalidad + efectividad [R1] | La creatividad resuelve un problema real: preparación offline y superficies útiles, no adornos por sí solos. |
| Acar, Tarakci y van Knippenberg (2019), revisión de restricciones e innovación [R2] | Convertir conectividad y tiempo limitado en restricciones de diseño; limitar alcance. Los efectos de las restricciones dependen del contexto. |
| Nielsen, heurísticas de usabilidad [R3] | Estado visible, reconocimiento antes que recuerdo, consistencia, prevención y recuperación de errores. |
| Amershi et al. (CHI 2019), interacción humano–IA [R4] | Comunicar capacidades y límites, facilitar corrección y descarte, preservar control y degradar con gracia. |
| CoderPad State of Tech Hiring 2026 [R5] | Evidenciar razonamiento, debugging, calidad, diseño y explicabilidad del código en lugar de maximizar características. Es una encuesta sectorial, no evidencia causal ni la rúbrica del empleador. |
| Flutter/Android oficiales [R6–R10] | Persistencia, mantenibilidad, pruebas, UX móvil y accesibilidad. Las skills del agente determinarán la solución técnica. |
| Flutter A2UI y documentación del protocolo [R11–R14] | Renderizado declarativo de componentes autorizados; separar el productor de la superficie del motor de negocio. Validar versión y contratos reales. |
| Genkit y Firebase oficiales [R16–R22] | Orquestación en Flutter sin servidor propio, inferencia Gemini remota y App Check para sideload; validar compatibilidad, seguridad y coste antes de prometer IA operativa. |
| API oficial [R15] | Utilizar los filtros y paginación documentados; verificar datos de ejemplo. |

### Referencias iniciales para verificación independiente

- [R1] Runco & Jaeger, *The Standard Definition of Creativity*, 2012: https://doi.org/10.1080/10400419.2012.650092
- [R2] Acar et al., *Creativity and Innovation Under Constraints*, 2019: https://doi.org/10.1177/0149206318805832
- [R3] Nielsen Norman Group, *10 Usability Heuristics*: https://www.nngroup.com/articles/ten-usability-heuristics/
- [R4] Amershi et al., *Guidelines for Human-AI Interaction*, CHI 2019: https://doi.org/10.1145/3290605.3300233 ; https://www.microsoft.com/en-us/research/publication/guidelines-for-human-ai-interaction/
- [R5] CoderPad, *State of Tech Hiring 2026*: https://coderpad.io/survey-reports/coderpad-state-of-tech-hiring-2026/
- [R6] Flutter, arquitectura: https://docs.flutter.dev/app-architecture/recommendations
- [R7] Flutter, offline-first: https://docs.flutter.dev/app-architecture/design-patterns/offline-first
- [R8] Flutter, testing: https://docs.flutter.dev/testing/overview
- [R9] Flutter, accesibilidad: https://docs.flutter.dev/ui/accessibility-and-internationalization/accessibility
- [R10] Android, core app quality: https://developer.android.com/docs/quality-guidelines/core-app-quality
- [R11] Flutter, anuncio A2UI 1.0 (17-11-2026): https://flutter.dev/blog/a2ui-launch
- [R12] Paquete Flutter A2UI: https://pub.dev/packages/a2ui_flutter
- [R13] Documentación A2UI: https://a2ui.org/ ; https://a2ui.org/quickstart/step-by-step/
- [R14] Agente Dart A2UI: https://pub.dev/packages/a2ui_agent ; documentación anterior: https://docs.flutter.dev/ai/genui
- [R15] Rick and Morty API: https://rickandmortyapi.com/documentation

- [R16] Genkit Dart 1.0: https://genkit.dev/blog/genkit-dart-1-0/ ; https://genkit.dev/docs/dart/overview/
- [R17] Genkit Firebase AI Logic (Flutter, in-process): https://genkit.dev/docs/dart/integrations/firebase-ai/ ; https://pub.dev/packages/genkit_firebase_ai
- [R18] Genkit Dart A2UI: https://genkit.dev/docs/dart/agents/a2ui/ ; https://pub.dev/packages/genkit_a2ui
- [R19] Renderer y compatibilidad: https://pub.dev/packages/a2ui_flutter ; https://pub.dev/packages/a2ui_core
- [R20] Firebase AI Logic: https://firebase.google.com/docs/ai-logic ; https://firebase.google.com/docs/ai-logic/app-check ; https://firebase.google.com/docs/ai-logic/security-checklist
- [R21] App Check Play Integrity y sideload: https://firebase.google.com/docs/app-check/android/play-integrity-provider ; https://firebase.google.com/docs/app-check/flutter/default-providers
- [R22] Errores, modelos y cuotas: https://firebase.google.com/docs/ai-logic/error-codes ; https://firebase.google.com/docs/ai-logic/models ; https://firebase.google.com/docs/ai-logic/quotas

- [R23] Android Gemini Nano: https://developer.android.com/ai/gemini-nano ; skill oficial: https://developer.android.com/agents/skills/device-ai/ml-kit-genai-prompt-api/references/get-started
- [R24] ML Kit GenAI: https://developers.google.com/ml-kit/genai ; dispositivos, cuotas, foreground, privacidad y restricciones.
- [R25] Direct model access / Prompt API: https://developers.google.com/ml-kit/genai/prompt/android ; https://developers.google.com/ml-kit/genai/prompt/android/get-started
- [R26] Referencia Kotlin `GenerativeModel`: https://developers.google.com/android/reference/kotlin/com/google/mlkit/genai/prompt/GenerativeModel
- [R27] Prompt design Nano: https://developer.android.com/agents/skills/device-ai/ml-kit-genai-prompt-api/references/prompt-design ; AgentRunner (evaluar restricciones preview, no requisito): https://developers.google.com/ml-kit/genai/agent/android/
- [R28] Flutter platform channels / Pigeon: https://docs.flutter.dev/platform-integration/platform-channels ; https://docs.flutter.dev/interop/pigeon
- [R29] Android coroutines: https://developer.android.com/kotlin/coroutines/coroutines-best-practices ; rendimiento: https://developer.android.com/topic/performance
- [R30] Paquete exigido iOS: https://pub.dev/packages/flutter_foundation_models ; https://pub.dev/documentation/flutter_foundation_models/latest/
- [R31] Apple Foundation Models: https://developer.apple.com/documentation/foundationmodels ; https://developer.apple.com/documentation/foundationmodels/generating-content-and-performing-tasks-with-foundation-models
- [R32] Apple contexto y rendimiento: https://developer.apple.com/documentation/foundationmodels/managing-the-context-window ; https://developer.apple.com/documentation/foundationmodels/analyzing-the-runtime-performance-of-your-foundation-models-app

Fecha de referencia: 24-11-2026. Las páginas vivas deben revalidarse en implementación. Las publicaciones científicas fundacionales conservan su fecha original. El agente debe buscar además evidencia reciente, ejemplos públicos de take-home y guías de sus skills y registrar lo que realmente consultó.

## 9. Plan orientativo y reglas de recorte

Presupuesto de referencia: 12 horas efectivas dentro de las 72 horas. Incorporar IA híbrida real en ambas plataformas aumenta sustancialmente el riesgo y probablemente supere la dedicación orientativa; esta estimación es una hipótesis, no garantía. No consumir la reserva de pruebas ni fingir horas. Preparar el proyecto Firebase y acceso a consola desde el arranque, sin esperar al último momento.

| Bloque | Horas | Resultado |
|---|---:|---|
| Reto, investigación, plan, toolchain y spike mínimo de dependencias / requisitos Firebase | 1.0 | Riesgos y viabilidad temprana |
| Base app, identidad, sesión y cambio de perfil | 1.25 | Identidad P0 |
| API, búsqueda, paginación y ficha | 1.5 | Exploración P0 |
| Base local, expedientes, continuidad y aislamiento | 2.0 | Persistencia P0 |
| UX inicio, errores, accesibilidad esencial | 0.75 | Núcleo pulido |
| Copilot local, contratos, catálogo y renderer A2UI | 1.5 | Fallback y superficies |
| Genkit + Gemini + A2UI, App Check y flujo live | 1.5 | IA real si configuración y compatibilidad disponibles |
| Pruebas, correcciones y APK release sideload | 1.75 | Evidencia reproducible |
| README, bitácora y entrega | 0.75 | Cuatro entregables |
| **Total** | **12.0** | |

La tabla anterior reserva 12 h para núcleo, Copilot y nube; **no presupone que los dos proveedores nativos quepan en esas horas**. Estimación incremental preliminar, no compromiso: Android nativo + puente 2–4 h, iOS adaptador 1–2 h, validación adicional real 1–3 h (total orientativo 16–21 h, excluyendo esperas de cuentas, hardware y SDK). Codex debe reestimar tras el spike y respetar el plazo de 72 h; registrar desviaciones y no presentar esta cifra como horas trabajadas. Intentar ambos proveedores en la entrega, Android primero; no gastar reserva P0 en hardware no disponible. Recortar notas, relaciones, animaciones, historial y complejidad de superficies antes de reducir integración nativa mínima. Si se requiere un bloqueo no resoluble, dejar adaptador aislado y matriz honesta, sin UI falsa.

Completar P0 y comprobar un APK temprano; el spike inicial no debe convertirse en desarrollar todo el agente antes del núcleo. Tras P0, priorizar Genkit + A2UI funcional sobre extras cosméticos, notas y relaciones. Reducir catálogo, comparación avanzada y streaming antes de renunciar al flujo IA real mínimo. Si faltan permisos, App Check, cuotas o compatibilidad después de un intento acotado, documentar bloqueos, entregar el núcleo y respaldo y no hacer la IA obligatoria. El objetivo de producto sigue siendo IA real en esta entrega; fallback no es licencia para saltarse la integración sin intentarla. No recortar aislamiento, persistencia, errores, verificación del APK ni entregables del PDF.

## 10. Entrega y demostración

1. **Repositorio Git:** código, assets necesarios, configuración reproducible, pruebas, documentación y commits reales por hitos. No inventar actividad ni timestamps. Si no hay acceso remoto, entregar repo local con historial y, si es viable, archivo Git bundle e instrucciones de publicación; esto no equivale a repositorio remoto compartido.
2. **APK Android instalable:** generar y verificar artefacto real; preferir release de demostración si viable. Documentar ruta, versión, firma de demo y limitaciones; checksum SHA-256 recomendado. No publicar claves ni keystores privados.
3. **README.md:** propósito, requisitos, instalación del APK, ejecución, credenciales/código simulado, funcionalidades reales, arquitectura y decisiones, pruebas, demo, modos Copilot, limitaciones, referencias y cómo reproducir el build.
4. **PLAN_DE_TRABAJO.md:** plan inicial redactado antes de desarrollar (problemas, tareas, prioridad y esfuerzo); bitácora cronológica de trabajo real con decisiones, obstáculos, soluciones, desviaciones y pendientes justificados. Registrar el uso de IA como apoyo de forma transparente; el candidato debe comprender y poder explicar el código.

Extras opcionales: capturas reales, GIF/video corto si herramientas lo permiten, matriz de criterios y pruebas, diagrama simple. No fabricar capturas, resultados, commits, benchmarks, revisiones ni pruebas.

### Guion sugerido de evaluación (2–3 min)

1. Iniciar como investigador A usando verificación simulada.
2. Buscar Rick, abrir una ficha y guardar un expediente; mostrar preparación local.
3. Activar modo avión, cerrar forzosamente la app y reabrir; consultar la ficha guardada.
4. Cambiar a B, demostrar biblioteca separada; volver a A y recuperar el contexto.
5. Con conexión y consentimiento, pedir a Gemini por Copilot una búsqueda natural o comparación no hardcodeada; mostrar herramienta, superficie A2UI, fuente y acción de guardado real. Después desactivar red o IA y repetir «Muéstrame mis expedientes» con fallback local. Mostrar claramente el modo. Si la integración live está bloqueada, demostrar solo lo verificado y explicar el motivo.
6. Si Nano está realmente operativo, repetir una consulta distinta en modo avión y mostrar motor local, sin enviar prompts a nube; si iOS fue verificado, mostrar evidencia aparte. No hacer depender la demo del hardware del evaluador.
7. Señalar una prueba significativa y la decisión de no sobreingeniería; explicar límites y qué cambiaría en producción.

### Definition of Done

Una funcionalidad está hecha cuando se puede ejecutar en la app, cumple sus reglas, tiene verificación adecuada y su estado se documenta. El proyecto está listo para entregar cuando el núcleo P0 está comprobado, los cuatro entregables existen realmente y los extras no introducen regresiones. La meta P1-IA remota se considera lograda solo con AC19 y AC21–AC25 verificados; AC17 demuestra renderer local, no inferencia. La meta híbrida requiere AC26–AC32 según plataforma y evidencia; separar Android e iOS, compilación e inferencia real, sin dar por completa una plataforma no probada. El núcleo puede entregarse aunque la IA esté bloqueada, pero no se denomina lanzamiento IA completo. Si alguna condición no puede verificarse por el entorno, documentarla como bloqueada/no verificada con evidencia y procedimiento reproducible.
