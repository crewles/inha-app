import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../data/app_database.dart';
import '../l10n/strings.dart';
import '../models/models.dart';
import '../services/ai_review_service.dart';
import '../services/app_logger.dart';
import '../services/eclass_service.dart';
import '../services/ins_service.dart';
import '../services/notification_diff.dart';
import '../services/notification_service.dart';
import '../services/pin_lock_service.dart';
import '../services/timetable_service.dart';
import '../services/update_service.dart';
import '../ui/screens/assignment_detail_screen.dart';
import '../ui/screens/course_detail_screen.dart';
import '../ui/widgets/app_haptics.dart';

class AppState extends ChangeNotifier {
  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();
  final AppDatabase _db = AppDatabase.instance;
  final EclassService eclass = EclassService();
  final InsService _ins = InsService();
  final TimetableService _timetable = TimetableService();
  final UpdateService _updater;
  final AiReviewService aiReviewer = AiReviewService();

  AppState({UpdateService? updater}) : _updater = updater ?? UpdateService();

  bool isInitializing = true;
  bool isSyncing = false;
  bool isSyncingPrivateFiles = false;
  bool isInsLoading = false;
  bool isTimetableLoading = false;
  bool isCheckingUpdate = false;
  bool isOffline = false;
  String? lastError;
  String? insError;

  int activeTabIndex = 0;
  int? _pendingTimetableDay;

  UserCredentials? credentials;
  AppSettings settings = const AppSettings();
  List<Course> courses = [];
  List<Assignment> allAssignments = [];
  List<EclassPrivateFile> eclassPrivateFiles = [];
  List<LocalDraft> localDrafts = [];
  Set<String> hiddenAssignmentIds = {};
  final Map<String, List<GradeItem>> gradesByCourse = {};
  final Map<String, List<SyllabusWeight>> syllabusWeightsByCourse = {};
  final Map<String, SyllabusData> syllabusByCourse = {};
  final Map<String, AttendanceData?> attendanceByCourse = {};
  final Map<String, List<CourseFile>> filesByCourse = {};
  final Map<String, AiReviewResult> aiReviewsByAssignment = {};
  InsGradeData? insData;
  List<ScheduleEntry> timetableEntries = [];
  String timetableLabel = '';
  List<TimetableCustomization> timetableCustomizations = [];
  String timetableUpdateNoticeTtNum = '';
  AppReleaseInfo? availableUpdate;
  bool updateBannerDismissed = false;
  int? currentPatchNumber;
  int? pendingPatchNumber;
  bool isOtaPatchReady = false;
  bool isDownloadingOtaPatch = false;
  bool otaBannerDismissed = false;
  Future<void>? _otaCheckFuture;
  String? profileAvatarPath;
  bool hasCustomAvatar = false;
  List<String> _groupHints = [];
  bool _autoDetectInFlight = false;
  bool _assignmentsSyncInFlight = false;
  bool _assignmentsSyncedThisSession = false;
  bool _privateFilesSyncInFlight = false;
  int _customIdSeq = 0;

  String _pinHash = '';
  bool isAppLocked = false;
  int pinFailedAttempts = 0;
  int pinLockedUntilMs = 0;
  DateTime? _backgroundedAt;
  String? _pendingNotificationPayload;
  bool batteryOptPromptPending = false;

  bool get isPinConfigured => _pinHash.isNotEmpty && settings.pinEnabled;

  Duration get pinLockoutRemaining {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    if (pinLockedUntilMs <= nowMs) return Duration.zero;
    return Duration(milliseconds: pinLockedUntilMs - nowMs);
  }

  bool get isPinTemporarilyLocked => pinLockoutRemaining > Duration.zero;

  int get pinAttemptsRemaining =>
      (PinLockService.maxFailedAttempts - pinFailedAttempts)
          .clamp(1, PinLockService.maxFailedAttempts);

  List<ScheduleEntry>? _cachedEffectiveEntries;
  List<ScheduleEntry>? _cachedEffectiveSourceEntries;
  int _cachedEffectiveSourceEntriesLen = -1;
  List<TimetableCustomization>? _cachedEffectiveSourceCustomizations;
  int _cachedEffectiveSourceCustomizationsLen = -1;
  String? _cachedEffectiveGroup;

  List<ScheduleEntry>? _cachedHiddenEntries;
  List<ScheduleEntry>? _cachedHiddenSourceEntries;
  int _cachedHiddenSourceEntriesLen = -1;
  List<TimetableCustomization>? _cachedHiddenSourceCustomizations;
  int _cachedHiddenSourceCustomizationsLen = -1;
  String? _cachedHiddenGroup;

  S get s => S(settings.language);
  bool get isLoggedIn => credentials != null;
  UpdateService get updater => _updater;

  List<Course> get currentCourses {
    final current = courses.where((c) => c.isCurrent).toList();
    return current.isNotEmpty ? current : courses;
  }

  List<Course> get visibleCourses =>
      settings.showAllCourses ? courses : currentCourses;

  bool isAssignmentHidden(String id) => hiddenAssignmentIds.contains(id);

  List<Assignment> get _currentSemesterAssignments {
    if (courses.isEmpty) return allAssignments;
    final currentIds = currentCourses.map((c) => c.id).toSet();
    return allAssignments
        .where((a) => currentIds.contains(a.courseId))
        .toList();
  }

  List<Assignment> get activeAssignments => _currentSemesterAssignments
      .where((a) => !hiddenAssignmentIds.contains(a.id))
      .toList();

  List<Assignment> get hiddenAssignments => _currentSemesterAssignments
      .where((a) => hiddenAssignmentIds.contains(a.id))
      .toList();

  List<Assignment> get eclassDraftAssignments =>
      activeAssignments.where((a) => a.isDraft).toList();

  int get totalDraftsCount =>
      eclassDraftAssignments.length +
      eclassPrivateFiles.length +
      localDrafts.length;

  void openTab(int index, {int? timetableDay}) {
    activeTabIndex = index.clamp(0, 4);
    if (timetableDay != null) {
      _pendingTimetableDay = timetableDay.clamp(0, 4);
    }
    notifyListeners();
    if (activeTabIndex == 1 &&
        isLoggedIn &&
        !_assignmentsSyncedThisSession &&
        !_assignmentsSyncInFlight) {
      syncAllAssignments(silent: true);
    }
  }

  int? consumePendingTimetableDay() {
    final day = _pendingTimetableDay;
    _pendingTimetableDay = null;
    return day;
  }

