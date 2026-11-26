# Hybrid Multiverse Atlas

La dirección de producto del 25 de noviembre de 2026 convierte los expedientes guardados en el punto de partida de VerseKit. El reto Flutter y el [PRD v3](../VerseKit/PRD_VerseKit_v3.md) conservan sus requisitos técnicos.

## Interacción

La persona investigadora abre VerseKit para reconocer lo que ha conservado, continuar una investigación o descubrir un personaje. Atlas, Explorar y Archivo mantienen un lugar predecible en la navegación. El perfil está en la cabecera. Copilot se abre sobre la tarea actual con un contexto visible y removible. La búsqueda tradicional sigue al alcance desde el atlas.

| Superficie | Prioridad y acción | Estados y recuperación |
| --- | --- | --- |
| Atlas | Reconocer los personajes guardados y abrir una ficha con un toque. Buscar, centrar, acercar y acceder al archivo completo. | Vacío con acceso a Explorar. Uno o varios nodos reales. Colecciones grandes con cantidad visible y acceso a todos los resultados. Disponibilidad offline basada en los recursos conservados. |
| Explorar | Buscar por nombre, ajustar filtros y abrir una ficha. Mantener posición, consulta y filtros al volver. | Carga, resultados, vacío, siguiente página, fallo con reintento y opción de consultar el archivo sin conexión. |
| Ficha | Identificar al personaje, guardar o quitar del atlas, abrir detalles completos y continuar hacia una consulta relevante. | Operación pendiente, guardado confirmado y fallo recuperable. Retrato descargado, remoto o ausente. Los episodios y ubicaciones proceden de la ficha. |
| Archivo | Consultar y ordenar toda la colección desde una lista con búsqueda y filtros accesibles. | Archivo vacío, filtros sin coincidencias y acceso offline. Cambiar un expediente actualiza el atlas y las demás superficies. |
| Copilot | Mostrar qué contexto usa y presentar resultados, comparación o preparación con acciones explícitas. | Cancelación, espera, aclaración, falta de coincidencias y recuperación por reglas. Mantener visible la procedencia efectiva. Ajustes de motor y permiso de nube mediante divulgación progresiva. |

## Criterios y verificación

| Criterio | Evidencia esperada |
| --- | --- |
| A01 · Orientación y navegación | Tres destinos, guardados visibles desde el inicio, perfil en cabecera, acceso transversal a Copilot y búsqueda. Inspección en Android e iOS con texto ampliado. |
| A02 · Constelación | Casos vacíos, con uno y con varios expedientes. Cada ficha conserva su posición al guardar o quitar otra y al reabrir VerseKit. El mapa muestra hasta diez fichas y Archivo mantiene acceso a todas. Pellizco y botones comparten los mismos límites de zoom. Las líneas declaran pertenencia al archivo. |
| A03 · Continuidad | Atlas, Archivo, Explorar y A2UI comparten las acciones de conservar o quitar una ficha. Abrir o cerrar una ficha conserva la selección, los filtros y el desplazamiento. Los personajes relacionados comparten la misma ruta. La última ficha se reconoce por nombre tras reiniciar, incluso si todavía no se guardó. |
| A04 · Copilot e inteligencia | Contexto visible y removible, resultados A2UI sobre datos verificados, motor y fuente visibles. Al volver de una consulta sobre otra ficha, Copilot recupera el resultado de la vista anterior. Consentimiento explícito, opciones según el dispositivo y respaldo local. |
| A05 · Offline y privacidad | Reinicio real en modo avión, archivos y retratos locales cuando existan, estado parcial explícito y aislamiento tras cambiar de investigador. Verificar que una respuesta tardía no actualice otro perfil. |
| A06 · Plataforma y rendimiento | Barra iOS sin subrayados de diagnóstico, texto escalable y reducción de movimiento. Mantener controles Android adaptativos. Capturas y observación del APK y simulador, con mediciones vinculadas al entorno cuando estén disponibles. |

## Fundamentos de diseño

- Mantener un panorama legible con nodos estables y detalle bajo demanda. La búsqueda y el archivo complementan los gestos. Obsidian facilita distinguir entidades y vínculos. Stellarium permite buscar y enfocar un objeto. [Shneiderman](https://www.cs.umd.edu/~ben/papers/Shneiderman1996eyes.pdf) · [Obsidian Graph View](https://obsidian.md/help/plugins/graph) · [Guía de Stellarium](https://stellarium.org/guide/)
- Mantener las posiciones al volver a la colección para favorecer el reconocimiento. La ficha contextual toma de Apple Maps el acceso desde el objeto seleccionado, y de Google Earth la posibilidad de alternar búsqueda y exploración directa. El trabajo original sobre memoria espacial se hizo en un gestor de documentos. Su extrapolación al atlas móvil se evalúa como hipótesis. [Robertson et al.](https://www.microsoft.com/en-us/research/publication/data-mountain-using-spatial-memory-for-document-management/) · [Apple Maps](https://support.apple.com/en-mo/guide/iphone/iph8c9c2528b/ios) · [Google Earth](https://developers.google.com/maps/documentation/earth/search-for-places)
- Agrupar las decisiones avanzadas y hacer visibles las acciones frecuentes. La navegación inferior contiene destinos pares y los paneles conservan el lugar de origen. El mapa toma de NASA Eyes la exploración guiada y de Linear la reducción del peso visual de la navegación. [Progressive Disclosure](https://www.nngroup.com/articles/progressive-disclosure/) · [NASA Eyes](https://www.nasa.gov/interactives/) · [Linear](https://linear.app/now/behind-the-latest-design-refresh) · [Navegación Android](https://developer.android.com/design/ui/mobile/guides/layout-and-content/layout-and-nav-patterns)
- Exponer el contexto, la procedencia y la recuperación de Copilot. La app sigue validando las acciones antes de abrir una ficha o persistir un cambio. [Amershi et al.](https://doi.org/10.1145/3290605.3300233) · [A2UI](https://a2ui.org/)
- Dar al campo una etiqueta accesible que indique dónde busca. Mostrar el borrado solo con texto y conservar la consulta al volver de una ficha. Los filtros activos se reconocen y se quitan sin abrir un menú. Agrupar el resto en un panel breve. Los campos de acceso conservan etiquetas y errores junto al valor correspondiente. [Apple Search Fields](https://developer.apple.com/design/human-interface-guidelines/search-fields?changes=_1) · [Apple Text Fields](https://developer.apple.com/design/human-interface-guidelines/text-fields?changes=_7) · [Flutter SearchBar](https://api.flutter.dev/flutter/material/SearchBar-class.html)
- Reservar Liquid Glass para la capa de navegación en iOS y mantener lectura y gestos estándar. Implementar la constelación en 2D con elementos táctiles, dibujo estático y tamaño de imagen ajustado a su uso. [Apple HIG](https://developer.apple.com/design/human-interface-guidelines/materials) · [Flutter InteractiveViewer](https://api.flutter.dev/flutter/widgets/InteractiveViewer-class.html) · [Rendimiento Flutter](https://docs.flutter.dev/perf/best-practices) · [Accesibilidad Flutter](https://docs.flutter.dev/ui/accessibility)

La evaluación compara tareas observables de búsqueda, guardado y consulta offline, estados límite y alternativas a gestos. El resultado de una prueba técnica o una captura se registra con su dispositivo y compilación. Las decisiones de diseño son hipótesis de producto hasta que se evalúen con personas usuarias.
