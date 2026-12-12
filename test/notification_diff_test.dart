import 'package:flutter_test/flutter_test.dart';
import 'package:inhahub/models/models.dart';
import 'package:inhahub/services/notification_diff.dart';
import 'package:inhahub/services/notification_service.dart';

void main() {
  group('AppSettings notification helpers', () {
    test('defaults and effectiveBgSyncIntervalMinutes', () {
      const defaults = AppSettings();
      expect(defaults.notificationsEnabled, isTrue);
      expect(defaults.notifyNewAssignments, isTrue);
      expect(defaults.notifyAssignmentUpdates, isTrue);
      expect(defaults.notifyAssignments, isTrue);
      expect(defaults.notifyGrades, isTrue);
      expect(defaults.notifyAttendance, isTrue);
      expect(defaults.notifyTimetable, isTrue);
      expect(defaults.bgSyncIntervalHours, 2);
      expect(defaults.effectiveBgSyncIntervalMinutes, 120);
      expect(defaults.bgSyncNewAssignments, isTrue);
      expect(defaults.bgSyncAssignmentUpdates, isTrue);
      expect(defaults.bgSyncGrades, isTrue);
      expect(defaults.bgSyncAttendance, isTrue);
      expect(defaults.hasAnyOnlineNotification, isTrue);
      expect(defaults.hasAnyBgSyncCheck, isTrue);
      expect(defaults.diagnosticsEnabled, isTrue);
      expect(defaults.enabledNotificationCategoriesCount, 6);

      final halfHour = defaults.copyWith(bgSyncIntervalMinutes: 30);
      expect(halfHour.effectiveBgSyncIntervalMinutes, 30);

      final masterOff = defaults.copyWith(notificationsEnabled: false);
      expect(masterOff.hasAnyOnlineNotification, isFalse);
      expect(masterOff.hasAnyBgSyncCheck, isFalse);
      expect(masterOff.enabledNotificationCategoriesCount, 0);

      final noBgAttendance = defaults.copyWith(bgSyncAttendance: false);
      expect(noBgAttendance.effectiveBgSyncAttendance, isFalse);
      expect(noBgAttendance.notifyAttendance, isTrue);
      expect(noBgAttendance.enabledNotificationCategoriesCount, 6);

      final bgAllOff = defaults.copyWith(
        bgSyncNewAssignments: false,
        bgSyncAssignmentUpdates: false,
        bgSyncGrades: false,
        bgSyncAttendance: false,
      );
      expect(bgAllOff.hasAnyBgSyncCheck, isFalse);
      expect(bgAllOff.hasAnyOnlineNotification, isTrue);

      final offlineOnly = defaults.copyWith(
        notifyNewAssignments: false,
        notifyAssignmentUpdates: false,
        notifyGrades: false,
        notifyAttendance: false,
      );
      expect(offlineOnly.hasAnyOnlineNotification, isFalse);
      expect(offlineOnly.hasAnyBgSyncCheck, isFalse);
      expect(offlineOnly.enabledNotificationCategoriesCount, 2);
    });
  });

  group('NotificationDiff', () {
    test('diffNewAssignments skips empty baseline and hidden items', () {
      const a1 = Assignment(
        id: '1::1',
        courseId: '1',
        courseName: 'CS',
        name: 'HW 1',
        due: '01.12.2026',
        dueTimestamp: 1700000000,
        status: 'No submission',
      );
      const a2 = Assignment(
        id: '1::2',
        courseId: '1',
        courseName: 'CS',
        name: 'HW 2',
        due: '05.12.2026',
        dueTimestamp: 1700100000,
        status: 'No submission',
      );

      expect(
        NotificationDiff.diffNewAssignments(
          oldIds: const {},
          fetched: const [a1, a2],
          hiddenIds: const {},
        ),
        isEmpty,
      );

      final added = NotificationDiff.diffNewAssignments(
        oldIds: const {'1::1'},
        fetched: const [a1, a2],
        hiddenIds: const {},
      );
      expect(added.map((a) => a.id), ['1::2']);

      final hidden = NotificationDiff.diffNewAssignments(
        oldIds: const {'1::1'},
        fetched: const [a1, a2],
        hiddenIds: const {'1::2'},
      );
      expect(hidden, isEmpty);
    });

    test('diffAssignmentUpdates detects moved due date and new feedback', () {
      const oldA1 = Assignment(
        id: '1::1',
        courseId: '1',
        courseName: 'CS',
        name: 'HW 1',
        due: '01.12.2026',
        dueTimestamp: 1700000000,
        status: 'No submission',
      );
      const newA1 = Assignment(
        id: '1::1',
        courseId: '1',
        courseName: 'CS',
        name: 'HW 1',
        due: '03.12.2026',
        dueTimestamp: 1700172800,
        status: 'No submission',
      );
      const oldA2 = Assignment(
        id: '1::2',
        courseId: '1',
        courseName: 'CS',
        name: 'HW 2',
        due: '05.12.2026',
        dueTimestamp: 1700200000,
        status: 'Submitted',
        feedbackComment: '',
      );
      const newA2 = Assignment(
        id: '1::2',
        courseId: '1',
        courseName: 'CS',
        name: 'HW 2',
        due: '05.12.2026',
        dueTimestamp: 1700200000,
        status: 'Submitted',
        feedbackComment: 'Great solution!',
      );
      const unchanged = Assignment(
        id: '1::3',
        courseId: '1',
        courseName: 'CS',
        name: 'HW 3',
        due: '08.12.2026',
        dueTimestamp: 1700300000,
        status: 'No submission',
      );

      expect(
        NotificationDiff.diffAssignmentUpdates(
          oldById: const {},
          fetched: const [newA1, newA2],
          hiddenIds: const {},
        ),
        isEmpty,
      );

      final events = NotificationDiff.diffAssignmentUpdates(
        oldById: const {'1::1': oldA1, '1::2': oldA2, '1::3': unchanged},
        fetched: const [newA1, newA2, unchanged],
        hiddenIds: const {},
      );
      expect(events.length, 2);
      expect(events[0].assignment.id, '1::1');
      expect(events[0].deadlineChanged, isTrue);
      expect(events[0].feedbackChanged, isFalse);
      expect(events[1].assignment.id, '1::2');
      expect(events[1].deadlineChanged, isFalse);
      expect(events[1].feedbackChanged, isTrue);

      final hiddenEvents = NotificationDiff.diffAssignmentUpdates(
        oldById: const {'1::1': oldA1},
        fetched: const [newA1],
        hiddenIds: const {'1::1'},
      );
      expect(hiddenEvents, isEmpty);
    });

    test('diffCourseGrades detects changed item grades and ignores totals/blanks',
        () {
      const oldGrades = [
        GradeItem(courseId: '1', name: 'Quiz 1', value: '-', itemType: 'item'),
        GradeItem(
            courseId: '1', name: 'Midterm', value: '25.0', itemType: 'item'),
        GradeItem(
            courseId: '1',
            name: 'Course total',
            value: '25.0',
            itemType: 'total'),
      ];
      const newGrades = [
        GradeItem(
            courseId: '1', name: 'Quiz 1', value: '18.5', itemType: 'item'),
        GradeItem(
            courseId: '1', name: 'Midterm', value: '25.0', itemType: 'item'),
        GradeItem(
            courseId: '1', name: 'Quiz 2', value: '—', itemType: 'item'),
        GradeItem(
            courseId: '1',
            name: 'Course total',
            value: '43.5',
            itemType: 'total'),
      ];

      expect(
        NotificationDiff.diffCourseGrades(
          oldGrades: const [],
          newGrades: newGrades,
        ),
        isEmpty,
      );

      final changed = NotificationDiff.diffCourseGrades(
        oldGrades: oldGrades,
        newGrades: newGrades,
      );
      expect(changed.length, 1);
      expect(changed.single.name, 'Quiz 1');
      expect(changed.single.value, '18.5');
    });

    test('normalizeGradeValue matches Kotlin worker canonical formatting', () {
      expect(NotificationDiff.normalizeGradeValue('18.00'), '18');
      expect(NotificationDiff.normalizeGradeValue('18.50'), '18.5');
      expect(NotificationDiff.normalizeGradeValue('0.00'), '0');
      expect(NotificationDiff.normalizeGradeValue(' 20 '), '20');
      expect(NotificationDiff.normalizeGradeValue('95.0%'), '95.0%');
      expect(NotificationDiff.normalizeGradeValue('-'), '-');
      expect(NotificationDiff.normalizeGradeValue('18.25'), '18.25');
    });

    test('diffAttendance detects new marks, status flips, and <80% threshold',
        () {
      const oldAtt = AttendanceData(
        courseId: '101',
        attendanceCount: 4,
        absenceCount: 1,
        lateCount: 0,
        othersCount: 0,
        records: [
          AttendanceRecord(
            date: '2026-10-01',
            className: 'Lecture 1',
            attendance: '○',
            absence: '',
            late: '',
            others: '',
          ),
          AttendanceRecord(
            date: '2026-10-01',
            className: 'Lecture 1',
            attendance: '○',
            absence: '',
            late: '',
            others: '',
          ),
        ],
      );

      expect(
        NotificationDiff.diffAttendance(oldData: null, newData: oldAtt),
        isNull,
      );
      expect(
        NotificationDiff.diffAttendance(oldData: oldAtt, newData: oldAtt),
        isNull,
      );

      const newAtt = AttendanceData(
        courseId: '101',
        attendanceCount: 4,
        absenceCount: 2,
        lateCount: 1,
        othersCount: 0,
        records: [
          AttendanceRecord(
            date: '2026-10-01',
            className: 'Lecture 1',
            attendance: '○',
            absence: '',
            late: '',
            others: '',
          ),
          AttendanceRecord(
            date: '2026-10-01',
            className: 'Lecture 1',
            attendance: '',
            absence: '',
            late: '△',
            others: '',
          ),
          AttendanceRecord(
            date: '2026-10-08',
            className: 'Lecture 2',
            attendance: '',
            absence: 'X',
            late: '',
            others: '',
          ),
        ],
      );

      final event =
          NotificationDiff.diffAttendance(oldData: oldAtt, newData: newAtt);
      expect(event, isNotNull);
      expect(event!.absentDelta, 1);
      expect(event.lateDelta, 1);
      expect(event.changedRecords.length, 2);
      expect(event.droppedBelowThreshold, isTrue);
      expect(event.isBelowThreshold, isTrue);
    });
  });

  group('NotificationService ID & quota helpers', () {
    test('stableAlertId is deterministic and disjoint from reserved ranges',
        () {
      final samples = [
        'new_assign::101::1',
        'assign_upd::101::2',
        '101::item::Midterm::P1',
        'attendance::101',
        'ins::2026-1::CSE301::Algorithms',
      ];
      for (final s in samples) {
        final id1 = NotificationService.stableAlertId(s);
        final id2 = NotificationService.stableAlertId(s);
        expect(id1, id2);
        expect(id1, inInclusiveRange(10000, 59999));
      }
      expect(
        NotificationService.stableAlertId('a'),
        isNot(NotificationService.stableAlertId('b')),
      );
    });

    test('iOS scheduled notification caps stay under 64 total limit', () {
      final iosTotal = NotificationService.maxClassRemindersFor(isIos: true) +
          NotificationService.maxDeadlineRemindersFor(isIos: true);
      expect(iosTotal, lessThanOrEqualTo(64));
      expect(NotificationService.maxClassRemindersFor(isIos: false), 200);
      expect(NotificationService.maxDeadlineRemindersFor(isIos: false), 298);
    });
  });
}
