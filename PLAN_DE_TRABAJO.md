# VerseKit Work Plan

## 1. Executive summary

VerseKit is a Flutter app for exploring the public Rick and Morty catalog and maintaining investigator-specific research dossiers. It supports character, episode, and location lookup, saves dossiers in SQLite, and records findings with a date, device location, and photograph. Locally saved records remain available offline. Atlas, Explore, and Archive form the primary workflow. Profile holds local identity and Astrolabio settings.

Development proceeded incrementally, with automated tests, code reviews, and Android and iOS checks. The selected distribution build is `build/VerseKit.apk`, version `1.0.0+1`. It includes recent Astrolabio improvements. The module's current status and remaining work are summarized in [Limitations and future improvements](#12-limitations-and-future-improvements). The previously approved build, `build/VerseKit-verificado.apk`, is retained as a historical reference. The [verification matrix](docs/VERIFICACION.md) records evidence and scope by build.

## 2. Objectives and scope

The original objective was a Flutter and Dart mobile app that makes it easy to find information in the public Rick and Morty API, keeps work separate for investigators sharing a device, and preserves useful dossiers through connectivity interruptions. Each finding links a dossier to a date, a foreground device location, and a photo captured with the camera or chosen from the device.

The *Exploradores del Multiverso* integral challenge estimates 15–20 hours of effort. It does not require a custom backend, real SMS, background GPS tracking, or store publication. Requirements are listed in the catalog, dossiers, and findings section of [VERIFICACION.md](docs/VERIFICACION.md#catalog-dossiers-and-findings).

## 3. Mandatory requirements and additional scope

| Scope | Contents |
| --- | --- |
| Mandatory | Query characters, episodes, and locations from the API, search by name, and communicate loading, empty, and error states. |
| Mandatory | Identify an investigator through simulated phone sign-in, restore the session, and keep dossiers separate on a shared device. |
| Mandatory | Save dossiers in SQLite, retain them after restart, and view or remove them offline. |
| Mandatory | Record a finding linked to a dossier with a date, current location, and photo taken with the camera or selected from the device. View the finding and its evidence offline. |
| Mandatory | Handle granted and denied permissions, permission changes, disabled location services, and canceled camera or photo-selection flows without unexpected app closure. |
| Mandatory | Support Android and iOS and request only necessary permissions. Deliver the repository, installable APK, README with instructions and decisions, and this plan with priorities, estimates, decisions, tests, and remaining work. |
| Differentiator | Orbital Atlas, adaptive navigation, portrait caching, accessible states, and iterative interaction refinement across platforms. |
| Differentiator | Astrolabio with rules-based responses, A2UI surfaces, offline Archive search, and optional cloud or on-device modes. Verification depends on the provider and eligible hardware. |
| Outside original scope | Custom backend, real authentication or SMS, background tracking, and store publication. |

The integral challenge PDF is the normative source. Its title, source, and requirements are referenced in the catalog, dossiers, and findings section of [VERIFICACION.md](docs/VERIFICACION.md#catalog-dossiers-and-findings), where the acceptance matrix expands the criteria.

## 4. Initial plan, priorities, and estimates

The table preserves estimates from the initial plan. They are effort estimates, not measurements of actual time spent. Intelligence features and some cross-platform checks extend beyond the challenge's core scope.

| Initial priority | Task | Original estimate | Classification |
| --- | --- | ---: | --- |
| P0 | Review requirements, toolchain, and highest-risk dependencies | 1 h | Shared preparation |
| P0 | Local phone sign-in, persistent session, and profile switching | 1.25 h | Mandatory core |
| P0 | Character, episode, and location catalog, search, pagination, and error or empty states | 2.5 h | Mandatory core |
| P0 | Persist dossiers and restore individual context | 2 h | Mandatory core |
| P0 | Record findings with location, date, photo, and offline access | 3 h | Mandatory core |
| P0 | Location and media permissions, disabled service, and cancellation | 1.5 h | Mandatory core |
| P0–P1 | Exploration interface, adaptive navigation, and reduced motion | 0.75 h | Shared presentation |
| P1 | Deterministic assistant, bounded comparison, and A2UI renderer | 1.5 h | Differentiator |
| P1 | Engine router, Genkit, Firebase AI Logic, consent, and App Check | 1.5 h | Differentiator |
| P1 | Gemini Nano on Android and Foundation Models on iOS | 3–6 h | Differentiator, device-dependent |
| P0–P1 | Tests, fixes, build, and documentation | 2.5 h, plus 1–3 h for hardware | Shared closeout |

The five estimates specific to mandatory functional work total **10.25 hours**. Environment setup, visual presentation, and closeout account for **4.25 shared hours**, plus **1–3 hours** for hardware. Astrolabio features account for **6–9 hours**. Completing the full estimated scope would total **21.5–26.5 hours**, above the challenge's 15–20-hour effort guideline. Actual hours were not recorded, so the estimate cannot be compared with measured effort. Full engine integration and its testing were treated as differentiators dependent on Firebase access and compatible devices.

## 5. Development methodology and project management

Development was incremental. The environment and the catalog, persistence, and profile-separation flows were checked first. Domain contracts and local operations were then strengthened, hybrid capabilities were added, and interactions were refined through reviews and targeted tests. Verification documents keep evidence for each build separate so results from earlier builds are not attributed to the current one. The project's roles, gates, and review conditions are described in the [engineering workflow](docs/engineering/workflow.md).

Priorities favored dossier continuity, investigator isolation, permissions, and failure recovery before expanding Astrolabio. Review findings led to focused iterations, each followed by targeted tests and a check of affected behavior. Formatting, static analysis, automated tests, and builds were run. Product flows were also checked in Android emulators and the iOS simulator when available.

The local Git history is on `main` and primarily uses `fix:` messages, with `feat:`, `chore:`, and `docs:` also present. GitHub hosts the `v1.0.0` release. The [README](README.md) describes Git Flow, Conventional Commits, pull requests, and Semantic Versioning as guidance for future contributions.

Architecture reviews checked the boundaries between presentation, domain, and data. Code reviews covered contracts, concurrency, persistence, navigation, accessibility, and regressions. AI assisted with research, code generation, and reviews. Acceptance relied on tests and local behavioral evidence.

## 6. Technical and architectural decisions

- **Feature-based layers.** `main.dart` initializes providers and `app.dart` composes the app. `features/research/` separates presentation and Riverpod controllers, entities and use cases, and repositories, API, and SQLite.
- **Local persistence.** SQLite stores identity, investigator preferences, dossiers, and findings. Writes remain bound to the originating profile. Profile constraints and transactions maintain isolation and consistency.
- **Catalog and offline access.** HTTPS retrieves public character, episode, and location data. Archive can read saved dossiers. Offline access does not mean the entire public catalog has been downloaded.
- **Evidence and permissions.** Location is requested in the foreground when recording a finding. The operating system handles camera and photo-library selection after a user action. Finding details load the local photo associated with the record.
- **Platform-specific interface.** iOS uses Liquid Glass Widgets in supported navigation and headers, with reduced-transparency accommodations. Android uses Material 3 Expressive where supported by the installed library. App functionality and data remain consistent across platforms.
- **Bounded intelligence.** Astrolabio uses rules and validated data for supported flows, A2UI for controlled result surfaces, and adapters for cloud and on-device models. Cloud Gemini requires Firebase configuration, App Check, connectivity, and profile consent. On-device models depend on device availability. Contextual explanations are limited to certain resolved public queries. Their status by build is in `VERIFICACION.md`.
- **Demo distribution.** The delivered build uses a demo signing key for installation and is not a store-release signature. Advanced Firebase setup is in [CONFIGURACION_FIREBASE.md](docs/CONFIGURACION_FIREBASE.md).

## 7. Execution log by phase

The original log contained 44 numbered entries and several additions about the interface, Atlas, and Astrolabio. This summary preserves the main technical milestones in order. Test counts and observations from intermediate APKs are historical evidence. They are not cumulative results or substitutes for verification of the selected build.

### Phase A · Discovery, environment, and local core

Requirements, the PRD, and dependencies were compared before feature integration. The first environment check built the existing app and confirmed Flutter 3.50.1, Dart 3.14.0, Xcode 27.2, and an Android API 36 emulator. Initial APKs checked catalog search, saving a dossier, reopening it in airplane mode, and an empty library for a second profile.

A later refactor separated use cases, domain contracts, data sources, and DTOs. Early reviews found issues with sign-in validation, stale context, partial writes, pagination, and outdated results. Tests were added for late responses, screen transitions, and concurrent operation order. Early quality gates grew from 16 to 54 tests, and navigation was checked on Android and in the iOS simulator.

### Phase B · Persistence and cross-platform behavior

Local identity was consolidated, SQLite migrations and per-profile preferences were added, and hybrid builds were checked on Android and iOS. Reviews led to fixes for pagination, context recovery, publishing committed writes, keyboard behavior, and Atlas gestures. Synthetic flows covered permissions, accessibility, profiles, and catalog errors. Historical quality gates progressed through 63, 71, 76, and later counts recorded in the verification matrix.

### Phase C · Atlas, Archive, and intelligence

Atlas evolved through tests of framing, accessible targets, gestures, and persisted positions. Portrait caching was distinguished from the local dossier copy, which was checked in airplane mode. Profile brought together Astrolabio modes. Rules, A2UI, and Gemini, Gemini Nano, and Foundation Models adapters were added. Tests covered disambiguation, comparisons using local data, consent, revocation, stale data, and fallback behavior. Firebase inference and inference on compatible hardware require services and devices outside the verified environment.

### Phase D · Final flow and result refinement

Reviews of Atlas, Explore, Archive, Profile, and Astrolabio led to refinements to headers, translations, accessible labels, dossier context, filters, keyboard behavior, gestures, and persistence states. Recent changes include showing location and date in the finding editor and detail, retaining operation state when a picker is canceled, platform-appropriate refresh and pagination, Archive sorting, and clearer context in results.

The source used to build the latest APK, `build/VerseKit.apk`, passed formatting, static analysis, and 465 automated tests. The review identified Astrolabio improvements still in progress, described in [Limitations and future improvements](#12-limitations-and-future-improvements). This APK was selected for distribution. The previously approved `build/VerseKit-verificado.apk` remains a historical reference. Hashes, tests, and the scope of each build are listed separately in `VERIFICACION.md`.

## 8. Challenges and solutions

| Challenge | Solution | Status and evidence |
| --- | --- | --- |
| Available `genkit_a2ui` and `a2ui_core` versions were incompatible | Adopted the structured-output adapter described in the PRD and kept the component catalog under app control. | The decision and package versions are in [INVESTIGACION_Y_DECISIONES.md](docs/INVESTIGACION_Y_DECISIONES.md). |
| Races across search, pagination, navigation, and SQLite writes | Isolated operations by request and profile, used transaction-confirmed writes, and added tests for late responses and partial failures. | Covered by repository, controller, and navigation tests. |
| Atlas gestures and targets were hard to discover or keep visible | Adjusted bounds and framing, improved node accessibility, and coordinated map gestures with page scrolling. | Manual Android checks and tests with varied sizes and large text are documented in `VERIFICACION.md`. |
| Permissions and media operations can change or be canceled while a picker is open | Recheck permissions and preserve operation state after cancellation; keep pickers delegated to the operating system. | Automated coverage and manual emulator runs. Recovery after actual process death during a photo operation remains unverified. |
| AI engines depend on configuration, services, quotas, and hardware | Expose engine states and fallbacks. Rules mode queries the catalog or Archive according to connectivity and saved data. | Synthetic tests and integration builds. Live cloud inference and inference on compatible hardware are not reported as verified. |
| Android builds contain different Astrolabio capabilities | Identify each build by filename and SHA-256 and document the changes and outstanding refinement. | APK hashes and metadata are in section 11 and `VERIFICACION.md`. |

## 9. Testing and validation strategy

The [verification matrix](docs/VERIFICACION.md) is the detailed source for commands, builds, metrics, acceptance criteria, and limitations. Results apply to the specific code and environment that produced them.

- **Automated.** `./scripts/check.sh --base d4265d78a7cc3d1a4613a937bb3a0932ef5c461d all` passed formatting, static analysis, and 465 tests. A later run of `./scripts/check.sh --base HEAD flutter` also passed with 465 tests and clean analysis. Formatting checked 67 Dart files and found no changes needed. The suite covers contracts, controllers, SQLite, migrations, errors, isolation, persistence, simulated permissions, engine routing, A2UI, and UI regressions. An earlier approved build's source passed 458 tests. These counts belong to different repository states.
- **Android.** Test builds were installed on an Android 16/API 36 emulator. Checks covered the catalog, saved dossiers after restarting in airplane mode, profile isolation, simulated and disabled location, denied and granted permission, virtual camera, canceled gallery selection, and offline reading of a finding with a synthetic photo. These runs do not verify physical GPS or camera hardware.
- **iOS.** Two adaptive-navigation integration tests passed on an iPhone 17 simulator running iOS 27.2. A manual flow saved and reopened a finding with a JPEG, simulated location, and while-in-use permission. Simulator runs do not verify a physical camera, HEIC handling, or inference on a real iPhone.
- **Offline and profiles.** The app was closed and reopened in airplane mode to read saved dossiers and findings. Different synthetic profiles were used to check isolation. Catalog details that were not previously downloaded still require connectivity.
- **Engines.** Mock-provider tests cover selection, limits, consent, revocation, and cloud failures. Connected Firebase, real App Check, Gemini Nano inference, and Foundation Models inference on eligible hardware have not been run.

## 10. Original requirement compliance matrix

Implementation status follows the [acceptance matrix](docs/VERIFICACION.md). “PASS” may rely on automated tests or documented emulator evidence. It does not mean every scenario was repeated with the selected APK or on physical hardware.

| Original requirement | Status | Recorded check |
| --- | --- | --- |
| Public API catalog of characters, episodes, and locations | PASS | All three collections queried. Detail pages, pagination, empty states, errors, and retry are covered by tests and emulator runs. |
| Search characters by name | PASS | Search and empty states are covered by tests and intermediate Android builds. |
| Simulated sign-in, persistent session, and per-investigator separation | PASS | Normalization, session restoration, and profile switching tested; emulator used synthetic profiles. No SMS is sent. |
| Save and access dossiers offline after restart | PASS | SQLite and migration tests; Android airplane-mode flows with build-specific evidence in `VERIFICACION.md`. |
| Remove a dossier without affecting another investigator | PASS | Transaction tests and offline flow with two synthetic profiles. |
| Link a finding to a dossier with date and current location | PASS | Storage and UI tests; simulated location on Android and iOS. Physical GPS is not verified. |
| Capture a photo and choose an existing photo | PASS in demo tests | Simulated camera and gallery tests, Android virtual camera and gallery flow, and JPEG selection in iOS simulator. Physical iOS camera and HEIC remain unverified on hardware. |
| Access a finding and photo offline | PASS | Finding reopened after restarting in airplane mode on Android; local persistence tests. |
| Granted or denied permissions, disabled location, and cancellation | PASS in tested scenarios | Tests and Android runs cover simulated permission states, disabled location, and cancellation. Permission changes during an operation were checked in automated tests. |
| Support Android and iOS with minimum necessary permissions | PASS for builds and integration | Android manifest requests approximate and precise location for findings, without camera, storage, or background-location permissions. `Info.plist` requests while-in-use location, camera, and photo library. iOS simulator integration passed. |
| Repository, installable APK, README, and work plan | PASS | Repository, README, this plan, and selected `VerseKit.apk` distribution build. The APK is distributed separately from Git. |
| Backend, real SMS, background GPS, and store publication | Out of scope | Excluded by the challenge. The app uses local data, demo identity, and foreground location access. |

## 11. Results and deliverables

| Deliverable or result | Status |
| --- | --- |
| Repository | Flutter source code and project configuration in Git. The reviewed local history is on `main`. |
| Selected distribution APK | `build/VerseKit.apk`, version `1.0.0+1`, package `com.ednny.versekit`, minimum Android 8/API 26, target API 36, and arm64-v8a, armeabi-v7a, and x86_64 architectures. SHA-256 `93f42b23ef9b7c5fdbe06d4152e494be2dc37b028b67ffd20c1ae86c48a81b83`. Demo APK v2 signature, certificate SHA-256 `8612f3539e13557de64845739972fd0fa08377d4d65c2b79797ef1ef696f5c76`. |
| Earlier approved build | `build/VerseKit-verificado.apk`, version `1.0.0+1`, SHA-256 `dbf1d941ebcd3f9a99c6521cbdd11be2a0e59ea19c1af93cfaed8056975f4941`. Retained as evidence of approval for an earlier state. |
| README | Installation and demo access, architecture, decisions, iOS considerations, app usage, and limitations. |
| Work plan | This document preserves initial estimates, methodology, execution log, validation strategy, and acceptance status. |

Both APKs show the same visible version, `1.0.0+1`. Install **`VerseKit.apk`**, identified by its SHA-256 in the table. APK artifacts are distributed separately from the Git repository.

## 12. Limitations and future improvements

- **Astrolabio refinement.** After a contextual explanation, the previous text may remain visible when switching to Explore results, a dossier summary, or episodes. Fix and retest these transitions before considering the module complete. The selected APK includes contextual explanations. The review and refinement status are documented in [VERIFICACION.md](docs/VERIFICACION.md).
- **Services and hardware not available for this verification.** Test Firebase AI Logic with an authorized project and real App Check. Test downloading and running local models on a compatible AICore Android device and an iPhone that supports Apple Intelligence. These checks are not reported as complete.
- **Physical-device testing.** Repeat camera, real location, HEIC, and permission flows on a physical iPhone, and GPS and camera checks on physical Android hardware. Current location evidence uses simulation.
- **Media recovery after process termination.** Android recovery must be tested through actual process death and resumption to confirm a pending capture remains linked to its original profile and character. Current tests and emulator runs do not cover that condition.
- **iOS backup.** The local database may be included in system backups. It has not been excluded because doing so requires a safe migration for SQLite and its auxiliary files. Android excludes the database from new backups and transfers through its rules.
- **Astrolabio experience.** Expand natural-language questions about attributes only after validating fidelity, ambiguity handling, and data provenance. Generated responses are currently bounded. Character records in the catalog or Archive remain the source data.

Prioritize these improvements according to product needs and access to verification environments.

## 13. Conclusion

The project delivers the requested catalog, investigator-separated dossiers, and findings with locally stored evidence. It is supported by automated tests, simulator flows, and build-specific verification. The architecture separates presentation, domain, and data, and the interface adapts components to each platform. Astrolabio adds rules, A2UI views, and optional engines with explicit requirements and limitations.

Install the distribution APK identified in section 11. Astrolabio provides additional capabilities, with its status covered under [Limitations and future improvements](#12-limitations-and-future-improvements). The [verification matrix](docs/VERIFICACION.md) contains detailed evidence, and the [README](README.md) guides installation and use.
