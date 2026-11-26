# VerseKit

**Multiverse Intelligence**

Your multiverse toolkit.

VerseKit es un atlas personal de personajes del catálogo público de Rick and Morty. Cada investigador puede explorar, guardar fichas en su constelación y retomar su trabajo sin conexión.

## Ejecutar en Android

El APK de demostración se entrega como `build/VerseKit.apk`. Es una compilación release de VerseKit 1.0.0+1 para Android 8/API 26 o posterior, con firma de demostración. Incluye `arm64-v8a`, `armeabi-v7a` y `x86_64`. Puedes abrirlo desde el dispositivo o instalarlo con ADB:

```sh
adb install -r build/VerseKit.apk
```

El acceso es una demostración local. Introduce un celular con código de país, por ejemplo `+1 202 555 0101`, y confirma con `2468`. Puedes usar otro número ficticio, como `+1 202 555 0102`, para abrir un perfil separado. El acceso permite identificar un espacio en el dispositivo. Cualquier persona que conozca el número y el código de demostración puede abrirlo.

El APK se distribuye aparte del código Git. Al recompilar, Flutter escribe `build/app/outputs/flutter-apk/app-release.apk`. Consulta la [verificación del artefacto](docs/VERIFICACION.md) para los hashes y el certificado de esta compilación.

## Atlas, Explorar y Archivo

1. En **Explorar**, busca `Rick`, aplica un filtro si lo necesitas y abre una ficha. El regreso conserva tu lugar.
2. Guarda el expediente y vuelve a **Atlas**. Toca su retrato para abrir la ficha o usa los controles para acercar, alejar y centrar el mapa. Las líneas señalan los personajes que pertenecen a tu colección.
3. En **Archivo**, busca, ordena o filtra todos los guardados. Puedes consultar y quitar expedientes en modo avión después de cerrar y reabrir VerseKit.
4. Abre **Astrolabio** desde una ficha para consultar los episodios del personaje. Desde **Explorar**, Astrolabio puede mostrar los resultados ya cargados de tu búsqueda. Puedes quitar el contexto y seguir con una consulta general. Abre **Perfil** para cambiar de investigador o ajustar cómo responde Astrolabio.

El catálogo público usa HTTPS. Atlas y Archivo comparten la colección SQLite por investigador. El atlas recuerda por nombre la última ficha abierta, aunque todavía no se haya guardado. `cached_network_image_ce` guarda en caché los retratos del catálogo. Atlas y Archivo indican qué expedientes tienen una copia del retrato guardada en el dispositivo. Si un retrato queda pendiente, la ficha conserva sus datos y permite volver a intentar la descarga.

El explorador carga páginas al acercarse al final de la lista. Si falla una página adicional, muestra un reintento y conserva los resultados que ya se podían leer. En iOS, la navegación usa Liquid Glass con el diseño iOS 27 y un encabezado difuminado. La reducción de transparencia usa una superficie opaca. En Android, los controles compatibles aplican Material 3 Expressive.

<a id="getting-started"></a>

## Desarrollo

- Flutter **3.50.1** y Dart **3.14.0**, versiones usadas durante el desarrollo inicial.
- Android SDK y la versión de Java configurada por Flutter. Consulta `flutter doctor -v` para comprobar el entorno.
- Xcode para la compilación de iOS. El APK Android es el artefacto de distribución del proyecto.

```sh
flutter pub get
dart run build_runner build
./scripts/check.sh all
flutter run
flutter build apk --release
```

La generación actualiza las implementaciones de Freezed, los proveedores Riverpod y la serialización de los DTOs. El perfil `all` ejecuta formato, análisis y pruebas de Flutter. La compilación nativa y las verificaciones en dispositivo tienen comandos propios.

## Arquitectura

```text
main.dart                         Arranque y ProviderScope
app.dart                          Composición de la aplicación
core/                             Tema y fallos compartidos
features/research/presentation/    Pantallas, widgets y controladores Riverpod
features/research/domain/          Entidades, casos de uso y contratos
features/research/data/            SQLite, HTTP, DTOs y repositorios
```

Los controladores ejecutan casos de uso y los repositorios traducen respuestas y errores a contratos del dominio. Las operaciones de escritura conservan el ámbito de la sesión que las inició. La clave compuesta de perfil y personaje evita expedientes duplicados y mantiene independientes las eliminaciones. SQLite conserva la sesión activa, el contexto y la copia de cada ficha. La API HTTPS aporta datos del catálogo público.

Astrolabio usa A2UI 1.0 para presentar resultados del catálogo y del archivo, comparaciones y preparación de expedición. El renderer crea superficies con datos validados. Las acciones abren las mismas fichas de investigación que el explorador, con guardado y retirada por gesto explícito.

## Verse Intelligence

