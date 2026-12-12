# Architecture & Native Android Bridge

## 1. Runtime & State Flow

- **Entrypoint (`lib/main.dart`)**:
  - Registers `FlutterError.onError` and `PlatformDispatcher.instance.onError` to forward crashes to `AppLogger.instance.recordCrash(...)`.
  - Mounts `ChangeNotifierProvider<AppState>(create: (_) => AppState()..init())` at the root.
  - Wraps `MaterialApp` in `DynamicColorBuilder` so `AppState` theme settings and Material You dynamic palettes rebuild the whole app reactively.
  - Observes `WidgetsBindingObserver` lifecycle transitions and mounts `PinLockScreen.unlock()` as a root `MaterialApp.builder` overlay whenever `isLoggedIn && isAppLocked` is true.
- **State Orchestrator (`lib/state/app_state.dart`)**:
  - Boots offline-first from `AppDatabase.instance` (`inha_app.db`), then runs background/foreground syncs against `EclassService`, `InsService`, `TimetableService`, `UpdateService`, `AiReviewService`, and `NotificationService`.
  - Guards overlapping work with explicit in-flight flags/futures (`_assignmentsSyncInFlight`, `_privateFilesSyncInFlight`, `_autoDetectInFlight`, `_otaCheckFuture`).
  - Exposes `AppState.navigatorKey` (`GlobalKey<NavigatorState>`) for notification-tap navigation (queuing notification payloads while locked until PIN unlock succeeds).
- **App Lock PIN (`lib/services/pin_lock_service.dart`)**:
  - Pure-Dart 4-digit PIN lock using salted iterated SHA-256 stored in `settings` (`pin_hash`, `pin_auto_lock`, `pin_failed_attempts`, `pin_locked_until_ms`).
  - Cleared on logout (`clearAllData`), preserved across offline cache wipes (`clearCacheOnly`), and suppressed around external OS pickers (`FilePicker`, `DocumentScannerService`) via `PinLockService.runWithoutAutoLock`.

---

## 2. Shared SQLite Schema (`lib/data/app_database.dart`)

Database file: `inha_app.db`, currently **schema version 5**. Opened via `sqflite` (`getDatabasesPath()`).

### Core Tables (`onCreate`)
- `credentials` (`id = 1`, `student_id`, `eclass_password`, `ins_password`, `eclass_token`, `updated_at`)
- `settings` (`key TEXT PRIMARY KEY`, `value TEXT`)
- `courses` (`id`, `name`, `category`, `is_current`, `overview_grade`, `professor`, `updated_at`)
- `assignments` (`id`, `assign_id`, `course_id`, `course_name`, `name`, `due`, `due_timestamp`, `status`, `grade`, `grade_max`, `url`, `files_json`, `intro`, `max_points`, `cutoff_timestamp`, `submitted_files_json`, `feedback_comment`, `updated_at`)
- `syllabus_weights` (`id`, `course_id`, `label`, `percentage`)
- `hidden_assignments` (`assignment_id`, `hidden_at`)
- `grades` (`id`, `course_id`, `name`, `value`, `category`, `weight`, `range_str`, `percentage`, `item_type`)
- `attendance` (`course_id`, `attendance_count`, `absence_count`, `late_count`, `others_count`, `records_json`, `updated_at`)
- `course_files` (`id`, `course_id`, `name`, `url`, `size`, `local_path`)
- `ins_grades` (`id`, `course_number`, `title`, `credit`, `grade`, `course_type`, `semester`, `yearterm`, `professor`, `class_number`)
- `ins_meta` (`key`, `value` — includes `gpa_info`)
- `timetable_entries` (`card_id`, `lesson_id`, `days_json`, `period_start`, `period_end`, `subject`, `teachers_json`, `classes_json`, `classrooms_json`, `duration_periods`)
- `timetable_meta` (`key`, `value`)

### Extra Tables (`_ensureExtraTables`, invoked in `onCreate` and `onOpen`)
- `local_drafts`
- `eclass_private_files`
- `ai_reviews`
- `syllabus_cache`
- `timetable_customizations`

### Migration & Reset Rules
1. Increment `version` in `openDatabase` and add an idempotent `if (oldVersion < N)` block in `onUpgrade` (`CREATE TABLE IF NOT EXISTS` and `try { await db.execute("ALTER TABLE ..."); } catch (_) {}`).
2. Keep `_ensureExtraTables` in sync when adding auxiliary tables so existing installs never miss a table.
3. Classify every new table in `clearAllData()` (logout wipe) and, if it is server-derived cache rather than user-owned data, also in `clearCacheOnly()`. Never wipe user-owned tables (`credentials`, `hidden_assignments`, `local_drafts`, `ai_reviews`, `timetable_customizations`) inside `clearCacheOnly()`.

---

## 3. Native Android Bridge (`android/app/src/main/kotlin/uz/inha/inhahub/`)

Because native Kotlin reads `inha_app.db` directly, **never rename or drop queried tables/columns or `settings` keys without updating Kotlin in the same change**.

