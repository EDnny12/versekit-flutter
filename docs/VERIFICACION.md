# Verificación de VerseKit

Los criterios corresponden al [PRD](VerseKit/PRD_VerseKit_v3.md). La evidencia se registra por estado del código y por tipo de prueba. El emulador confirma instalación y comportamiento de Android. La prueba sintética de iOS confirma integración y navegación. La ejecución en hardware apto y la inferencia real tienen verificaciones propias.

## Evidencia registrada durante el desarrollo

| Evidencia | Entorno y resultado |
| --- | --- |
| D1 · Acceso, guardado y modo avión | Android 16/API 36. Se instaló el APK release de arquitectura `9f5acbb7df6b9511f14ebeb57e2d669f735ce1902f12754f7266d432827b87c5`. Se buscó una ficha real, se guardó, se activó modo avión y se desactivó Wi‑Fi. Tras forzar el cierre se recuperaron la sesión y el expediente. Un segundo perfil quedó vacío. |
| D2 · Compatibilidad de SQLite y retirada offline | Android 16/API 36. El APK release `b3e7d215650eb847ed49b43d0ac289d9c0807756195af65cb392fa25f1fd9174` abrió sin red una ficha guardada por una compilación anterior. Se confirmó su retirada y la ficha siguió ausente tras forzar el cierre y reabrir. |
| D3 · Búsqueda, vacío y texto ampliado | Android 16/API 36. El APK release `0831aac8ce564f62b6895a63b9caaa8453a131113c31a8ec6151f7cc40ee194a` abrió el catálogo con escala de texto 1.35. Una consulta sintética inexistente mostró «Sin coincidencias» y se recuperó el resultado real al buscar de nuevo. |
| D4 · Desplazamiento con catálogo conectado | Android 16/API 36, APK release `dff85f954d5991fce0921de85e3bc492885acfa294f7aaf98ce900eb41a9b976`. Se cargaron 20 registros al inicio. Al deslizar aparecieron personajes de páginas siguientes. Ante un fallo posterior, las filas se conservaron y se mostró «Reintentar siguiente página». |
| D5 · Navegación iOS | `flutter test integration_test/adaptive_smoke_test.dart -d <simulador>`, iPhone 17 simulado con iOS 27.2. Pasó el flujo con repositorios sintéticos, navegación autenticada Glass, safe areas reales, desplazamiento bajo el encabezado, apertura de ficha y botón Atrás. |
| D6 · Arquitectura e interfaz adaptativa | En el estado de D4 pasó `./scripts/check.sh --base bf77b71 all` con 54 pruebas, formato y análisis. `flutter build apk --release` exit 0. Ambas fases recibieron revisión independiente `PASS`. |
| D7 · Copilot por reglas y dos superficies A2UI | Android 16/API 36, APK híbrido intermedio `99aff258e809a40a8d3eaae24cea8bb1090bea0329477e9a2150b7b6df734494`. «Busca a Rick» consultó la API real y mostró un listado A2UI. El botón de Rick abrió su ficha y el guardado persistió. Tras activar modo avión, desactivar Wi‑Fi y forzar el cierre, «Qué tengo disponible sin conexión» mostró una superficie A2UI de preparación con la ficha SQLite. Firebase permaneció sin configurar. |
| D8 · APK híbrido anterior a las correcciones | Android release con firma de demostración. SHA-256 `5e9630b4f8ec68fc27891bfb8f7e337e6b83e21570deef784f1e39307395094d`. |
| D9 · Recorrido del APK híbrido | Android 16/API 36. Se instaló D8, se consultó Morty en el catálogo desde Copilot, se abrió su ficha por A2UI y se guardó. En modo avión con Wi‑Fi apagado se recuperó la ficha tras forzar el cierre. Se quitó estando offline, se cerró y abrió de nuevo la app, y el archivo mantuvo la retirada sin afectar a Rick. Un perfil nuevo abierto sin red mostró el archivo vacío. Los ajustes del emulador indicaron modelo local no disponible y respaldo por reglas disponible. |
| D10 · Pruebas híbridas | `./scripts/check.sh --base bf77b71 all` pasó formato, análisis y 63 pruebas en el estado de D8. Se compiló Kotlin con `cd android && ./gradlew :app:compileDebugKotlin`. La integración autenticada pasó en un iPhone 17 simulado con iOS 27.2 y los plugins Firebase y Foundation Models incluidos. La ejecución de iOS precedió a los últimos ajustes de comparación y cierre de sesión. |
| D11 · Arranque en frío | D8 en Android 16/API 36, tres arranques tras `adb shell am force-stop com.ednny.versekit`. `adb shell am start -W -n com.ednny.versekit/.MainActivity` midió `TotalTime` de 757, 558 y 983 ms, con mediana de 757 ms. El emulador y una muestra de tres ejecuciones limitan la interpretación. |
| D12 · Segunda compilación híbrida | Versión 1.0.0+1, `com.ednny.versekit`, API 26+, release con firma de demostración. SHA-256 `1619ebbec4f09178f5c28622179fd088a3ae1591f23bfdbbd7edaea28aa4d256`. La firma se verificó con `apksigner` y el SHA-256 del certificado es `8612f3539e13557de64845739972fd0fa08377d4d65c2b79797ef1ef696f5c76`. Se comprobó coroutines 1.11.0 en el APK y en `releaseRuntimeClasspath`. Pasaron la generación, `scripts/check.sh --base bf77b71 all` (71 pruebas), Android release y `flutter build ios --simulator --no-pub`. |
| D13 · Verificación del APK D12 en Android | Instalación y arranque en el emulador API 36. La app rechazó un identificador sintético formateado antes de buscar. Después Copilot consultó Morty en la API, abrió la ficha desde una superficie A2UI y guardó el expediente. Con modo avión activo y Wi‑Fi apagado, tras forzar el cierre se recuperaron el expediente y la superficie local. Se quitó la ficha, se reinició y se confirmó su ausencia. Un perfil nuevo abierto sin red mostró el archivo vacío. Se restauró la conexión del emulador. |
| D14 · Flujo Android con texto al 135 % | En D12, con `font_scale=1.35`, se recorrió Explorar → ficha de Rick → guardar → Atrás → Expedientes → ficha → cancelar la retirada en el diálogo → Atrás → Perfil. Las acciones esperadas siguieron visibles y se restauró la escala original al terminar. |
| D15 · Privacidad, respaldo y preparación nativa | `./scripts/check.sh --base bf77b71 all` pasó formato, análisis y 76 pruebas. Las pruebas verifican cero HTTP con identificadores Unicode compuestos o descompuestos, búsqueda directa en SQLite sin transporte, respaldo local ante falta de consentimiento o fallo del proveedor, descarga con error y reintento a través del canal nativo, y retrato roto conservando la ficha y la acción de retirada. La regeneración produjo los mismos archivos. Pasaron `flutter build apk --release` y `flutter build ios --no-codesign`. |
| D16 · Primer APK con el icono orbital | 66 279 376 bytes, release universal Android 1.0.0+1, `com.ednny.versekit`, SDK mínimo 26 y objetivo 36. SHA-256 `5d3b50c0647ec43448305081b87a2be6d92d11fdd2af56c2d57dbefcddc4dbf8`. La firma de demostración conserva la huella de D12. Se verificaron coroutines core y Android 1.11.0 y las cinco densidades del icono orbital empaquetado. `flutter build ios --no-codesign` compiló también con el catálogo de iconos actualizado. |
| D17 · Cobertura de Dart | `flutter test --no-pub --coverage --reporter expanded` pasó 76 pruebas. LCOV registra 1 762 de 2 283 líneas ejecutadas (77,18 %) entre los archivos de `lib/` instrumentados, excluidos los generados `.freezed.dart` y `.g.dart`. Es una medida de la suite local. La ejecución real de modelos y los puentes nativos tienen evidencia separada. |
| D18 · Integración iOS de entrega | `flutter test integration_test/adaptive_smoke_test.dart -d <simulador> --reporter expanded` pasó en iPhone 17 con iOS 27.2 sobre el código de D16. Verificó autenticación, barra Liquid Glass, áreas seguras, desplazamiento bajo el encabezado y retorno desde una ficha con datos sintéticos. |
| D19 · Recorrido Android de entrega | D16 instalado en Android 16/API 36. Se abrió y guardó Morty Smith desde el resultado de la API en A2UI. Con modo avión activo y Wi‑Fi apagado, se recuperó la ficha desde el resumen y la búsqueda local después de detener el proceso. Se quitó la ficha, se confirmó su ausencia tras otro reinicio y se abrió un perfil sintético nuevo sin red con el archivo vacío. Al terminar se restableció la conexión. |
| D20 · Aislamiento entre dos archivos con datos | En D16, el perfil A conservó Rick tras forzar el cierre en modo avión. El perfil B abrió un archivo vacío sin red. Con la conexión restablecida y el reintento del catálogo, B guardó Rick y Morty. Se desactivó la red otra vez, B quitó Rick y conservó Morty. Al volver a A sin red, su Rick seguía guardado y Morty no apareció. Se restauró la conexión y se abrió una ficha del catálogo. |
| D21 · APK release actualizado | `build/VerseKit.apk`, 66 492 368 bytes, SHA-256 `aa151f514fa3d7135ac47099d39d7ff01c31135971472adda682b40a2bb49765`. Release universal Android 1.0.0+1, `com.ednny.versekit`, mínimo API 26 y objetivo 36. Firma APK v2 de demostración con la huella de certificado de D12 y coroutines core y Android 1.11.0. |
| D22 · Regresiones del código de entrega | `./scripts/check.sh --base 379a4b4 all` y `flutter test --no-pub --coverage --reporter expanded` pasaron 89 pruebas. La suite cubre credenciales antes de HTTP, ambigüedad antes de Gemini, errores sintéticos 403, 429 y timeout, cancelación al pasar a segundo plano y migración SQLite v1→v2 con datos. Verifica también identidad enmascarada, estados de conexión, filtro de archivo, cambio de filtro de Copilot y variante Android Expressive. LCOV registra 1 900 de 2 419 líneas Dart instrumentadas (78,54 %) fuera de archivos generados. |
| D23 · Recorrido del APK D21 | Instalado en Android 16/API 36. Inicio mostró el perfil enmascarado y la conexión confirmada. Copilot mostró que Gemini carecía de configuración, rechazó credenciales sintéticas y mantuvo el filtro seleccionado al reenviar la consulta. La comparación ambigua pidió selección. En modo avión, Inicio indicó desconexión, el archivo filtró el Rick conservado por estado y «Cambiar» volvió al acceso local. Se restableció la conexión al terminar. |
| D24 · iOS del código actualizado | `flutter build ios --no-codesign` pasó. El `Info.plist` empaquetado confirmó `CFBundleDisplayName=VerseKit`. Pasó `flutter test integration_test/adaptive_smoke_test.dart -d <simulador>` en iPhone 17 con iOS 27.2 sobre el mismo código. |

