<div align="center">

<img src="docs/screenshots/app_icon.png" alt="Inha App Icon" width="104" />

# Inha App

**Native mobile client for Inha University in Tashkent (IUT) students**  
`eClass` · `INS Portal` · `EduPage` · `Material 3 Expressive` · `Offline-First`

[![Version](https://img.shields.io/badge/version-1.3.0-1D4ED8?style=for-the-badge)](https://github.com/crewles/inha-app/releases)
[![Flutter](https://img.shields.io/badge/Flutter-3.x-02569B?style=for-the-badge&logo=flutter&logoColor=white)](https://flutter.dev)
[![Android](https://img.shields.io/badge/Android-7.0%2B%20(arm64)-3DDC84?style=for-the-badge&logo=android&logoColor=white)](https://github.com/crewles/inha-app/releases/latest)
[![iOS](https://img.shields.io/badge/iOS-15.5%2B%20(IPA)-000000?style=for-the-badge&logo=apple&logoColor=white)](https://github.com/crewles/inha-app/releases/latest)
[![License: Personal Use Only](https://img.shields.io/badge/License-Personal%20Use%20Only-0F172A?style=for-the-badge)](LICENSE)

[Overview](#overview) · [Screenshots](#screenshots) · [Features](#features) · [Installation](#installation) · [Build from Source](#build-from-source) · [Architecture](#architecture)

</div>

---

## Overview

**Inha App** brings the core **Inha University in Tashkent** student portals together in a fast Android and iOS app styled with **Material 3 Expressive**. Data is cached locally in **SQLite** for instant offline access, and all university connections go directly from your device with no third-party backend or proxy.

| Module | Source | Highlights |
| :--- | :--- | :--- |
| **eClass** | `eclass.inha.ac.kr` | Courses, assignments, file submissions, grades, attendance, syllabi |
| **INS Portal** | `ins.inha.uz` | Cumulative GPA (`4.50`), credits, semester transcript, GPA calculator |
| **Timetable** | `iut.edupage.org` | Group schedule, next class countdown (`UTC+5`), jump to course details |
| **On-Device Tools** | Local storage | PDF document scanner, drafts hub, AI homework check, 4-digit PIN lock, 4 Android widgets |

---

## Screenshots

> All screenshots are captured directly from the live Flutter UI using synthetic test data.

| Courses (`eClass`) | Assignments & Deadlines | Assignment Detail & AI Check |
| :---: | :---: | :---: |
| <img src="docs/screenshots/courses.png" width="240" alt="Courses Screen" /> | <img src="docs/screenshots/assignments.png" width="240" alt="Assignments Screen" /> | <img src="docs/screenshots/assignment_detail.png" width="240" alt="Assignment Detail Screen" /> |

| Timetable (`EduPage`) | `INS Portal` & Transcript | GPA Calculator (`4.5` scale) |
| :---: | :---: | :---: |
| <img src="docs/screenshots/timetable.png" width="240" alt="Timetable Screen" /> | <img src="docs/screenshots/ins_portal.png" width="240" alt="INS Portal Screen" /> | <img src="docs/screenshots/gpa_calculator.png" width="240" alt="GPA Calculator Screen" /> |

| Course Grades & Weights | Android Home Widgets | Settings |
| :---: | :---: | :---: |
| <img src="docs/screenshots/course_grades.png" width="240" alt="Course Grades Screen" /> | <img src="docs/screenshots/widgets.png" width="240" alt="Widget Gallery Screen" /> | <img src="docs/screenshots/settings.png" width="240" alt="Settings Screen" /> |

---

## Features

### `eClass` — Courses, Assignments & Syllabi
- **Courses & Materials**: One-tap lecture and attachment downloads with offline caching, attendance logs (`local/ubattendance`), and detailed grade tables.
- **Smart Assignment List**: Filter by *Pending / Submitted / Graded*, sort by urgency, hide irrelevant deadlines, and track overall completion pace.
- **Mobile Submissions**: Submit files directly to eClass from device storage, recent document scans, local drafts, or eClass private files.
- **In-App Syllabus Viewer**: Browse course metadata, weekly plans, and grading weight breakdowns (*Midterm*, *Final*, *Assignments*, *Attendance*) cached offline.

### Document Scanner, Drafts & AI Homework Check
- **PDF Document Scanner (Google ML Kit)**: Digitize handwritten notes or problem sets with automatic naming as `course_assignment_user.pdf`.
- **Unified Drafts Hub**: Manage local drafts, scanned PDFs, and eClass private files in one place.
- **Pre-Submission AI Check (BYOK)**: Optionally verify your work against assignment requirements using your own API key (**Google Gemini**, **OpenAI**, **OpenRouter**, **Groq**, or a custom OpenAI-compatible endpoint) across *Requirements*, *Bugs & Edge Cases*, and *Strict Grader* modes.

### `INS Portal` & `4.5` GPA Calculator
- **Direct INS Sync**: Seamless sign-in using your eClass password (or an optional INS password override) with `EUC-KR` XML parsing and HTML fallback.
- **Academic Transcript**: View cumulative GPA, earned credits, academic year, rank, and term-by-term course history.
- **Grade & GPA Simulator**: Adjust syllabus weight sliders and forecast semester and cumulative GPA on the official Inha scale (`A+ = 4.5` … `F = 0.0`).

### Timetable (`EduPage`)
- **Group Search & Auto-Detect**: Fast group lookup, weekday schedule view, and a live **Next Class** card (time, room, and countdown in `UTC+5`) shown on both the Courses and Timetable screens.
- **Cross-Portal Navigation**: Jump straight from a timetable entry or transcript row into the matching `eClass` course.

### Android Home Screen Widgets
Four native Material You widgets backed directly by the local `SQLite` database, automatically synced with the app's theme (`System / Light / Dark`), with a live preview gallery and one-tap home screen pinning:
- **Next Lecture Glance** (`4×2`) — upcoming class, time slot, and room.
- **Today's Schedule** (`4×3`) — scrollable list of all classes for your group today.
- **Deadlines & Assignments** (`4×2`) — scrollable list of pending tasks with color-coded urgency.
- **INS Academic Summary** (`2×2`) — cumulative GPA, credits, and standing.

### Notifications, Security & Updates
- **Customizable Alerts**: Reminders for upcoming classes (`5–60` min before), assignment deadlines (`24h` and `2h`), new assignments, grades, and attendance updates.
- **Background Sync & Diagnostics**: Native Android `WorkManager` (`1h / 2h / 4h`) with per-source toggles, live last-run status, Exact Alarms (`Android 14+`) and Battery Optimization health checks, and a guided first-launch battery prompt for reliable delivery.
- **App Lock PIN**: Optional 4-digit PIN protection using salted iterated `SHA-256` hashing, brute-force lockout, configurable auto-lock timeouts (*Immediately / 1 min / 5 min / Cold start*), and Forgot PIN reset.
- **Fail-Fast Offline Mode**: Instant launch from SQLite cache with a clear status banner and retry action when offline.
- **Appearance & Two-Tier Updates**: **Dynamic Color** (Material You), Light/Dark themes, `EN / RU` localization, configurable haptics, local diagnostic logs, **Shorebird OTA** instant patches, and an in-app **GitHub Releases APK** downloader & installer with automatic post-install cleanup.

---

## Installation

### Android (`.apk`)
Download the latest `arm64-v8a` APK from [**GitHub Releases**](https://github.com/crewles/inha-app/releases/latest).

### iOS (`15.5+`, `.ipa`)
The app is not on the App Store, so an unsigned **`inha-app-v...-ios-unsigned.ipa`** is published on [**GitHub Releases**](https://github.com/crewles/inha-app/releases/latest). You can sideload it for free using a regular Apple ID without jailbreaking.

<details>
<summary><b>Option 1 — Via PC / Mac (Sideloadly)</b> — simplest setup (Windows / macOS)</summary>

1. Download the latest `inha-app-v...-ios-unsigned.ipa` from [GitHub Releases](https://github.com/crewles/inha-app/releases/latest).
2. Install [Sideloadly](https://sideloadly.io/) (on Windows, also install iTunes and iCloud directly from Apple, not the Microsoft Store).
3. Connect your iPhone via USB and tap **Trust**.
4. Open Sideloadly, drop the `.ipa`, enter your **Apple ID**, and click **Start**.
5. On your iPhone, trust the developer certificate:
   - **Settings → General → VPN & Device Management** → select your Apple ID → **Trust**.
   - **Settings → Privacy & Security → Developer Mode** → toggle on *(iOS 16+ may require a reboot)*.

> Free Apple ID signatures expire every **7 days** — re-sign via USB or Wi-Fi refresh in Sideloadly; all cached data stays intact.

</details>

<details>
<summary><b>Option 2 — On-device refresh (SideStore / AltStore)</b></summary>

1. Download the `.ipa` in Safari on your iPhone.
2. Open it in **SideStore** or **AltStore** and tap **Install**.
3. SideStore refreshes the 7-day signature over Wi-Fi directly on the phone.

</details>

<details>
<summary><b>Option 3 — Permanent install (TrollStore, iOS 14.0 – 17.0)</b></summary>

1. Download the `.ipa` in Safari on a **TrollStore**-enabled device.
2. Tap **Share → TrollStore** to install permanently without 7-day re-signing.

</details>

<details>
<summary><b>iOS Feature Parity & Differences</b></summary>

- **Fully supported:** eClass (courses, assignments, file submissions, private files, scanner, grades, attendance, syllabi), INS Portal + GPA Calculator 4.5, EduPage timetable, 4-digit PIN lock, local reminders, AI homework check, themes, and diagnostics.
- **Differences from Android:** No home screen widgets, no background `WorkManager` polling (sync runs when opening the app), and no Shorebird OTA or direct APK install (the in-app updater opens the GitHub Release page to download the latest `.ipa`).

</details>

---

## Security & Permissions

All network traffic goes directly from your phone to official university portals (`eclass.inha.ac.kr`, `ins.inha.uz`, `iut.edupage.org`) with zero developer servers, zero analytics, and zero ads. Cloud/ADB backups (`allowBackup="false"`) and iOS file sharing are disabled so local credentials never leave the device sandbox.

| Capability / Permission | Why it is needed |
| :--- | :--- |
| `REQUEST_INSTALL_PACKAGES` | Optional in-app installer for GitHub Releases APKs (`github.com` / `*.githubusercontent.com` only); cached APKs are auto-deleted after install. |
| `SCHEDULE_EXACT_ALARM` & `RECEIVE_BOOT_COMPLETED` | Fires class/deadline notifications on time and restores scheduled reminders after device reboot. |
| `ins.inha.uz` HTTP fallback | Connects over `https://ins.inha.uz` first and falls back to `http://ins.inha.uz` only if HTTPS fails; TLS override is restricted strictly to `ins.inha.uz`. |
| Shorebird OTA (`api.shorebird.dev`) | Delivers Dart/UI hotfixes without re-downloading an APK; patches are built publicly via [shorebird-patch.yml](.github/workflows/shorebird-patch.yml) on `v*-patch.*` tags. |
| AI Check (BYOK) & ML Kit Scanner | AI Check runs only when you press it with your own API key; document edge detection runs on-device via Google Play Services ML Kit. |

### Verifying Release Artifacts

Every release publishes `SHA256SUMS.txt` and GitHub build provenance attestations generated directly from CI:

```bash
sha256sum -c SHA256SUMS.txt
gh attestation verify inha-app-vX.Y.Z-arm64.apk --repo crewles/inha-app
```

---

## Build from Source

Prerequisites: **Flutter** (`stable`, Dart `^3.5.0`), **JDK 17+**, **Android SDK** (`compileSdk 36`, `minSdk 24`). For iOS builds: **macOS + Xcode** (iOS `15.5+`).

```bash
# 1. Install dependencies
flutter pub get

# 2. Run tests and static analysis
flutter test
flutter analyze

# 3. Build release APK (arm64-v8a)
flutter build apk --release --target-platform android-arm64
```

The built APK will be located at `build/app/outputs/flutter-apk/app-release.apk`.

---

## Architecture

```text
inha-app/
├── android/app/src/main/
│   ├── kotlin/uz/inha/inhahub/   # Home widgets (scrollable lists), WorkManager sync, APK installer & cleanup
│   └── res/                      # Widget layouts, adaptive icon, Material You palettes
├── docs/screenshots/             # UI screenshots and app icon for README
├── lib/
│   ├── data/                     # Local SQLite database (AppDatabase v5)
│   ├── l10n/                     # Bilingual localization (EN / RU)
│   ├── models/                   # Course, Assignment, INS, Timetable, AI, Syllabus models
│   ├── services/                 # eClass, INS, EduPage, AI review, scanner, PIN lock, updates, notifications
│   ├── state/                    # AppState & sync orchestration
│   └── ui/
│       ├── screens/              # Material 3 Expressive screens
│       ├── theme/                # Color schemes, typography & theme builder
│       └── widgets/              # Cards, bottom sheets, file pickers & haptics
├── test/                         # Unit & widget tests (parsers, scanner, PIN lock, updater, diffs, UI & a11y)
└── tool/                         # Synthetic-data UI screenshot generator
```

---

## Contributing & License

- Bug reports, feature requests, and Pull Requests are welcome — see [CONTRIBUTING.md](CONTRIBUTING.md) for setup and checklist details.
- Technical references & agent guidelines: [AGENTS.md](AGENTS.md) · [Architecture](docs/ARCHITECTURE.md) · [Portals & Services](docs/PORTALS.md) · [UI & Testing](docs/UI_AND_TESTING.md) · [Updates](docs/UPDATES.md).
- **License:** All Rights Reserved — free for personal, non-commercial use only. Redistribution, commercial use, rebranding, or distribution on behalf of any university or organization without prior written permission is prohibited — see [LICENSE](LICENSE) for full terms.
- **Disclaimer:** Inha App is an independent, unofficial student-built client and is not affiliated with or endorsed by Inha University in Tashkent (IUT).
