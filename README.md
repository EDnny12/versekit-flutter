# VerseKit

**Multiverse Intelligence**

*Your multiverse toolkit.*

VerseKit es una aplicación móvil para explorar el catálogo público de Rick and Morty, conservar expedientes por investigador y registrar hallazgos con ubicación y evidencia fotográfica. Flutter y Dart ofrecen una experiencia para Android y iOS. El archivo y los datos que ya guardaste siguen disponibles sin conexión.

## Prueba la aplicación

El APK definitivo para instalación es **`VerseKit.apk`**, versión **1.0.0+1**, compatible con Android 8 (API 26) o posterior. El APK se entrega aparte del repositorio. Si recibiste la carpeta completa del proyecto, el archivo está en `build/VerseKit.apk`.

[Descargar VerseKit.apk](https://github.com/EDnny12/versekit-flutter/releases/download/v1.0.0/VerseKit.apk)

```sh
adb install -r build/VerseKit.apk
```

Si descargaste el APK por separado, ejecuta el comando desde su carpeta de descarga:

```sh
adb install -r VerseKit.apk
```

También puedes instalarlo desde el gestor de archivos de Android. Su SHA-256 es `93f42b23ef9b7c5fdbe06d4152e494be2dc37b028b67ffd20c1ae86c48a81b83`. La [matriz de verificación](docs/VERIFICACION.md) registra firma y metadatos. `VerseKit-verificado.apk` corresponde a una compilación aprobada anterior.

El acceso de demostración es local. Usa el número ficticio `+1 202 555 0101` y el código `2468`. Para comprobar el aislamiento, entra con `+1 202 555 0102` y guarda otra ficha. Estos datos no verifican identidad ni envían SMS.

## Funciones principales

- **Explorar el catálogo** de personajes, episodios y ubicaciones, con búsqueda, filtros, paginación, fichas y estados claros ante errores o resultados vacíos.
- **Guardar expedientes por investigador** en SQLite. Atlas y Archivo permiten encontrar, consultar y retirar fichas; los datos conservados y las fotos de hallazgos siguen disponibles offline y tras reiniciar.
- **Registrar hallazgos** vinculados a una ficha, con fecha, ubicación actual y foto capturada o seleccionada. Los permisos se solicitan al usar la función. Denegar ubicación, desactivar el servicio o cancelar la selección no impide seguir usando el resto de la aplicación.
- **Consultar Astrolabio** con respuestas básicas, en la nube o en el dispositivo cuando este lo admite. La fuente y el motor se muestran con el resultado. Las respuestas generadas en la nube requieren configuración y consentimiento; su estado de verificación está detallado en la matriz.

### Recorrido rápido

1. Abre **Explorar** y busca `Rick` o elige **Episodios** o **Ubicaciones**.
2. Abre una ficha y guárdala en el expediente para que aparezca en **Atlas** y **Archivo**.
3. Desde la ficha, selecciona **Registrar hallazgo**, permite la ubicación y toma una foto o elige una existente.
4. En **Archivo → Hallazgos**, abre el registro y su evidencia. Activa modo avión para revisar los datos guardados.
5. En **Perfil**, cambia de investigador o define cómo responde Astrolabio.

### Capturas de la aplicación

Las siguientes capturas provienen de recorridos de verificación en el simulador de iOS y emuladores de Android. La imagen del hallazgo es sintética. Corresponden a los ciclos de verificación indicados en [VERIFICACION.md](docs/VERIFICACION.md).

| Explorar en iOS | Atlas en Android | Hallazgo offline en Android |
| --- | --- | --- |
| <img src="docs/screenshots/explorar-ios.png" width="240" alt="Explorar el catálogo con navegación Liquid Glass en iOS"> | <img src="docs/screenshots/atlas-android.png" width="240" alt="Atlas con una ficha guardada en Android"> | <img src="docs/screenshots/hallazgo-offline-android.png" width="240" alt="Detalle de hallazgo y evidencia sintética disponible sin conexión"> |

## Tecnologías

- **Flutter 3.50.1 y Dart 3.14.0**, usados en el ciclo de desarrollo verificado. La restricción de SDK de Dart está declarada en `pubspec.yaml`.
- **Riverpod** para estado y dependencias, **Freezed** y `json_serializable` para modelos, **SQLite** (`sqflite`) para persistencia local y **HTTP** para la API pública.
- **A2UI** para representar superficies de resultados de Astrolabio con componentes de VerseKit, **Genkit** y **Firebase AI Logic** para la composición en nube opcional.
- **Gemini Nano** mediante Android AICore y modelos de Apple mediante Foundation Models cuando el dispositivo y el sistema los admiten.
- **Material 3 Expressive** en Android y **Liquid Glass Widgets** en iOS, con superficies adaptadas a accesibilidad y reducción de transparencia.

Las versiones declaradas y bloqueadas están en `pubspec.yaml` y `pubspec.lock`. La configuración opcional de nube se describe en [Configuración de Firebase AI Logic](docs/CONFIGURACION_FIREBASE.md).

## Arquitectura y datos

El código de la aplicación está bajo `lib/` y organiza la funcionalidad por capas dentro de `features/research/`.

```text
lib/
├── main.dart                         Inicialización y ProviderScope
├── app.dart                          Composición y navegación de la app
├── core/                             Tema, utilidades y fallos compartidos
└── features/research/
    ├── presentation/                 Pantallas, widgets y controladores Riverpod
    ├── domain/                       Entidades, casos de uso y contratos
    └── data/                         Repositorios, API, SQLite e inteligencia
```

Los controladores coordinan casos de uso y los repositorios adaptan la API y SQLite a contratos del dominio. SQLite persiste sesión, fichas y hallazgos. La clave de investigador delimita los datos para que las colecciones se mantengan separadas en un mismo dispositivo. La API de Rick and Morty aporta los datos públicos; el modo offline consulta la información que ya se guardó localmente. Los retratos de red tienen caché propia y su disponibilidad puede depender de que se hayan cargado previamente.

Atlas recuerda la última ficha vista y muestra los expedientes guardados. En Android, las reglas de backup excluyen la base local de nuevas copias y transferencias. En iOS, los datos pueden incluirse en copias del sistema. La app no solicita ubicación en segundo plano. Cámara y selector de fotos se delegan al sistema operativo; el permiso de ubicación se solicita al registrar un hallazgo.

## Verse Intelligence y Astrolabio

Astrolabio combina un asistente por reglas con resultados verificables del catálogo y del archivo. Puede consultar fichas y episodios, preparar una expedición, resolver comparaciones de fichas públicas cuando se identifican sin ambigüedad y, en modo nube, redactar explicaciones acotadas de ciertas preguntas de estado y comparaciones. Las fichas y sus datos siguen siendo la referencia para verificar una respuesta.

| Motor | Capacidad y requisitos |
| --- | --- |
| Reglas | Consulta determinista del catálogo cuando hay conexión y del archivo local cuando existe información guardada. La preparación basada en el archivo funciona offline. |
| Gemini con Firebase AI Logic | Requiere configuración de Firebase, App Check, conexión y consentimiento del perfil. La herramienta recibe datos públicos validados para la consulta. El modelo selecciona una interpretación estructurada y la app valida la salida antes de redactarla. |
| Modelo local en Android | Gemini Nano requiere un equipo compatible, AICore y el modelo disponible o preparado. |
| Modelo local en iOS | Foundation Models requiere iOS 26 o posterior, hardware compatible con Apple Intelligence y el modelo habilitado. |

Astrolabio incorpora capacidades de inteligencia híbrida a VerseKit. El APK de demostración permite usar el asistente por reglas sin configurar Firebase. La explicación contextual está implementada para ciertas consultas públicas. El módulo sigue en desarrollo y quedan por pulir las transiciones entre resultados y validar Gemini en vivo.

Las limitaciones conocidas y las próximas mejoras se documentan en [PLAN_DE_TRABAJO.md](PLAN_DE_TRABAJO.md) y [VERIFICACION.md](docs/VERIFICACION.md).

<a id="getting-started"></a>

## Desarrollo

### Requisitos

- Flutter 3.50.1, Dart 3.14.0 y Android SDK. Comprueba el entorno con `flutter doctor -v`.
- Xcode para compilar y probar iOS en macOS.

### Ejecutar, analizar y probar

```sh
flutter pub get
dart run build_runner build
./scripts/check.sh all
flutter run
```

`build_runner` genera el código de Freezed, Riverpod y los DTOs. El perfil `all` comprueba formato, análisis estático y pruebas automatizadas. Para compilar un APK de release:

```sh
flutter build apk --release
```

Flutter deja el APK compilado en `build/app/outputs/flutter-apk/app-release.apk`. Este archivo generado no reemplaza al APK definitivo que se especifica arriba. En macOS, compila el simulador iOS con `BYPASS_PERMISSION_LOCATION_ALWAYS=1 flutter build ios --simulator`. Las consideraciones de permisos, ubicación e imágenes están en [VERIFICACION.md](docs/VERIFICACION.md).

## Git y convenciones de desarrollo

El historial local consultado está concentrado en `main` y usa principalmente mensajes `fix:`, junto con `feat:`, `chore:` y `docs:`. En las referencias locales revisadas no aparecen ramas `develop`, `feature/*`, `release/*` ni `hotfix/*`, ni etiquetas de versión. Las siguientes convenciones dan una guía de contribución para cambios futuros, no una descripción de un proceso de publicación ya ejecutado.

### Ramas

Para cambios coordinados, puede usarse Git Flow con `main` para versiones estables, `develop` para integración, `feature/<tema>` para funcionalidades, `release/<version>` para preparar una versión y `hotfix/<tema>` para corregir una versión publicada. En un cambio individual pequeño, una rama corta como `feature/busqueda-episodios` facilita una revisión enfocada. Mantén el nombre breve, en minúsculas y separado con guiones.

### Commits y pull requests

Conventional Commits usa el formato `tipo(scope): descripción breve`. El scope identifica una parte del producto cuando ayuda a entender el cambio.

```text
feat(archivo): conservar expedientes sin conexión
fix(hallazgos): recuperar la foto después de cancelar
refactor(research): separar el mapeo de personajes
perf(explorar): evitar solicitudes repetidas
docs(readme): aclarar el APK de distribución
```

Los tipos más útiles incluyen `feat`, `fix`, `refactor`, `perf`, `docs`, `test`, `chore`, `build` y `ci`. Mantén cada commit atómico, con un propósito y pruebas relacionadas. En una pull request describe el cambio y sus efectos, enlaza evidencia relevante, solicita revisión independiente y resuelve observaciones antes de integrar. Ejecuta las validaciones de formato, `flutter analyze` y las pruebas pertinentes con `./scripts/check.sh all` antes de integrar cambios de Flutter. Para cambios solo documentales, usa `./scripts/check.sh docs`. El [flujo de ingeniería](docs/engineering/workflow.md) documenta los perfiles de validación y revisión del proyecto.

### Versiones

Cuando se prepare una versión, SemVer usa `MAJOR.MINOR.PATCH` para comunicar cambios incompatibles, nuevas funciones compatibles y correcciones compatibles. El campo `version` en `pubspec.yaml` combina la versión de la app y su número de compilación. El valor actual del proyecto es `1.0.0+1`; no hay etiquetas locales que documenten publicaciones SemVer.

## Documentación

- [Plan de trabajo y estado del producto](PLAN_DE_TRABAJO.md)
- [Matriz de verificación y limitaciones conocidas](docs/VERIFICACION.md)
- [Decisiones de investigación y producto](docs/INVESTIGACION_Y_DECISIONES.md)
- [Requisitos funcionales y decisiones](docs/VerseKit/PRD_VerseKit_v3.md)
- [Configuración avanzada de Firebase AI Logic](docs/CONFIGURACION_FIREBASE.md)
