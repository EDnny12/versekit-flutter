# Atlas, Profile, and Astrolabio refinement

- Type: interaction and presentation improvement.
- Base: `9f301c9`.
- Scope: Atlas, Profile, and Astrolabio screens; response settings and their per-profile persistence; A2UI presentation; tests and documentation.
- Source: observations from the iOS build and screenshot. Uses the [Atlas criteria](hybrid-multiverse-atlas.md) and [VerseKit requirements](../VerseKit/PRD_VerseKit_v3.md), the latter available in Spanish as the original source.

## Acceptance criteria

| ID | Observable outcome | Planned evidence |
| --- | --- | --- |
| P01 | The map and Archive access remain prominent. The header does not repeat the profile phone number or counts. Explain connectivity when it affects the next action. | Empty Atlas, one dossier, and more dossiers than visible nodes. Navigation and gesture regression checks. |
| P02 | Profile and Astrolabio use the Liquid Glass header and iOS back navigation. Android retains Material styling. Profile shows masked identity, response settings, and a session action with a local-access notice. | Header flows on both platforms. Check at 320 dp and 200% text, keyboard space, and back navigation. |
| P03 | Astrolabio explains its value through executable actions. Secondary options appear where useful. Results retain explicit context, data source, and effective engine. | Run Archive results, offline expedition preparation, comparisons, and contextual queries. Check draft, focus, and response after returning from another dossier. |
| P04 | The selector shows option titles and the current selection. Device mode appears when compatibility is known. Choosing Cloud grants consent, choosing another mode revokes it. | Compatibility, selection, revocation, legacy values, failed writes, cancellation, late results, and per-profile isolation. |
| P05 | A2UI surfaces provide a clear hierarchy and accessible actions over verified records. Genkit responses keep the supported presentation, and local fallback is identified as such. | SDK rendering and verified actions. Synthetic provider for plans and failures, emulator for real rules-based responses. |

## Decisions

- The masked phone number belongs in Profile. Archive keeps collection size, and the map shows available portraits.
- Astrolabio is named after a celestial navigation instrument. The name identifies the assistant in its header, cards, Profile, and app messages. [Planispheric astrolabe · Smithsonian](https://www.si.edu/object/nmah_997134)
- The default public mode is **Respuestas básicas** (Basic responses). The legacy **Automático** (Automatic) value remains readable and maps to basic mode, without effective remote consent. Explicit cloud settings with consent are preserved. Older profiles in Automatic may choose cloud again after reading its scope because explicit cloud mode supports more queries.
- The public catalog remains a data source for permitted queries. Cloud mode changes inference. Router restrictions for personal data and deterministic fallback continue to apply.
- Query treatment and consent withdrawal are described in the [user guide](../../README.md#verse-intelligence-and-astrolabio). The selector is reserved for choosing a mode.
- The renderer uses the catalog allowed by the app. Cards and actions are built from facts and characters verified by VerseKit.

## References

- Keep Liquid Glass in iOS navigation controls and use opaque materials for content sections. [Apple HIG · Materials](https://developer.apple.com/design/human-interface-guidelines/materials) · [Apple HIG · Layout](https://developer.apple.com/design/human-interface-guidelines/layout)
- Teach capabilities through real tasks, set expectations, and let users correct or remove context. [Google PAIR · Mental Models](https://pair.withgoogle.com/guidebook-v2/chapter/mental-models/) · [Microsoft Research · Guidelines for Human-AI Interaction](https://www.microsoft.com/en-us/research/articles/guidelines-for-human-ai-interaction-eighteen-best-practices-for-human-centered-ai-design/)
- Compose results with permitted components and verify controls and semantics. [Genkit · A2UI](https://genkit.dev/docs/dart/agents/a2ui/) · [Flutter · Accessibility testing](https://docs.flutter.dev/ui/accessibility/accessibility-testing)

The [verification matrix](../VERIFICACION.md) identifies builds and completed tests. Firebase and on-device model inference require authorized services or hardware.
