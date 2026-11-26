# Pulido de Atlas, Perfil y Astrolabio

- Tipo · mejora de interacción y presentación.
- Base · `9f301c9`.
- Alcance · pantallas Atlas, Perfil y Astrolabio, ajustes de respuesta y su persistencia por perfil, presentación A2UI, pruebas y documentación.
- Fuente · observaciones sobre la compilación iOS y captura del 26 de noviembre de 2026. Aplican los [criterios del atlas](hybrid-multiverse-atlas.md) y los [requisitos de VerseKit](../VerseKit/PRD_VerseKit_v3.md).

## Criterios

| ID | Resultado observable | Evidencia prevista |
| --- | --- | --- |
| P01 | El mapa y el acceso a Archivo conservan protagonismo. El encabezado queda libre del número de perfil y de los conteos repetidos. La conexión se explica cuando afecta al siguiente paso. | Atlas vacío, con una ficha y con más fichas que nodos visibles. Regresión de navegación y gestos. |
| P02 | Perfil y Astrolabio usan el encabezado Liquid Glass y regreso iOS. Android conserva Material. Perfil muestra la identidad enmascarada, el ajuste de respuesta y una acción de sesión con la advertencia de acceso local. | Recorridos desde el encabezado en ambas plataformas. Verificar a 320 dp y con texto al 200 %, y comprobar el espacio del teclado y el regreso. |
| P03 | Astrolabio explica su utilidad mediante acciones ejecutables. Las opciones auxiliares aparecen donde sirven. Los resultados conservan el contexto explícito, el origen de los datos y el motor efectivo. | Ejecutar resultados del archivo, preparación sin conexión, comparaciones y consultas contextuales. Verificar el borrador, el foco y la respuesta al volver de otra ficha. |
| P04 | El selector muestra los títulos de las opciones y la selección actual. En el dispositivo aparece cuando se conoce la compatibilidad. Elegir En la nube concede autorización y elegir otro modo la retira. | Compatibilidad, selección y revocación, dato legado, escrituras fallidas, cancelación de resultados tardíos y aislamiento por perfil. |
| P05 | Las superficies A2UI muestran jerarquía visual y acciones accesibles sobre registros verificados. Las respuestas de Genkit conservan la presentación admitida y la recuperación local se identifica como tal. | Render del SDK y acciones verificadas. Proveedor sintético para plan y fallos, emulador para respuestas básicas reales. |

## Decisiones

- El número enmascarado pertenece a Perfil. Archivo conserva el tamaño de la colección y el mapa indica los retratos disponibles.
- Astrolabio toma su nombre del instrumento de orientación celeste. Identifica el asistente en la cabecera, las fichas, Perfil y los mensajes de la aplicación. [Astrolabio planisférico · Smithsonian](https://www.si.edu/object/nmah_997134)
- El modo público predeterminado es Respuestas básicas. El valor histórico Automático sigue siendo legible y se interpreta como básico, sin autorización remota efectiva. Las configuraciones explícitas de nube con consentimiento se conservan. Los perfiles antiguos en Automático pueden elegir nube de nuevo tras leer el alcance, porque el modo explícito admite más consultas.
- El catálogo público sigue siendo una fuente de datos para consultas permitidas. Elegir nube afecta a la inferencia. Las restricciones del router para datos personales y el respaldo determinista continúan aplicándose.
- La explicación del tratamiento de consultas y de cómo retirar el permiso está en la [guía de uso](../../README.md#verse-intelligence). El selector queda reservado a elegir el modo.
- El renderer usa el catálogo permitido por la aplicación. Las tarjetas y las acciones se construyen con hechos y personajes verificados por VerseKit.

## Referencias

- Mantener Liquid Glass en los controles de navegación y usar materiales opacos en las secciones de contenido. [Apple HIG · Materials](https://developer.apple.com/design/human-interface-guidelines/materials) · [Apple HIG · Layout](https://developer.apple.com/design/human-interface-guidelines/layout)
- Enseñar las capacidades con tareas reales, acotar las expectativas y permitir corregir o retirar contexto. [Google PAIR · Mental Models](https://pair.withgoogle.com/guidebook-v2/chapter/mental-models/) · [Microsoft Research · Guidelines for Human-AI Interaction](https://www.microsoft.com/en-us/research/articles/guidelines-for-human-ai-interaction-eighteen-best-practices-for-human-centered-ai-design/)
- Componer resultados con componentes permitidos y verificar controles y semántica. [Genkit · A2UI](https://genkit.dev/docs/dart/agents/a2ui/) · [Flutter · Accessibility testing](https://docs.flutter.dev/ui/accessibility/accessibility-testing)

La [matriz de verificación](../VERIFICACION.md) identifica las compilaciones y las pruebas ejecutadas. La inferencia con Firebase y con modelos instalados requiere servicios o equipos autorizados.
