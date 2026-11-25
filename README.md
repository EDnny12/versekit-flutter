# Multiverse

A Flutter application. Planned A2UI and Genkit integrations use their
Flutter/Dart packages from pub.dev. This repository does not configure Firebase,
Cloud Functions, or Hosting.

## Getting Started

Install the Flutter SDK, then resolve the checked-in package versions:

```sh
flutter pub get
```

Run the local gates from the repository root:

```sh
./scripts/check.sh docs
./scripts/check.sh flutter
./scripts/check.sh all
```

`all` runs common Git whitespace/Bash checks and the Flutter format, analyze,
and test checks. See [the engineering workflow](docs/engineering/workflow.md)
for profile selection and the PLAN, validation, review, and human approval
process.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.
