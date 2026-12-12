# Inha App — Agent Instructions

Offline-first Flutter client (`inhahub`) for Inha University in Tashkent (`eClass`, `INS`, `EduPage`) targeting Android (with native Kotlin home-screen widgets and `WorkManager` background sync) and sideloaded unsigned iOS.

## Reference Docs (Read on Demand)

Load only the reference file matching your task:

- **SQLite, `AppState`, Android Kotlin, widgets, MethodChannels, or platform parity** → read [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)
- **`eClass`, `INS`, `EduPage`, `AI Review` services, redirects, or parser fixtures** → read [docs/PORTALS.md](docs/PORTALS.md)
- **UI screens, Material You theming, `RU`/`EN` strings, tests, or screenshots** → read [docs/UI_AND_TESTING.md](docs/UI_AND_TESTING.md)
- **Version bumps, `UpdateService`, `shorebird.yaml`, or `.github/workflows/`** → read [docs/UPDATES.md](docs/UPDATES.md)
- **Contributor workflow and PR checklist** → read [CONTRIBUTING.md](CONTRIBUTING.md)

## Non-Negotiable Invariants

1. **Privacy & Public Repo**: This repository is public. Use only anonymized or synthetic data in fixtures, tests, and logs; keep real student IDs, passwords, cookies, personal HTML/XML dumps, `*.db`/`-wal`/`-shm`, `android/key.properties`, and `*.jks`/`*.keystore` out of the repo.
2. **In-App APK Updates & Shorebird OTA**: Full native Android releases use `REQUEST_INSTALL_PACKAGES` + `FileProvider` (`@xml/update_file_paths`) to download the GitHub Release APK into the private `updates/` cache, launch the system package installer, and automatically delete cached APKs immediately after `MY_PACKAGE_REPLACED` (`UpdateCleanupReceiver`) or on startup. Keep Dart and asset-only fixes on Shorebird OTA.
3. **Release & CI Guard**: Keep git tags (`v*`, `v*-patch.*`) and `git push` gated on explicit user approval because tags trigger CI releases and Shorebird patches. When a change touches native code (`android/`, `ios/`, native plugins, `AndroidManifest.xml`, or Flutter SDK), explicitly inform the user that it requires a full native release rather than a Shorebird OTA patch. Include `[skip ci]` in the Conventional Commit subject for docs-only commits.
4. **Shared SQLite Contract**: `inha_app.db` (schema v5 in `lib/data/app_database.dart`) is read directly by native Kotlin (`WidgetDbHelper.kt`, `EclassSyncWorker.kt`). Update Kotlin queries in lockstep whenever tables, columns, or `settings` keys change.
5. **Material You First**: Derive UI colors from `Theme.of(context).colorScheme` (`DynamicColorBuilder` harmonized + `AppTheme` light/dark), reuse primitives from `lib/ui/widgets/expressive_widgets.dart` and `lib/ui/widgets/expressive_sheets.dart`, and preserve Android Material You widget palettes (`values-v31` / `values-night-v31`).
6. **Bilingual Copy (`RU` / `EN`) & Version Sync**: Add every user-facing string in both languages in `lib/l10n/strings.dart` (`class S`), including Russian plural rules (`mod10`/`mod100`) for counts. Keep `pubspec.yaml` version and `UpdateService.currentVersion` (`lib/services/update_service.dart`) synchronized on native releases.

## Verification & Done Bar

Run these checks after your final edit and report exact results:

- **Repo static analysis**: `flutter analyze --no-pub --no-fatal-infos` must exit with 0 errors and 0 warnings.
- **Touched-file lint strictness**: `flutter analyze --no-pub <touched files>` must introduce 0 new `info` diagnostics.
- **Test suite**: `flutter test --no-pub` must pass completely.
- **Bugfix regression tests**: Any fix to parsers, database queries/migrations, notifications, or business logic requires a targeted regression test with synthetic/anonymized fixtures.
- **UI verification**: Verify UI changes against both Light and Dark themes (with `ColorScheme` / Dynamic Color tokens) and both `RU` and `EN` strings.
- **Native Android verification**: When editing `android/`, verify Kotlin/Gradle compilation (e.g., `flutter build apk --debug`).
- **Docs sync**: Update the relevant file in `docs/` whenever you change a documented contract (SQLite schema, MethodChannel, portal endpoint/fallback, Material You token/widget pattern, or release pipeline).
