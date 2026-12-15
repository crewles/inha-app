import 'package:dio/dio.dart';

import '../models/models.dart';

enum TimetableBreakPeriod { exams, winterBreak }

class TimetableService {
  static const String baseUrl = 'https://iut.edupage.org';
  static const String _gsh = '00000000';
  static const List<String> dayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'];
  static const Map<String, int> dayOrder = {
    'Mon': 0,
    'Tue': 1,
    'Wed': 2,
    'Thu': 3,
    'Fri': 4,
  };

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 25),
      headers: {
        'Content-Type': 'application/json; charset=utf-8',
        'User-Agent': 'Mozilla/5.0',
        'Referer': 'https://iut.edupage.org/',
        'Origin': 'https://iut.edupage.org',
        'X-Requested-With': 'XMLHttpRequest',
      },
    ),
  );

  /// Current time in Tashkent (UTC+5) as a wall-clock DateTime (non-UTC)
  /// so comparisons with DateTime(y, m, d, h, min) share the same time scale.
  static DateTime nowTashkent() {
    final utcPlus5 = DateTime.now().toUtc().add(const Duration(hours: 5));
    return DateTime(
      utcPlus5.year,
      utcPlus5.month,
      utcPlus5.day,
      utcPlus5.hour,
      utcPlus5.minute,
      utcPlus5.second,
      utcPlus5.millisecond,
      utcPlus5.microsecond,
    );
  }

  // shortcut: hardcoded Dec 2026-Jan 2027 break window; replace if portal exposes academic calendar
  static TimetableBreakPeriod? activeBreakPeriod({DateTime? nowOverride}) {
    final now = nowOverride ?? nowTashkent();
    final today = DateTime(now.year, now.month, now.day);
    if (today.isBefore(DateTime(2026, 12, 14))) return null;
    if (today.isBefore(DateTime(2026, 12, 21))) {
      return TimetableBreakPeriod.exams;
    }
    if (today.isBefore(DateTime(2027, 1, 11))) {
      return TimetableBreakPeriod.winterBreak;
    }
    return null;
  }

  Future<(List<ScheduleEntry>, String, String)> fetchTimetable({
    int? year,
  }) async {
    final targetYear = year ?? nowTashkent().year;
    final (ttNum, label) = await _getCurrentTtNum(targetYear);
    final raw = await _fetchRaw(ttNum);
    final tables = _parseTables(raw);
    final entries = _buildSchedule(tables);
    return (entries, ttNum, label);
  }

  Future<(String, String)> _getCurrentTtNum(int year) async {
    final r = await _dio.post<Map<String, dynamic>>(
      '$baseUrl/timetable/server/ttviewer.js?__func=getTTViewerData',
      data: {
        '__args': [null, year],
        '__gsh': _gsh,
      },
    );
    final timetables = (r.data!['r']['regular']['timetables'] as List<dynamic>);
    final tt = timetables.first as Map<String, dynamic>;
    return (tt['tt_num'].toString(), (tt['text'] ?? '').toString());
  }

  Future<Map<String, dynamic>> _fetchRaw(String ttNum) async {
    final r = await _dio.post<Map<String, dynamic>>(
      '$baseUrl/timetable/server/regulartt.js?__func=regularttGetData',
      data: {
        '__args': [null, ttNum],
        '__gsh': _gsh,
      },
    );
    return r.data!;
  }

  Map<String, Map<String, Map<String, dynamic>>> _parseTables(
      Map<String, dynamic> raw) {
    final result = <String, Map<String, Map<String, dynamic>>>{};
    final tables =
        (raw['r']['dbiAccessorRes']['tables'] as List<dynamic>?) ?? [];
    for (final t in tables) {
      final tid = t['id'].toString();
      final rows = <String, Map<String, dynamic>>{};
      for (final row in (t['data_rows'] as List<dynamic>?) ?? []) {
        rows[row['id'].toString()] = Map<String, dynamic>.from(row as Map);
      }
      result[tid] = rows;
    }
    return result;
  }

  List<String> _decodeDays(String daysStr) {
    final out = <String>[];
    for (int i = 0; i < daysStr.length && i < dayNames.length; i++) {
      if (daysStr[i] == '1') out.add(dayNames[i]);
    }
    return out;
  }

  List<ScheduleEntry> _buildSchedule(
      Map<String, Map<String, Map<String, dynamic>>> tables) {
    final entries = <ScheduleEntry>[];
    final seen = <String>{};

    final periods = tables['periods'] ?? {};
    final subjects = tables['subjects'] ?? {};
    final teachers = tables['teachers'] ?? {};
    final classes = tables['classes'] ?? {};
    final classrooms = tables['classrooms'] ?? {};
    final lessons = tables['lessons'] ?? {};
    final cards = tables['cards'] ?? {};

    for (final entry in cards.entries) {
      final cardId = entry.key;
      final card = entry.value;
      final lessonId = card['lessonid']?.toString() ?? '';
      final lesson = lessons[lessonId];
      if (lesson == null) continue;

      final days = _decodeDays(card['days']?.toString() ?? '00000');
      if (days.isEmpty) continue;

      final periodId = card['period']?.toString() ?? '';
      final startTime = periods[periodId]?['starttime']?.toString() ?? '?';

      final sortedDays = [...days]..sort();
      final dedupKey = '$lessonId|${sortedDays.join(",")}|$startTime';
      if (seen.contains(dedupKey)) continue;
      seen.add(dedupKey);

      final dur =
          int.tryParse(lesson['durationperiods']?.toString() ?? '1') ?? 1;
      String endTime = '?';
      final pNum = int.tryParse(periodId);
      if (pNum != null) {
        final endPeriodId = (pNum + dur - 1).toString();
        endTime = periods[endPeriodId]?['endtime']?.toString() ?? '?';
      }

      final subjId = lesson['subjectid']?.toString() ?? '';
      final subjectName = subjects[subjId]?['name']?.toString() ?? subjId;

      final teacherNames = ((lesson['teacherids'] as List?) ?? [])
          .map((id) =>
              teachers[id.toString()]?['name']?.toString() ?? id.toString())
          .toList();

      final classNames = ((lesson['classids'] as List?) ?? [])
          .map((id) =>
              classes[id.toString()]?['name']?.toString() ?? id.toString())
          .toList();

      final classroomNames = ((card['classroomids'] as List?) ?? [])
          .map((id) =>
              classrooms[id.toString()]?['name']?.toString() ?? id.toString())
          .toList();

      entries.add(ScheduleEntry(
        cardId: cardId,
        lessonId: lessonId,
        days: days,
        periodStart: startTime,
        periodEnd: endTime,
        subject: subjectName,
        teachers: teacherNames,
        classes: classNames,
        classrooms: classroomNames,
        durationPeriods: dur,
      ));
    }

    entries.sort((a, b) {
      final da =
          a.days.map((d) => dayOrder[d] ?? 9).reduce((x, y) => x < y ? x : y);
      final db =
          b.days.map((d) => dayOrder[d] ?? 9).reduce((x, y) => x < y ? x : y);
      if (da != db) return da.compareTo(db);
      return a.periodStart.compareTo(b.periodStart);
    });
    return entries;
  }

  static List<String> getClasses(List<ScheduleEntry> entries) {
    final set = <String>{};
    for (final e in entries) {
      set.addAll(e.classes);
    }
    final list = set.toList()..sort();
    return list;
  }

  static List<ScheduleEntry> filterByClass(
      List<ScheduleEntry> entries, String className) {
    final q = className.trim().toLowerCase();
    return entries
        .where((e) => e.classes.any((c) => c.trim().toLowerCase() == q))
        .toList();
  }

  static List<ScheduleEntry> filterByDay(
      List<ScheduleEntry> entries, String day) {
    final out = entries.where((e) => e.days.contains(day)).toList();
    out.sort((a, b) => a.periodStart.compareTo(b.periodStart));
    return out;
  }

  /// Returns (entry, dayCode, minutesUntilStart or null if another day).
  static (ScheduleEntry, String, int?)? findNextLesson(
    List<ScheduleEntry> groupEntries, {
    DateTime? nowOverride,
  }) {
    if (groupEntries.isEmpty) return null;
    final now = nowOverride ?? nowTashkent();
    if (activeBreakPeriod(nowOverride: now) != null) return null;
    final wd = now.weekday; // 1 = Mon ... 7 = Sun

    if (wd <= 5) {
      final todayCode = dayNames[wd - 1];
      final todayList = filterByDay(groupEntries, todayCode);
      for (final e in todayList) {
        final parts = e.periodStart.split(':');
        if (parts.length != 2) continue;
        final h = int.tryParse(parts[0]);
        final m = int.tryParse(parts[1]);
        if (h == null || m == null) continue;
        final start = DateTime(now.year, now.month, now.day, h, m);
        if (start.isAfter(now)) {
          return (e, todayCode, start.difference(now).inMinutes);
        }
      }
    }

    for (int delta = 1; delta <= 7; delta++) {
      final nextDay = now.add(Duration(days: delta));
      if (nextDay.weekday > 5) continue;
      final code = dayNames[nextDay.weekday - 1];
      final list = filterByDay(groupEntries, code);
      if (list.isNotEmpty) {
        return (list.first, code, null);
      }
    }
    return null;
  }

  static final Set<String> _matchStopWords = {
    'in',
    'of',
    'the',
    'and',
    'for',
    'to',
    'with',
    'on',
    'introduction',
    'intro',
    'lab',
    'lecture',
    'practice',
    'tutorial',
    'course',
  };

  /// Matches an eClass [courseName] against EduPage [entries] (prioritizing
  /// [group] when set) to extract professor, classrooms, and weekly slots.
  static CourseScheduleInfo? matchCourse(
    String courseName,
    List<ScheduleEntry> entries, {
    String group = '',
    bool treatEntriesAsStudentSchedule = false,
  }) {
    if (courseName.trim().isEmpty || entries.isEmpty) return null;

    final trimmedGroup = group.trim();
    final pool = (!treatEntriesAsStudentSchedule && trimmedGroup.isNotEmpty)
        ? filterByClass(entries, trimmedGroup)
        : <ScheduleEntry>[];
    final candidates =
        treatEntriesAsStudentSchedule || pool.isEmpty ? entries : pool;
    final useAllTeachers =
        treatEntriesAsStudentSchedule || trimmedGroup.isNotEmpty;

    final courseNorm = _normalizeSubject(courseName);
    if (courseNorm.isEmpty) return null;
    final courseTokens = _tokenizeSubject(courseNorm);
    final courseLevels = _extractLevels(courseNorm);

    // Group candidate entries by their normalized EduPage subject name.
    final bySubject = <String, List<ScheduleEntry>>{};
    for (final e in candidates) {
      final subjNorm = _normalizeSubject(e.subject);
      if (subjNorm.isEmpty) continue;
      bySubject.putIfAbsent(subjNorm, () => []).add(e);
    }

    String? bestSubj;
    double bestScore = 0;

    for (final entry in bySubject.entries) {
      final subjNorm = entry.key;
      final subjLevels = _extractLevels(subjNorm);
      if (courseLevels.isNotEmpty &&
          subjLevels.isNotEmpty &&
          courseLevels.join(',') != subjLevels.join(',')) {
        continue;
      }

      double score = 0;
      if (subjNorm == courseNorm) {
        score = 1.0;
      } else {
        final subjTokens = _tokenizeSubject(subjNorm);
        if (courseTokens.isNotEmpty && subjTokens.isNotEmpty) {
          final overlap =
              courseTokens.where((t) => subjTokens.contains(t)).length;
          final maxLen = courseTokens.length > subjTokens.length
              ? courseTokens.length
              : subjTokens.length;
          score = overlap / maxLen;
          if (score < 0.55 &&
              (courseNorm.contains(subjNorm) ||
                  subjNorm.contains(courseNorm))) {
            final minTokens = courseTokens.length < subjTokens.length
                ? courseTokens.length
                : subjTokens.length;
            if (minTokens >= 2 && overlap == minTokens) {
              score = 0.72;
            }
          }
        }
      }

      if (score >= 0.55 && score > bestScore) {
        bestScore = score;
        bestSubj = subjNorm;
      }
    }

    if (bestSubj == null) return null;
    final matched = bySubject[bestSubj]!;

    final teacherCounts = <String, int>{};
    final roomSet = <String>{};
    final slotSet = <(int, String, String)>{};

    for (final e in matched) {
      for (final t in e.teachers) {
        final clean = t.trim();
        if (clean.isNotEmpty) {
          teacherCounts[clean] = (teacherCounts[clean] ?? 0) + 1;
        }
      }
      for (final r in e.classrooms) {
        final clean = cleanClassroomName(r);
        if (clean.isNotEmpty) roomSet.add(clean);
      }
      for (final d in e.days) {
        final ord = dayOrder[d] ?? 9;
        slotSet.add((ord, d, e.periodStart));
      }
    }

    final sortedTeachers = teacherCounts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    final teacher = sortedTeachers.isEmpty
        ? ''
        : (useAllTeachers
            ? sortedTeachers.map((e) => e.key).join(', ')
            : sortedTeachers.first.key);

    final sortedSlots = slotSet.toList()
      ..sort((a, b) {
        final dCmp = a.$1.compareTo(b.$1);
        return dCmp != 0 ? dCmp : a.$3.compareTo(b.$3);
      });
    final daySummaries = sortedSlots
        .map((s) => s.$3.isEmpty ? s.$2 : '${s.$2} ${s.$3}')
        .toList();

    return CourseScheduleInfo(
      teacher: teacher,
      classrooms: roomSet.toList(),
      daySummaries: daySummaries,
    );
  }

  /// Strips trailing capacity tags like `(90)` or `(40)` from room labels.
  static String cleanClassroomName(String raw) {
    return raw.replaceAll(RegExp(r'\s*\(\d+\)\s*$'), '').trim();
  }

  static String _normalizeSubject(String raw) {
    var s = raw
        .replaceAll(RegExp(r'\[[^\]]*\]'), ' ')
        .replaceAll(RegExp(r'\(\s*\d{2,4}\s*\)'), ' ')
        .replaceAll('&', ' ')
        .toLowerCase();
    s = s.replaceAll(RegExp(r'[^a-z0-9\s]'), ' ');
    return s.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  static Set<String> _tokenizeSubject(String norm) {
    final out = <String>{};
    for (final rawTok in norm.split(' ')) {
      if (rawTok.isEmpty || _matchStopWords.contains(rawTok)) continue;
      var tok = rawTok;
      if (tok.length > 3 &&
          tok.endsWith('s') &&
          !tok.endsWith('ss') &&
          !tok.endsWith('is')) {
        tok = tok.substring(0, tok.length - 1);
      }
      if (tok.isNotEmpty && !_matchStopWords.contains(tok)) {
        out.add(tok);
      }
    }
    return out;
  }

  static List<String> _extractLevels(String norm) {
    final levels = <String>[];
    for (final tok in norm.split(' ')) {
      if (RegExp(r'^[1-9]$').hasMatch(tok)) {
        levels.add(tok);
      } else if (tok == 'i') {
        levels.add('1');
      } else if (tok == 'ii') {
        levels.add('2');
      } else if (tok == 'iii') {
        levels.add('3');
      } else if (tok == 'iv') {
        levels.add('4');
      }
    }
    return levels;
  }

  /// Reverse-matches an EduPage or INS [subjectName] to an enrolled eClass [Course].
  static Course? matchSubjectToCourse(
      String subjectName, List<Course> courses) {
    if (subjectName.trim().isEmpty || courses.isEmpty) return null;
    final subjNorm = _normalizeSubject(subjectName);
    if (subjNorm.isEmpty) return null;
    final subjTokens = _tokenizeSubject(subjNorm);
    final subjLevels = _extractLevels(subjNorm);

    Course? best;
    double bestScore = 0;

    for (final c in courses) {
      final courseNorm = _normalizeSubject(c.name);
      if (courseNorm.isEmpty) continue;
      final courseLevels = _extractLevels(courseNorm);
      if (subjLevels.isNotEmpty &&
          courseLevels.isNotEmpty &&
          subjLevels.join(',') != courseLevels.join(',')) {
        continue;
      }

      double score = 0;
      if (courseNorm == subjNorm) {
        score = 1.0;
      } else {
        final courseTokens = _tokenizeSubject(courseNorm);
        if (courseTokens.isNotEmpty && subjTokens.isNotEmpty) {
          final overlap =
              courseTokens.where((t) => subjTokens.contains(t)).length;
          final maxLen = courseTokens.length > subjTokens.length
              ? courseTokens.length
              : subjTokens.length;
          score = overlap / maxLen;
          if (score < 0.55 &&
              (courseNorm.contains(subjNorm) ||
                  subjNorm.contains(courseNorm))) {
            final minTokens = courseTokens.length < subjTokens.length
                ? courseTokens.length
                : subjTokens.length;
            if (minTokens >= 1 && overlap == minTokens) {
              score = 0.72;
            }
          }
        }
      }

      if (score >= 0.55) {
        final weighted = score + (c.isCurrent ? 0.05 : 0.0);
        if (weighted > bestScore) {
          bestScore = weighted;
          best = c;
        }
      }
    }
    return best;
  }

  static final RegExp _cohortYearRx = RegExp(r'^[A-Z](\d{2})\d{4,}$');
  static final RegExp _classYearSecRx = RegExp(r'(\d{2})-(\d+)$');

  static String _normalizeGroupToken(String raw) {
    var out = raw.toUpperCase().replaceAll(RegExp(r'\s+'), '');
    out = out.replaceFirstMapped(
      RegExp(r'-0+(\d+)$'),
      (m) => '-${m.group(1)}',
    );
    return out;
  }

  static Map<int, int> _extractSectionVotes({
    required List<String> hints,
    required List<InsCourseGrade> insCourses,
  }) {
    final votes = <int, int>{};

    void addVote(int? sec, [int weight = 1]) {
      if (sec != null && sec >= 1 && sec <= 30) {
        votes[sec] = (votes[sec] ?? 0) + weight;
      }
    }

    for (final c in insCourses) {
      final m = RegExp(r'^0*(\d{1,2})$').firstMatch(c.classNumber.trim());
      if (m != null) {
        addVote(int.tryParse(m.group(1)!), 2);
      }
    }

    final patterns = [
      RegExp(r'\b(?:section|sec|group|gr)\.?\s*#?\s*0*(\d{1,2})\b',
          caseSensitive: false),
      RegExp(r'\b[A-Z]{2,}\d{3,4}\s*[-_]\s*0*(\d{1,2})\b',
          caseSensitive: false),
      RegExp(r'\(\s*0*(\d{1,2})\s*\)'),
      RegExp(r'\[\s*0*(\d{1,2})\s*\]'),
    ];

    for (final raw in hints) {
      for (final rx in patterns) {
        for (final m in rx.allMatches(raw)) {
          addVote(int.tryParse(m.group(1)!));
        }
      }
    }
    return votes;
  }

  static double _scoreDepartmentMatch(String clsUpper, String deptSignals) {
    if (deptSignals.trim().isEmpty) return 0.0;
    final prefix = clsUpper.split(RegExp(r'\d')).first;

    bool hasWord(String word) =>
        RegExp('(?:^|[^a-z])$word(?:\\d|[^a-z]|\$)').hasMatch(deptSignals);

    if (prefix == 'CSE' &&
        (hasWord('cse') ||
            deptSignals.contains('computer science') ||
            deptSignals.contains('computer engineering'))) {
      return 22.0;
    }
    if (prefix == 'ICE' &&
        (hasWord('ice') ||
            deptSignals.contains('information and communication'))) {
      return 22.0;
    }
    if (prefix == 'CIE' && hasWord('cie')) {
      return 22.0;
    }
    if (prefix == 'IT' && hasWord('it')) {
      return 18.0;
    }
    if (prefix == 'CS' && hasWord('cs')) {
      return 18.0;
    }
    if (prefix == 'AI' &&
        (hasWord('ai') || deptSignals.contains('artificial intelligence'))) {
      return 20.0;
    }
    if (prefix == 'DS' &&
        (hasWord('ds') || deptSignals.contains('data science'))) {
      return 20.0;
    }
    if (prefix == 'FND' &&
        (hasWord('fnd') || deptSignals.contains('foundation'))) {
      return 20.0;
    }
    if (prefix.startsWith('SBL(L)') && deptSignals.contains('logistics')) {
      return 22.0;
    }
    if ((prefix.startsWith('SBL(B)') || prefix == 'BM') &&
        (deptSignals.contains('business') || hasWord('sbl') || hasWord('bm'))) {
      return 20.0;
    }
    if (deptSignals.contains('socie') &&
        const {'CSE', 'ICE', 'CIE', 'IT', 'CS', 'AI', 'DS'}.contains(prefix)) {
      return 12.0;
    }
    return 0.0;
  }

  static double _subjectSimilarity({
    required String normA,
    required Set<String> tokA,
    required List<String> lvlA,
    required String normB,
  }) {
    if (normA.isEmpty || normB.isEmpty) return 0.0;
    final lvlB = _extractLevels(normB);
    if (lvlA.isNotEmpty && lvlB.isNotEmpty && lvlA.join(',') != lvlB.join(',')) {
      return 0.0;
    }
    if (normA == normB) return 1.0;
    final tokB = _tokenizeSubject(normB);
    if (tokA.isEmpty || tokB.isEmpty) return 0.0;
    final overlap = tokA.where((t) => tokB.contains(t)).length;
    final maxLen = tokA.length > tokB.length ? tokA.length : tokB.length;
    var score = overlap / maxLen;
    if (score < 0.55 && (normA.contains(normB) || normB.contains(normA))) {
      final minLen = tokA.length < tokB.length ? tokA.length : tokB.length;
      if (minLen >= 1 && overlap == minLen) {
        score = 0.72;
      }
    }
    return score >= 0.55 ? score : 0.0;
  }

  static Set<String> _nameTokens(String raw) {
    return raw
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z]+'), ' ')
        .split(' ')
        .where((t) => t.length >= 3 && t != 'prof' && t != 'dr')
        .toSet();
  }

  /// Infers the student's EduPage group (e.g. `CSE25-1`) from direct eClass
  /// hints, student cohort year (`U25...`), INS department, enrolled courses,
  /// course professors, and section numbers (`-001` / `(001)` / INS `001`).
  static String? detectStudentGroup({
    required List<ScheduleEntry> entries,
    String? studentId,
    String? insDepartment,
    List<Course> courses = const [],
    List<InsCourseGrade> insCourses = const [],
    List<String> eclassHints = const [],
  }) {
    final allClasses = getClasses(entries);
    if (allClasses.isEmpty) return null;

    // 1. Direct exact group token match (e.g. Moodle group "CSE25-1" or "CSE 25-01").
    final sortedByLen = [...allClasses]
      ..sort((a, b) => b.length.compareTo(a.length));
    final directPool = <String>[
      ...eclassHints,
      if (insDepartment != null && insDepartment.trim().isNotEmpty)
        insDepartment,
    ];
    for (final rawHint in directPool) {
      final normHint = rawHint
          .toUpperCase()
          .replaceAllMapped(
              RegExp(r'([A-Z\)])\s+(\d{2}-)'), (m) => '${m.group(1)}${m.group(2)}')
          .replaceAllMapped(RegExp(r'-0+(\d+\b)'), (m) => '-${m.group(1)}');
      for (final cls in sortedByLen) {
        final normCls = _normalizeGroupToken(cls);
        final rx =
            RegExp('(^|[^A-Z0-9])${RegExp.escape(normCls)}([^A-Z0-9]|\$)');
        if (rx.hasMatch(normHint)) {
          return cls;
        }
      }
    }

    // 2. Gather multi-signal evidence.
    final sidMatch =
        _cohortYearRx.firstMatch((studentId ?? '').trim().toUpperCase());
    final studentYear = sidMatch?.group(1);

    final sectionVotes = _extractSectionVotes(
      hints: eclassHints,
      insCourses: insCourses,
    );
    final totalVotes = sectionVotes.values.fold<int>(0, (a, b) => a + b);

    final deptSignals = [
      insDepartment ?? '',
      ...eclassHints,
      ...insCourses.map((c) => c.courseNumber),
    ].join(' ').toLowerCase();

    final activeCourses = courses.where((c) => c.isCurrent).toList();
    final targetCourses = activeCourses.isNotEmpty ? activeCourses : courses;
    final courseMeta = targetCourses.map((c) {
      final norm = _normalizeSubject(c.name);
      return (
        norm: norm,
        toks: _tokenizeSubject(norm),
        lvls: _extractLevels(norm),
        profTokens: _nameTokens(c.professor),
      );
    }).where((c) => c.norm.isNotEmpty).toList();

    final entriesByClass = <String, List<ScheduleEntry>>{};
    for (final e in entries) {
      for (final c in e.classes) {
        entriesByClass.putIfAbsent(c, () => []).add(e);
      }
    }

    String? bestClass;
    double bestScore = -1e9;
    bool bestHasEvidence = false;

    for (final cls in allClasses) {
      final clsUpper = cls.toUpperCase();
      final yrSecMatch = _classYearSecRx.firstMatch(clsUpper);
      final clsYear = yrSecMatch?.group(1);
      final clsSection =
          yrSecMatch != null ? int.tryParse(yrSecMatch.group(2)!) : null;

      double score = 0.0;
      if (studentYear != null && clsYear != null) {
        score += (clsYear == studentYear) ? 30.0 : -25.0;
      }

      final deptScore = _scoreDepartmentMatch(clsUpper, deptSignals);
      score += deptScore;

      int matchedCourses = 0;
      final clsEntries = entriesByClass[cls] ?? const <ScheduleEntry>[];
      for (final cm in courseMeta) {
        bool subjectMatched = false;
        bool profMatched = false;
        for (final e in clsEntries) {
          final eNorm = _normalizeSubject(e.subject);
          final sim = _subjectSimilarity(
            normA: cm.norm,
            tokA: cm.toks,
            lvlA: cm.lvls,
            normB: eNorm,
          );
          if (sim <= 0) continue;
          subjectMatched = true;
          if (!profMatched && cm.profTokens.isNotEmpty) {
            final teacherTokens = e.teachers.expand(_nameTokens).toSet();
            if (cm.profTokens.any(teacherTokens.contains)) {
              profMatched = true;
            }
          }
        }
        if (subjectMatched) {
          matchedCourses++;
          score += 12.0;
          if (profMatched) score += 15.0;
        }
      }

      bool matchedSection = false;
      if (clsSection != null && totalVotes > 0) {
        final v = sectionVotes[clsSection] ?? 0;
        if (v > 0) {
          matchedSection = true;
          score += 8.0 * (v / totalVotes) + 0.5 * v;
        }
      }

      final hasEvidence =
          matchedCourses > 0 || deptScore > 0 || matchedSection;
      if (score > bestScore ||
          (score == bestScore &&
              bestClass != null &&
              cls.compareTo(bestClass) < 0)) {
        bestScore = score;
        bestClass = cls;
        bestHasEvidence = hasEvidence;
      }
    }

    if (bestClass != null && bestHasEvidence && bestScore >= 25.0) {
      return bestClass;
    }
    return null;
  }

  /// Returns weekday index (`0 = Mon .. 4 = Fri`) of the course's first slot.
  static int? firstDayIndex(CourseScheduleInfo? info) {
    if (info == null || info.daySummaries.isEmpty) return null;
    for (final s in info.daySummaries) {
      final token = s.trim().split(' ').first;
      final idx = dayOrder[token];
      if (idx != null) return idx;
    }
    return null;
  }

  /// Stable normalized signature used across Flutter and Android widgets to
  /// match EduPage entries even when `card_id` changes between exports.
  static String entrySignature(ScheduleEntry e) {
    final subj =
        e.subject.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
    final cls = e.classes
        .map((c) => c.trim().toLowerCase())
        .where((c) => c.isNotEmpty)
        .toList()
      ..sort();
    final days = sanitizeDays(e.days);
    return '$subj|${cls.join(",")}|${days.join(",")}|${e.periodStart.trim()}|${e.periodEnd.trim()}';
  }

  /// Parses `HH:mm` into minutes since midnight (`0..1439`), or `null` if invalid.
  static int? parseTimeMinutes(String hhmm) {
    final parts = hhmm.trim().split(':');
    if (parts.length != 2) return null;
    final h = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    if (h == null || m == null || h < 0 || h > 23 || m < 0 || m > 59) {
      return null;
    }
    return h * 60 + m;
  }

  /// Filters [rawDays] to valid Mon–Fri codes, deduplicates, and sorts Mon..Fri.
  static List<String> sanitizeDays(List<String> rawDays) {
    final unique = <String>{};
    for (final d in rawDays) {
      final clean = d.trim();
      if (dayOrder.containsKey(clean)) {
        unique.add(clean);
      }
    }
    final list = unique.toList()
      ..sort((a, b) => dayOrder[a]!.compareTo(dayOrder[b]!));
    return list;
  }

  static bool _matchesCustomization(
    TimetableCustomization c,
    ScheduleEntry e,
    String sig,
  ) {
    if (c.targetCardId != null &&
        c.targetCardId!.isNotEmpty &&
        c.targetCardId == e.cardId) {
      return true;
    }
    return c.signature.isNotEmpty && c.signature == sig;
  }

  static ScheduleEntry? _findLiveEntry(
    TimetableCustomization c,
    Map<String, ScheduleEntry> byCardId,
    Map<String, ScheduleEntry> bySignature,
  ) {
    final tid = c.targetCardId;
    if (tid != null && tid.isNotEmpty) {
      final hit = byCardId[tid];
      if (hit != null) return hit;
    }
    if (c.signature.isNotEmpty) {
      return bySignature[c.signature];
    }
    return null;
  }

  /// Resolves the student's effective Mon–Fri schedule by applying local
  /// [customizations] on top of EduPage [allEntries] for [group].
  static List<ScheduleEntry> resolveEffectiveTimetable({
    required List<ScheduleEntry> allEntries,
    required String group,
    required List<TimetableCustomization> customizations,
  }) {
    final byCardId = <String, ScheduleEntry>{};
    final bySignature = <String, ScheduleEntry>{};
    for (final e in allEntries) {
      byCardId[e.cardId] = e;
      bySignature.putIfAbsent(entrySignature(e), () => e);
    }

    final hides = <TimetableCustomization>[];
    final overrides = <TimetableCustomization>[];
    final imports = <TimetableCustomization>[];
    final customs = <TimetableCustomization>[];
    for (final c in customizations) {
      switch (c.type) {
        case TimetableCustomizationType.hide:
          hides.add(c);
        case TimetableCustomizationType.override:
          overrides.add(c);
        case TimetableCustomizationType.importEntry:
          imports.add(c);
        case TimetableCustomizationType.custom:
          customs.add(c);
      }
    }

    final baseEntries = group.trim().isEmpty
        ? const <ScheduleEntry>[]
        : filterByClass(allEntries, group);

    final result = <ScheduleEntry>[];
    final activeCardIds = <String>{};
    final activeSignatures = <String>{};

    for (final e in baseEntries) {
      final sig = entrySignature(e);
      if (hides.any((h) => _matchesCustomization(h, e, sig))) {
        continue;
      }

      TimetableCustomization? ov;
      for (final candidate in overrides) {
        if (_matchesCustomization(candidate, e, sig)) {
          ov = candidate;
          break;
        }
      }

      if (ov != null) {
        final days = sanitizeDays(ov.days);
        if (days.isNotEmpty) {
          result.add(
            ScheduleEntry(
              cardId: e.cardId,
              lessonId: e.lessonId,
              days: days,
              periodStart: ov.periodStart,
              periodEnd: ov.periodEnd,
              subject: ov.subject,
              teachers: ov.teachers,
              classes: e.classes,
              classrooms: ov.classrooms,
              durationPeriods: e.durationPeriods,
              note: ov.note,
              source: ScheduleEntrySource.edited,
              customizationId: ov.id,
            ),
          );
          activeCardIds.add(e.cardId);
          activeSignatures.add(sig);
        }
      } else {
        final days = sanitizeDays(e.days);
        if (days.isNotEmpty) {
          result.add(
            e.copyWith(
              days: days,
              source: ScheduleEntrySource.official,
            ),
          );
          activeCardIds.add(e.cardId);
          activeSignatures.add(sig);
        }
      }
    }

    for (final imp in imports) {
      final live = _findLiveEntry(imp, byCardId, bySignature);
      final liveSig = live != null ? entrySignature(live) : imp.signature;
      final isDuplicateActive = live != null &&
          (activeCardIds.contains(live.cardId) ||
              (liveSig.isNotEmpty && activeSignatures.contains(liveSig)));

      final sourceGroups =
          (live != null && live.classes.isNotEmpty) ? live.classes : imp.classes;
      final sourceGroupLabel = sourceGroups.join(', ');

      if (isDuplicateActive) {
        if (imp.hasFieldEdits) {
          final days = sanitizeDays(imp.days);
          if (days.isNotEmpty) {
            final idx = result.indexWhere((r) =>
                r.cardId == live.cardId || entrySignature(r) == liveSig);
            if (idx >= 0) {
              result[idx] = result[idx].copyWith(
                subject: imp.subject,
                days: days,
                periodStart: imp.periodStart,
                periodEnd: imp.periodEnd,
                teachers: imp.teachers,
                classrooms: imp.classrooms,
                note: imp.note,
                source: ScheduleEntrySource.edited,
                customizationId: imp.id,
              );
            }
          }
        }
        continue;
      }

      if (live != null && !imp.hasFieldEdits) {
        final days = sanitizeDays(live.days);
        if (days.isEmpty) continue;
        result.add(
          live.copyWith(
            days: days,
            note: imp.note,
            source: ScheduleEntrySource.imported,
            customizationId: imp.id,
            sourceGroup: sourceGroupLabel.isEmpty ? null : sourceGroupLabel,
          ),
        );
        activeCardIds.add(live.cardId);
        activeSignatures.add(liveSig);
      } else {
        final days = sanitizeDays(imp.days);
        if (days.isEmpty) continue;
        final resolvedCardId = live?.cardId ?? imp.targetCardId ?? imp.id;
        result.add(
          ScheduleEntry(
            cardId: resolvedCardId,
            lessonId: live?.lessonId ?? '',
            days: days,
            periodStart: imp.periodStart,
            periodEnd: imp.periodEnd,
            subject: imp.subject,
            teachers: imp.teachers,
            classes: sourceGroups,
            classrooms: imp.classrooms,
            durationPeriods: live?.durationPeriods ?? 1,
            note: imp.note,
            source: imp.hasFieldEdits
                ? ScheduleEntrySource.edited
                : ScheduleEntrySource.imported,
            customizationId: imp.id,
            sourceGroup: sourceGroupLabel.isEmpty ? null : sourceGroupLabel,
          ),
        );
        activeCardIds.add(resolvedCardId);
        if (liveSig.isNotEmpty) activeSignatures.add(liveSig);
      }
    }

    for (final c in customs) {
      final days = sanitizeDays(c.days);
      if (days.isEmpty) continue;
      result.add(
        ScheduleEntry(
          cardId: c.id,
          lessonId: '',
          days: days,
          periodStart: c.periodStart,
          periodEnd: c.periodEnd,
          subject: c.subject,
          teachers: c.teachers,
          classes: const [],
          classrooms: c.classrooms,
          note: c.note,
          source: ScheduleEntrySource.custom,
          customizationId: c.id,
        ),
      );
    }

    result.sort((a, b) {
      final da = a.days.isEmpty
          ? 9
          : a.days.map((d) => dayOrder[d] ?? 9).reduce((x, y) => x < y ? x : y);
      final db = b.days.isEmpty
          ? 9
          : b.days.map((d) => dayOrder[d] ?? 9).reduce((x, y) => x < y ? x : y);
      if (da != db) return da.compareTo(db);
      final ta = parseTimeMinutes(a.periodStart);
      final tb = parseTimeMinutes(b.periodStart);
      if (ta != null && tb != null && ta != tb) return ta.compareTo(tb);
      final startCmp = a.periodStart.compareTo(b.periodStart);
      if (startCmp != 0) return startCmp;
      return a.subject.compareTo(b.subject);
    });

    return result;
  }

  /// Returns base-group entries currently hidden by [customizations], suitable
  /// for rendering in the "Hidden classes" restore sheet.
  static List<ScheduleEntry> getHiddenBaseEntries({
    required List<ScheduleEntry> allEntries,
    required String group,
    required List<TimetableCustomization> customizations,
  }) {
    final hides = customizations
        .where((c) => c.type == TimetableCustomizationType.hide)
        .toList();
    if (hides.isEmpty) return const [];

    final trimmedGroup = group.trim().toLowerCase();
    final baseEntries = trimmedGroup.isEmpty
        ? const <ScheduleEntry>[]
        : filterByClass(allEntries, group);

    final out = <ScheduleEntry>[];
    final matchedHideIds = <String>{};

    for (final e in baseEntries) {
      final sig = entrySignature(e);
      for (final h in hides) {
        if (_matchesCustomization(h, e, sig)) {
          matchedHideIds.add(h.id);
          out.add(
            e.copyWith(
              days: sanitizeDays(e.days),
              customizationId: h.id,
              source: ScheduleEntrySource.official,
            ),
          );
          break;
        }
      }
    }

    // Fallback snapshot if EduPage entries aren't loaded (e.g. offline after clearCache).
    for (final h in hides) {
      if (matchedHideIds.contains(h.id)) continue;
      if (trimmedGroup.isNotEmpty &&
          h.classes.isNotEmpty &&
          !h.classes.any((c) => c.trim().toLowerCase() == trimmedGroup)) {
        continue;
      }
      final days = sanitizeDays(h.days);
      out.add(
        ScheduleEntry(
          cardId: h.targetCardId ?? h.id,
          lessonId: '',
          days: days,
          periodStart: h.periodStart,
          periodEnd: h.periodEnd,
          subject: h.subject,
          teachers: h.teachers,
          classes: h.classes,
          classrooms: h.classrooms,
          customizationId: h.id,
        ),
      );
    }

    out.sort((a, b) {
      final da = a.days.isEmpty
          ? 9
          : a.days.map((d) => dayOrder[d] ?? 9).reduce((x, y) => x < y ? x : y);
      final db = b.days.isEmpty
          ? 9
          : b.days.map((d) => dayOrder[d] ?? 9).reduce((x, y) => x < y ? x : y);
      if (da != db) return da.compareTo(db);
      return a.periodStart.compareTo(b.periodStart);
    });
    return out;
  }

  /// Attempts to rebind EduPage-linked [customizations] to [freshEntries] when
  /// EduPage publishes a new timetable export (`tt_num`) and `card_id`s shift.
  /// Returns `(updatedAll, changedOnly)`.
  static (List<TimetableCustomization>, List<TimetableCustomization>)
      rebindCustomizations({
    required List<TimetableCustomization> customizations,
    required List<ScheduleEntry> freshEntries,
  }) {
    if (customizations.isEmpty || freshEntries.isEmpty) {
      return (customizations, const []);
    }

    final byCardId = <String, ScheduleEntry>{};
    final bySignature = <String, ScheduleEntry>{};
    for (final e in freshEntries) {
      byCardId[e.cardId] = e;
      bySignature.putIfAbsent(entrySignature(e), () => e);
    }

    final updatedAll = <TimetableCustomization>[];
    final changedOnly = <TimetableCustomization>[];

    for (final c in customizations) {
      if (c.type == TimetableCustomizationType.custom) {
        updatedAll.add(c);
        continue;
      }

      ScheduleEntry? matched;
      final tid = c.targetCardId;
      if (tid != null && tid.isNotEmpty) {
        matched = byCardId[tid];
      }
      if (matched == null && c.signature.isNotEmpty) {
        matched = bySignature[c.signature];
      }
      if (matched == null) {
        final sigParts = c.signature.split('|');
        final hasOriginalSig = sigParts.length == 5;
        final origSubj = hasOriginalSig ? sigParts[0] : c.subject;
        final origClasses = hasOriginalSig
            ? sigParts[1].split(',')
            : c.classes;
        final origDays = hasOriginalSig
            ? sigParts[2].split(',')
            : c.days;
        final origStart = hasOriginalSig ? sigParts[3].trim() : c.periodStart.trim();

        final normSubj = _normalizeSubject(origSubj);
        final cDays = sanitizeDays(origDays).toSet();
        final cClasses = origClasses
            .map((e) => e.trim().toLowerCase())
            .where((e) => e.isNotEmpty)
            .toSet();
        for (final e in freshEntries) {
          if (_normalizeSubject(e.subject) != normSubj) continue;
          if (e.periodStart.trim() != origStart) continue;
          final eDays = sanitizeDays(e.days).toSet();
          if (cDays.isNotEmpty && !cDays.any(eDays.contains)) continue;
          if (cClasses.isNotEmpty) {
            final eClasses = e.classes
                .map((x) => x.trim().toLowerCase())
                .where((x) => x.isNotEmpty)
                .toSet();
            if (!cClasses.any(eClasses.contains)) continue;
          }
          matched = e;
          break;
        }
      }

      if (matched == null) {
        updatedAll.add(c);
        continue;
      }

      final newSig = entrySignature(matched);
      var next = c;
      if (c.targetCardId != matched.cardId || c.signature != newSig) {
        next = next.copyWith(targetCardId: matched.cardId, signature: newSig);
      }

      if (c.type == TimetableCustomizationType.importEntry && !c.hasFieldEdits) {
        final cleanDays = sanitizeDays(matched.days);
        next = next.copyWith(
          subject: matched.subject,
          days: cleanDays,
          periodStart: matched.periodStart,
          periodEnd: matched.periodEnd,
          teachers: matched.teachers,
          classrooms: matched.classrooms,
          classes: matched.classes,
        );
      }

      if (!_customizationEquals(c, next)) {
        changedOnly.add(next);
      }
      updatedAll.add(next);
    }

    return (updatedAll, changedOnly);
  }

  static bool _customizationEquals(
    TimetableCustomization a,
    TimetableCustomization b,
  ) {
    if (a.id != b.id ||
        a.type != b.type ||
        a.targetCardId != b.targetCardId ||
        a.signature != b.signature ||
        a.subject != b.subject ||
        a.periodStart != b.periodStart ||
        a.periodEnd != b.periodEnd ||
        a.note != b.note ||
        a.hasFieldEdits != b.hasFieldEdits) {
      return false;
    }
    return _listEquals(a.days, b.days) &&
        _listEquals(a.teachers, b.teachers) &&
        _listEquals(a.classrooms, b.classrooms) &&
        _listEquals(a.classes, b.classes);
  }

  static bool _listEquals(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  static const List<({String start, String end})> _defaultIutPresets = [
    (start: '09:00', end: '10:20'),
    (start: '10:30', end: '11:50'),
    (start: '12:00', end: '13:20'),
    (start: '13:30', end: '14:50'),
    (start: '15:00', end: '16:20'),
    (start: '16:30', end: '17:50'),
    (start: '18:00', end: '19:20'),
  ];

  /// Extracts unique valid `(start, end)` slot presets from EduPage [entries],
  /// falling back to standard IUT class slots when none are available.
  static List<({String start, String end})> extractPeriodPresets(
    List<ScheduleEntry> entries,
  ) {
    final unique = <String, ({String start, String end})>{};
    for (final e in entries) {
      final start = e.periodStart.trim();
      final end = e.periodEnd.trim();
      final sMin = parseTimeMinutes(start);
      final eMin = parseTimeMinutes(end);
      if (sMin == null || eMin == null || eMin <= sMin) continue;
      final normalizedStart =
          '${(sMin ~/ 60).toString().padLeft(2, '0')}:${(sMin % 60).toString().padLeft(2, '0')}';
      final normalizedEnd =
          '${(eMin ~/ 60).toString().padLeft(2, '0')}:${(eMin % 60).toString().padLeft(2, '0')}';
      unique['$normalizedStart-$normalizedEnd'] = (
        start: normalizedStart,
        end: normalizedEnd,
      );
    }
    if (unique.isEmpty) return _defaultIutPresets;
    final list = unique.values.toList()
      ..sort((a, b) {
        final sCmp = parseTimeMinutes(a.start)!.compareTo(parseTimeMinutes(b.start)!);
        if (sCmp != 0) return sCmp;
        return parseTimeMinutes(a.end)!.compareTo(parseTimeMinutes(b.end)!);
      });
    return list;
  }

  /// Finds entries in [existing] overlapping `[periodStart, periodEnd)` on any
  /// day in [days], optionally excluding the item being edited.
  static List<ScheduleEntry> findOverlappingEntries({
    required List<ScheduleEntry> existing,
    required List<String> days,
    required String periodStart,
    required String periodEnd,
    String? excludeCardId,
    String? excludeCustomizationId,
  }) {
    final sMin = parseTimeMinutes(periodStart);
    final eMin = parseTimeMinutes(periodEnd);
    final daySet = sanitizeDays(days).toSet();
    if (sMin == null || eMin == null || eMin <= sMin || daySet.isEmpty) {
      return const [];
    }

    final overlaps = <ScheduleEntry>[];
    for (final e in existing) {
      if (excludeCardId != null &&
          excludeCardId.isNotEmpty &&
          e.cardId == excludeCardId) {
        continue;
      }
      if (excludeCustomizationId != null &&
          excludeCustomizationId.isNotEmpty &&
          e.customizationId == excludeCustomizationId) {
        continue;
      }
      if (!e.days.any(daySet.contains)) continue;
      final osMin = parseTimeMinutes(e.periodStart);
      final oeMin = parseTimeMinutes(e.periodEnd);
      if (osMin == null || oeMin == null || oeMin <= osMin) continue;
      if (sMin < oeMin && osMin < eMin) {
        overlaps.add(e);
      }
    }
    return overlaps;
  }
}
