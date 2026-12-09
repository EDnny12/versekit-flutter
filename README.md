# VerseKit

**Multiverse Intelligence**

*Your multiverse toolkit.*

VerseKit is a mobile app for exploring the public Rick and Morty catalog, keeping research dossiers separate for each investigator, and recording field findings with a location and photo. Built with Flutter and Dart for Android and iOS, VerseKit keeps saved dossiers and findings available offline.

## Try the app

The release APK for installation is **`VerseKit.apk`**, version **1.0.2+3**, for Android 8 (API 26) or later. Download it from the GitHub release or use `build/VerseKit.apk` if you already have the distribution file in your project folder.

[Download VerseKit.apk](https://github.com/EDnny12/versekit-flutter/releases/download/v1.0.2/VerseKit.apk)

```sh
adb install -r build/VerseKit.apk
```

If you downloaded the APK separately, run this command from its download folder:

```sh
adb install -r VerseKit.apk
```

You can also install it from Android's file manager. SHA-256: `d88a12c7c7e077393a25e3cfbe197deb545555865e5c626db46f7f6c4d4659b9`. The [verification matrix](docs/VERIFICACION.md) records the APK signature and metadata.

Demo sign-in is local. Use the fictional number `+1 202 555 0101` and code `2468`. To check investigator separation, sign in with `+1 202 555 0102` and save a different dossier. These values do not verify identity or send an SMS.

## Main features

- **Explore the catalog** of characters, episodes, and locations with search, filters, pagination, detail pages, and clear loading, empty, and error states.
- **Keep investigator dossiers separate** in SQLite. Atlas and Archive let you find, view, and remove saved dossiers. Saved data and finding photos remain available offline, including after restarting the app.
- **Record field findings** linked to a dossier, with a date, current location, and a photo captured with the camera or selected from the device. Permissions are requested when the feature is used. Denying location access, turning off location services, or canceling photo selection does not prevent use of the rest of the app.
- **Use Astrolabio** in rules-based, cloud, or on-device modes when supported. Results show their source and engine. Cloud responses require configuration and profile consent. See the verification matrix for their current verification status.

### Quick tour

1. Open **Explorar** (Explore) and search for `Rick`, or choose **Episodios** (Episodes) or **Ubicaciones** (Locations).
2. Open a detail page and save its dossier to make it appear in **Atlas** and **Archivo** (Archive).
3. From a character detail page, choose **Registrar hallazgo** (Record finding), allow location access, then take a photo or choose an existing one.
4. Open **Archivo → Hallazgos** (Archive → Findings) to view the record and its evidence. Turn on airplane mode to check saved data.
5. In **Perfil** (Profile), switch investigators or configure Astrolabio's response mode.

### App screenshots

These are genuine screenshots from verification runs in the iOS simulator and Android emulators. The finding photo is synthetic. The related verification cycles are described in the [verification matrix](docs/VERIFICACION.md).

| Explore on iOS | Atlas on Android | Offline finding on Android |
| --- | --- | --- |
| <img src="docs/screenshots/explorar-ios.png" width="240" alt="Catalog exploration with Liquid Glass navigation on iOS"> | <img src="docs/screenshots/atlas-android.png" width="240" alt="Atlas showing a saved dossier on Android"> | <img src="docs/screenshots/hallazgo-offline-android.png" width="240" alt="Finding detail and synthetic evidence available offline"> |

## Technology

- **Flutter 3.50.1 and Dart 3.14.0**, used in the verified development cycle. The Dart SDK constraint is declared in `pubspec.yaml`.
- **Riverpod** for state and dependency management, **Freezed** and `json_serializable` for models, **SQLite** (`sqflite`) for local persistence, and **HTTP** for the public API.
- **A2UI** for Astrolabio result surfaces rendered with VerseKit components, and **Genkit** with **Firebase AI Logic** for optional cloud composition.
- **Gemini Nano** through Android AICore and Apple Foundation Models when supported by the device and operating system.
- **Material 3 Expressive** on Android and **Liquid Glass Widgets** on iOS, with accessibility and reduced-transparency accommodations.
- Android requests the highest refresh rate available at the current resolution through `flutter_displaymode`. The iOS configuration enables higher refresh rates on supported iPhones through ProMotion. The device and operating system choose the active refresh rate.

Declared and locked dependency versions are in `pubspec.yaml` and `pubspec.lock`. See the [Firebase AI Logic configuration guide](docs/CONFIGURACION_FIREBASE.md) for optional cloud setup.

## Architecture and data

Application code lives in `lib/`, organized into layers under `features/research/`.

```text
lib/
├── main.dart                         App startup and ProviderScope
├── app.dart                          App composition and navigation
├── core/                             Shared theme, utilities, and failures
└── features/research/
    ├── presentation/                 Screens, widgets, and Riverpod controllers
    ├── domain/                       Entities, use cases, and contracts
    └── data/                         Repositories, API, SQLite, and intelligence
```

Controllers coordinate use cases, while repositories adapt the API and SQLite to domain contracts. SQLite persists sessions, dossiers, and findings. Each investigator key scopes its records to keep collections separate on a shared device. Rick and Morty API provides public catalog data. Offline access covers information previously saved on the device. Network portraits have their own cache and may require a prior download.

Atlas remembers the last viewed character and shows saved dossiers. On Android, backup rules exclude the local database from new backups and device transfers. On iOS, the database may be included in system backups. VerseKit does not request background location. The operating system handles camera and photo selection. Location access is requested when recording a finding.

## Verse Intelligence and Astrolabio

Astrolabio combines a rules-based assistant with verifiable results from the catalog and Archive. It can look up character and episode records, prepare an expedition, compare public character records when they can be identified unambiguously, and compose limited explanations for certain status questions and comparisons in cloud mode. Character records and their underlying data remain the source of truth.

| Engine | Capabilities and requirements |
| --- | --- |
| Rules | Deterministic catalog queries when connected and local Archive queries when saved data is available. Archive-based expedition preparation works offline. |
| Gemini with Firebase AI Logic | Requires Firebase configuration, App Check, connectivity, and profile consent. Its tool receives validated public data for the query. The model selects a structured interpretation, which the app validates before composing a response. |
| On-device Android model | Gemini Nano requires a compatible device, AICore, and an available or prepared model. |
| On-device iOS model | Foundation Models requires iOS 26 or later, Apple Intelligence-compatible hardware, and an enabled model. |

The demo APK supports the rules-based assistant without Firebase configuration. Version 1.0.1 clears the previous contextual explanation when Astrolabio switches to Explore results, a dossier summary, or episodes. The three transitions are covered by a regression test with a simulated cloud provider. Live Gemini responses still need verification.

Known limitations and future improvements are documented in [PLAN_DE_TRABAJO.md](PLAN_DE_TRABAJO.md) and [VERIFICACION.md](docs/VERIFICACION.md).

<a id="getting-started"></a>

## Development

### Requirements

- Flutter 3.50.1, Dart 3.14.0, and Android SDK. Check your environment with `flutter doctor -v`.
- Xcode to build and test iOS on macOS.

### Run, analyze, and test

```sh
flutter pub get
dart run build_runner build
./scripts/check.sh all
flutter run
```

`build_runner` generates Freezed, Riverpod, and DTO code. The `all` profile checks formatting, static analysis, and automated tests. To build a release APK:

```sh
flutter build apk --release
```

Flutter writes the generated APK to `build/app/outputs/flutter-apk/app-release.apk`. This generated file does not replace the release APK identified above. On macOS, build the iOS simulator app with `BYPASS_PERMISSION_LOCATION_ALWAYS=1 flutter build ios --simulator`. See [VERIFICACION.md](docs/VERIFICACION.md) for permission, location, and photo considerations.

## Git and development conventions

The local commit history is on `main` and primarily uses `fix:` messages, with `feat:`, `chore:`, and `docs:` also present. GitHub hosts the `v1.0.2` release. The Git Flow branch model below is a recommendation for future contributions.

### Branches

For coordinated work, Git Flow can use `main` for stable releases, `develop` for integration, `feature/<topic>` for features, `release/<version>` to prepare a release, and `hotfix/<topic>` for a published-version fix. For a small individual change, a short branch such as `feature/episode-search` keeps review focused. Use concise lowercase names separated by hyphens.

### Commits and pull requests

Conventional Commits uses the format `type(scope): short description`. Add a scope when it helps identify the affected part of the product.

```text
feat(archive): keep dossiers available offline
fix(findings): recover the photo after cancellation
refactor(research): separate character mapping
perf(explore): avoid duplicate requests
docs(readme): clarify the distribution APK
```

Useful types include `feat`, `fix`, `refactor`, `perf`, `docs`, `test`, `chore`, `build`, and `ci`. Keep each commit atomic, with one purpose and its related tests. A pull request should describe the change and its effects, link relevant evidence, request an independent review, and resolve review feedback before integration. Run formatting, `flutter analyze`, and relevant tests with `./scripts/check.sh all` before integrating Flutter changes. For documentation-only changes, use `./scripts/check.sh docs`. The [engineering workflow](docs/engineering/workflow.md) describes the project's validation and review profiles.

### Versions

When preparing a release, Semantic Versioning uses `MAJOR.MINOR.PATCH` to communicate breaking changes, backward-compatible features, and backward-compatible fixes. The `version` field in `pubspec.yaml` combines the app version and build number. The current value is `1.0.2+3`.

## Documentation

- [Work plan and product status](PLAN_DE_TRABAJO.md)
- [Verification matrix and known limitations](docs/VERIFICACION.md)
- [Product and integration decisions](docs/INVESTIGACION_Y_DECISIONES.md)
- [Functional requirements and decisions](docs/VerseKit/PRD_VerseKit_v3.md), available in Spanish as the original source
- [Advanced Firebase AI Logic configuration](docs/CONFIGURACION_FIREBASE.md)
