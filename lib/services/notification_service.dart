import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import '../models/models.dart';
import 'app_logger.dart';
import 'pin_lock_service.dart';
import 'timetable_service.dart';

class BgSyncStatus {
  final int lastRunAtMs;
  final String lastResult;
  final String lastError;

  const BgSyncStatus({
    required this.lastRunAtMs,
    required this.lastResult,
    required this.lastError,
  });

  bool get hasRun => lastRunAtMs > 0 && lastResult != 'never';
}

class BgNotifiedKeys {
  final Set<String> assignments;
  final Set<String> assignmentDues;
  final Set<String> grades;
  final Set<String> attendance;

  const BgNotifiedKeys({
    this.assignments = const {},
    this.assignmentDues = const {},
    this.grades = const {},
    this.attendance = const {},
  });
}

class NotificationService {
  static final NotificationService instance = NotificationService._internal();
  NotificationService._internal();

  static const _bgChannel = MethodChannel('uz.inha.inhahub/bg_sync');

  final FlutterLocalNotificationsPlugin _plugin =
      FlutterLocalNotificationsPlugin();
  bool _initialized = false;
  Future<void>? _initFuture;
  Future<void> _classRescheduleChain = Future<void>.value();
  Future<void> _deadlineRescheduleChain = Future<void>.value();
  late tz.Location _tashkent;
  void Function(String payload)? _onPayloadTap;
  String? _pendingLaunchPayload;

