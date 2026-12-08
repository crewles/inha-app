# Contributing to Inha App

Thank you for your interest in contributing to **Inha App**! Bug reports, feature ideas, and pull requests from students and developers are welcome.

## How You Can Help
- **Report a bug** — open an Issue with steps to reproduce, the app version (see Settings), device model, and an anonymized error log if available.
- **Suggest an improvement** — describe the use case and expected behavior of the screen, parser, or widget.
- **Submit a Pull Request** — fork the repository, make your changes on a separate branch, and open a PR targeting `main`.

## Local Setup

Requirements:
- **Flutter** (`stable` channel, Dart SDK `^3.5.0`)
- **JDK 21** and **Android SDK** (`compileSdk 36`, `minSdk 24`)

Common commands:
```bash
flutter pub get
flutter test
flutter analyze
flutter build apk --debug
```

## Project Structure
- `lib/models/` — domain models (`Course`, `Assignment`, `ScheduleEntry`, `InsData`, etc.)
- `lib/services/` — clients and parsers for `eClass`, `INS`, `EduPage Timetable`, notifications, GPA calculator, and auto-updates
- `lib/data/` — local SQLite storage (`AppDatabase`)
- `lib/state/` — application state management (`AppState`)
- `lib/l10n/strings.dart` — Russian and English localization (`RU` / `EN`)
- `lib/ui/` — screens, Material 3 themes, cards, bottom sheets, and haptic feedback
- `android/app/src/main/kotlin/uz/inha/inhahub/` — native Android code (home-screen widgets, WorkManager, APK installer)
- `test/` — unit and widget tests

## Technical Documentation
- [AGENTS.md](AGENTS.md) — AI coding-agent instructions, invariants, and verification bar
- [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) — `AppState`, SQLite schema (`v5`), Kotlin widget/worker bridge, and Android/iOS parity
- [docs/PORTALS.md](docs/PORTALS.md) — `eClass`, `INS`, `EduPage`, `AI Review`, redirects, and parser contracts
- [docs/UI_AND_TESTING.md](docs/UI_AND_TESTING.md) — Material You theming, `RU`/`EN` localization, and test checks
- [docs/UPDATES.md](docs/UPDATES.md) — Shorebird OTA patches and GitHub Releases pipeline

## Security & Privacy
Under no circumstances should you **commit** or attach to public Issues/PRs:
- real student IDs, passwords, session cookies, or tokens;
- personal HTML/XML dumps from `eClass` or `INS` containing student grades or full names;
- local SQLite databases (`*.db`, `-wal`, `-shm`);
- signing keys or configs (`android/key.properties`, `*.jks`, `*.keystore`).

Use only anonymized or synthetic HTML fixtures for parser tests.

## Pull Request Checklist
1. `flutter test` and `flutter analyze` pass with zero errors.
2. All new UI copy is added for both languages (`RU` and `EN`) in `lib/l10n/strings.dart`.
3. UI changes are verified in both light and dark themes (`Material 3`).
4. Commit messages follow Conventional Commits (for example, `feat(ui): ...`, `fix(parser): ...`, `docs: ...`).
5. For documentation-only edits that do not require rebuilding a release, include `[skip ci]` in the commit title.

## License & Contributions
This project is licensed under **All Rights Reserved (Personal Use Only)** — see [LICENSE](LICENSE). Forking and modifying the repository is permitted solely for personal non-commercial use or for submitting Pull Requests back to this repository. By opening a Pull Request, you agree that your contribution may be used, distributed, and relicensed by the copyright holder as part of Inha App under [LICENSE](LICENSE).