### Direct SQLite Readers
- **`WidgetDbHelper.kt`** (opens `inha_app.db` read-only via `SQLiteDatabase.openDatabase(..., OPEN_READONLY)`):
  - Queries `settings` (`language`, `timetable_group`), `hidden_assignments`, `timetable_entries`, `timetable_customizations`, `assignments` (filtered to `courses.is_current = 1` when current courses exist), `ins_meta` (`key = 'gpa_info'`), and `COUNT(*) FROM courses WHERE is_current = 1`.
  - Mirrors Dart timetable customization matching (`target_card_id` + `signature`) and multilingual (`EN` / `RU` / `KO`) assignment submission detection.
  - Uses `Asia/Tashkent` (`UTC+5`) timezone for all widget schedules and countdowns.
- **`EclassSyncWorker.kt`** (`WorkManager` `Worker`, unique work `inha_eclass_bg_sync`, `SharedPreferences` `inha_bg_sync_prefs` via `BgSyncStore`):
  - Queries `credentials`, `settings`, `courses (is_current = 1)`, `assignments`, `hidden_assignments`, `grades (item_type = 'item')`, and `attendance` read-only.
  - Polls all current courses on `https://eclass.inha.ac.kr` (including courses not yet opened locally via `SharedPreferences` baselines), refreshes expired Moodle `apiToken`, falls back to HTML `/grade/report/user/index.php` when grade API is disabled, retries transient network errors (`Result.retry()`), records run telemetry in `BgSyncStore`, posts Android notifications (`3001`–`3004` with unique tags), and calls `WidgetUpdater.updateAll(applicationContext)`.
- **`UpdateCleanupReceiver.kt`** (`UpdateApkCleaner` + `BroadcastReceiver` on `ACTION_MY_PACKAGE_REPLACED`):
  - Deletes downloaded `.apk` and `.part` files inside `cacheDir/updates` and `externalCacheDir/updates` immediately after an in-app update completes.

### MethodChannels (`MainActivity.kt`)
- **`uz.inha.inhahub/bg_sync`**:
  - `schedule(intervalMinutes: Int)` — clamps minimum to 15 min, requires `NetworkType.CONNECTED`, enqueues `ExistingPeriodicWorkPolicy.UPDATE`.
  - `cancel` — cancels `inha_eclass_bg_sync`.
  - `getStatus` — returns `BgSyncStore.readStatus` (`lastRunAtMs`, `lastResult`, `lastError`).
  - `getNotifiedKeys` — returns `SharedPreferences` keys already notified by the worker so `AppState` skips foreground duplicates.
  - `clearState` — clears `inha_bg_sync_prefs` on logout.
  - `isIgnoringBatteryOptimizations` — reads `PowerManager.isIgnoringBatteryOptimizations(packageName)` on Android 6.0+.
  - `openBatteryOptimizationSettings` — opens `ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS` (fallback to app details).
- **`uz.inha.inhahub/app_platform`**:
  - `getInitialTab` — returns and clears `pendingInitialTab` (`0..4`) passed from widget `PendingIntent` (`open_tab` extra).
  - `updateWidgets` — invokes `WidgetUpdater.updateAll(applicationContext)`.
  - `requestPinWidget(widget: String)` — pins `next_lecture`, `today_schedule`, `deadlines`, or `ins_academic` on Android 8.0+.
  - `restartApp` — restarts the Android task (used after Shorebird OTA patch download).
  - `canRequestPackageInstalls` / `openInstallPermissionSettings` / `installApk(path)` / `cleanupCachedUpdates` — manages `REQUEST_INSTALL_PACKAGES`, launches the system APK installer via `FileProvider`, and cleans cached update files.
  - Native → Dart call: `openTab(int)` when `onNewIntent` receives `open_tab` (`0..4`).

### Android Build & Packaging (`android/app/build.gradle.kts`)
- `namespace` / release `applicationId`: `uz.inha.inhahub`, app label `"Inha App"`.
- `debug` build type: adds `applicationIdSuffix = ".debug"`, `versionNameSuffix = "-debug"`, app label `"Inha App (Debug)"` so debug and release builds install side by side.
- `compileSdk = 36`, Java/Kotlin `JVM_17`, `isCoreLibraryDesugaringEnabled = true`, `isMinifyEnabled = false`.
- **Signing & Updates**: Release signing reads `android/key.properties` when present (CI injects keystore secrets for tagged releases). In-app APK updates use `REQUEST_INSTALL_PACKAGES` + `FileProvider` (`@xml/update_file_paths`) and `UpdateCleanupReceiver` — see [UPDATES.md](UPDATES.md) for the Shorebird OTA and GitHub Releases APK update pipeline.

---

## 4. Android vs iOS Platform Parity

| Capability | Android | iOS (`15.5+`, unsigned `.ipa`) |
| :--- | :--- | :--- |
| Core portals (`eClass`, `INS`, `EduPage`, AI check, scanner, GPA) | Supported | Supported |
| Home-screen widgets (4 Material You providers) | Supported (`NextLectureWidgetProvider`, `TodayScheduleWidgetProvider`, `DeadlinesWidgetProvider`, `InsAcademicWidgetProvider`) | Not available (native Android only) |
| Background polling | `WorkManager` (`EclassSyncWorker`) | Foreground sync on app open only |
| Updates | Shorebird OTA (`shorebird_code_push`) + external GitHub APK link | Opens GitHub Releases page for `.ipa` sideload |
