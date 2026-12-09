# Configuración de Firebase AI Logic

La aplicación compila y permite probar el catálogo, el archivo offline y el motor por reglas sin una configuración Firebase. Esta guía configura la opción Gemini en la nube para una compilación local. No se requiere para instalar el APK definitivo.

## Preparar el proyecto

1. En un proyecto Firebase autorizado, registra `com.ednny.versekit` para Android y habilita Firebase AI Logic con Gemini Developer API. Revisa las cuotas del proyecto.
2. Configura Firebase App Check para la plataforma. En Android registra el SHA-256 del **certificado que firma la compilación** y configura Play Integrity. Para una distribución exclusivamente por sideload, la guía de Firebase prescribe el nivel **Device integrity** y permite dejar opcionales `PLAY_RECOGNIZED` y `LICENSED`. En iOS configura App Attest, agrega la capacidad y entitlement al target Runner y firma con un perfil que la incluya.
3. Copia [el archivo de ejemplo](firebase.example.json) fuera del repositorio y completa los valores públicos de configuración de Firebase. No guardes claves de servidor ni credenciales privadas en el código, en el archivo de ejemplo ni en el APK. `FIREBASE_API_KEY` es un valor de configuración pública del cliente Firebase.

Firebase y App Check cambian con el tiempo. Consulta las guías oficiales de [Firebase AI Logic](https://firebase.google.com/docs/ai-logic), [App Check con Play Integrity](https://firebase.google.com/docs/app-check/android/play-integrity-provider) y [App Attest](https://firebase.google.com/docs/app-check/ios/app-attest-provider) para los pasos y opciones actuales.

## Compilar con la configuración

Pasa el archivo local al comando de Flutter:

```sh
flutter build apk --release --dart-define-from-file=/ruta/local/firebase.android.json
```

Para incluir la configuración iOS, registra también el bundle ID `com.ednny.versekit` y compila pasando el archivo Firebase público de iOS con `--dart-define-from-file`. No reemplaces las capacidades ni los valores de firma por credenciales incluidas en el repositorio.

El modelo configurado por `GEMINI_MODEL` usa por defecto `gemini-3.8-flash`. Selecciona únicamente un identificador vigente y compatible con Firebase AI Logic. La disponibilidad, las cuotas y los costes dependen del proyecto y modelo.

## Comprobación

Instala la compilación en un dispositivo elegible, activa **En la nube** desde el perfil de un investigador de prueba y ejecuta una consulta de catálogo pública. Comprueba que la interfaz muestre la fuente y el motor, que App Check autorice la solicitud y que quitar el consentimiento o perder la conexión impida nuevas solicitudes de nube.

La matriz en [VERIFICACION.md](VERIFICACION.md) distingue las pruebas automatizadas y sintéticas de las ejecuciones reales. Las inferencias en vivo con Firebase no se declaran verificadas hasta comprobarlas con un proyecto conectado.