  void handleNotificationPayload(String payload) {
    if (!isLoggedIn) return;
    if (isAppLocked) {
      _pendingNotificationPayload = payload;
      return;
    }
    if (payload.startsWith('assignment::')) {
      final id = payload.substring('assignment::'.length);
      openTab(1);
      final matched = allAssignments.cast<Assignment?>().firstWhere(
            (a) => a?.id == id,
            orElse: () => null,
          );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final nav = navigatorKey.currentState;
        if (nav == null) return;
        nav.popUntil((r) => r.isFirst);
        if (matched != null) {
          nav.push(
            MaterialPageRoute(
              builder: (_) => AssignmentDetailScreen(assignment: matched),
            ),
          );
        }
      });
      return;
    }
    if (payload.startsWith('course_grades::')) {
      final cid = payload.substring('course_grades::'.length);
      openTab(0);
      final matched = courses.cast<Course?>().firstWhere(
            (c) => c?.id == cid,
            orElse: () => null,
          );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final nav = navigatorKey.currentState;
        if (nav == null) return;
        nav.popUntil((r) => r.isFirst);
        if (matched != null) {
          nav.push(
            MaterialPageRoute(
              builder: (_) =>
                  CourseDetailScreen(course: matched, initialTab: 1),
            ),
          );
        }
      });
      return;
    }
    if (payload.startsWith('course_attendance::')) {
      final cid = payload.substring('course_attendance::'.length);
      openTab(0);
      final matched = courses.cast<Course?>().firstWhere(
            (c) => c?.id == cid,
            orElse: () => null,
          );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        final nav = navigatorKey.currentState;
        if (nav == null) return;
        nav.popUntil((r) => r.isFirst);
        if (matched != null) {
          nav.push(
            MaterialPageRoute(
              builder: (_) =>
                  CourseDetailScreen(course: matched, initialTab: 2),
            ),
          );
        }
      });
      return;
    }
    if (payload.startsWith('timetable::')) {
      final dayIdx = int.tryParse(payload.substring('timetable::'.length));
      navigatorKey.currentState?.popUntil((r) => r.isFirst);
      openTab(2, timetableDay: dayIdx);
      return;
    }
    if (payload.startsWith('tab::')) {
      final tab = int.tryParse(payload.substring('tab::'.length));
      if (tab != null) {
        navigatorKey.currentState?.popUntil((r) => r.isFirst);
        openTab(tab);
      }
    }
  }

  List<ScheduleEntry> get effectiveTimetableEntries {
    final entries = timetableEntries;
    final customizations = timetableCustomizations;
    final group = settings.timetableGroup;
    if (_cachedEffectiveEntries != null &&
        identical(_cachedEffectiveSourceEntries, entries) &&
        _cachedEffectiveSourceEntriesLen == entries.length &&
        identical(_cachedEffectiveSourceCustomizations, customizations) &&
        _cachedEffectiveSourceCustomizationsLen == customizations.length &&
        _cachedEffectiveGroup == group) {
      return _cachedEffectiveEntries!;
    }
    final resolved = List<ScheduleEntry>.unmodifiable(
      TimetableService.resolveEffectiveTimetable(
        allEntries: entries,
        group: group,
        customizations: customizations,
      ),
    );
    _cachedEffectiveSourceEntries = entries;
    _cachedEffectiveSourceEntriesLen = entries.length;
    _cachedEffectiveSourceCustomizations = customizations;
    _cachedEffectiveSourceCustomizationsLen = customizations.length;
    _cachedEffectiveGroup = group;
    _cachedEffectiveEntries = resolved;
    return resolved;
  }

  List<ScheduleEntry> get hiddenBaseTimetableEntries {
    final entries = timetableEntries;
    final customizations = timetableCustomizations;
    final group = settings.timetableGroup;
    if (_cachedHiddenEntries != null &&
        identical(_cachedHiddenSourceEntries, entries) &&
        _cachedHiddenSourceEntriesLen == entries.length &&
        identical(_cachedHiddenSourceCustomizations, customizations) &&
        _cachedHiddenSourceCustomizationsLen == customizations.length &&
        _cachedHiddenGroup == group) {
      return _cachedHiddenEntries!;
    }
    final resolved = List<ScheduleEntry>.unmodifiable(
      TimetableService.getHiddenBaseEntries(
        allEntries: entries,
        group: group,
        customizations: customizations,
      ),
    );
    _cachedHiddenSourceEntries = entries;
    _cachedHiddenSourceEntriesLen = entries.length;
    _cachedHiddenSourceCustomizations = customizations;
    _cachedHiddenSourceCustomizationsLen = customizations.length;
    _cachedHiddenGroup = group;
    _cachedHiddenEntries = resolved;
    return resolved;
  }

  bool isRemovableTimetableEntry(ScheduleEntry entry) {
    if (entry.source == ScheduleEntrySource.custom ||
        entry.source == ScheduleEntrySource.imported) {
      return true;
    }
    final existing = _findCustomizationById(entry.customizationId);
    return existing?.type == TimetableCustomizationType.importEntry;
  }

  bool get hasTimetableCustomizations => timetableCustomizations.isNotEmpty;

  bool get hasEduPageCustomizations => timetableCustomizations
      .any((c) => c.type != TimetableCustomizationType.custom);

  bool get showTimetableUpdateNotice =>
      timetableUpdateNoticeTtNum.isNotEmpty && hasEduPageCustomizations;

  Course? findCourseForSubject(String subject) =>
      TimetableService.matchSubjectToCourse(subject, courses);

  CourseScheduleInfo? courseScheduleFor(Course course) {
    final effective = effectiveTimetableEntries;
    if (effective.isNotEmpty) {
      return TimetableService.matchCourse(
        course.name,
        effective,
        treatEntriesAsStudentSchedule: true,
      );
    }
    return TimetableService.matchCourse(
      course.name,
      timetableEntries,
      group: settings.timetableGroup,
    );
  }

  ThemeMode get themeMode {
    switch (settings.themeMode) {
      case 'light':
        return ThemeMode.light;
      case 'dark':
        return ThemeMode.dark;
      default:
        return ThemeMode.system;
    }
  }

  Future<void> init() async {
    isInitializing = true;
    notifyListeners();

    settings = await _db.getSettings();
    AppHaptics.enabled = settings.hapticsEnabled;
    await AppLogger.instance.init(enabled: settings.diagnosticsEnabled);
    try {
      final dir = await getApplicationDocumentsDirectory();
      final customAvatar = await _findCustomAvatarFile(dir);
      if (customAvatar != null) {
        profileAvatarPath = customAvatar.path;
        hasCustomAvatar = true;
      } else {
        final avatarFile = File(p.join(dir.path, 'profile_avatar.jpg'));
        if (await avatarFile.exists()) {
          profileAvatarPath = avatarFile.path;
        }
        hasCustomAvatar = false;
      }
    } catch (_) {}
    credentials = await _db.getCredentials();
    if (credentials != null) {
      eclass.restoreCredentials(credentials!);
    }

    _pinHash = (await _db.getSetting('pin_hash'))?.trim() ?? '';
    pinFailedAttempts =
        int.tryParse((await _db.getSetting('pin_failed_attempts')) ?? '0') ?? 0;
    pinLockedUntilMs =
        int.tryParse((await _db.getSetting('pin_locked_until_ms')) ?? '0') ?? 0;
    settings = settings.copyWith(pinEnabled: _pinHash.isNotEmpty);
    isAppLocked = isLoggedIn && _pinHash.isNotEmpty;

    // Load full offline cache from SQLite immediately
    courses = await _db.getCourses();
    allAssignments = await _db.getAssignments();
    eclassPrivateFiles = await _db.getEclassPrivateFiles();
    localDrafts = await _db.getLocalDrafts();
    hiddenAssignmentIds = await _db.getHiddenAssignmentIds();
    insData = await _db.getInsData();
    timetableEntries = await _db.getTimetableEntries();
    final ttMeta = await _db.getTimetableMeta();
    timetableLabel = ttMeta['label'] ?? '';
    timetableCustomizations = await _db.getTimetableCustomizations();
    timetableUpdateNoticeTtNum =
        (await _db.getSetting('timetable_update_notice_tt_num')) ?? '';

    final initialTab = await UpdateService.getInitialTab();
    if (initialTab != null && initialTab >= 0 && initialTab <= 4) {
      activeTabIndex = initialTab;
    }
    UpdateService.setOnOpenTabHandler((tab) {
      if (tab >= 0 && tab <= 4) openTab(tab);
    });

    isInitializing = false;
    notifyListeners();

    autoDetectTimetableGroupIfNeeded();

    UpdateService.cleanupCachedUpdates().ignore();
    await NotificationService.instance.init();
    NotificationService.instance.setOnPayloadTap(handleNotificationPayload);
    await _rescheduleAllNotifications();
    await NotificationService.instance.configureBackgroundSync(
      enabled: isLoggedIn &&
          settings.bgSyncEnabled &&
          settings.hasAnyBgSyncCheck,
      intervalMinutes: settings.effectiveBgSyncIntervalMinutes,
    );
    await UpdateService.refreshHomeWidgets();

    if (isLoggedIn) {
      syncCourses(silent: true).then((_) {
        if (isLoggedIn &&
            !isOffline &&
            !_assignmentsSyncedThisSession &&
            !_assignmentsSyncInFlight) {
          syncAllAssignments(silent: true);
        }
      });
      if (insData == null) {
        syncIns(silent: true);
      }
      checkBatteryOptimizationPrompt().ignore();
    }
    if (timetableEntries.isEmpty) {
      syncTimetable(silent: true);
    }
    checkForUpdate(silent: true);
  }

  // ── Auth ────────────────────────────────────────────────────

  Future<bool> login({
    required String studentId,
    required String eclassPassword,
    String? insPassword,
  }) async {
    lastError = null;
    final ok = await eclass.login(studentId.trim(), eclassPassword);
    if (!ok) {
      lastError = s.loginFailed;
      notifyListeners();
      return false;
    }

    final cleanIns = (insPassword != null && insPassword.trim().isNotEmpty)
        ? insPassword.trim()
        : null;
    credentials = UserCredentials(
      studentId: studentId.trim(),
      eclassPassword: eclassPassword,
      insPassword: cleanIns,
      eclassToken: eclass.apiToken,
    );
    await _db.saveCredentials(credentials!);
    notifyListeners();

    await NotificationService.instance.configureBackgroundSync(
      enabled: settings.bgSyncEnabled && settings.hasAnyBgSyncCheck,
      intervalMinutes: settings.effectiveBgSyncIntervalMinutes,
    );
    await syncCourses(silent: true);
    syncProfilePhoto();
    syncAllAssignments();
    syncPrivateFiles(silent: true);
    syncTimetable(silent: true);
    syncIns(silent: true);
    checkBatteryOptimizationPrompt().ignore();
    return true;
  }

  Future<File?> _findCustomAvatarFile(Directory dir) async {
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File &&
          p.basename(entity.path).startsWith('custom_avatar_')) {
        return entity;
      }
    }
    return null;
  }

  Future<void> _deleteCustomAvatarFiles(Directory dir) async {
    await for (final entity in dir.list(followLinks: false)) {
      if (entity is File &&
          p.basename(entity.path).startsWith('custom_avatar_')) {
        await entity.delete();
      }
    }
  }

  Future<void> syncProfilePhoto() async {
    if (!isLoggedIn || hasCustomAvatar) return;
    try {
      final dir = await getApplicationDocumentsDirectory();
      final targetPath = p.join(dir.path, 'profile_avatar.jpg');
      final path = await eclass.downloadProfilePhoto(targetPath);
      if (path != null) {
        profileAvatarPath = path;
        notifyListeners();
        AppLogger.instance.info('AVATAR', 'Synced eClass profile photo');
      }
    } catch (e) {
      AppLogger.instance.error('AVATAR', 'Failed to sync profile photo', e);
    }
  }

  Future<bool> setCustomAvatar(String sourcePath) async {
    try {
      final src = File(sourcePath);
      if (!await src.exists()) return false;
      final size = await src.length();
      if (size <= 0 || size > 15 * 1024 * 1024) return false;
      final raf = await src.open();
      final List<int> head;
      try {
        head = await raf.read(16);
      } finally {
        await raf.close();
      }
      if (!EclassService.hasValidImageMagicBytes(head)) return false;

      final dir = await getApplicationDocumentsDirectory();
      await _deleteCustomAvatarFiles(dir);
      final rawExt = p.extension(sourcePath).toLowerCase();
      final ext = (rawExt.isNotEmpty && rawExt.length <= 5) ? rawExt : '.jpg';
      final dest = File(
        p.join(
            dir.path, 'custom_avatar_${DateTime.now().millisecondsSinceEpoch}$ext'),
      );
      await src.copy(dest.path);
      profileAvatarPath = dest.path;
      hasCustomAvatar = true;
      notifyListeners();
      AppLogger.instance.info('AVATAR', 'Updated custom profile photo');
      return true;
    } catch (e) {
      AppLogger.instance.error('AVATAR', 'Failed to set custom avatar', e);
      return false;
    }
  }

  Future<void> resetCustomAvatar() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      await _deleteCustomAvatarFiles(dir);
      hasCustomAvatar = false;
      final eclassFile = File(p.join(dir.path, 'profile_avatar.jpg'));
      final hasEclass = await eclassFile.exists();
      if (hasEclass) {
        try {
          await FileImage(eclassFile).evict();
        } catch (_) {}
      }
      profileAvatarPath = hasEclass ? eclassFile.path : null;
      notifyListeners();
      AppLogger.instance.info('AVATAR', 'Reset custom profile photo');
      syncProfilePhoto();
    } catch (e) {
      AppLogger.instance.error('AVATAR', 'Failed to reset custom avatar', e);
    }
  }

  Future<String?> uploadProfilePhotoToEclass(String sourcePath) async {
    if (!isLoggedIn) return 'Not signed in';
    try {
      await eclass.uploadProfilePhoto(sourcePath);
      try {
        final dir = await getApplicationDocumentsDirectory();
        final eclassCache = File(p.join(dir.path, 'profile_avatar.jpg'));
        await File(sourcePath).copy(eclassCache.path);
        await FileImage(eclassCache).evict();
      } catch (_) {}
      AppLogger.instance.info('AVATAR', 'Uploaded profile photo to eClass');
      return null;
    } catch (e) {
      AppLogger.instance
          .error('AVATAR', 'Failed to upload profile photo to eClass', e);
      return e.toString();
    }
  }

  Future<void> saveInsPassword(String password) async {
    if (credentials == null) return;
    final clean = password.trim();
    credentials = credentials!.copyWith(
      insPassword: clean.isEmpty ? null : clean,
      clearInsPassword: clean.isEmpty,
    );
    await _db.saveCredentials(credentials!);
    notifyListeners();
    await syncIns();
  }

  Future<void> logout() async {
    eclass.clearSession();
    await _db.clearAllData();
    try {
      final dir = await getApplicationDocumentsDirectory();
      final stagedDir = Directory(p.join(dir.path, 'staged_drafts'));
      if (await stagedDir.exists()) {
        await stagedDir.delete(recursive: true);
      }
      final downloadsDir = Directory(p.join(dir.path, 'downloads'));
      if (await downloadsDir.exists()) {
        await downloadsDir.delete(recursive: true);
      }
      final avatarFile = File(p.join(dir.path, 'profile_avatar.jpg'));
      if (await avatarFile.exists()) {
        await avatarFile.delete();
      }
      await _deleteCustomAvatarFiles(dir);
    } catch (_) {}
    await AppLogger.instance.clear();
    await NotificationService.instance.cancelAllScheduled();
    await NotificationService.instance.clearBackgroundSyncState();
    await NotificationService.instance
        .configureBackgroundSync(enabled: false, intervalHours: 2);
    settings = settings.copyWith(
      timetableGroup: '',
      timetableGroupAutoDetected: false,
      aiApiKey: '',
      pinEnabled: false,
      pinAutoLock: PinLockService.defaultAutoLockMode,
    );
    await _db.saveSetting('timetable_group', '');
    await _db.saveSetting('timetable_group_auto_detected', 'false');
    await _db.saveSetting('ai_api_key', '');
    credentials = null;
    _pinHash = '';
    isAppLocked = false;
    pinFailedAttempts = 0;
    pinLockedUntilMs = 0;
    _backgroundedAt = null;
    _pendingNotificationPayload = null;
    profileAvatarPath = null;
    hasCustomAvatar = false;
    _groupHints = [];
    _assignmentsSyncedThisSession = false;
    courses = [];
    allAssignments = [];
    eclassPrivateFiles = [];
    localDrafts = [];
    hiddenAssignmentIds = {};
    gradesByCourse.clear();
    syllabusWeightsByCourse.clear();
    syllabusByCourse.clear();
    attendanceByCourse.clear();
    filesByCourse.clear();
    aiReviewsByAssignment.clear();
    insData = null;
    timetableEntries = [];
    timetableLabel = '';
    timetableCustomizations = [];
    timetableUpdateNoticeTtNum = '';
    lastError = null;
    insError = null;
    activeTabIndex = 0;
    notifyListeners();
    await UpdateService.refreshHomeWidgets();
  }

  // ── eClass Sync ─────────────────────────────────────────────

  Future<void> syncCourses({bool silent = false}) async {
    if (!isLoggedIn) return;
    if (!silent) {
      isSyncing = true;
      notifyListeners();
    }
    try {
      final fetched = await eclass.getCourses();
      isOffline = false;
      if (fetched.isNotEmpty) {
        courses = fetched;
        await _db.saveCourses(fetched);
      }
      await _persistApiTokenIfChanged();
      await _updateLastSync();
      AppLogger.instance.info(
        'ECLASS',
        'Synced ${courses.length} courses (${visibleCourses.length} visible)',
      );
      syncProfilePhoto();
      autoDetectTimetableGroupIfNeeded(refreshHints: true);
    } catch (e) {
      if (EclassService.isConnectionError(e)) {
        isOffline = true;
      }
      lastError = e.toString();
      AppLogger.instance.error('ECLASS', 'syncCourses failed', e);
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> loadCourseDetailsFromCache(String courseId) async {
    gradesByCourse[courseId] = await _db.getGrades(courseId);
    syllabusWeightsByCourse[courseId] = await _db.getSyllabusWeights(courseId);
    attendanceByCourse[courseId] = await _db.getAttendance(courseId);
    filesByCourse[courseId] = await _db.getCourseFiles(courseId);
    notifyListeners();
  }

  Future<void> _persistApiTokenIfChanged() async {
    final token = eclass.apiToken;
    if (credentials != null &&
        token != null &&
        token.isNotEmpty &&
        token != credentials!.eclassToken) {
      credentials = credentials!.copyWith(eclassToken: token);
      await _db.saveCredentials(credentials!);
    }
  }

  Future<void> _notifyAssignmentUpdateEvents(
    List<AssignmentUpdateEvent> events, {
    Set<String> bgNotifiedDues = const {},
  }) async {
    for (final ev in events) {
      final a = ev.assignment;
      final dueToken = '${a.id}::${a.dueTimestamp}';
      final deadlineFresh =
          ev.deadlineChanged && !bgNotifiedDues.contains(dueToken);
      final parts = <String>[];
      if (deadlineFresh) {
        parts.add(s.notifDeadlineMoved(a.due));
      }
      if (ev.feedbackChanged) {
        parts.add(s.notifFeedbackUpdated);
      }
      if (parts.isEmpty) continue;
      await NotificationService.instance.showAssignmentUpdateNotification(
        id: NotificationService.stableAlertId('assign_upd::${a.id}'),
        title: '${a.courseName} • ${a.name}',
        body: parts.join(' • '),
        payload: 'assignment::${a.id}',
      );
    }
  }

  Future<void> syncCourseDetails(Course course) async {
    if (!isLoggedIn) return;
    try {
      final oldAssigns = await _db.getAssignments(courseId: course.id);
      final cachedAssignMap = {for (final a in oldAssigns) a.id: a};
      final oldIds = oldAssigns.map((a) => a.id).toSet();
      final oldGrades = await _db.getGrades(course.id);
      final oldAttendance = await _db.getAttendance(course.id);

      final results = await Future.wait([
        eclass.getAssignments(
          course.id,
          course.name,
          cachedById: cachedAssignMap,
        ),
        eclass.getGrades(course.id, overviewGrade: course.overviewGrade),
        eclass.getAttendance(course.id),
        eclass.getCourseFiles(course.id),
        eclass
            .getSyllabusWeights(course.id)
            .catchError((_) => const <SyllabusWeight>[]),
      ]);

      final assigns = results[0] as List<Assignment>;
      final grades = results[1] as List<GradeItem>;
      final attendance = results[2] as AttendanceData?;
      final files = results[3] as List<CourseFile>;
      final weights = results[4] as List<SyllabusWeight>;

      await _db.saveCourseAssignments(course.id, assigns);
      await _db.saveGrades(course.id, grades);
      if (weights.isNotEmpty) {
        await _db.saveSyllabusWeights(course.id, weights);
      }
      if (attendance != null) {
        await _db.saveAttendance(attendance);
      }
      await _db.saveCourseFiles(course.id, files);

      await _persistApiTokenIfChanged();
      final bgNotified =
          await NotificationService.instance.getBackgroundNotifiedKeys();

      if (settings.notificationsEnabled && settings.notifyNewAssignments) {
        final newAssigns = NotificationDiff.diffNewAssignments(
          oldIds: oldIds,
          fetched: assigns,
          hiddenIds: hiddenAssignmentIds,
        );
        for (final a in newAssigns) {
          if (bgNotified.assignments.contains(a.id)) continue;
          await NotificationService.instance.showNotification(
            id: NotificationService.stableAlertId('new_assign::${a.id}'),
            title: course.name,
            body: '${a.name}${a.due.isNotEmpty ? ' • ${a.due}' : ''}',
            payload: 'assignment::${a.id}',
          );
        }
      }

      if (settings.notificationsEnabled && settings.notifyAssignmentUpdates) {
        final updateEvents = NotificationDiff.diffAssignmentUpdates(
          oldById: cachedAssignMap,
          fetched: assigns,
          hiddenIds: hiddenAssignmentIds,
        );
        await _notifyAssignmentUpdateEvents(
          updateEvents,
          bgNotifiedDues: bgNotified.assignmentDues,
        );
      }

      if (settings.notificationsEnabled && settings.notifyGrades) {
        final changedGrades = NotificationDiff.diffCourseGrades(
          oldGrades: oldGrades,
          newGrades: grades,
        );
        for (final g in changedGrades) {
          final bgKey =
              '${course.id}::${g.name.trim().toLowerCase()}::${NotificationDiff.normalizeGradeValue(g.value)}';
          if (bgNotified.grades.contains(bgKey)) continue;
          final key = '${g.itemType}::${g.category}::${g.name}';
          await NotificationService.instance.showGradeNotification(
            id: NotificationService.stableAlertId('${course.id}::$key'),
            title: '${course.name} • ${s.notifyGrades}',
            body: '${g.name}: ${g.value.trim()}',
            payload: 'course_grades::${course.id}',
          );
        }
      }

      if (settings.notificationsEnabled && settings.notifyAttendance) {
        final attEvent = NotificationDiff.diffAttendance(
          oldData: oldAttendance,
          newData: attendance,
        );
        if (attEvent != null) {
          final attSig =
              '${course.id}::${attEvent.attendance.attendanceCount}:${attEvent.attendance.absenceCount}:${attEvent.attendance.lateCount}:${attEvent.attendance.othersCount}';
          if (!bgNotified.attendance.contains(attSig)) {
            final belowThreshold = attEvent.droppedBelowThreshold ||
                (attEvent.isBelowThreshold && attEvent.absentDelta > 0);
            await NotificationService.instance.showAttendanceNotification(
              id: NotificationService.stableAlertId('attendance::${course.id}'),
              title: '${course.name} • ${s.notifyAttendanceShort}',
              body: s.notifAttendanceSummary(
                presentDelta: attEvent.presentDelta,
                absentDelta: attEvent.absentDelta,
                lateDelta: attEvent.lateDelta,
                othersDelta: attEvent.othersDelta,
                percentage: attEvent.attendance.percentage,
                belowThreshold: belowThreshold,
              ),
              payload: 'course_attendance::${course.id}',
            );
          }
        }
      }

      allAssignments = await _db.getAssignments();
      gradesByCourse[course.id] = grades;
      if (weights.isNotEmpty) {
        syllabusWeightsByCourse[course.id] = weights;
      }
      attendanceByCourse[course.id] =
          attendance ?? attendanceByCourse[course.id];
      filesByCourse[course.id] = await _db.getCourseFiles(course.id);
      await _rescheduleDeadlineReminders();
      await UpdateService.refreshHomeWidgets();
      isOffline = false;
      notifyListeners();
    } catch (e) {
      if (EclassService.isConnectionError(e)) {
        isOffline = true;
      }
      lastError = e.toString();
      AppLogger.instance.error('ECLASS', 'syncCourseDetails failed', e);
      notifyListeners();
    }
  }

  Future<void> syncAllAssignments({bool silent = false}) async {
    if (!isLoggedIn || _assignmentsSyncInFlight) return;
    _assignmentsSyncInFlight = true;
    if (!silent) {
      isSyncing = true;
      notifyListeners();
    }
    var syncClean = false;
    var abortedOffline = false;
    try {
      if (courses.isEmpty) {
        await syncCourses(silent: true);
      }
      if (isOffline) return;
      final cachedById = {for (final a in allAssignments) a.id: a};
      final oldIds = allAssignments.map((a) => a.id).toSet();
      final targetCourses = currentCourses;
      final ids = targetCourses.map((c) => c.id).toList();
      final nameMap = {for (final c in courses) c.id: c.name};

      try {
        // Fast single JSON API batch for current courses
        final assigns = await eclass.getAssignmentsViaApi(
          courseIds: ids.isNotEmpty ? ids : null,
          courseNamesById: nameMap,
          fetchStatus: true,
          cachedById: cachedById,
        );
        if (assigns.isNotEmpty) {
          final byCourse = <String, List<Assignment>>{};
          for (final a in assigns) {
            byCourse.putIfAbsent(a.courseId, () => []).add(a);
          }
          for (final entry in byCourse.entries) {
            await _db.saveCourseAssignments(entry.key, entry.value);
          }
        }
        syncClean = eclass.lastAssignmentsStatusFailures == 0;
        isOffline = false;
      } catch (e) {
        if (EclassService.isConnectionError(e)) {
          isOffline = true;
          abortedOffline = true;
          AppLogger.instance.warn(
            'ECLASS',
            'Assignments sync skipped: host unreachable: $e',
          );
          syncClean = false;
        } else {
          AppLogger.instance.error(
              'ECLASS', 'Batch assignments sync fell back to per-course', e);
          var perCourseFailures = 0;
          var hitConnectionError = false;
          for (final c in targetCourses) {
            try {
              final assigns = await eclass.getAssignments(
                c.id,
                c.name,
                cachedById: cachedById,
              );
              await _db.saveCourseAssignments(c.id, assigns);
              if (eclass.lastAssignmentsStatusFailures > 0) {
                perCourseFailures++;
              }
            } catch (perCourseErr) {
              perCourseFailures++;
              if (EclassService.isConnectionError(perCourseErr)) {
                isOffline = true;
                hitConnectionError = true;
                AppLogger.instance.warn(
                  'ECLASS',
                  'Per-course assignment sync aborted: host unreachable: $perCourseErr',
                );
                break;
              }
              AppLogger.instance.error(
                'ECLASS',
                'Per-course assignment sync failed for ${c.id}',
                perCourseErr,
              );
            }
          }
          if (!hitConnectionError) {
            isOffline = false;
          } else {
            abortedOffline = true;
          }
          syncClean = perCourseFailures == 0;
        }
      }

      if (abortedOffline) {
        return;
      }

      if (syncClean) {
        _assignmentsSyncedThisSession = true;
      }

      allAssignments = await _db.getAssignments();
      await _persistApiTokenIfChanged();
      AppLogger.instance
          .info('ECLASS', 'Synced ${allAssignments.length} assignments');
      final bgNotified =
          await NotificationService.instance.getBackgroundNotifiedKeys();
      if (settings.notificationsEnabled && settings.notifyNewAssignments) {
        final newAssigns = NotificationDiff.diffNewAssignments(
          oldIds: oldIds,
          fetched: _currentSemesterAssignments,
          hiddenIds: hiddenAssignmentIds,
        );
        for (final a in newAssigns) {
          if (bgNotified.assignments.contains(a.id)) continue;
          await NotificationService.instance.showNotification(
            id: NotificationService.stableAlertId('new_assign::${a.id}'),
            title: a.courseName,
            body: '${a.name}${a.due.isNotEmpty ? ' • ${a.due}' : ''}',
            payload: 'assignment::${a.id}',
          );
        }
      }
      if (settings.notificationsEnabled && settings.notifyAssignmentUpdates) {
        final updateEvents = NotificationDiff.diffAssignmentUpdates(
          oldById: cachedById,
          fetched: _currentSemesterAssignments,
          hiddenIds: hiddenAssignmentIds,
        );
        await _notifyAssignmentUpdateEvents(
          updateEvents,
          bgNotifiedDues: bgNotified.assignmentDues,
        );
      }
      await _rescheduleDeadlineReminders();
      await _updateLastSync();
      await UpdateService.refreshHomeWidgets();
      syncPrivateFiles(silent: true);
    } finally {
      _assignmentsSyncInFlight = false;
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> syncCourseAssignments(String courseId, String courseName) async {
    if (!isLoggedIn) return;
    isSyncing = true;
    notifyListeners();
    try {
      final oldAssigns = await _db.getAssignments(courseId: courseId);
      final cachedById = {for (final a in oldAssigns) a.id: a};
      final assigns = await eclass.getAssignments(
        courseId,
        courseName,
        cachedById: cachedById,
      );
      if (assigns.isNotEmpty) {
        await _db.saveCourseAssignments(courseId, assigns);
      }
      allAssignments = await _db.getAssignments();
      await _rescheduleDeadlineReminders();
      await _updateLastSync();
      await UpdateService.refreshHomeWidgets();
      isOffline = false;
    } catch (e) {
      if (EclassService.isConnectionError(e)) {
        isOffline = true;
      }
      lastError = e.toString();
      AppLogger.instance.error('ECLASS', 'syncCourseAssignments failed', e);
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<void> syncEverything() async {
    isSyncing = true;
    notifyListeners();
    try {
      await syncCourses(silent: true);
      if (isOffline) return;
      for (final c in currentCourses) {
        await syncCourseDetails(c);
      }
      await syncTimetable(silent: true);
      await syncIns(silent: true);
      await _updateLastSync();
    } finally {
      isSyncing = false;
      notifyListeners();
    }
  }

  Future<String> downloadCourseFile(CourseFile file) async {
    final path = await eclass.downloadFile(file.url, file.name);
    await _db.updateFileLocalPath(file.url, path);
    filesByCourse[file.courseId] = await _db.getCourseFiles(file.courseId);
    notifyListeners();
    return path;
  }

  Future<SyllabusData?> loadSyllabus(
    String courseId, {
    bool forceRefresh = false,
  }) async {
    var cached = syllabusByCourse[courseId];
    if (cached == null) {
      cached = await _db.getSyllabusCache(courseId);
      if (cached != null) {
        syllabusByCourse[courseId] = cached;
        notifyListeners();
      }
    }

    if (!forceRefresh && cached != null) {
      return cached;
    }

    if (!isLoggedIn) return cached;
    try {
      final fetched = await eclass.getSyllabus(courseId);
      if (fetched != null) {
        syllabusByCourse[courseId] = fetched;
        await _db.saveSyllabusCache(fetched);
        if (fetched.weights.isNotEmpty) {
          syllabusWeightsByCourse[courseId] = fetched.weights;
          await _db.saveSyllabusWeights(courseId, fetched.weights);
        }
        isOffline = false;
        notifyListeners();
        return fetched;
      }
    } catch (e) {
      if (EclassService.isConnectionError(e)) {
        isOffline = true;
      }
      AppLogger.instance.error('ECLASS', 'loadSyllabus failed', e);
      notifyListeners();
    }
    return cached;
  }

  // ── INS Sync (Direct, NO Proxy) ─────────────────────────────

  Future<bool> syncIns({bool silent = false}) async {
    final creds = credentials;
    if (creds == null) return false;
    final pw = creds.effectiveInsPassword;
    if (pw.isEmpty) return false;

    final oldGradeMap = {
      for (final c in (insData?.courses ?? const <InsCourseGrade>[]))
        '${c.yearterm}::${c.courseNumber}::${c.title}': c.grade.trim()
    };

    insError = null;
    if (!silent) {
      isInsLoading = true;
      notifyListeners();
    }
    try {
      final data = await _ins.fetchGradesAndTranscript(creds.studentId, pw);
      if (data != null) {
        isOffline = false;
        insData = data;
        await _db.saveInsData(data);

        if (oldGradeMap.isNotEmpty &&
            settings.notificationsEnabled &&
            settings.notifyGrades) {
          for (final c in data.courses) {
            final g = c.grade.trim();
            if (g.isEmpty || g == '-' || g == '—') continue;
            final key = '${c.yearterm}::${c.courseNumber}::${c.title}';
            if (oldGradeMap[key] != g) {
              await NotificationService.instance.showGradeNotification(
                id: NotificationService.stableAlertId('ins::$key'),
                title: 'INS • ${s.notifyGrades}',
                body: '${c.title.isNotEmpty ? c.title : c.courseNumber}: $g',
                payload: 'tab::3',
              );
            }
          }
        }
        await UpdateService.refreshHomeWidgets();
        AppLogger.instance.info(
          'INS',
          'Synced ${data.courses.length} INS grade rows',
        );
        autoDetectTimetableGroupIfNeeded();
        return true;
      }
      insError = s.insNoData;
      return false;
    } on InsException catch (e) {
      insError = e.message;
      AppLogger.instance.error('INS', 'INS rejected request', e.message);
      return false;
    } catch (e) {
      if (EclassService.isConnectionError(e)) {
        isOffline = true;
      }
      insError = e.toString();
      AppLogger.instance.error('INS', 'syncIns failed', e);
      return false;
    } finally {
      isInsLoading = false;
      notifyListeners();
    }
  }

  // ── Timetable Sync ──────────────────────────────────────────

  Future<void> syncTimetable({bool silent = false}) async {
    if (!silent) {
      isTimetableLoading = true;
      notifyListeners();
    }
    try {
      final prevMeta = await _db.getTimetableMeta();
      final prevTtNum = prevMeta['tt_num'] ?? '';
      final (entries, ttNum, label) = await _timetable.fetchTimetable();
      timetableEntries = entries;
      timetableLabel = label;
      await _db.saveTimetableEntries(entries, ttNum, label);

      if (timetableCustomizations.isNotEmpty) {
        final (rebound, changed) = TimetableService.rebindCustomizations(
          customizations: timetableCustomizations,
          freshEntries: entries,
        );
        if (changed.isNotEmpty) {
          timetableCustomizations = rebound;
          await _db.upsertTimetableCustomizations(changed);
        }
        if (prevTtNum.isNotEmpty &&
            ttNum.isNotEmpty &&
            prevTtNum != ttNum &&
            hasEduPageCustomizations) {
          timetableUpdateNoticeTtNum = ttNum;
          await _db.saveSetting('timetable_update_notice_tt_num', ttNum);
        }
      }

      await autoDetectTimetableGroupIfNeeded();
      await _rescheduleClassReminders();
      await UpdateService.refreshHomeWidgets();
      isOffline = false;
      AppLogger.instance.info(
        'TIMETABLE',
        'Synced ${entries.length} timetable entries',
      );
    } catch (e) {
      if (EclassService.isConnectionError(e)) {
        isOffline = true;
      }
      AppLogger.instance.error('TIMETABLE', 'syncTimetable failed', e);
    } finally {
      isTimetableLoading = false;
      notifyListeners();
    }
  }

  Future<void> autoDetectTimetableGroupIfNeeded({
    bool refreshHints = false,
  }) async {
    if (timetableEntries.isEmpty || _autoDetectInFlight) return;
    final classes = TimetableService.getClasses(timetableEntries);
    if (classes.isEmpty) return;
    final currentGroup = settings.timetableGroup.trim();
    if (currentGroup.isNotEmpty && classes.contains(currentGroup)) return;

    _autoDetectInFlight = true;
    try {
      if (isLoggedIn && (refreshHints || _groupHints.isEmpty)) {
        _groupHints = await eclass.fetchStudentGroupHints();
      }
      final stillNeeds = settings.timetableGroup.trim().isEmpty ||
          !TimetableService.getClasses(timetableEntries)
              .contains(settings.timetableGroup.trim());
      if (!stillNeeds) return;

      final detected = TimetableService.detectStudentGroup(
        entries: timetableEntries,
        studentId: credentials?.studentId,
        insDepartment: insData?.studentInfo['dept'],
        courses: courses,
        insCourses: insData?.courses ?? const [],
        eclassHints: _groupHints,
      );
      if (detected != null && detected.isNotEmpty) {
        await updateSettings(
          settings.copyWith(
            timetableGroup: detected,
            timetableGroupAutoDetected: true,
          ),
        );
        AppLogger.instance.info(
          'TIMETABLE',
          'Auto-detected timetable group: $detected',
        );
      }
    } catch (e) {
      AppLogger.instance
          .error('TIMETABLE', 'autoDetectTimetableGroup failed', e);
    } finally {
      _autoDetectInFlight = false;
    }
  }

  Future<void> confirmTimetableGroup() async {
    if (!settings.timetableGroupAutoDetected) return;
    await updateSettings(
      settings.copyWith(timetableGroupAutoDetected: false),
    );
  }

  // ── Timetable Customizations ────────────────────────────────

  Future<void> _afterTimetableCustomizationsChanged() async {
    await _rescheduleClassReminders();
    await UpdateService.refreshHomeWidgets();
    notifyListeners();
  }

  TimetableCustomization? _findCustomizationById(String? id) {
    if (id == null || id.isEmpty) return null;
    for (final c in timetableCustomizations) {
      if (c.id == id) return c;
    }
    return null;
  }

  ScheduleEntry? _findBaseEntryFor(ScheduleEntry entry) {
    for (final e in timetableEntries) {
      if (e.cardId == entry.cardId) return e;
    }
    final sig = TimetableService.entrySignature(entry);
    for (final e in timetableEntries) {
      if (TimetableService.entrySignature(e) == sig) return e;
    }
    return null;
  }

  ScheduleEntry? _findBaseEntryForCustomization(TimetableCustomization c) {
    final tid = c.targetCardId;
    if (tid != null && tid.isNotEmpty) {
      for (final e in timetableEntries) {
        if (e.cardId == tid) return e;
      }
    }
    if (c.signature.isNotEmpty) {
      for (final e in timetableEntries) {
        if (TimetableService.entrySignature(e) == c.signature) return e;
      }
    }
    return null;
  }

  ({
    String subject,
    List<String> days,
    String periodStart,
    String periodEnd,
    List<String> classrooms,
    List<String> teachers,
    String note,
  }) _normalizeAndValidateEntryFields({
    required String subject,
    required List<String> days,
    required String periodStart,
    required String periodEnd,
    required List<String> classrooms,
    required List<String> teachers,
    required String note,
  }) {
    final cleanSubject = subject.trim();
    if (cleanSubject.isEmpty) {
      throw ArgumentError.value(subject, 'subject', 'Subject cannot be empty');
    }
    final cleanDays = TimetableService.sanitizeDays(days);
    if (cleanDays.isEmpty) {
      throw ArgumentError.value(days, 'days', 'At least one Mon-Fri day is required');
    }
    final cleanStart = periodStart.trim();
    final cleanEnd = periodEnd.trim();
    final sMin = TimetableService.parseTimeMinutes(cleanStart);
    final eMin = TimetableService.parseTimeMinutes(cleanEnd);
    if (sMin == null || eMin == null || eMin <= sMin) {
      throw ArgumentError(
        'Invalid class time range: "$cleanStart" - "$cleanEnd"',
      );
    }
    return (
      subject: cleanSubject,
      days: cleanDays,
      periodStart: cleanStart,
      periodEnd: cleanEnd,
      classrooms:
          classrooms.map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
      teachers:
          teachers.map((e) => e.trim()).where((e) => e.isNotEmpty).toList(),
      note: note.trim(),
    );
  }

  void _upsertCustomizationInMemory(TimetableCustomization item) {
    final idx = timetableCustomizations.indexWhere((c) => c.id == item.id);
    if (idx >= 0) {
      final next = List<TimetableCustomization>.from(timetableCustomizations);
      next[idx] = item;
      timetableCustomizations = next;
    } else {
      timetableCustomizations = [...timetableCustomizations, item];
    }
  }

  Future<void> hideTimetableEntry(ScheduleEntry entry) async {
    final existing = _findCustomizationById(entry.customizationId);
    if (entry.source == ScheduleEntrySource.custom) {
      final targetId = entry.customizationId ?? entry.cardId;
      await _db.deleteTimetableCustomization(targetId);
      timetableCustomizations =
          timetableCustomizations.where((c) => c.id != targetId).toList();
      await _afterTimetableCustomizationsChanged();
      return;
    }
    if (existing != null &&
        existing.type == TimetableCustomizationType.importEntry) {
      await _db.deleteTimetableCustomization(existing.id);
      timetableCustomizations =
          timetableCustomizations.where((c) => c.id != existing.id).toList();
      await _afterTimetableCustomizationsChanged();
      return;
    }

    final base = _findBaseEntryFor(entry) ?? entry;
    final now = DateTime.now().millisecondsSinceEpoch;
    final item = TimetableCustomization(
      id: 'hide::${base.cardId}',
      type: TimetableCustomizationType.hide,
      targetCardId: base.cardId,
      signature: TimetableService.entrySignature(base),
      subject: base.subject,
      days: TimetableService.sanitizeDays(base.days),
      periodStart: base.periodStart,
      periodEnd: base.periodEnd,
      teachers: base.teachers,
      classrooms: base.classrooms,
      classes: base.classes,
      createdAt: now,
      updatedAt: now,
    );
    await _db.upsertTimetableCustomization(item);
    _upsertCustomizationInMemory(item);
    await _afterTimetableCustomizationsChanged();
  }

  Future<void> unhideTimetableEntry(String customizationId) async {
    await _db.deleteTimetableCustomization(customizationId);
    timetableCustomizations =
        timetableCustomizations.where((c) => c.id != customizationId).toList();
    await _afterTimetableCustomizationsChanged();
  }

  Future<void> restoreAllHiddenTimetableEntries() async {
    final hasHides = timetableCustomizations
        .any((c) => c.type == TimetableCustomizationType.hide);
    if (!hasHides) return;
    await _db.deleteTimetableCustomizationsByType(TimetableCustomizationType.hide);
    timetableCustomizations = timetableCustomizations
        .where((c) => c.type != TimetableCustomizationType.hide)
        .toList();
    await _afterTimetableCustomizationsChanged();
  }

  Future<void> saveEditedTimetableEntry({
    required ScheduleEntry original,
    required String subject,
    required List<String> days,
    required String periodStart,
    required String periodEnd,
    required List<String> classrooms,
    required List<String> teachers,
    required String note,
  }) async {
    final cleaned = _normalizeAndValidateEntryFields(
      subject: subject,
      days: days,
      periodStart: periodStart,
      periodEnd: periodEnd,
      classrooms: classrooms,
      teachers: teachers,
      note: note,
    );
    final now = DateTime.now().millisecondsSinceEpoch;

    final existing = _findCustomizationById(original.customizationId);
    if (existing != null &&
        (original.source == ScheduleEntrySource.custom ||
            existing.type == TimetableCustomizationType.importEntry)) {
      final updated = existing.copyWith(
        subject: cleaned.subject,
        days: cleaned.days,
        periodStart: cleaned.periodStart,
        periodEnd: cleaned.periodEnd,
        classrooms: cleaned.classrooms,
        teachers: cleaned.teachers,
        note: cleaned.note,
        hasFieldEdits: true,
        updatedAt: now,
      );
      await _db.upsertTimetableCustomization(updated);
      _upsertCustomizationInMemory(updated);
      await _afterTimetableCustomizationsChanged();
      return;
    }

    final base = _findBaseEntryFor(original) ?? original;
    final item = TimetableCustomization(
      id: 'override::${base.cardId}',
      type: TimetableCustomizationType.override,
      targetCardId: base.cardId,
      signature: TimetableService.entrySignature(base),
      subject: cleaned.subject,
      days: cleaned.days,
      periodStart: cleaned.periodStart,
      periodEnd: cleaned.periodEnd,
      teachers: cleaned.teachers,
      classrooms: cleaned.classrooms,
      classes: base.classes,
      note: cleaned.note,
      hasFieldEdits: true,
      createdAt: existing?.createdAt ?? now,
      updatedAt: now,
    );
    await _db.upsertTimetableCustomization(item);
    _upsertCustomizationInMemory(item);
    await _afterTimetableCustomizationsChanged();
  }

  Future<bool> revertTimetableEntry(ScheduleEntry entry) async {
    final existing = _findCustomizationById(entry.customizationId);
    if (existing == null) return false;
    if (existing.type == TimetableCustomizationType.override) {
      await _db.deleteTimetableCustomization(existing.id);
      timetableCustomizations =
          timetableCustomizations.where((c) => c.id != existing.id).toList();
      await _afterTimetableCustomizationsChanged();
      return true;
    }
    if (existing.type == TimetableCustomizationType.importEntry) {
      final live = _findBaseEntryForCustomization(existing) ??
          _findBaseEntryFor(entry);
      if (live == null) return false;
      final now = DateTime.now().millisecondsSinceEpoch;
      final reverted = existing.copyWith(
        targetCardId: live.cardId,
        signature: TimetableService.entrySignature(live),
        subject: live.subject,
        days: TimetableService.sanitizeDays(live.days),
        periodStart: live.periodStart,
        periodEnd: live.periodEnd,
        teachers: live.teachers,
        classrooms: live.classrooms,
        classes: live.classes,
        note: '',
        hasFieldEdits: false,
        updatedAt: now,
      );
      await _db.upsertTimetableCustomization(reverted);
      _upsertCustomizationInMemory(reverted);
      await _afterTimetableCustomizationsChanged();
      return true;
    }
    return false;
  }

  Future<void> addCustomTimetableEntry({
    required String subject,
    required List<String> days,
    required String periodStart,
    required String periodEnd,
    required List<String> classrooms,
    required List<String> teachers,
    required String note,
  }) async {
    final cleaned = _normalizeAndValidateEntryFields(
      subject: subject,
      days: days,
      periodStart: periodStart,
      periodEnd: periodEnd,
      classrooms: classrooms,
      teachers: teachers,
      note: note,
    );
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    final id = 'custom::${DateTime.now().microsecondsSinceEpoch}::${++_customIdSeq}';
    final item = TimetableCustomization(
      id: id,
      type: TimetableCustomizationType.custom,
      subject: cleaned.subject,
      days: cleaned.days,
      periodStart: cleaned.periodStart,
      periodEnd: cleaned.periodEnd,
      teachers: cleaned.teachers,
      classrooms: cleaned.classrooms,
      note: cleaned.note,
      hasFieldEdits: true,
      createdAt: nowMs,
      updatedAt: nowMs,
    );
    await _db.upsertTimetableCustomization(item);
    _upsertCustomizationInMemory(item);
    await _afterTimetableCustomizationsChanged();
  }

  Future<int> importTimetableEntries(List<ScheduleEntry> entries) async {
    if (entries.isEmpty) return 0;
    final now = DateTime.now().millisecondsSinceEpoch;
    final existingIds = timetableCustomizations.map((c) => c.id).toSet();
    final existingSigs = timetableCustomizations
        .where((c) => c.type == TimetableCustomizationType.importEntry)
        .map((c) => c.signature)
        .toSet();

    final toAdd = <TimetableCustomization>[];
    for (int i = 0; i < entries.length; i++) {
      final e = entries[i];
      final id = 'import::${e.cardId}';
      final sig = TimetableService.entrySignature(e);
      if (existingIds.contains(id) || existingSigs.contains(sig)) continue;
      existingIds.add(id);
      existingSigs.add(sig);
      toAdd.add(
        TimetableCustomization(
          id: id,
          type: TimetableCustomizationType.importEntry,
          targetCardId: e.cardId,
          signature: sig,
          subject: e.subject,
          days: TimetableService.sanitizeDays(e.days),
          periodStart: e.periodStart,
          periodEnd: e.periodEnd,
          teachers: e.teachers,
          classrooms: e.classrooms,
          classes: e.classes,
          hasFieldEdits: false,
          createdAt: now + i,
          updatedAt: now + i,
        ),
      );
    }
    if (toAdd.isEmpty) return 0;
    await _db.upsertTimetableCustomizations(toAdd);
    timetableCustomizations = [...timetableCustomizations, ...toAdd];
    await _afterTimetableCustomizationsChanged();
    return toAdd.length;
  }

  Future<void> resetTimetableCustomizations({bool keepCustom = false}) async {
    await _db.clearTimetableCustomizations(keepCustom: keepCustom);
    timetableCustomizations = keepCustom
        ? timetableCustomizations
            .where((c) => c.type == TimetableCustomizationType.custom)
            .toList()
        : [];
    timetableUpdateNoticeTtNum = '';
    await _db.saveSetting('timetable_update_notice_tt_num', '');
    await _afterTimetableCustomizationsChanged();
  }

  Future<void> dismissTimetableUpdateNotice() async {
    if (timetableUpdateNoticeTtNum.isEmpty) return;
    timetableUpdateNoticeTtNum = '';
    await _db.saveSetting('timetable_update_notice_tt_num', '');
    notifyListeners();
  }

  Future<void> changeTimetableGroup(
    String newGroup, {
    bool resetCustomizations = false,
  }) async {
    final groupChanged = settings.timetableGroup != newGroup;
    if (resetCustomizations) {
      await _db.clearTimetableCustomizations(keepCustom: false);
      timetableCustomizations = [];
      timetableUpdateNoticeTtNum = '';
      await _db.saveSetting('timetable_update_notice_tt_num', '');
    }
    await updateSettings(
      settings.copyWith(
        timetableGroup: newGroup,
        timetableGroupAutoDetected: false,
      ),
    );
    if (resetCustomizations && !groupChanged) {
      await _rescheduleClassReminders();
      await UpdateService.refreshHomeWidgets();
      notifyListeners();
    }
  }

  // ── Hidden Deadlines & Updates ──────────────────────────────

  Future<void> setAssignmentHidden(String assignmentId, bool hidden) async {
    await _db.setAssignmentHidden(assignmentId, hidden);
    if (hidden) {
      hiddenAssignmentIds.add(assignmentId);
    } else {
      hiddenAssignmentIds.remove(assignmentId);
    }
    await _rescheduleDeadlineReminders();
    await UpdateService.refreshHomeWidgets();
    notifyListeners();
  }

  Future<UpdateCheckResult> checkForUpdate({bool silent = false}) async {
    if (!silent) {
      isCheckingUpdate = true;
      notifyListeners();
    }
    try {
      currentPatchNumber ??= await _updater.readCurrentPatchNumber();
      final results = await Future.wait<dynamic>([
        _updater.checkForUpdate(),
        _checkOtaPatch(),
      ]);
      final res = results[0] as UpdateCheckResult;
      if (res.status == UpdateCheckStatus.available) {
        availableUpdate = res.release;
        return res;
      }
      if (res.status == UpdateCheckStatus.upToDate) {
        availableUpdate = null;
      }
      if (isOtaPatchReady) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.patchReady,
          release: res.release,
          patchNumber: pendingPatchNumber,
        );
      }
      return res;
    } finally {
      isCheckingUpdate = false;
      notifyListeners();
    }
  }

  Future<void> _checkOtaPatch() {
    if (_otaCheckFuture != null) return _otaCheckFuture!;
    if (!_updater.isOtaAvailable) return Future.value();
    final future = _runOtaPatchCheck().whenComplete(() {
      _otaCheckFuture = null;
    });
    _otaCheckFuture = future;
    return future;
  }

  Future<void> _runOtaPatchCheck() async {
    try {
      currentPatchNumber ??= await _updater.readCurrentPatchNumber();
      final res = await _updater.checkAndDownloadOtaPatch(
        onDownloading: () {
          isDownloadingOtaPatch = true;
          notifyListeners();
        },
      );
      if (res.status == OtaPatchStatus.restartRequired) {
        isOtaPatchReady = true;
        pendingPatchNumber = res.nextPatchNumber;
        if (res.downloadedNow) {
          otaBannerDismissed = false;
          AppLogger.instance.info(
            'UPDATE',
            'Shorebird OTA patch #${res.nextPatchNumber ?? "?"} downloaded; restart required',
          );
        }
      } else if (res.status == OtaPatchStatus.error) {
        AppLogger.instance.warn(
          'UPDATE',
          'Shorebird OTA patch check/download failed: ${res.errorMessage}',
        );
      }
    } finally {
      isDownloadingOtaPatch = false;
    }
  }

  void dismissUpdateBanner() {
    updateBannerDismissed = true;
    notifyListeners();
  }

  void dismissOtaBanner() {
    otaBannerDismissed = true;
    notifyListeners();
  }

  Future<bool> restartToApplyPatch() async {
    return UpdateService.restartApp();
  }

  // ── App Lock PIN ────────────────────────────────────────────

  Future<void> setPin(String pin) async {
    final hash = PinLockService.hashPin(pin);
    await _db.saveSetting('pin_hash', hash);
    await _db.saveSetting('pin_failed_attempts', '0');
    await _db.saveSetting('pin_locked_until_ms', '0');
    _pinHash = hash;
    pinFailedAttempts = 0;
    pinLockedUntilMs = 0;
    isAppLocked = false;
    _backgroundedAt = null;
    settings = settings.copyWith(pinEnabled: true);
    notifyListeners();
  }

  Future<bool> verifyPin(String pin, {DateTime? now}) async {
    final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    if (pinLockedUntilMs > nowMs) {
      return false;
    }
    if (PinLockService.verifyPin(pin, _pinHash)) {
      pinFailedAttempts = 0;
      pinLockedUntilMs = 0;
      await _db.saveSetting('pin_failed_attempts', '0');
      await _db.saveSetting('pin_locked_until_ms', '0');
      notifyListeners();
      return true;
    }

    pinFailedAttempts += 1;
    if (pinFailedAttempts >= PinLockService.maxFailedAttempts) {
      pinLockedUntilMs = nowMs + PinLockService.lockoutDuration.inMilliseconds;
      pinFailedAttempts = 0;
    }
    await _db.saveSetting('pin_failed_attempts', pinFailedAttempts.toString());
    await _db.saveSetting('pin_locked_until_ms', pinLockedUntilMs.toString());
    notifyListeners();
    return false;
  }

  Future<bool> unlockWithPin(String pin, {DateTime? now}) async {
    final ok = await verifyPin(pin, now: now);
    if (!ok) return false;
    isAppLocked = false;
    _backgroundedAt = null;
    notifyListeners();

    final pending = _pendingNotificationPayload;
    _pendingNotificationPayload = null;
    if (pending != null && pending.isNotEmpty) {
      handleNotificationPayload(pending);
    }
    return true;
  }

  Future<bool> changePin(String currentPin, String newPin) async {
    final ok = await verifyPin(currentPin);
    if (!ok) return false;
    await setPin(newPin);
    return true;
  }

  Future<bool> disablePin(String currentPin) async {
    final ok = await verifyPin(currentPin);
    if (!ok) return false;
    await _db.saveSetting('pin_hash', '');
    await _db.saveSetting('pin_failed_attempts', '0');
    await _db.saveSetting('pin_locked_until_ms', '0');
    _pinHash = '';
    pinFailedAttempts = 0;
    pinLockedUntilMs = 0;
    isAppLocked = false;
    _backgroundedAt = null;
    settings = settings.copyWith(pinEnabled: false);
    notifyListeners();
    return true;
  }

  void handleAppLifecycleState(AppLifecycleState state, {DateTime? now}) {
    if (!isLoggedIn || !isPinConfigured) {
      _backgroundedAt = null;
      return;
    }
    final ts = now ?? DateTime.now();
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (PinLockService.isAutoLockSuppressedAt(ts)) return;
      _backgroundedAt ??= ts;
    } else if (state == AppLifecycleState.resumed) {
      if (PinLockService.consumeResumeAutoLockSuppression(now: ts)) {
        _backgroundedAt = null;
        return;
      }
      final shouldLock = PinLockService.shouldLockOnResume(
        mode: settings.pinAutoLock,
        backgroundedAt: _backgroundedAt,
        now: ts,
      );
      _backgroundedAt = null;
      if (shouldLock && !isAppLocked) {
        isAppLocked = true;
        notifyListeners();
      }
    }
  }

  // ── Settings & Reminders ────────────────────────────────────

  Future<void> updateSettings(AppSettings updated) async {
    final prev = settings;
    settings = updated;
    AppHaptics.enabled = updated.hapticsEnabled;
    await _db.saveSetting('theme_mode', updated.themeMode);
    if (prev.themeMode != updated.themeMode) {
      await UpdateService.refreshHomeWidgets();
    }
    await _db.saveSetting('dynamic_color', updated.dynamicColor.toString());
    await _db.saveSetting('language', updated.language);
    await _db.saveSetting('hide_submitted', updated.hideSubmitted.toString());
    await _db.saveSetting(
        'show_all_courses', updated.showAllCourses.toString());
    await _db.saveSetting(
        'notifications_enabled', updated.notificationsEnabled.toString());
    await _db.saveSetting(
        'notify_new_assignments', updated.notifyNewAssignments.toString());
    await _db.saveSetting('notify_assignment_updates',
        updated.notifyAssignmentUpdates.toString());
    await _db.saveSetting(
        'notify_assignments', updated.notifyAssignments.toString());
    await _db.saveSetting('notify_grades', updated.notifyGrades.toString());
    await _db.saveSetting(
        'notify_attendance', updated.notifyAttendance.toString());
    await _db.saveSetting(
        'notify_timetable', updated.notifyTimetable.toString());
    await _db.saveSetting(
        'reminder_offset_minutes', updated.reminderOffsetMinutes.toString());
    await _db.saveSetting('bg_sync_enabled', updated.bgSyncEnabled.toString());
    await _db.saveSetting(
        'bg_sync_interval_hours', updated.bgSyncIntervalHours.toString());
    await _db.saveSetting('bg_sync_interval_minutes',
        updated.effectiveBgSyncIntervalMinutes.toString());
    await _db.saveSetting(
        'bg_sync_new_assignments', updated.bgSyncNewAssignments.toString());
    await _db.saveSetting('bg_sync_assignment_updates',
        updated.bgSyncAssignmentUpdates.toString());
    await _db.saveSetting('bg_sync_grades', updated.bgSyncGrades.toString());
    await _db.saveSetting(
        'bg_sync_attendance', updated.bgSyncAttendance.toString());
    await _db.saveSetting('timetable_group', updated.timetableGroup);
    await _db.saveSetting(
      'timetable_group_auto_detected',
      updated.timetableGroupAutoDetected.toString(),
    );
    await _db.saveSetting('haptics_enabled', updated.hapticsEnabled.toString());
    await _db.saveSetting(
        'diagnostics_enabled', updated.diagnosticsEnabled.toString());
    await _db.saveSetting('ai_provider', updated.aiProvider);
    await _db.saveSetting('ai_base_url', updated.aiBaseUrl);
    await _db.saveSetting('ai_api_key', updated.aiApiKey);
    await _db.saveSetting('ai_model', updated.aiModel);
    await _db.saveSetting(
      'ai_custom_supports_images',
      updated.aiCustomSupportsImages.toString(),
    );
    await _db.saveSetting(
      'ai_custom_supports_pdf',
      updated.aiCustomSupportsPdf.toString(),
    );
    final normalizedAutoLock =
        PinLockService.normalizeAutoLockMode(updated.pinAutoLock);
    await _db.saveSetting('pin_auto_lock', normalizedAutoLock);
    settings = updated.copyWith(
      pinEnabled: _pinHash.isNotEmpty,
      pinAutoLock: normalizedAutoLock,
    );
    AppLogger.instance.enabled = updated.diagnosticsEnabled;
    notifyListeners();

    final classRemindersChanged =
        prev.notificationsEnabled != updated.notificationsEnabled ||
            prev.notifyTimetable != updated.notifyTimetable ||
            prev.reminderOffsetMinutes != updated.reminderOffsetMinutes ||
            prev.timetableGroup != updated.timetableGroup ||
            prev.language != updated.language;
    final deadlineRemindersChanged =
        prev.notificationsEnabled != updated.notificationsEnabled ||
            prev.notifyAssignments != updated.notifyAssignments ||
            prev.language != updated.language;
    final bgSyncChanged =
        prev.notificationsEnabled != updated.notificationsEnabled ||
            prev.bgSyncEnabled != updated.bgSyncEnabled ||
            prev.hasAnyBgSyncCheck != updated.hasAnyBgSyncCheck ||
            prev.effectiveBgSyncIntervalMinutes !=
                updated.effectiveBgSyncIntervalMinutes;
    final widgetsChanged = prev.timetableGroup != updated.timetableGroup ||
        prev.language != updated.language ||
        prev.hideSubmitted != updated.hideSubmitted;

    if (classRemindersChanged) {
      await _rescheduleClassReminders();
    }
    if (deadlineRemindersChanged) {
      await _rescheduleDeadlineReminders();
    }
    if (bgSyncChanged) {
      await NotificationService.instance.configureBackgroundSync(
        enabled: isLoggedIn &&
            updated.bgSyncEnabled &&
            updated.hasAnyBgSyncCheck,
        intervalMinutes: updated.effectiveBgSyncIntervalMinutes,
      );
    }
    if (widgetsChanged) {
      await UpdateService.refreshHomeWidgets();
    }
  }

  Future<void> rescheduleAllNotifications() => _rescheduleAllNotifications();

  Future<void> checkBatteryOptimizationPrompt() async {
    if (kIsWeb || !Platform.isAndroid || !isLoggedIn) return;
    final shown = await _db.getSetting('battery_opt_prompt_shown');
    if (shown == 'true') return;
    final unrestricted =
        await NotificationService.instance.isIgnoringBatteryOptimizations();
    if (unrestricted == true) {
      await _db.saveSetting('battery_opt_prompt_shown', 'true');
      return;
    }
    if (unrestricted == false) {
      batteryOptPromptPending = true;
      notifyListeners();
    }
  }

  Future<void> markBatteryOptimizationPromptShown() async {
    batteryOptPromptPending = false;
    await _db.saveSetting('battery_opt_prompt_shown', 'true');
    notifyListeners();
  }

  Future<void> _rescheduleAllNotifications() async {
    await _rescheduleClassReminders();
    await _rescheduleDeadlineReminders();
  }

  Future<void> _rescheduleClassReminders() async {
    final groupEntries = effectiveTimetableEntries;
    await NotificationService.instance.rescheduleClassReminders(
      groupEntries: groupEntries,
      enabled: settings.notificationsEnabled && settings.notifyTimetable,
      offsetMinutes: settings.reminderOffsetMinutes,
      isRu: settings.language == 'ru',
    );
  }

  Future<void> _rescheduleDeadlineReminders() async {
    await NotificationService.instance.rescheduleDeadlineReminders(
      assignments: activeAssignments,
      enabled: settings.notificationsEnabled && settings.notifyAssignments,
      isRu: settings.language == 'ru',
    );
  }

  Future<int> getDownloadsCacheBytes() async {
    try {
      final dir = await getApplicationDocumentsDirectory();
      final filesDir = Directory(p.join(dir.path, 'downloads'));
      if (!await filesDir.exists()) return 0;
      int total = 0;
      await for (final entity in filesDir.list(recursive: true)) {
        if (entity is File) {
          total += await entity.length();
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  Future<void> clearCache() async {
    await _db.clearCacheOnly();
    try {
      final dir = await getApplicationDocumentsDirectory();
      final filesDir = Directory(p.join(dir.path, 'downloads'));
      if (await filesDir.exists()) {
        await filesDir.delete(recursive: true);
      }
    } catch (_) {}
    _assignmentsSyncedThisSession = false;
    courses = [];
    allAssignments = [];
    eclassPrivateFiles = [];
    gradesByCourse.clear();
    syllabusWeightsByCourse.clear();
    syllabusByCourse.clear();
    attendanceByCourse.clear();
    filesByCourse.clear();
    insData = null;
    timetableEntries = [];
    timetableLabel = '';
    notifyListeners();
    await UpdateService.refreshHomeWidgets();
  }

  Future<void> _updateLastSync() async {
    final now = DateTime.now().millisecondsSinceEpoch;
    settings = settings.copyWith(lastSyncAt: now);
    await _db.saveSetting('last_sync_at', now.toString());
  }

  // ── Local Draft Staging (#8) ────────────────────────────────

  Future<void> stageLocalDraft({
    required Assignment assignment,
    required String sourcePath,
    required String fileName,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    var destPath = sourcePath;
    var fileSize = 0;

    final srcFile = File(sourcePath);
    if (await srcFile.exists()) {
      fileSize = await srcFile.length();
      try {
        final dir = await getApplicationDocumentsDirectory();
        final stagedDir = Directory(p.join(dir.path, 'staged_drafts'));
        if (!await stagedDir.exists()) {
          await stagedDir.create(recursive: true);
        }
        final copied = await srcFile.copy(
          p.join(stagedDir.path, '${nowMs}_${p.basename(fileName)}'),
        );
        destPath = copied.path;
      } catch (_) {}
    }

    await _db.saveLocalDraft(
      LocalDraft(
        assignmentId: assignment.id,
        assignId: assignment.assignId,
        courseId: assignment.courseId,
        courseName: assignment.courseName,
        assignmentName: assignment.name,
        due: assignment.due,
        dueTimestamp: assignment.dueTimestamp,
        assignmentUrl: assignment.url,
        filePath: destPath,
        fileName: fileName,
        fileSize: fileSize,
        updatedAt: nowMs,
      ),
    );
    localDrafts = await _db.getLocalDrafts();
    notifyListeners();
  }

  Future<void> removeLocalDraft(LocalDraft draft) async {
    try {
      final f = File(draft.filePath);
      if (await f.exists()) {
        await f.delete();
      }
    } catch (_) {}
    if (draft.id != null) {
      await _db.deleteLocalDraft(draft.id!);
    }
    localDrafts = await _db.getLocalDrafts();
    notifyListeners();
  }

  Future<void> uploadLocalDraft(
    LocalDraft draft, {
    required bool submitForGrading,
  }) async {
    final assignId = draft.assignId;
    if (assignId == null) {
      throw EclassException('Assignment upload ID unavailable');
    }
    await eclass.uploadSubmission(
      assignId,
      draft.filePath,
      draft.fileName,
      submitForGrading: submitForGrading,
      assignmentUrl: draft.assignmentUrl,
    );
    await removeLocalDraft(draft);
    if (draft.courseId.isNotEmpty) {
      await syncCourseAssignments(draft.courseId, draft.courseName);
    } else {
      await syncAllAssignments();
    }
  }

  // ── eClass Private Files (/user/files.php) ──────────────────

  Future<void> syncPrivateFiles({bool silent = false}) async {
    if (!isLoggedIn || _privateFilesSyncInFlight) return;
    _privateFilesSyncInFlight = true;
    if (!silent) {
      isSyncingPrivateFiles = true;
      notifyListeners();
    }
    try {
      final fetched = await eclass.getPrivateFiles();
      eclassPrivateFiles = fetched;
      await _db.saveEclassPrivateFiles(fetched);
      isOffline = false;
      AppLogger.instance.info(
        'ECLASS',
        'Synced ${fetched.length} eClass saved files',
      );
    } catch (e) {
      if (EclassService.isConnectionError(e)) {
        isOffline = true;
        AppLogger.instance.warn(
          'ECLASS',
          'Private files sync skipped: host unreachable: $e',
        );
      } else {
        AppLogger.instance.error('ECLASS', 'syncPrivateFiles failed', e);
      }
    } finally {
      _privateFilesSyncInFlight = false;
      isSyncingPrivateFiles = false;
      notifyListeners();
    }
  }

  Future<void> submitPrivateFileToAssignment({
    required EclassPrivateFile file,
    required Assignment assignment,
    required bool submitForGrading,
  }) async {
    final assignId = assignment.assignId;
    if (assignId == null) {
      throw EclassException('Assignment upload ID unavailable');
    }
    final localPath = await eclass.downloadPrivateFile(file);
    await eclass.uploadSubmission(
      assignId,
      localPath,
      file.filename,
      submitForGrading: submitForGrading,
      assignmentUrl: assignment.url,
    );
    if (assignment.courseId.isNotEmpty) {
      await syncCourseAssignments(assignment.courseId, assignment.courseName);
    } else {
      await syncAllAssignments();
    }
  }

  // ── AI Homework Reviews ─────────────────────────────────────

  Future<AiReviewResult?> loadAiReview(String assignmentId) async {
    final cached = aiReviewsByAssignment[assignmentId];
    if (cached != null) {
      final rehydrated = AiReviewService.rehydrateCachedReview(cached);
      if (!identical(rehydrated, cached)) {
        aiReviewsByAssignment[assignmentId] = rehydrated;
      }
      return rehydrated;
    }
    final fromDb = await _db.getAiReview(assignmentId);
    if (fromDb != null) {
      final rehydrated = AiReviewService.rehydrateCachedReview(fromDb);
      aiReviewsByAssignment[assignmentId] = rehydrated;
      notifyListeners();
      return rehydrated;
    }
    return null;
  }

  Future<void> saveAiReview(AiReviewResult review) async {
    aiReviewsByAssignment[review.assignmentId] = review;
    await _db.saveAiReview(review);
    notifyListeners();
  }

  Future<void> clearAiReview(String assignmentId) async {
    aiReviewsByAssignment.remove(assignmentId);
    await _db.deleteAiReview(assignmentId);
    notifyListeners();
  }
}
