# Inha App Two-Tier Update System

This project uses a two-tier update delivery pipeline for Android:

1. **Shorebird OTA Code Push (`shorebird_code_push`)** — instant delivery of bug fixes, parser updates (`eClass`, `INS`, `EduPage`), UI tweaks, and translations **without downloading an APK**. Patches are fetched in the background on startup or update checks, after which the user sees a **"Quick Update Ready → Restart"** banner.
2. **Built-In In-App APK Installer** — used for infrequent native releases (changes to Kotlin widgets, `AndroidManifest.xml`, native plugins, or the Flutter SDK version). The app downloads the `.apk` from GitHub Releases directly into its private cache (`cache/updates/`, keeping Downloads clean), removes stale cached APKs, and launches Android's system installer on top of the app. When returning from Android's *"Install unknown apps"* permission screen, installation resumes automatically.

---

## One-Time Shorebird Setup

1. Install the Shorebird CLI locally (https://docs.shorebird.dev):
   - Windows PowerShell: `iwr -useb 'https://raw.githubusercontent.com/shorebirdtech/install/main/install.ps1' | iex`
   - macOS/Linux: `curl --proto '=https' --tlsv1.2 https://raw.githubusercontent.com/shorebirdtech/install/main/install.sh -sSf | sh`
2. Sign in and register the app:
   ```bash
   shorebird login
   shorebird init --force
   ```
   Ensure the root `shorebird.yaml` contains `auto_update: false` and your real `app_id` (not `REPLACE_WITH_SHOREBIRD_APP_ID`), then commit `shorebird.yaml`.
3. Create a Service Account API key for GitHub Actions:
   - Open [Shorebird Console](https://console.shorebird.dev) → **Settings** → **Service accounts**.
   - Click **Create service account** (for example, `GitHub Actions` with the **Developer** role).
   - Inside the service account, click **Create key** and copy the generated `api_key` (shown once).
   - Add it to the GitHub repository secrets (**Settings → Secrets and variables → Actions**) under the name `SHOREBIRD_TOKEN`.

---

## How to Ship Updates

### 1. Small & Medium Fixes (Dart/Assets Only) — No APK Needed
Once users have installed at least one base APK built with `shorebird release`:
- Either trigger the **Shorebird OTA Patch (Android)** workflow manually in GitHub Actions (`release_version: latest`, `track: stable`).
- Or push a patch tag such as `v1.2.12-patch.1`:
  ```bash
  git tag v1.2.12-patch.1
  git push origin v1.2.12-patch.1
  ```
Users receive the patch automatically without re-downloading an `.apk`.

### 2. Full Native Release (APK + GitHub Release)
Whenever Kotlin files, `AndroidManifest.xml`, native dependencies, or the Flutter version change:
1. Bump the version in `pubspec.yaml` and `UpdateService.currentVersion` in `lib/services/update_service.dart`.
2. Create and push a release tag `vX.Y.Z`:
   ```bash
   git tag v1.2.12
   git push origin v1.2.12
   ```
3. The `Build & Release Android APK & iOS IPA` workflow automatically runs `shorebird release android --artifact=apk` when `SHOREBIRD_TOKEN` and `app_id` in `shorebird.yaml` are configured (otherwise it falls back to standard `flutter build apk`).
4. Note: CI keeps `--build-number=$((100 + GITHUB_RUN_NUMBER))` to prevent `INSTALL_FAILED_VERSION_DOWNGRADE` conflicts for users updating from earlier releases.

---

## Google Play Protect & Google Play Notes

- Installing APKs from app cache without using Downloads requires `REQUEST_INSTALL_PACKAGES` and `UpdateFileProvider` in `android/app/src/main/AndroidManifest.xml`.
- On modern Android devices, Google Play Protect may display a standard unknown-developer prompt on the first sideloaded APK install from Telegram/GitHub. If publishing directly to **Google Play**, `REQUEST_INSTALL_PACKAGES` must be removed (or isolated into a separate flavor), because Google Play handles native updates while Shorebird OTA handles quick patches.
