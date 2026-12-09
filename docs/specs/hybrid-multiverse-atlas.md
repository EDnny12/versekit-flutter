# Hybrid Multiverse Atlas

This product direction makes saved dossiers the starting point in VerseKit. The Flutter challenge and [PRD v3](../VerseKit/PRD_VerseKit_v3.md), available in Spanish as the original source, retain the technical requirements.

## Interaction

Investigators open VerseKit to recognize saved work, continue research, or discover a character. Atlas, Explore, and Archive occupy predictable navigation positions. Profile is in the header. Copilot opens in the current task with visible, removable context. Traditional search remains accessible from the Atlas.

| Surface | Priority and action | States and recovery |
| --- | --- | --- |
| Atlas | Recognize saved characters and open a dossier with one tap. Search, center, zoom, and access the full Archive. | Empty state with an Explore action. One or more real nodes. Large collections show a count and access to all results. Offline availability follows saved resources. |
| Explore | Search by name, adjust filters, and open a dossier. Preserve position, query, and filters when returning. | Loading, results, empty state, next page, failure with retry, and an option to search Archive offline. |
| Dossier | Identify a character, save to or remove from Atlas, open full details, and continue to a relevant query. | Pending operation, confirmed save, and recoverable failure. Portrait downloaded, remote, or missing. Episodes and locations come from the dossier. |
| Archive | Browse and sort the collection in a searchable list with accessible filters. | Empty Archive, no filter matches, and offline access. Editing a dossier updates Atlas and other surfaces. |
| Copilot | Show which context it uses and present results, comparisons, or preparation with explicit actions. | Cancellation, wait, clarification, no matches, and rules-based recovery. Keep the effective source visible. Reveal engine settings and cloud consent progressively. |

## Criteria and verification

| Criterion | Expected evidence |
| --- | --- |
| A01 · Orientation and navigation | Three destinations, saved dossiers visible from launch, Profile in the header, shared Copilot access and search. Inspect on Android and iOS with enlarged text. |
| A02 · Constellation | Empty, one-dossier, and multi-dossier cases. Each dossier keeps its position when another is saved or removed and after reopening VerseKit. The map shows up to ten dossiers while Archive reaches all. Pinch and buttons share zoom limits. Lines communicate Archive membership. |
| A03 · Continuity | Atlas, Archive, Explore, and A2UI share save and remove actions. Opening or closing a dossier preserves selection, filters, and scroll. Related characters use the same route. After restart, identify the last viewed dossier by name, even if it has not been saved. |
| A04 · Copilot and intelligence | Context is visible and removable. A2UI results use verified data and show engine and source. Returning from a query on another dossier restores the prior view. Consent is explicit, options depend on device support, and local fallback is available. |
| A05 · Offline and privacy | Restart in actual airplane mode, check local files and portraits when available, show partial status clearly, and verify isolation after switching investigators. Ensure a late response cannot update another profile. |
| A06 · Platform and performance | No diagnostic underlines in the iOS bar, scalable text, reduced-motion support, and adaptive Android controls. Capture and observe the APK and simulator, recording the environment for any measurements. |

## Design rationale

- Keep the overview legible with stable nodes and details on demand. Search and Archive complement gestures. Obsidian helps distinguish entities and links. Stellarium lets users find and focus an object. [Shneiderman](https://www.cs.umd.edu/~ben/papers/Shneiderman1996eyes.pdf) · [Obsidian Graph View](https://obsidian.md/help/plugins/graph) · [Stellarium guide](https://stellarium.org/guide/)
- Preserve positions when returning to the collection to support recognition. The contextual dossier borrows from Apple Maps' access to a selected object and Google Earth's ability to alternate search with direct exploration. The original spatial-memory research used a document manager, so its application to a mobile atlas remains a hypothesis. [Robertson et al.](https://www.microsoft.com/en-us/research/publication/data-mountain-using-spatial-memory-for-document-management/) · [Apple Maps](https://support.apple.com/en-mo/guide/iphone/iph8c9c2528b/ios) · [Google Earth](https://developers.google.com/maps/documentation/earth/search-for-places)
- Group advanced decisions and make frequent actions visible. Bottom navigation uses peer destinations, and panels preserve their source location. The map takes guided exploration from NASA Eyes and reduces navigation weight as in Linear. [Progressive Disclosure](https://www.nngroup.com/articles/progressive-disclosure/) · [NASA Eyes](https://www.nasa.gov/interactives/) · [Linear](https://linear.app/now/behind-the-latest-design-refresh) · [Android navigation](https://developer.android.com/design/ui/mobile/guides/layout-and-content/layout-and-nav-patterns)
- Expose Copilot context, provenance, and recovery. The app validates actions before opening a dossier or saving changes. [Amershi et al.](https://doi.org/10.1145/3290605.3300233) · [A2UI](https://a2ui.org/)
- Give the search field an accessible label that identifies its scope. Show clear only when text exists and preserve the query after returning from a dossier. Make active filters visible and removable without opening a menu. Group other filters in a short panel. Keep sign-in labels and errors beside the relevant field. [Apple Search Fields](https://developer.apple.com/design/human-interface-guidelines/search-fields?changes=_1) · [Apple Text Fields](https://developer.apple.com/design/human-interface-guidelines/text-fields?changes=_7) · [Flutter SearchBar](https://api.flutter.dev/flutter/material/SearchBar-class.html)
- Reserve Liquid Glass for the iOS navigation layer and keep content and gestures standard. Implement the constellation in 2D with touchable items, static drawing, and image sizing matched to use. [Apple HIG](https://developer.apple.com/design/human-interface-guidelines/materials) · [Flutter InteractiveViewer](https://api.flutter.dev/flutter/widgets/InteractiveViewer-class.html) · [Flutter performance](https://docs.flutter.dev/perf/best-practices) · [Flutter accessibility](https://docs.flutter.dev/ui/accessibility)

Evaluation compares observable search, save, offline access, edge states, and alternatives to gestures. Record each test or screenshot with its device and build. Design choices remain product hypotheses until evaluated with users.