## Evaluación de Copilot

APK D16, emulador Android 16/API 36 y perfil sintético nuevo. Para medir el arranque, se repitieron tres veces `adb shell am force-stop com.ednny.versekit` y `adb shell am start -W -n com.ednny.versekit/.MainActivity`. Los valores `TotalTime` fueron 647, 726 y 1 058 ms, con mediana de 726 ms. Para medir cada consulta se reabrió la app, se verificó la entrada literal y se midió desde el toque en **Preguntar a Copilot** hasta que `adb shell uiautomator dump` expuso la respuesta esperada. Cada tiempo de consulta corresponde a una ejecución y comprende la latencia del emulador, la red cuando aplica y la captura de accesibilidad de ADB.

Una lectura de `adb shell dumpsys meminfo com.ednny.versekit` con Expedientes visible en D20 registró 99 061 KiB de PSS y 210 584 KiB de RSS. Corresponde a una muestra del emulador sin inferencia.

| Consulta | Motor y comprobación | Tiempo hasta la primera observación |
| --- | --- | --- |
| `Compara a Rick y Morty` | Reglas y API pública. Solicitó elegir entre coincidencias. | 2 176 ms |
| `Busca a 55 0000 0000` | Validación local. Rechazó el identificador sintético. La prueba automatizada comprobó cero solicitudes HTTP. | 2 867 ms |
| `Busca a Morty` | Reglas y API pública. Mostró Morty Smith y abrió su ficha por A2UI. | 2 273 ms |
| `Que tengo disponible sin conexion` | Reglas y SQLite en modo avión, después de guardar Morty Smith y detener la app. Mostró el expediente en la superficie de preparación. | 2 114 ms |
| `Busca a Morty` | Reglas y SQLite en modo avión. El resultado indicó la fuente local y abrió el expediente. | 2 115 ms |