  /// Deterministic non-colliding notification ID in `10000..59999`, disjoint
  /// from scheduled class reminders (`1000..1199`), deadline reminders
  /// (`2000..2299`), worker alerts (`3000..3999`), and tests (`9000..9099`).
  static int stableAlertId(String key) {
    var hash = 0x811C9DC5;
    for (final unit in key.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return 10000 + (hash % 50000);
  }

  static int maxClassRemindersFor({required bool isIos}) => isIos ? 30 : 200;

  static int maxDeadlineRemindersFor({required bool isIos}) =>
      isIos ? 30 : 298;

  void setOnPayloadTap(void Function(String payload) handler) {
    _onPayloadTap = handler;
    final pending = _pendingLaunchPayload;
    if (pending != null && pending.isNotEmpty) {
      _pendingLaunchPayload = null;
      handler(pending);
    }
  }

  void _dispatchPayload(String? payload) {
    if (payload == null || payload.isEmpty) return;
    final handler = _onPayloadTap;
    if (handler != null) {
      handler(payload);
    } else {
      _pendingLaunchPayload = payload;
    }
  }

  Future<void> init() {
    if (_initialized) return Future<void>.value();
    final existing = _initFuture;
    if (existing != null) return existing;
    final future = _initImpl();
    _initFuture = future;
    return future;
  }

  Future<void> _initImpl() async {
    try {
      tz_data.initializeTimeZones();
      _tashkent = tz.getLocation('Asia/Tashkent');
      tz.setLocalLocation(_tashkent);

      const androidInit =
          AndroidInitializationSettings('@drawable/ic_stat_inha');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
      );
      const initSettings =
          InitializationSettings(android: androidInit, iOS: darwinInit);
      await _plugin.initialize(
        initSettings,
        onDidReceiveNotificationResponse: (resp) =>
            _dispatchPayload(resp.payload),
      );

      final launchDetails = await _plugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        _dispatchPayload(launchDetails?.notificationResponse?.payload);
      }

      _initialized = true;

      if (!kIsWeb && Platform.isIOS) {
        final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
            IOSFlutterLocalNotificationsPlugin>();
        if (iosPlugin != null) {
          unawaited(
            iosPlugin.requestPermissions(
              alert: true,
              badge: true,
              sound: true,
            ),
          );
        }
      } else {
        final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
        if (androidPlugin != null) {
          unawaited(androidPlugin.requestNotificationsPermission());
        }
      }
    } catch (e) {
      _initFuture = null;
      AppLogger.instance.error('NOTIF', 'init failed', e);
    }
  }

  Future<void> showGradeNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) =>
      showNotification(
        id: id,
        title: title,
        body: body,
        payload: payload,
        channelId: 'inha_grades',
        channelName: 'Grade Updates',
      );

  Future<void> showAssignmentUpdateNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) =>
      showNotification(
        id: id,
        title: title,
        body: body,
        payload: payload,
        channelId: 'inha_assignment_updates',
        channelName: 'Assignment Updates',
      );

  Future<void> showAttendanceNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
  }) =>
      showNotification(
        id: id,
        title: title,
        body: body,
        payload: payload,
        channelId: 'inha_attendance',
        channelName: 'Attendance Updates',
      );

  Future<bool?> areNotificationsEnabled() async {
    if (!_initialized) await init();
    if (!kIsWeb && Platform.isIOS) {
      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      final perms = await iosPlugin?.checkPermissions();
      return perms?.isEnabled;
    }
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return androidPlugin?.areNotificationsEnabled();
  }

  Future<bool?> requestPermission() async {
    if (!_initialized) await init();
    if (!kIsWeb && Platform.isIOS) {
      final iosPlugin = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      return iosPlugin?.requestPermissions(
        alert: true,
        badge: true,
        sound: true,
      );
    }
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return androidPlugin?.requestNotificationsPermission();
  }

  Future<List<PendingNotificationRequest>> getPendingNotifications() async {
    if (!_initialized) await init();
    return _plugin.pendingNotificationRequests();
  }

  Future<bool?> canScheduleExactAlarms() async {
    if (!_initialized) await init();
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return androidPlugin?.canScheduleExactNotifications();
  }

  Future<bool?> requestExactAlarmPermission() async {
    if (!_initialized) await init();
    final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    return androidPlugin?.requestExactAlarmsPermission();
  }

  Future<(AndroidScheduleMode mode, bool exact)> _resolveScheduleMode({
    bool requestIfDenied = false,
  }) async {
    try {
      final androidPlugin = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      var canExact =
          await androidPlugin?.canScheduleExactNotifications() ?? false;
      if (!canExact && requestIfDenied) {
        PinLockService.suppressNextResumeAutoLock();
        await androidPlugin?.requestExactAlarmsPermission();
        canExact =
            await androidPlugin?.canScheduleExactNotifications() ?? false;
      }
      if (canExact) {
        return (AndroidScheduleMode.exactAllowWhileIdle, true);
      }
    } catch (_) {}
    return (AndroidScheduleMode.inexactAllowWhileIdle, false);
  }

  Future<void> sendInstantTestNotification({required bool isRu}) async {
    await showNotification(
      id: 9001,
      title: isRu ? 'Тест уведомлений Inha App' : 'Inha App Notification Test',
      body: isRu
          ? 'Уведомления работают корректно!'
          : 'Notifications are working properly!',
      payload: 'tab::4',
    );
  }

  Future<bool> scheduleDelayedTestNotification({
    required bool isRu,
    int delaySeconds = 10,
  }) async {
    if (!_initialized) await init();
    final (mode, exact) = await _resolveScheduleMode(requestIfDenied: true);
    final fireAt =
        tz.TZDateTime.now(_tashkent).add(Duration(seconds: delaySeconds));
    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'inha_updates',
        'Inha App Updates',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );
    await _plugin.zonedSchedule(
      9002,
      isRu
          ? 'Отложенный тест ($delaySecondsс)'
          : 'Delayed Test (${delaySeconds}s)',
      isRu
          ? 'Запланированные будильники в фоне работают!'
          : 'Scheduled background reminders are working!',
      fireAt,
      details,
      payload: 'tab::1',
      androidScheduleMode: mode,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
    );
    return exact;
  }

  Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? payload,
    String channelId = 'inha_updates',
    String channelName = 'Inha App Updates',
  }) async {
    if (!_initialized) await init();
    final androidDetails = AndroidNotificationDetails(
      channelId,
      channelName,
      importance: Importance.high,
      priority: Priority.high,
    );
    await _plugin.show(
      id,
      title,
      body,
      NotificationDetails(
        android: androidDetails,
        iOS: const DarwinNotificationDetails(),
      ),
      payload: payload,
    );
  }

  Future<void> _cancelPendingInRange(int startInclusive, int endExclusive) async {
    try {
      final pending = await _plugin.pendingNotificationRequests();
      for (final req in pending) {
        if (req.id >= startInclusive && req.id < endExclusive) {
          await _plugin.cancel(req.id);
        }
      }
    } catch (e) {
      AppLogger.instance.warn(
        'NOTIF',
        'Failed to cancel notifications in [$startInclusive, $endExclusive): $e',
      );
    }
  }

  Future<void> cancelAllScheduled() async {
    if (!_initialized) await init();
    await _cancelPendingInRange(1000, 1200);
    await _cancelPendingInRange(2000, 2300);
  }

  // ── Offline Scheduled Class Reminders (Weekly, Asia/Tashkent) ──

  Future<void> rescheduleClassReminders({
    required List<ScheduleEntry> groupEntries,
    required bool enabled,
    required int offsetMinutes,
    required bool isRu,
  }) {
    final next = _classRescheduleChain.then((_) => _rescheduleClassRemindersImpl(
          groupEntries: groupEntries,
          enabled: enabled,
          offsetMinutes: offsetMinutes,
          isRu: isRu,
        ));
    _classRescheduleChain = next.catchError((_) {});
    return next;
  }

  Future<void> _rescheduleClassRemindersImpl({
    required List<ScheduleEntry> groupEntries,
    required bool enabled,
    required int offsetMinutes,
    required bool isRu,
  }) async {
    if (!_initialized) await init();

    // Clear previous class reminder IDs (range 1000..1199)
    await _cancelPendingInRange(1000, 1200);
    if (!enabled ||
        groupEntries.isEmpty ||
        TimetableService.activeBreakPeriod() != null) {
      return;
    }

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'inha_timetable',
        'Class Reminders',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final (scheduleMode, _) = await _resolveScheduleMode();
    final isIos = !kIsWeb && Platform.isIOS;
    final maxCount = maxClassRemindersFor(isIos: isIos);
    int nextId = 1000;
    final now = tz.TZDateTime.now(_tashkent);

    for (final e in groupEntries) {
      if (nextId - 1000 >= maxCount) break;
      final parts = e.periodStart.split(':');
      if (parts.length != 2) continue;
      final hour = int.tryParse(parts[0]);
      final minute = int.tryParse(parts[1]);
      if (hour == null || minute == null) continue;

      for (final dayCode in e.days) {
        if (nextId - 1000 >= maxCount) break;
        final dayIdx = TimetableService.dayNames.indexOf(dayCode);
        if (dayIdx < 0) continue;
        final targetWeekday = dayIdx + 1; // 1 = Mon .. 5 = Fri

        var scheduled = tz.TZDateTime(
          _tashkent,
          now.year,
          now.month,
          now.day,
          hour,
          minute,
        ).subtract(Duration(minutes: offsetMinutes));

        while (scheduled.weekday != targetWeekday || !scheduled.isAfter(now)) {
          scheduled = scheduled.add(const Duration(days: 1));
        }

        final cleanedRooms = e.classrooms
            .map(TimetableService.cleanClassroomName)
            .where((r) => r.isNotEmpty)
            .toList();
        final room = cleanedRooms.isEmpty ? '—' : cleanedRooms.join(', ');
        final title = isRu
            ? 'Пара через $offsetMinutes мин: ${e.subject}'
            : 'Class in $offsetMinutes min: ${e.subject}';
        final body = '${e.periodStart}–${e.periodEnd} • $room';

        try {
          await _plugin.zonedSchedule(
            nextId++,
            title,
            body,
            scheduled,
            details,
            payload: 'timetable::$dayIdx',
            androidScheduleMode: scheduleMode,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
            matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
          );
        } catch (err) {
          AppLogger.instance.warn(
            'NOTIF',
            'Failed to schedule class reminder for ${e.subject}: $err',
          );
        }
      }
    }
  }

  // ── Offline Scheduled Assignment Deadline Reminders (24h & 2h) ──

  Future<void> rescheduleDeadlineReminders({
    required List<Assignment> assignments,
    required bool enabled,
    required bool isRu,
  }) {
    final next =
        _deadlineRescheduleChain.then((_) => _rescheduleDeadlineRemindersImpl(
              assignments: assignments,
              enabled: enabled,
              isRu: isRu,
            ));
    _deadlineRescheduleChain = next.catchError((_) {});
    return next;
  }

  Future<void> _rescheduleDeadlineRemindersImpl({
    required List<Assignment> assignments,
    required bool enabled,
    required bool isRu,
  }) async {
    if (!_initialized) await init();

    // Clear previous deadline reminder IDs (range 2000..2299)
    await _cancelPendingInRange(2000, 2300);
    if (!enabled) return;

    const details = NotificationDetails(
      android: AndroidNotificationDetails(
        'inha_deadlines',
        'Assignment Deadlines',
        importance: Importance.high,
        priority: Priority.high,
      ),
      iOS: DarwinNotificationDetails(),
    );

    final (scheduleMode, _) = await _resolveScheduleMode();
    final isIos = !kIsWeb && Platform.isIOS;
    final maxCount = maxDeadlineRemindersFor(isIos: isIos);
    final now = tz.TZDateTime.now(_tashkent);
    int nextId = 2000;

    final pending = assignments
        .where((a) => !a.isSubmitted && a.dueTimestamp > 0)
        .toList()
      ..sort((a, b) => a.dueTimestamp.compareTo(b.dueTimestamp));

    for (final a in pending) {
      if (nextId - 2000 >= maxCount) break;
      final dueDt = tz.TZDateTime.fromMillisecondsSinceEpoch(
        _tashkent,
        a.dueTimestamp * 1000,
      );
      if (!dueDt.isAfter(now)) continue;

      for (final hoursBefore in const [24, 2]) {
        if (nextId - 2000 >= maxCount) break;
        final fireAt = dueDt.subtract(Duration(hours: hoursBefore));
        if (!fireAt.isAfter(now)) continue;

        final title = isRu
            ? 'Дедлайн через $hoursBefore ч: ${a.name}'
            : 'Due in ${hoursBefore}h: ${a.name}';
        final body = '${a.courseName} • ${a.due}';

        try {
          await _plugin.zonedSchedule(
            nextId++,
            title,
            body,
            fireAt,
            details,
            payload: 'assignment::${a.id}',
            androidScheduleMode: scheduleMode,
            uiLocalNotificationDateInterpretation:
                UILocalNotificationDateInterpretation.absoluteTime,
          );
        } catch (err) {
          AppLogger.instance.warn(
            'NOTIF',
            'Failed to schedule deadline reminder for ${a.name}: $err',
          );
        }
      }
    }
  }

  // ── Native Android WorkManager Background Sync ──────────────

  Future<void> configureBackgroundSync({
    required bool enabled,
    int? intervalMinutes,
    int intervalHours = 2,
  }) async {
    if (kIsWeb || !Platform.isAndroid) return;
    final effectiveMinutes =
        (intervalMinutes ?? (intervalHours * 60)).clamp(15, 24 * 60);
    try {
      if (enabled) {
        await _bgChannel.invokeMethod('schedule', {
          'intervalMinutes': effectiveMinutes,
        });
      } else {
        await _bgChannel.invokeMethod('cancel');
      }
    } catch (e) {
      AppLogger.instance.warn('NOTIF', 'configureBackgroundSync failed: $e');
    }
  }

  Future<BgSyncStatus?> getBackgroundSyncStatus() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      final raw =
          await _bgChannel.invokeMapMethod<String, dynamic>('getStatus');
      if (raw == null) return null;
      return BgSyncStatus(
        lastRunAtMs: (raw['lastRunAtMs'] as num?)?.toInt() ?? 0,
        lastResult: (raw['lastResult'] as String?) ?? 'never',
        lastError: (raw['lastError'] as String?) ?? '',
      );
    } catch (_) {
      return null;
    }
  }

  Future<BgNotifiedKeys> getBackgroundNotifiedKeys() async {
    if (kIsWeb || !Platform.isAndroid) return const BgNotifiedKeys();
    try {
      final raw =
          await _bgChannel.invokeMapMethod<String, dynamic>('getNotifiedKeys');
      if (raw == null) return const BgNotifiedKeys();
      Set<String> readSet(String k) {
        final v = raw[k];
        if (v is List) return v.map((e) => e.toString()).toSet();
        return const {};
      }

      return BgNotifiedKeys(
        assignments: readSet('assignments'),
        assignmentDues: readSet('assignmentDues'),
        grades: readSet('grades'),
        attendance: readSet('attendance'),
      );
    } catch (_) {
      return const BgNotifiedKeys();
    }
  }

  Future<void> clearBackgroundSyncState() async {
    if (kIsWeb || !Platform.isAndroid) return;
    try {
      await _bgChannel.invokeMethod('clearState');
    } catch (_) {}
  }

  Future<bool?> isIgnoringBatteryOptimizations() async {
    if (kIsWeb || !Platform.isAndroid) return null;
    try {
      return await _bgChannel
          .invokeMethod<bool>('isIgnoringBatteryOptimizations');
    } catch (_) {
      return null;
    }
  }

  Future<bool> openBatteryOptimizationSettings() async {
    if (kIsWeb || !Platform.isAndroid) return false;
    PinLockService.suppressNextResumeAutoLock();
    try {
      final ok = await _bgChannel
              .invokeMethod<bool>('openBatteryOptimizationSettings') ??
          false;
      if (!ok) {
        PinLockService.clearResumeAutoLockSuppression();
      }
      return ok;
    } catch (_) {
      PinLockService.clearResumeAutoLockSuppression();
      return false;
    }
  }
}
