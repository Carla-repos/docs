# docs

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## Editing the site

- The docs are in `assets/docs/*.md`; the format is described at the top of `lib/docs_markdown.dart`.
- The examples of the home page are in `lib/home_examples.dart`, and the benchmark times in `lib/home_benchmarks.dart`.
- The version of Carla comes from `src/commands/version.rs` of its repository, read when the site opens (`lib/carla_version.dart`).
- The fonts in `assets/google_fonts` come from `tool/make_fonts.py`. A new weight of a font goes there too, and the ones of the first screen are also in `lib/main.dart` and `web/index.html`.
- The photos of the processors come from `tool/make_chips.py`. Credits: `tool/chips/CREDITS.md`.

Every example runs for real. After a change:

```shell
python3 tool/check_docs.py    # runs the examples and compares their output
flutter test
```

On a phone (less than 900 px), an address of the docs opens `web/lite.js`, a plain HTML page of about 80 KB that reads the same `assets/docs/*.md` and never downloads Flutter. A change in the docs needs nothing else, but a change in the format goes in both `lib/docs_markdown.dart` and `web/lite.js`, and one in `lib/docs_syntax.dart` or `lib/docs_content.dart` needs:

```shell
UPDATE_LITE=1 flutter test test/lite_test.dart
```

To publish, build with WebAssembly. Browsers that can't run it get the JavaScript version, that comes in the same build:

```shell
fvm flutter build web --release --wasm
```