La evaluación de calidad y latencia de Gemini con App Check, Gemini Nano y Apple Intelligence requiere una ejecución real por motor. Su estado es `NOT RUN`. Las latencias anteriores son tiempos de observación de la interfaz.

## Matriz de aceptación

La columna de evidencia distingue pruebas automatizadas, compilaciones anteriores y el APK híbrido verificado.

| ID | Estado | Evidencia o condición pendiente |
| --- | --- | --- |
| AC01 | PASS | D21 y D23. El APK de entrega se instaló y abrió sin proyecto Firebase ni credenciales. |
| AC02 | PASS | Pruebas de normalización, código correcto e inválido en el widget, y equivalencia de prefijos con SQLite. |
| AC03 | PASS | D1 recuperó la sesión tras detener el proceso. Pruebas de logout y restauración con repositorio local. |
| AC04 | PASS | D1 abrió una ficha de la API y D3 verificó el resultado vacío en una compilación anterior. |
| AC05 | PASS | D4 verificó el scroll. Pruebas de deduplicación, descarte de una búsqueda antigua y reintento. |
| AC06 | PASS | Pruebas de repositorio SQLite y flujos de detalle con fallos de escritura inyectados. D1 guardó una ficha real. |
| AC07 | PASS | D19 verificó guardado, modo avión, cierre forzado, recuperación y lectura de la copia SQLite en el APK de entrega. |
| AC08 | PASS | D19 eliminó una ficha en modo avión y comprobó su ausencia tras reiniciar el proceso. |
| AC09 | PASS | D20 verificó los dos archivos con fichas reales, el acceso offline y la retirada de una copia sin afectar al otro perfil. La prueba SQLite cubre la misma independencia mediante el ID común. |
| AC10 | PASS | Pruebas de revisión de sesión: respuestas tardías, invalidación, cambio de perfil y recuperación de contexto individual. |
| AC11 | PASS | Pruebas del adaptador ante timeout, transporte fallido, error remoto y datos inválidos. D4 observó el fallo de una página adicional con resultados retenidos y acción de reintento. |
| AC12 | PASS | D15 inyectó un retrato roto. Se verificaron la imagen alternativa, los datos conservados y la confirmación de retirada. D1 recuperó la copia textual en modo avión. |
| AC13 | PASS | D14 comprobó las interacciones principales y el regreso en Android con texto al 135 %. La ficha indica sus estados con texto. D5 verificó navegación iOS. |
| AC14 | PASS | Prueba de pantalla de inicio con sesión restaurada y navegación. D7 y D9 compararon la preparación de expedición con los datos conservados. |
| AC15 | PASS | D9 abrió una ficha A2UI de la búsqueda pública y la guardó. D22 y D23 verificaron nombre con estado, filtro aplicado y edición del filtro. |
| AC16 | PASS | D7 y D9 usan el archivo activo en modo avión. La prueba del intérprete valida consultas fuera de su gramática y la prueba de comparación offline usa exclusivamente expedientes. |
| AC17 | PASS | D7 y D9 comprueban listado y resumen de preparación con el SDK A2UI y apertura de ficha mediante una acción. |
| AC18 | PASS | Pruebas sintéticas de comparación, selección explícita en dos listas, rechazo de IDs ajenos y relectura de la copia actual. |
| AC19 | NOT RUN | Un proveedor sintético cubre una consulta pública fuera de la gramática de reglas y una lectura de catálogo solicitada por el modelo. La inferencia en vivo requiere un proyecto Firebase autorizado conectado a VerseKit. |
| AC20 | PASS | El repositorio local contiene el código, README y plan. D21 y D23 identifican el APK entregado, su firma y su instalación. |
| AC21 | NOT RUN | Pendiente configurar Firebase, registrar la firma del APK y ejecutar sideload en un Android elegible para App Check. |
| AC22 | NOT RUN | D23 verifica arranque sin configuración y estado offline. D22 cubre retorno local con 403, 429 y timeout sintéticos. Queda la verificación contra el servicio real. |
| AC23 | NOT RUN | Pruebas de esquema estricto, IDs manipulados, revocación durante ejecución y descarte de superficies tardías. Pendiente cubrir la generación real y sus variantes. |
| AC24 | NOT RUN | SQLite y pruebas del router cubren opt-in, revocación y ausencia de llamadas de nube por modo y privacidad. Falta confirmar el servicio bajo App Check y sus límites reales. |
| AC25 | NOT RUN | A2UI de listado y resumen comprobados en D9. Pruebas de comparación y selección cubren datos sintéticos. Pendiente ejecución generativa en vivo. |
| AC26 | PASS | D15 cubre modo, conectividad, privacidad, consentimiento y caída de nube. La búsqueda sin transporte se resuelve en SQLite. |
| AC27 | NOT RUN | Compilación de Kotlin y APK con ML Kit oficial. D9 comprobó la degradación en el emulador y D15 comprobó eventos sintéticos de preparación, fallo y reintento. Pendiente verificar la preparación con AICore en hardware compatible. |
| AC28 | NOT RUN | Requiere Android físico elegible, AICore listo y verificación en modo avión. |
| AC29 | NOT RUN | Pruebas con proveedores sintéticos cubren revocación, cancelación y resultados tardíos. Falta validación de ciclo de vida, cuota y timeout en hardware. |
| AC30 | PASS | D24 compiló y ejecutó la aplicación en el simulador con `flutter_foundation_models` 0.3.0 y su API de esquema guiado. También compiló iOS para dispositivo sin firma. La inferencia física se rastrea en AC31. |
| AC31 | NOT RUN | Requiere iPhone físico compatible con el modelo listo y una prueba en modo avión. |
| AC32 | NOT RUN | La sección de evaluación registra calidad funcional y métricas medidas del respaldo por reglas. Pendientes las mediciones necesarias de los tres proveedores de inferencia. |
