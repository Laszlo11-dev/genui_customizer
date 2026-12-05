# Release preparation

This guide covers the pub.dev library and the separate GitHub Pages reader demo. Preparing or validating either artifact does not publish it.

## Source of truth

| Item | Maintained source |
| --- | --- |
| Package version, SDK constraints, metadata | [`pubspec.yaml`](../pubspec.yaml) |
| Release history and pending changes | [`CHANGELOG.md`](../CHANGELOG.md) |
| Public integration and compatibility | [`README.md`](../README.md) |
| RSS reader behavior and run instructions | [`example/README.md`](../example/README.md) |
| Additional chat sample | [`examples/a2ui_flutter_chat/README.md`](../examples/a2ui_flutter_chat/README.md) |
| SDK selected for development | [`.fvmrc`](../.fvmrc) |
| Package archive exclusions | [`.pubignore`](../.pubignore) |
| CI checks and Pages deployment | [`.github/workflows`](../.github/workflows/) |

The package and both samples require Flutter >=3.47.0 and Dart >=3.13.0. Development and CI use Flutter 3.47.9. If changing that pin, update `.fvmrc` and both workflow files together.

## Version and changelog before publishing

The current release is **0.3.2**. Its changes are recorded under that heading in the changelog. The previous published version was 0.3.1.

Version 0.3.2 updates the A2UI dependency pair and fixes Touch profile application for v1.0 `@catalogId` components on mixed-catalog surfaces without changing the public Touch API. The chat sample also updates `a2ui_agent`. Version 0.3.1 updated the reader tour, README media, and screenshot gallery. The 0.3.0 release introduced a source-breaking constructor change: `const TouchProfile()` became `const TouchProfile.empty()`, while profiles with rules use the non-const `TouchProfile(...)` constructor. The minimum Flutter version rose to 3.47 in that release.

For later releases, assign an unused version, move pending changelog entries under it, and update `pubspec.yaml` and README compatibility notes together. Preserve older changelog sections as history. The reader's `0.1.0+1` is its own sample application version, not the library version; both sample manifests have `publish_to: none`.

## Local checks

Run from a fresh repository checkout using the selected Flutter SDK. With FVM, prefix `flutter` and `dart` with `fvm`. These commands do not publish anything.

At the repository root:

```bash
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub lib test
flutter test --no-pub
dart run skills_lint
```

For the reader:

```bash
cd example
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
flutter build web --release --no-pub --base-href /genui_customizer/
flutter build windows --release --no-pub
cd ..
```

For the chat sample:

```bash
cd examples/a2ui_flutter_chat
flutter pub get
dart format --output=none --set-exit-if-changed lib test
flutter analyze --no-pub
flutter test --no-pub
flutter build web --release --no-pub
cd ../..
```

The Windows build requires Windows with Flutter's desktop build tools. The web commands above use the JavaScript target; a successful build does not establish WebAssembly support. Other declared library platforms still require their own platform checks when included in a release's validation claims.

The root analysis explicitly targets `lib` and `test`. Each sample is analyzed in its own CI job after resolving its dependencies; a fresh root checkout must not analyze the separate chat package before its own `pub get` has run.

If a copied or moved app reports a CMake cache/source path mismatch, run `flutter clean` and `flutter pub get` in that app, then rebuild. Do not copy `build/` or generated `windows/flutter/ephemeral/` between samples.

## Archive review

At the root, run:

```bash
dart pub publish --dry-run
```

Review the listed files and all validation output. The archive must contain the library, public README/changelog/license, integration skill, tests, the main runnable `example/` reader, and the chat sample in `examples/a2ui_flutter_chat/`, including its upstream Apache 2.0 notices. Historical images, internal handover/design/release notes, repository tools, build output, caches, local IDE files, and credentials are excluded. The package's PolyForm Perimeter license is unchanged.

Pub warns about the plural `examples/` directory because its convention recognizes `example/` as the primary sample. Keep both samples in the archive at their current paths; this layout warning does not justify excluding the chat sample.

The old 0.1.x screenshots remain excluded. Current reader images live in `doc/media/` and are included in the package's `screenshots` metadata. The README uses absolute Pages URLs for the images and a linked video preview, so it also works on pub.dev. The narrated MP4 and its playback page are deployed to Pages but excluded from the package archive.

A dirty-tree warning is expected while preparing changes. Review and commit the intended release, verify the archive again from that clean revision, and resolve version warnings before publishing. Review any remaining warning individually; the intentional plural `examples/` layout warning is documented above. Actual publishing, pushing a tag, and creating a hosted release are separate actions.

## Validation record: 2026-12-05 (0.3.2 preparation)

- Resolved `a2ui_core` 0.10.0 and `a2ui_flutter` 0.6.0 in the package and reader; the chat also resolved `a2ui_agent` 0.6.0. All three passed static analysis and formatting checks. The integration skill passed validation.
- All 14 package, 59 reader, and 8 chat tests passed. A new reader regression test covers a component using v1.0 `@catalogId` with a different default catalog on its surface.
- Reader and chat JavaScript web release builds passed; the reader Windows release build passed. Both web builds warned about the existing CupertinoIcons font and a `video_player_web` WebAssembly dry-run lint. WebAssembly support is not claimed.
- The first archive dry run showed the expected dirty-tree and plural `examples/` layout warnings. An unrelated local empty `output/` directory was also listed, so both ignore files now exclude it. Repeat the dry run from the clean release commit before publishing.

