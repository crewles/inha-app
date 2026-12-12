import '../models/models.dart';

class AssignmentUpdateEvent {
  final Assignment assignment;
  final bool deadlineChanged;
  final bool feedbackChanged;
  final String previousDue;

  const AssignmentUpdateEvent({
    required this.assignment,
    required this.deadlineChanged,
    required this.feedbackChanged,
    required this.previousDue,
  });
}

class AttendanceUpdateEvent {
  final AttendanceData attendance;
  final List<AttendanceRecord> changedRecords;
  final int presentDelta;
  final int absentDelta;
  final int lateDelta;
  final int othersDelta;
  final bool droppedBelowThreshold;
  final bool isBelowThreshold;

  const AttendanceUpdateEvent({
    required this.attendance,
    required this.changedRecords,
    required this.presentDelta,
    required this.absentDelta,
    required this.lateDelta,
    required this.othersDelta,
    required this.droppedBelowThreshold,
    required this.isBelowThreshold,
  });
}

class NotificationDiff {
  const NotificationDiff._();

  static final RegExp _decimalNumberRe = RegExp(r'^\d+\.\d+$');
  static final RegExp _trailingZerosRe = RegExp(r'0+$');
  static final RegExp _trailingDotRe = RegExp(r'\.$');

  /// Matches `EclassSyncWorker.normalizeGradeValue` so foreground grade
  /// deduplication compares the same canonical string as Android WorkManager.
  static String normalizeGradeValue(String raw) {
    final s = raw.trim();
    if (!s.contains('.') || !_decimalNumberRe.hasMatch(s)) return s;
    return s
        .replaceFirst(_trailingZerosRe, '')
        .replaceFirst(_trailingDotRe, '');
  }

  static List<Assignment> diffNewAssignments({
    required Set<String> oldIds,
    required List<Assignment> fetched,
    required Set<String> hiddenIds,
  }) {
    if (oldIds.isEmpty) return const [];
    return [
      for (final a in fetched)
        if (!oldIds.contains(a.id) && !hiddenIds.contains(a.id)) a,
    ];
  }

  static List<AssignmentUpdateEvent> diffAssignmentUpdates({
    required Map<String, Assignment> oldById,
    required List<Assignment> fetched,
    required Set<String> hiddenIds,
  }) {
    if (oldById.isEmpty) return const [];
    final events = <AssignmentUpdateEvent>[];
    for (final a in fetched) {
      if (hiddenIds.contains(a.id)) continue;
      final old = oldById[a.id];
      if (old == null) continue;
      final deadlineChanged =
          a.dueTimestamp > 0 && old.dueTimestamp != a.dueTimestamp;
      final newFb = a.feedbackComment.trim();
      final oldFb = old.feedbackComment.trim();
      final feedbackChanged = newFb.isNotEmpty && newFb != oldFb;
      if (deadlineChanged || feedbackChanged) {
        events.add(
          AssignmentUpdateEvent(
            assignment: a,
            deadlineChanged: deadlineChanged,
            feedbackChanged: feedbackChanged,
            previousDue: old.due,
          ),
        );
      }
    }
    return events;
  }

  static List<GradeItem> diffCourseGrades({
    required List<GradeItem> oldGrades,
    required List<GradeItem> newGrades,
  }) {
    if (oldGrades.isEmpty) return const [];
    final oldMap = {
      for (final g in oldGrades)
        '${g.itemType}::${g.category}::${g.name}': g.value.trim(),
    };
    final changed = <GradeItem>[];
    for (final g in newGrades) {
      if (!g.isItem) continue;
      final v = g.value.trim();
      if (v.isEmpty || v == '-' || v == '—') continue;
      final key = '${g.itemType}::${g.category}::${g.name}';
      if (oldMap[key] != v) {
        changed.add(g);
      }
    }
    return changed;
  }

  static bool _hasAnyMark(AttendanceRecord r) =>
      AttendanceRecord.isCellMarked(r.attendance) ||
      AttendanceRecord.isCellMarked(r.absence) ||
      AttendanceRecord.isCellMarked(r.late) ||
      AttendanceRecord.isCellMarked(r.others);

  static Map<String, AttendanceRecord> _keyRecords(
    List<AttendanceRecord> records,
  ) {
    final counts = <String, int>{};
    final map = <String, AttendanceRecord>{};
    for (final r in records) {
      final base = '${r.date.trim()}::${r.className.trim()}';
      final idx = counts[base] ?? 0;
      counts[base] = idx + 1;
      map['$base#$idx'] = r;
    }
    return map;
  }

  static AttendanceUpdateEvent? diffAttendance({
    required AttendanceData? oldData,
    required AttendanceData? newData,
  }) {
    if (oldData == null || newData == null) return null;
    if (oldData.records.isEmpty && oldData.total == 0) return null;

    final oldKeyed = _keyRecords(oldData.records);
    final newKeyed = _keyRecords(newData.records);

    final changedRecords = <AttendanceRecord>[];
    for (final entry in newKeyed.entries) {
      final r = entry.value;
      if (!_hasAnyMark(r)) continue;
      final prev = oldKeyed[entry.key];
      if (prev == null ||
          !_hasAnyMark(prev) ||
          prev.statusType != r.statusType) {
        changedRecords.add(r);
      }
    }

    final presentDelta = newData.attendanceCount - oldData.attendanceCount;
    final absentDelta = newData.absenceCount - oldData.absenceCount;
    final lateDelta = newData.lateCount - oldData.lateCount;
    final othersDelta = newData.othersCount - oldData.othersCount;

    if (changedRecords.isEmpty &&
        presentDelta == 0 &&
        absentDelta == 0 &&
        lateDelta == 0 &&
        othersDelta == 0) {
      return null;
    }

    final droppedBelowThreshold = oldData.total > 0 &&
        oldData.percentage >= 80.0 &&
        newData.total > 0 &&
        newData.percentage < 80.0;
    final isBelowThreshold = newData.total > 0 && newData.percentage < 80.0;

    return AttendanceUpdateEvent(
      attendance: newData,
      changedRecords: changedRecords,
      presentDelta: presentDelta,
      absentDelta: absentDelta,
      lateDelta: lateDelta,
      othersDelta: othersDelta,
      droppedBelowThreshold: droppedBelowThreshold,
      isBelowThreshold: isBelowThreshold,
    );
  }
}
