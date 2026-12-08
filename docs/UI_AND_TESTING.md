# UI, Material You, Localization & Verification

## 1. Material You & Material 3 Expressive

This project follows **Material You (Material 3 Expressive)** strictly across Flutter screens and Android home widgets.

### Dynamic Color & Theme Tokens (`lib/main.dart`, `lib/ui/theme/app_theme.dart`)
- **Dynamic Color**: `lib/main.dart` wraps `MaterialApp` in `DynamicColorBuilder`. When `app.settings.dynamicColor` is enabled and OS palettes are available, `lightDynamic.harmonized()` and `darkDynamic.harmonized()` are passed to `AppTheme.buildTheme(cs)`.
- **Fallback Schemes**: `AppTheme.lightColorScheme` and `AppTheme.darkColorScheme` (`seedBlue = Color(0xFF1D4ED8)`), typography family `PlusJakartaSans` with `Roboto` fallback.
- **Token Discipline**: Pull all colors and text styles from `Theme.of(context).colorScheme` (`surface`, `surfaceContainerLowest`..`surfaceContainerHighest`, `primaryContainer`, `onPrimaryContainer`, `secondaryContainer`, `tertiaryContainer`, `errorContainer`, `outline`, `outlineVariant`) and `Theme.of(context).textTheme`. Avoid hardcoded `Color(0x...)`, `Colors.white`, or `Colors.black` literals in screens and widgets so Dynamic Color and Light/Dark themes remain consistent and legible.

### Expressive Primitives (`lib/ui/widgets/`)
Reuse existing Material 3 Expressive components instead of building bespoke wrappers:
- `lib/ui/widgets/expressive_widgets.dart`: `ExpressiveCard`, `SquircleIcon`, `ExpressivePill`, `ExpressiveSegmentedControl`, `ExpressiveAppBar`, `CircleActionButton`, `HeroGradientCard`, `InitialsAvatar`, `InhaEmblem`.
- `lib/ui/widgets/expressive_sheets.dart`: bottom-sheet and dialog patterns (update sheets, notification diagnostics, INS password prompt).
- `lib/ui/widgets/app_haptics.dart`: `AppHaptics` (`selection`, `light`, `medium`, `heavy`), gated by `AppHaptics.enabled`.

### Android Home-Screen Widget Material You Palettes
- Maintain dynamic color tokens across `android/app/src/main/res/`:
  - `values/colors.xml` & `values-night/colors.xml` (Android < 12 fallback)
  - `values-v31/colors.xml` & `values-night-v31/colors.xml` (Android 12+ Material You `system_accent*` / `system_neutral*` palettes)
  - `drawable-v31/widget_bg_card.xml`, `widget_bg_hero.xml`, `widget_bg_row.xml`, `widget_bg_row_active.xml`
- Keep `lib/ui/screens/widget_gallery_screen.dart` previews consistent in both light and dark modes.

---

## 2. Bilingual Localization (`lib/l10n/strings.dart`)

- Copy is managed in a hand-rolled `class S` (`S(lang)`, supporting `'ru'` and `'en'`). Keep this pattern unless an explicit migration to `gen-l10n`/ARB is requested.
- Add every new label, error, tooltip, and sheet title in **both** Russian and English.
- For numeric counts, implement full Russian pluralization (`mod10`/`mod100`, matching `tasksDueCount`).
- `S.appVersion` reads `UpdateService.currentVersion` — keep `lib/services/update_service.dart` and `pubspec.yaml` in sync on native releases.

---

## 3. Accessibility & Interaction

- `AppTheme.buildTheme` sets `materialTapTargetSize: MaterialTapTargetSize.padded` globally; keep interactive controls at `>= 48dp` tap targets.
- Provide `Semantics` labels or `tooltip`s on icon-only controls (`CircleActionButton`, app bar actions, timetable editor actions).
- Check contrast in both Light and Dark themes (and with Dynamic Color enabled).
- Gate tactile feedback through `AppHaptics` so user preferences are respected.

---

## 4. Verification & Testing

### Required Commands
- **Repo-wide static analysis (CI parity)**:
  ```bash
  flutter analyze --no-pub --no-fatal-infos
  ```
  Must exit with 0 errors and 0 warnings.
- **Touched-file strict check (0 new `info`s)**:
  ```bash
  flutter analyze --no-pub <file1> <file2> ...
  ```
- **Test suite**:
  ```bash
  flutter test --no-pub
  ```
- **Native Android check** (when `android/` changes):
  ```bash
  flutter build apk --debug
  ```

### Existing Test Coverage (`test/`)
- `eclass_sync_resilience_test.dart` — sync resilience and transient error handling
- `current_semester_assignments_test.dart` — current-semester assignment filtering
- `timetable_customization_test.dart` — unit, widget, and accessibility tests for schedule customization
- `notification_diff_test.dart` — notification diffing logic
- `document_scanner_service_test.dart` — scanner output and naming
- `assignment_attachment_picker_test.dart` — attachment picking flow
- `update_service_test.dart` — version comparison and OTA/release update logic
- `widget_test.dart` — core widget smoke tests

### Synthetic Screenshots (`tool/generate_screenshots_test.dart`)
- Uses `_DemoAppState` with synthetic student `U2310042` and fake courses/grades/timetable to render `docs/screenshots/*.png`. Never replace synthetic demo state with real user data.