## Publication record: 2026-12-05 (0.3.2)

- Published `genui_customizer` **0.3.2** to pub.dev from source commit `d49e8e307d48a24c31d508cd4153a7e1acf603fb`. The public package API confirms `a2ui_core: ^0.10.0` and `a2ui_flutter: ^0.6.0`.
- The [CI matrix](https://github.com/Laszlo11-dev/genui_customizer/actions/runs/47494364274) and [Pages deployment](https://github.com/Laszlo11-dev/genui_customizer/actions/runs/47494364328) succeeded. The deployed `revision.txt` matches the source commit, and the demo page returned HTTP 200.
- Pushed the `v0.3.2` tag and published the [GitHub Release](https://github.com/Laszlo11-dev/genui_customizer/releases/tag/v0.3.2). The clean-tree archive check listed only the documented plural `examples/` warning; publication used `--force` to accept that layout warning.
- A browser interaction check of the deployed reader was unavailable because the local Windows browser-control process could not start. The automated reader tests cover Touch editing and persistence, but they do not establish that the deployed UI was manually exercised.

## Reader deployment and manual check

The Pages workflow builds `example/` with `/genui_customizer/` as the base path and no Gemini key. It runs reader formatting, analysis, and tests before building. A push affecting its configured paths on `main`, or manual workflow dispatch, can deploy the demo; committing locally does not deploy it. The package and both samples are also checked by the separate CI matrix.

Before announcing a deployed demo, verify its actual deployed revision and exercise Settings → Demo feed, the one-minute tour, original article links, Remote/Local selection, a Touch edit/save/reload, and the narrow layout. The bundled feed is a fixed snapshot; publisher images and links need network access. Live feed access is subject to CORS in browsers. Do not describe local demo roles as authenticated or synchronized accounts.

Ask AI is optional. The reader has its own HTTP client and the chat uses a separate streaming client. Mocked tests establish retry/failure behavior, not live model availability. Verify live generation separately if advertising it. A compiled API key is visible to the app's recipient; the sample supplies no public server-side AI proxy.

## Validation record: 2026-11-17 (0.3.1 preparation)

- Flutter 3.47.9 and Dart 3.13.7: formatting passed for all 41 Dart files across the package and both samples. Static analysis passed for the package, reader, and chat sample.
- All 14 package, 58 reader, and 8 chat tests passed. The integration skill validator passed.
- Reader web and Windows release builds passed. The chat web release build passed. Both web builds reported the existing CupertinoIcons font warning.
- The 0.3.1 archive includes four current screenshots, the new demo poster, both samples, and the integration skill. It excludes the MP4 and player HTML. The dry run reported the existing plural `examples/` directory warning; commit the release changes and repeat it from the clean tree before publishing.

## Publication record: 2026-11-17 (0.3.1)

- Published `genui_customizer` **0.3.1** to pub.dev from source commit `3a385a6`. The server confirmed the upload; public indexing may take up to 10 minutes.
- The only package validation warning was the documented plural `examples/` directory layout. Both runnable samples are present in the archive.

## Validation record: 2026-11-16 (0.3.0 preparation)

- Reader: all 57 tests passed, including nested triple-click selection, configuration storage, feed parsing, AI response handling, rendering, and the guided tour.
- Reader web release build with the Pages base path succeeded. The WebAssembly dry run also succeeded; the shipped build remains JavaScript. The missing CupertinoIcons font warning remains; all icon glyphs have not been certified.
- Reader Windows release build succeeded.
- Package tests: all 14 passed. Chat tests: all 8 passed.
- Package and reader analysis passed. Formatting passed for all 41 Dart files across the package and both samples; the integration skill validator passed and local Markdown links resolved.
- The chat JavaScript web release build also succeeded, with the same dependency WebAssembly and CupertinoIcons warnings as the reader.
- The 0.3.0 archive includes all three current screenshots and both samples, and excludes the MP4 and its HTML player. Its compressed size is approximately 940 KB. The plural `examples/` layout warning is retained deliberately to preserve both documented sample paths; it is not a missing primary example. Commit reviewed changes and rerun the archive validation from that clean revision before publishing.

## Publication record: 2026-11-16

- Published `genui_customizer` **0.3.0** to pub.dev; the package API and version page confirm the release and all three screenshot entries.
- Release source: `08a3e0195e181d50aef56ddcab7711f0e7cd7c88`. The [complete CI matrix](https://github.com/Laszlo11-dev/genui_customizer/actions/runs/43951519011) passed for the package, reader, and chat sample. The package also passed analysis and all 14 tests from a fresh source copy with newly resolved dependencies.
- The [Pages deployment](https://github.com/Laszlo11-dev/genui_customizer/actions/runs/43950752577) succeeded at `cfb87b7f41b5ac0d05ff60a51675df9b67efb20a`; the following commit changes only CI and this internal guide. The deployed `revision.txt` confirms that source revision.
- Verified the live reader's narrow layout, guided demo, profile changes, context restoration on close, and Touch Studio opening. All three hosted PNGs and the MP4 return HTTP 200 with their expected media types.
- The hosted HTML player loads the narrated MP4 without a media error and reports 60 seconds at 1440 × 1080. The published README renders all three screenshots through pub.dev's image proxy and links to the Pages player.
- The only retained publishing warning is the documented plural `examples/` layout; the archive contains both runnable samples. Live Gemini generation and every external publisher's feed/image/link availability were not certified by this release.
