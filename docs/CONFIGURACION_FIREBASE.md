# Firebase AI Logic configuration

The app builds and supports the catalog, offline Archive, and rules-based engine without Firebase configuration. This guide configures the optional Gemini cloud mode for a local build. It is not required to install the distribution APK.

## Prepare the Firebase project

1. In an authorized Firebase project, register `com.ednny.versekit` for Android and enable Firebase AI Logic with the Gemini Developer API. Review project quotas.
2. Configure Firebase App Check for the platform. On Android, register the signing certificate's SHA-256 and configure Play Integrity. For distribution exclusively by sideload, Firebase guidance prescribes the **Device integrity** level and allows `PLAY_RECOGNIZED` and `LICENSED` to remain optional. On iOS, configure App Attest, add the capability and entitlement to the Runner target, and sign with a provisioning profile that includes it.
3. Copy the [example configuration file](firebase.example.json) outside the repository and fill in the public Firebase application configuration values. Do not put server keys or private credentials in source code, the example file, or the APK. `FIREBASE_API_KEY` is public client-side Firebase configuration.

Firebase and App Check change over time. Consult the official guides for [Firebase AI Logic](https://firebase.google.com/docs/ai-logic), [App Check with Play Integrity](https://firebase.google.com/docs/app-check/android/play-integrity-provider), and [App Attest](https://firebase.google.com/docs/app-check/ios/app-attest-provider) for current setup steps and options.

## Build with configuration

Pass the local configuration file to Flutter:

```sh
flutter build apk --release --dart-define-from-file=/local/path/firebase.android.json
```

For iOS, also register bundle ID `com.ednny.versekit` and build with the public iOS Firebase configuration file using `--dart-define-from-file`. Do not replace platform capabilities or signing values with credentials committed to the repository.

`GEMINI_MODEL` selects the model and defaults to `gemini-3.8-flash`. Choose only a current model identifier supported by Firebase AI Logic. Availability, quotas, and costs depend on the project and model.

## Verify the integration

Install the build on an eligible device, enable **En la nube** (Cloud) in a test investigator's profile, and run a public catalog query. Check that the UI shows the source and engine, App Check authorizes the request, and revoking consent or connectivity prevents further cloud requests.

The [verification matrix](VERIFICACION.md) distinguishes automated and simulated tests from real execution. Live Firebase inference is not reported as verified until checked with a connected project.