Los ajustes se guardan por investigador. En **Perfil** o **Astrolabio**, abre **Cómo responde Astrolabio**. Elige **Respuestas básicas**, **En la nube** o **En el dispositivo** si el equipo es compatible. Elegir la nube autoriza el envío a Gemini de consultas públicas aptas y los datos públicos necesarios. Elegir otra opción retira ese permiso. Los expedientes personales se procesan en el equipo. Cada resultado indica la fuente y el motor que respondió. El catálogo público sigue disponible cuando hay conexión.

Los perfiles nuevos empiezan con respuestas básicas. La opción anterior **Automático** pasa a respuestas básicas. Se conserva la elección explícita de nube cuando el perfil ya la había autorizado.

| Motor | Requisitos y operación |
| --- | --- |
| Asistente por reglas | SQLite y, para las consultas públicas, acceso a la API. El archivo y el resumen de expedición funcionan offline. |
| Gemini con Genkit | Proyecto Firebase de la aplicación, AI Logic, App Check, conexión y consentimiento del perfil. Una herramienta de lectura dispone de los datos públicos validados del turno. Gemini puede elegir una presentación y el orden dentro del esquema admitido. |
| Gemini Nano en Android | Dispositivo compatible con AICore y modelo disponible. Si el sistema permite prepararlo, la app ofrece una acción explícita en los ajustes. El APK requiere Android 8/API 26 por el mínimo declarado por ML Kit. |
| Apple Intelligence en iOS | El sistema administra la disponibilidad y la preparación. El plugin usa el modelo del dispositivo de Apple. El proveedor requiere iOS 26 o posterior y hardware compatible. |

La verificación de inferencia en vivo, la disponibilidad por dispositivo y los escenarios de respaldo se reportan en la [matriz de verificación](docs/VERIFICACION.md).

## Conectar Firebase AI Logic

El desarrollo y el recorrido offline se pueden ejecutar con el archivo de configuración vacío. La configuración del proyecto Firebase es un paso de compilación para la persona responsable de la distribución.

1. En un proyecto Firebase autorizado, registra la aplicación Android `com.ednny.versekit`. Habilita Firebase AI Logic con Gemini Developer API y revisa los límites del proyecto.
2. Registra el SHA-256 del **certificado de firma** de la compilación que vas a distribuir. Vincula Play Integrity con el proyecto según la guía de Firebase. Para distribución exclusivamente por sideload, la guía prescribe **Device integrity** y permite dejar opcionales `PLAY_RECOGNIZED` y `LICENSED`.
3. Copia el archivo de ejemplo a una ruta local fuera del repositorio y rellena los valores **públicos de configuración de la aplicación Firebase**. `FIREBASE_API_KEY` es la clave de configuración del cliente Firebase. La clave privada de Gemini y las credenciales de servidor permanecen fuera del APK y de este archivo. [Ejemplo de configuración](docs/firebase.example.json)
4. Compila con `flutter build apk --release --dart-define-from-file=/ruta/local/firebase.android.json`. Para habilitar Gemini en iOS, registra `com.ednny.versekit` en Firebase, registra el proveedor App Attest en App Check y añade la capacidad App Attest al target Runner en Xcode. Configura el entitlement `com.apple.developer.devicecheck.appattest-environment` en `production` y firma con el perfil que incluya esa capacidad. Pasa el archivo de configuración pública de la aplicación iOS al compilar. [App Attest para Firebase](https://firebase.google.com/docs/app-check/ios/app-attest-provider)
5. Instala el APK firmado en un equipo Android elegible. Activa la nube para un perfil de prueba y comprueba una consulta de catálogo con el modo y la fuente visibles. Registra App Check, el motor efectivo y el comportamiento del respaldo al revocar consentimiento o perder conectividad.

`GEMINI_MODEL` permite seleccionar un modelo admitido por Firebase AI Logic. El valor de ejemplo es `gemini-3.8-flash`. Los límites y costes dependen de la configuración de la cuenta y la variante del modelo. [Configuración de Firebase AI Logic](https://firebase.google.com/docs/ai-logic) · [App Check y Play Integrity](https://firebase.google.com/docs/app-check/android/play-integrity-provider) · [Modelos disponibles](https://firebase.google.com/docs/ai-logic/models)

Para comprobar la interpretación en nube, usa una solicitud pública como **«En el catálogo público, ¿qué diferencias hay entre Rick Sanchez y Morty Smith?»**. La app verifica los nombres completos en el catálogo antes de habilitar la herramienta de lectura. La consulta «Compara a Rick y Morty» permite elegir entre las coincidencias con el asistente por reglas. Los expedientes y las solicitudes privadas se procesan en el dispositivo.

## Verificación y decisiones

- [Plan de trabajo y bitácora](PLAN_DE_TRABAJO.md)
- [Diseño y criterios del atlas](docs/specs/hybrid-multiverse-atlas.md)
- [Pulido de Atlas, Perfil y Astrolabio](docs/specs/atlas-profile-astrolabio-polish.md)
- [Decisiones de producto e integración](docs/INVESTIGACION_Y_DECISIONES.md)
- [Matriz de verificación](docs/VERIFICACION.md)
- [Flujo de ingeniería](docs/engineering/workflow.md)
