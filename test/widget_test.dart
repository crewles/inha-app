import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:inhahub/models/models.dart';
import 'package:inhahub/services/ai_review_service.dart';
import 'package:inhahub/services/app_logger.dart';
import 'package:inhahub/services/eclass_service.dart';
import 'package:inhahub/services/gpa_calculator.dart';
import 'package:inhahub/services/timetable_service.dart';
import 'package:inhahub/services/update_service.dart';
import 'package:inhahub/state/app_state.dart';
import 'package:inhahub/ui/screens/assignment_detail_screen.dart';
import 'package:inhahub/ui/screens/assignments_screen.dart';
import 'package:inhahub/ui/screens/course_detail_screen.dart';
import 'package:inhahub/ui/screens/courses_screen.dart';
import 'package:inhahub/ui/screens/drafts_screen.dart';
import 'package:inhahub/ui/screens/gpa_calculator_screen.dart';
import 'package:inhahub/ui/screens/home_shell.dart';
import 'package:inhahub/ui/screens/ins_screen.dart';
import 'package:inhahub/ui/screens/login_screen.dart';
import 'package:inhahub/ui/screens/logs_screen.dart';
import 'package:inhahub/ui/screens/notification_settings_screen.dart';
import 'package:inhahub/ui/screens/privacy_policy_screen.dart';
import 'package:inhahub/ui/screens/settings_screen.dart';
import 'package:inhahub/ui/screens/syllabus_screen.dart';
import 'package:inhahub/ui/screens/timetable_screen.dart';
import 'package:inhahub/ui/screens/widget_gallery_screen.dart';
import 'package:inhahub/ui/theme/app_theme.dart';
import 'package:inhahub/ui/widgets/expressive_widgets.dart';

class FakeAppState extends AppState {
  int downloadsBytes = 12 * 1024 * 1024;
  int syncEverythingCalls = 0;

  FakeAppState({bool loggedIn = true, bool withIns = true}) {
    isInitializing = false;
    settings = const AppSettings(
      language: 'en',
      timetableGroup: 'SOCIE 22-01',
      bgSyncEnabled: true,
    );
    if (loggedIn) {
      credentials = UserCredentials(
        studentId: 'U2210001',
        eclassPassword: 'secret',
        insPassword: withIns ? 'ins_secret' : null,
      );
    }

    const c1 = Course(
      id: '101',
      name: 'Data Structures & Algorithms',
      isCurrent: true,
      overviewGrade: '97.6%',
    );
    const c2 = Course(
      id: '102',
      name: 'Operating Systems',
      isCurrent: false,
      overviewGrade: '89.4%',
    );
    const c3 = Course(
      id: '103',
      name: 'Computer Networks',
      isCurrent: true,
      overviewGrade: '91.0%',
    );
    courses = [c1, c2, c3];

    final soonTs = (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 3600 * 12;
    allAssignments = [
      Assignment(
        id: '101::1',
        assignId: 1,
        courseId: '101',
        courseName: 'Data Structures & Algorithms',
        name: 'Assignment 4: Red-Black Trees',
        due: '21.11.2026 23:59',
        dueTimestamp: soonTs,
        status: 'No submission',
        intro: 'Implement left-leaning red-black tree rotation primitives.',
        maxPoints: '20',
        files: const [
          AssignmentFile(
            name: 'spec.pdf',
            link: 'https://example.com/spec.pdf',
            size: 1400000,
          ),
        ],
      ),
      const Assignment(
        id: '101::2',
        assignId: 2,
        courseId: '101',
        courseName: 'Data Structures & Algorithms',
        name: 'Lab 3: Binary Search Trees',
        due: '10.11.2026 23:59',
        dueTimestamp: 1700000000,
        status: 'Submitted (Graded)',
        grade: '19.5',
        gradeMax: '20',
        feedbackComment: 'Clean O(h) rotation logic!',
        submittedFiles: [
          AssignmentFile(
            name: 'bst_solution.cpp',
            link: 'https://example.com/bst_solution.cpp',
            size: 4200,
          ),
        ],
      ),
    ];

    syllabusWeightsByCourse['103'] = const [
      SyllabusWeight(courseId: '103', label: 'Midterm', percentage: 30),
      SyllabusWeight(courseId: '103', label: 'Final', percentage: 40),
      SyllabusWeight(courseId: '103', label: 'Assignments', percentage: 20),
      SyllabusWeight(courseId: '103', label: 'Attendance', percentage: 10),
    ];
    gradesByCourse['103'] = const [
      GradeItem(
        courseId: '103',
        name: 'Quiz 1',
        value: '18.00',
        category: 'Quizzes',
        weight: '-',
        range: '0-20',
        percentage: '90.00 %',
        itemType: 'item',
      ),
      GradeItem(
        courseId: '103',
        name: 'Course total',
        value: '91.00',
        range: '0-100',
        percentage: '91.00 %',
        itemType: 'total',
      ),
    ];

    gradesByCourse['101'] = const [
      GradeItem(
        courseId: '101',
        name: 'P1',
        value: '6.00',
        category: 'Midterm exam',
        weight: '25.00 %',
        range: '0-10',
        percentage: '60.00 %',
        itemType: 'item',
      ),
      GradeItem(
        courseId: '101',
        name: 'P2',
        value: '6.00',
        category: 'Midterm exam',
        weight: '15.00 %',
        range: '0-6',
        percentage: '100.00 %',
        itemType: 'item',
      ),
      GradeItem(
        courseId: '101',
        name: 'Midterm exam SUM',
        value: '27.00',
        category: 'Midterm exam',
        weight: '40.00 %',
        range: '0-40',
        percentage: '67.50 %',
        itemType: 'sum',
      ),
      GradeItem(
        courseId: '101',
        name: 'Discussion',
        value: '10.00',
        category: 'Term Project',
        weight: '100.00 %',
        range: '0-10',
        percentage: '100.00 %',
        itemType: 'item',
      ),
      GradeItem(
        courseId: '101',
        name: 'Term Project SUM',
        value: '10.00',
        category: 'Term Project',
        weight: '10.00 %',
        range: '0-10',
        percentage: '100.00 %',
        itemType: 'sum',
      ),
      GradeItem(
        courseId: '101',
        name: 'Final exam SUM',
        value: '-',
        category: 'Final exam',
        weight: '50.00 %',
        range: '0-0',
        percentage: '-',
        itemType: 'sum',
      ),
      GradeItem(
        courseId: '101',
        name: 'Course total',
        value: '18.50',
        range: '0-50',
        percentage: '37.00 %',
        itemType: 'total',
      ),
    ];
    attendanceByCourse['101'] = const AttendanceData(
      courseId: '101',
      attendanceCount: 23,
      absenceCount: 2,
      lateCount: 1,
      othersCount: 0,
      records: [
        AttendanceRecord(
          date: '2026-10-24',
          className: 'Lecture 18',
          attendance: '○',
          absence: '',
          late: '',
          others: '',
        ),
        AttendanceRecord(
          date: '2026-10-17',
          className: 'Lecture 17',
          attendance: '',
          absence: 'X',
          late: '',
          others: '',
        ),
      ],
    );
    filesByCourse['101'] = const [
      CourseFile(
        courseId: '101',
        name: 'Lecture_10_B-Trees.pdf',
        url: 'https://example.com/lec10.pdf',
        size: 5200000,
        localPath: '/tmp/Lecture_10_B-Trees.pdf',
      ),
      CourseFile(
        courseId: '101',
        name: 'Lab9_Starter_Code.zip',
        url: 'https://example.com/lab9.zip',
        size: 840000,
      ),
    ];

    if (withIns) {
      insData = InsGradeData(
        courses: const [
          InsCourseGrade(
            courseNumber: 'CSE301',
            title: 'Computer Algorithms',
            credit: '3.0',
            grade: 'A+',
            courseType: 'Major Core',
            semester: 'Spring 2026',
            professor: 'Prof. Kim',
          ),
          InsCourseGrade(
            courseNumber: 'MTH201',
            title: 'Calculus III',
            credit: '3.0',
            grade: 'B+',
            courseType: 'Elective',
            semester: 'Fall 2025',
          ),
        ],
        gpaInfo: const {
          'gpa': '3.960000',
          'credits_acquired': '96.00',
          'credits_attempted': '96.00',
        },
        studentInfo: const {
          'id': 'U2210001',
          'name': 'SIRAZETDINOV ARTEM',
          'dept': 'SOCIE',
          'grade_year': '3',
          'rank': '12',
        },
        updatedAt: DateTime.now().millisecondsSinceEpoch - 600000,
      );
    }

    timetableEntries = const [
      ScheduleEntry(
        cardId: 'c1',
        lessonId: 'l1',
        days: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
        periodStart: '09:00',
        periodEnd: '10:30',
        subject: 'Data Structure',
        teachers: ['Prof. Kim Dong-Hyun'],
        classes: ['SOCIE 22-01'],
        classrooms: ['B201 (90)'],
      ),
      ScheduleEntry(
        cardId: 'c2',
        lessonId: 'l2',
        days: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
        periodStart: '11:00',
        periodEnd: '12:30',
        subject: 'Operating Systems',
        teachers: ['Prof. Bekzod Alimov'],
        classes: ['SOCIE 22-01'],
        classrooms: ['A304 (45)'],
      ),
    ];
  }

  @override
  Future<void> updateSettings(AppSettings updated) async {
    settings = updated;
    AppLogger.instance.enabled = updated.diagnosticsEnabled;
    notifyListeners();
  }

  @override
  Future<void> loadCourseDetailsFromCache(String courseId) async {}

  @override
  Future<void> syncCourseDetails(Course course) async {}

  @override
  Future<void> syncCourses({bool silent = false}) async {}

  @override
  Future<void> syncAllAssignments({bool silent = false}) async {}

  @override
  Future<void> syncPrivateFiles({bool silent = false}) async {}

  @override
  Future<bool> syncIns({bool silent = false}) async => true;

  @override
  Future<void> syncTimetable({bool silent = false}) async {}

  @override
  Future<void> syncEverything() async {
    syncEverythingCalls++;
    isOffline = false;
    notifyListeners();
  }

  @override
  Future<SyllabusData?> loadSyllabus(
    String courseId, {
    bool forceRefresh = false,
  }) async {
    return syllabusByCourse[courseId];
  }

  @override
  Future<void> autoDetectTimetableGroupIfNeeded({
    bool refreshHints = false,
  }) async {}

  @override
  Future<int> getDownloadsCacheBytes() async => downloadsBytes;

  @override
  Future<void> resetCustomAvatar() async {
    hasCustomAvatar = false;
    profileAvatarPath = null;
    notifyListeners();
  }

  @override
  Future<String?> uploadProfilePhotoToEclass(String sourcePath) async => null;

  @override
  Future<void> clearCache() async {
    downloadsBytes = 0;
    courses = [];
    allAssignments = [];
    eclassPrivateFiles = [];
    insData = null;
    timetableEntries = [];
    notifyListeners();
  }

  @override
  Future<void> setAssignmentHidden(String assignmentId, bool hidden) async {
    if (hidden) {
      hiddenAssignmentIds.add(assignmentId);
    } else {
      hiddenAssignmentIds.remove(assignmentId);
    }
    notifyListeners();
  }

  @override
  Future<UpdateCheckResult> checkForUpdate({bool silent = false}) async {
    return const UpdateCheckResult(status: UpdateCheckStatus.upToDate);
  }

  @override
  Future<AiReviewResult?> loadAiReview(String assignmentId) async {
    return aiReviewsByAssignment[assignmentId];
  }

  @override
  Future<void> saveAiReview(AiReviewResult review) async {
    aiReviewsByAssignment[review.assignmentId] = review;
    notifyListeners();
  }

  @override
  Future<void> clearAiReview(String assignmentId) async {
    aiReviewsByAssignment.remove(assignmentId);
    notifyListeners();
  }
}

class _FakeHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;
  _FakeHttpAdapter(this.handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);

  @override
  void close({bool force = false}) {}
}

Widget _wrap(AppState state, Widget child, {bool dark = false}) {
  return ChangeNotifierProvider<AppState>.value(
    value: state,
    child: MaterialApp(
      theme: AppTheme.buildTheme(
        dark ? AppTheme.darkColorScheme : AppTheme.lightColorScheme,
      ),
      home: child,
    ),
  );
}

void main() {
  test('Assignment isSubmitted detects submitted statuses', () {
    const a1 = Assignment(
      id: '1::HW1',
      courseId: '1',
      courseName: 'CS',
      name: 'HW1',
      due: '2026-11-25',
      status: 'Submitted for grading',
    );
    const a2 = Assignment(
      id: '1::HW2',
      courseId: '1',
      courseName: 'CS',
      name: 'HW2',
      due: '2026-11-26',
      status: 'No submission',
    );
    expect(a1.isSubmitted, isTrue);
    expect(a2.isSubmitted, isFalse);
  });

  test('TimetableService filters entries by class and day', () {
    const entries = [
      ScheduleEntry(
        cardId: 'c1',
        lessonId: 'l1',
        days: ['Mon', 'Wed'],
        periodStart: '09:00',
        periodEnd: '10:30',
        subject: 'Algorithms',
        teachers: ['Prof A'],
        classes: ['SOCIE 22-01'],
        classrooms: ['B201'],
      ),
    ];
    final byClass = TimetableService.filterByClass(entries, 'socie 22-01');
    expect(byClass.length, 1);
    expect(TimetableService.filterByDay(byClass, 'Mon').length, 1);
    expect(TimetableService.filterByDay(byClass, 'Tue').length, 0);
  });

  test('UserCredentials.effectiveInsPassword falls back to eclassPassword', () {
    const cAuto = UserCredentials(
      studentId: 'U2210001',
      eclassPassword: 'eclass_pw',
    );
    const cCustom = UserCredentials(
      studentId: 'U2210001',
      eclassPassword: 'eclass_pw',
      insPassword: 'ins_override',
    );
    expect(cAuto.effectiveInsPassword, 'eclass_pw');
    expect(cCustom.effectiveInsPassword, 'ins_override');
  });

  test('AttendanceRecord.statusType handles nbsp, dashes, and marks', () {
    const rPresent = AttendanceRecord(
      date: '2026-09-09',
      className: '1Class',
      attendance: '○',
      absence: '\u00A0',
      late: '-',
      others: '',
    );
    const rAbsent = AttendanceRecord(
      date: '2026-10-23',
      className: '14Class',
      attendance: '\u00A0',
      absence: '○',
      late: '',
      others: '',
    );
    const rLate = AttendanceRecord(
      date: '2026-10-25',
      className: '15Class',
      attendance: '-',
      absence: '',
      late: '○',
      others: '',
    );
    const rOther = AttendanceRecord(
      date: '2026-10-26',
      className: '16Class',
      attendance: '\u00A0',
      absence: '-',
      late: '',
      others: '○',
    );
    expect(rPresent.statusType, 'present');
    expect(rAbsent.statusType, 'absent');
    expect(rLate.statusType, 'late');
    expect(rOther.statusType, 'other');
  });

  test(
      'TimetableService.matchCourse matches subjects and guards numeric levels',
      () {
    const entries = [
      ScheduleEntry(
        cardId: 'c1',
        lessonId: 'l1',
        days: ['Mon', 'Wed'],
        periodStart: '10:00',
        periodEnd: '11:30',
        subject: 'Data Structure',
        teachers: ['Prof. Sarvar'],
        classes: ['SOCIE 22-01'],
        classrooms: ['A202 (90)'],
      ),
      ScheduleEntry(
        cardId: 'c2',
        lessonId: 'l2',
        days: ['Tue'],
        periodStart: '13:00',
        periodEnd: '14:30',
        subject: 'Calculus 2',
        teachers: ['Prof. Euler'],
        classes: ['SOCIE 22-01'],
        classrooms: ['B304 (320)'],
      ),
    ];

    final matched = TimetableService.matchCourse(
      'Data Structures & Algorithms',
      entries,
      group: 'SOCIE 22-01',
    );
    expect(matched, isNotNull);
    expect(matched!.teacher, 'Prof. Sarvar');
    expect(matched.classroomSummary, 'A202');

    final wrongLevel = TimetableService.matchCourse(
      'Calculus 1',
      entries,
      group: 'SOCIE 22-01',
    );
    expect(wrongLevel, isNull);
  });

  test(
      'formatGpa, formatCredits, and formatPersonName normalize portal strings',
      () {
    expect(formatGpa('3.960000'), '3.96');
    expect(formatGpa('4'), '4.00');
    expect(formatGpa('—'), '—');

    expect(formatCredits('96.0000'), '96');
    expect(formatCredits('3.50'), '3.5');

    expect(formatPersonName('SIRAZETDINOV'), 'Sirazetdinov');
    expect(formatPersonName('SIRAZETDINOV   ARTEM'), 'Sirazetdinov Artem');
    expect(formatPersonName('KIM DONG-HYUN'), 'Kim Dong-Hyun');
    expect(formatPersonName("O'TKIR"), "O'tkir");
    expect(formatPersonName('McDonald'), 'McDonald');
  });

  testWidgets(
      'LoginScreen renders 2 fields, unified password note, and switches language',
      (tester) async {
    final app = FakeAppState(loggedIn: false);
    await tester.pumpWidget(_wrap(app, const LoginScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Inha App'), findsOneWidget);
    expect(find.text('Sign in'), findsOneWidget);
    expect(find.text('Your eClass password is also used for the INS portal.'),
        findsOneWidget);
    expect(find.byType(TextFormField), findsNWidgets(2));

    await tester.ensureVisible(find.text('RU'));
    await tester.tap(find.text('RU'));
    await tester.pumpAndSettle();
    expect(find.text('Войти'), findsOneWidget);
  });

  testWidgets('CoursesScreen hides ID and shows matched professor and room',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const CoursesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Data Structures & Algorithms'), findsOneWidget);
    expect(find.textContaining('ID:'), findsNothing);
    expect(find.textContaining('Sirazetdinov'), findsOneWidget);
    expect(find.text('Prof. Kim Dong-Hyun'), findsOneWidget);
    expect(find.textContaining('B201'), findsAtLeastNWidgets(1));
    expect(find.text('NEXT CLASS'), findsOneWidget);
    expect(find.text('3.96'), findsNothing);
    expect(find.text('3.960000'), findsNothing);
    expect(find.text('Syllabus'), findsAtLeastNWidgets(1));
  });

  testWidgets('AssignmentsScreen renders progress and filters', (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const AssignmentsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Assignment 4: Red-Black Trees'), findsOneWidget);
    expect(find.text('Submit Solution'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('filter_graded')));
    await tester.pumpAndSettle();
    expect(find.text('Lab 3: Binary Search Trees'), findsOneWidget);
    expect(find.text('Assignment 4: Red-Black Trees'), findsNothing);
  });

  testWidgets(
      'CourseDetailScreen renders Stitch Assignments, Grades, Attendance, and Files tabs',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(
      _wrap(app, CourseDetailScreen(course: app.courses.first)),
    );
    await tester.pumpAndSettle();

    // Header has professor & schedule, no ID
    expect(find.textContaining('ID:'), findsNothing);
    expect(find.text('Prof. Kim Dong-Hyun'), findsOneWidget);
    expect(find.text('50%'), findsOneWidget);
    expect(find.text('Submit work'), findsOneWidget);
    expect(find.text('Assignment 4: Red-Black Trees'), findsOneWidget);
    expect(find.byKey(const ValueKey('assign_menu_101::1')), findsOneWidget);

    // Filter on Assignments tab
    await tester.tap(find.byKey(const ValueKey('cd_assign_filter_graded')));
    await tester.pumpAndSettle();
    expect(find.text('Lab 3: Binary Search Trees'), findsOneWidget);
    expect(find.text('Assignment 4: Red-Black Trees'), findsNothing);

    // Tab 1: Stitch Grades (no Submit work FAB, multi-category breakdown)
    await tester.tap(find.text('Grades'));
    await tester.pumpAndSettle();
    expect(find.text('Submit work'), findsNothing);
    expect(find.text('37.00 %'), findsOneWidget);
    expect(find.text('Syllabus Weight Breakdown'), findsOneWidget);
    expect(find.text('Midterm exam'), findsOneWidget);
    expect(find.text('P1'), findsOneWidget);
    final verticalScroll = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    await tester.scrollUntilVisible(
      find.text('Final exam'),
      250,
      scrollable: verticalScroll,
    );
    expect(find.text('Term Project'), findsOneWidget);
    expect(find.text('Final exam'), findsOneWidget);

    // Tab 2: Attendance
    await tester.tap(find.text('Attendance'));
    await tester.pumpAndSettle();
    expect(find.text('88%'), findsOneWidget);

    // Tab 3: Stitch Files (search, filters, Download all FAB)
    await tester.tap(find.text('Files'));
    await tester.pumpAndSettle();
    expect(find.text('Offline Materials'), findsOneWidget);
    expect(find.text('Download all (1)'), findsOneWidget);
    expect(find.text('Lecture_10_B-Trees.pdf'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('cd_file_filter_labs')));
    await tester.pumpAndSettle();
    expect(find.text('Lab9_Starter_Code.zip'), findsOneWidget);
    expect(find.text('Lecture_10_B-Trees.pdf'), findsNothing);
  });

  testWidgets('TimetableScreen renders hero banner and schedule in dark mode',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const TimetableScreen(), dark: true));
    await tester.pumpAndSettle();

    expect(find.text('SOCIE 22-01'), findsOneWidget);
    expect(find.text('Data Structure'), findsAtLeastNWidgets(1));
    expect(find.text('Operating Systems'), findsAtLeastNWidgets(1));
  });

  testWidgets('InsScreen renders hero card and retry/override prompt on error',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const InsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Sirazetdinov Artem'), findsOneWidget);
    expect(find.text('3.96'), findsOneWidget);
    expect(find.text('Computer Algorithms'), findsOneWidget);

    final noInsApp = FakeAppState(withIns: false);
    noInsApp.insError = 'Invalid student ID or INS password';
    await tester.pumpWidget(_wrap(noInsApp, const InsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Retry'), findsOneWidget);
    expect(find.text('Use custom INS password'), findsOneWidget);
  });

  testWidgets(
      'SettingsScreen renders account card without INS password row and HomeShell renders NavigationBar',
      (tester) async {
    final customApp = FakeAppState(withIns: true);
    await tester.pumpWidget(_wrap(customApp, const SettingsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Sirazetdinov Artem'), findsOneWidget);
    expect(find.text('Change INS Password'), findsNothing);
    expect(find.text('Auto (eClass)'), findsNothing);
    expect(find.text('Custom'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('Log out of Inha Portal'),
      300,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Log out of Inha Portal'), findsOneWidget);

    await tester.pumpWidget(_wrap(customApp, const HomeShell()));
    await tester.pumpAndSettle();
    expect(find.byType(NavigationBar), findsOneWidget);
  });

  test(
      'EclassService.parseSyllabusWeightsHtml extracts horizontal & vertical weights',
      () {
    const horizontalHtml = '''
      <table>
        <tr><th>출석(Attendance)</th><th>중간(Midterm)</th><th>기말(Final)</th><th>과제(Assignment)</th></tr>
        <tr><td>10%</td><td>30%</td><td>40%</td><td>20%</td></tr>
      </table>
    ''';
    final hWeights =
        EclassService.parseSyllabusWeightsHtml(horizontalHtml, '101');
    expect(hWeights.length, 4);
    expect(hWeights[0].label, 'Attendance');
    expect(hWeights[1].percentage, 30.0);

    const verticalHtml = '''
      <table>
        <tr><td>Midterm</td><td>35 %</td></tr>
        <tr><td>Final Exam</td><td>45 %</td></tr>
        <tr><td>Project</td><td>20 %</td></tr>
        <tr><td>Total</td><td>100 %</td></tr>
      </table>
    ''';
    final vWeights =
        EclassService.parseSyllabusWeightsHtml(verticalHtml, '102');
    expect(vWeights.length, 3);
    expect(vWeights[2].label, 'Project');
    expect(vWeights[2].percentage, 20.0);

    const unrelatedHtml = '''
      <table>
        <tr><td>Week 1</td><td>2 hours</td></tr>
        <tr><td>Week 2</td><td>3 hours</td></tr>
      </table>
    ''';
    expect(
      EclassService.parseSyllabusWeightsHtml(unrelatedHtml, '103'),
      isEmpty,
    );
  });

  test('TimetableService.matchSubjectToCourse & UpdateService.compareVersions',
      () {
    const courses = [
      Course(id: '1', name: 'Data Structures & Algorithms', isCurrent: true),
      Course(id: '2', name: 'Calculus 1', isCurrent: true),
    ];
    final m1 = TimetableService.matchSubjectToCourse('Data Structure', courses);
    expect(m1?.id, '1');
    expect(
        TimetableService.matchSubjectToCourse('Calculus 2', courses), isNull);

    expect(UpdateService.compareVersions('1.0.3', '1.0.2'), greaterThan(0));
    expect(UpdateService.compareVersions('v1.1.0', '1.0.9'), greaterThan(0));
    expect(UpdateService.compareVersions('1.0.3+4', '1.0.3'), 0);
    expect(UpdateService.compareVersions('1.0.1', '1.0.3'), lessThan(0));
  });

  testWidgets(
      'AssignmentDetailScreen renders problem statement, max pts, and hide action',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(
      _wrap(app, AssignmentDetailScreen(assignment: app.allAssignments.first)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Assignment 4: Red-Black Trees'), findsOneWidget);
    expect(find.text('20 Pts Max'), findsOneWidget);
    expect(
      find.text('Implement left-leaning red-black tree rotation primitives.'),
      findsOneWidget,
    );
    expect(find.text('spec.pdf'), findsOneWidget);
    expect(find.byKey(const ValueKey('ad_honor_checkbox')), findsNothing);

    await tester.tap(find.byKey(const ValueKey('ad_toggle_hide_btn')));
    await tester.pumpAndSettle();
    expect(app.isAssignmentHidden('101::1'), isTrue);
    expect(find.text('Hidden'), findsOneWidget);
  });

  testWidgets(
      'AssignmentDetailScreen renders 2-column bento cards and collapses when ungraded without max points',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(
      _wrap(app, AssignmentDetailScreen(assignment: app.allAssignments.first)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ad_bento_time')), findsOneWidget);
    expect(find.byKey(const ValueKey('ad_bento_score')), findsOneWidget);

    const noScore = Assignment(
      id: '101::noscore',
      courseId: '101',
      courseName: 'Algorithms',
      name: 'Reading Task',
      due: '25.11.2026 23:59',
      status: '',
    );
    await tester.pumpWidget(
      _wrap(app, const AssignmentDetailScreen(assignment: noScore)),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ad_bento_time')), findsOneWidget);
    expect(find.byKey(const ValueKey('ad_bento_score')), findsNothing);
  });

  testWidgets(
      'AssignmentsScreen hide/restore deadline and Completion Breakdown sheet work',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const AssignmentsScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('completion_pace_card')));
    await tester.pumpAndSettle();
    expect(find.text('Completion Breakdown'), findsOneWidget);
    expect(find.text('BY COURSE'), findsOneWidget);

    await tester.tapAt(const Offset(10, 10));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('assign_menu_101::1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('toggle_hide_101::1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('filter_hidden')), findsOneWidget);

    await tester.ensureVisible(find.byKey(const ValueKey('filter_hidden')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('filter_hidden')));
    await tester.pumpAndSettle();
    expect(find.text('Assignment 4: Red-Black Trees'), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('assign_menu_101::1')));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const ValueKey('toggle_hide_101::1')));
    await tester.pumpAndSettle();
    expect(app.isAssignmentHidden('101::1'), isFalse);
  });

  testWidgets(
      'CourseDetailScreen initialTab opens Grades with From Syllabus fallback and simulator',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(
      _wrap(app, CourseDetailScreen(course: app.courses[2], initialTab: 1)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Syllabus Weight Breakdown'), findsOneWidget);
    expect(find.text('From Syllabus'), findsOneWidget);

    final verticalScroll = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    final btn = find.byKey(const ValueKey('cd_open_gpa_calc_btn'));
    await tester.scrollUntilVisible(
      btn,
      250,
      scrollable: verticalScroll,
    );
    await tester.ensureVisible(btn);
    await tester.pumpAndSettle();
    await tester.tap(btn);
    await tester.pumpAndSettle();
    expect(find.text('GPA Calculator'), findsOneWidget);
    expect(find.text('COURSE SCORE SIMULATOR'), findsOneWidget);
  });

  test(
      'Syllabus parser handles hyphenated Mid-term, rowspan headers, and 100% totals',
      () {
    const inha65Html = '''
      <table>
        <tr>
          <th rowspan="2">Evaluation Ratio</th>
          <th>Mid-term</th>
          <th>Final</th>
          <th>Attendance</th>
          <th>Assignments</th>
          <th>Quiz</th>
          <th>Discussion</th>
          <th>Total</th>
        </tr>
        <tr>
          <td>35%</td>
          <td>40%</td>
          <td>5%</td>
          <td>5%</td>
          <td>10%</td>
          <td>5%</td>
          <td>100%</td>
        </tr>
      </table>
    ''';
    final w1 = EclassService.parseSyllabusWeightsHtml(inha65Html, '2577');
    final sum1 = w1.fold<double>(0, (acc, e) => acc + e.percentage);
    expect(sum1, 100.0);
    expect(w1.any((e) => e.label == 'Midterm' && e.percentage == 35.0), isTrue);

    const inha60Html = '''
      <table>
        <tr><th>Mid-Term Exam</th><th>Final Exam</th><th>Discussion</th><th>Total</th></tr>
        <tr><td>40</td><td>50</td><td>10</td><td>100</td></tr>
      </table>
    ''';
    final w2 = EclassService.parseSyllabusWeightsHtml(inha60Html, '2566');
    final sum2 = w2.fold<double>(0, (acc, e) => acc + e.percentage);
    expect(sum2, 100.0);
    expect(w2.firstWhere((e) => e.label == 'Midterm').percentage, 40.0);
  });

  test(
      'Assignment treats graded offline items as completed and sorts pending recent-first',
      () {
    const offlineExam = Assignment(
      id: '2566::14199',
      assignId: 14199,
      courseId: '2566',
      courseName: 'Engineering Mathematics',
      name: 'Mid Exam',
      due: '',
      dueTimestamp: 0,
      status: 'No submission',
      grade: '24',
      gradeMax: '30',
    );
    expect(offlineExam.isSubmitted, isTrue);
    expect(offlineExam.isGradedOnly, isTrue);

    final now = 1795000000;
    final items = [
      Assignment(
        id: '1',
        assignId: 1,
        courseId: '1',
        courseName: 'A',
        name: 'Undated Task',
        due: '',
        dueTimestamp: 0,
        status: 'No submission',
      ),
      Assignment(
        id: '2',
        assignId: 2,
        courseId: '1',
        courseName: 'A',
        name: 'Older Overdue',
        due: '01.11.2026',
        dueTimestamp: now - 86400 * 10,
        status: 'No submission',
      ),
      Assignment(
        id: '3',
        assignId: 3,
        courseId: '1',
        courseName: 'A',
        name: 'Upcoming Next',
        due: '25.11.2026',
        dueTimestamp: now + 3600,
        status: 'No submission',
      ),
      Assignment(
        id: '4',
        assignId: 4,
        courseId: '1',
        courseName: 'A',
        name: 'Recent Overdue',
        due: '15.11.2026',
        dueTimestamp: now - 3600,
        status: 'No submission',
      ),
    ];
    final sorted = Assignment.sortForDisplay(
      items,
      pendingMode: true,
      nowSec: now,
    );
    expect(
      sorted.map((e) => e.name).toList(),
      ['Upcoming Next', 'Recent Overdue', 'Older Overdue', 'Undated Task'],
    );
  });

  test('GpaCalculator computes 4.5-scale semester and projected cumulative GPA',
      () {
    final res = GpaCalculator.calculate(
      currentGpa: 3.96,
      completedCredits: 96,
      courses: const [
        GpaCourseEntry(name: 'Algo', credits: 3, letter: 'A+'), // 13.5
        GpaCourseEntry(name: 'Math', credits: 3, letter: 'A0'), // 12.0
        GpaCourseEntry(name: 'Seminar', credits: 2, letter: 'P'), // excluded
      ],
    );
    expect(res.semesterGradedCredits, 6);
    expect(res.semesterTotalCredits, 8);
    expect(res.semesterGpa, closeTo(4.25, 0.001));
    expect(
        res.projectedCumulativeGpa, closeTo((3.96 * 96 + 25.5) / 102, 0.001));
    expect(res.totalCredits, 104);

    final overall = GpaCalculator.calculateWeightedCoursePercent(const [
      GpaCategorySlider(label: 'Midterm', weightPct: 40, scorePct: 67.5),
      GpaCategorySlider(label: 'Project', weightPct: 10, scorePct: 100.0),
      GpaCategorySlider(label: 'Final', weightPct: 50, scorePct: 80.0),
    ]);
    expect(overall, closeTo(77.0, 0.001));
  });

  testWidgets(
      'GpaCalculatorScreen category sliders & manual grade slider work without header letter badge',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(
      _wrap(
        app,
        GpaCalculatorScreen(
          focusedCourse: app.courses.first,
          focusedGrades: app.gradesByCourse['101'] ?? const [],
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('gpa_sim_overall_pct')), findsOneWidget);
    expect(find.byKey(const ValueKey('gpa_cat_slider_0')), findsOneWidget);
    expect(find.byKey(const ValueKey('gpa_cat_slider_1')), findsOneWidget);
    expect(find.byKey(const ValueKey('gpa_cat_slider_2')), findsOneWidget);
    expect(find.byKey(const ValueKey('gpa_sim_grade_slider')), findsOneWidget);
    expect(find.text('Auto'), findsOneWidget);

    final pctBefore = tester
        .widget<Text>(find.byKey(const ValueKey('gpa_sim_overall_pct')))
        .data;
    final catSlider2 = find.byKey(const ValueKey('gpa_cat_slider_2'));
    await tester.ensureVisible(catSlider2);
    await tester.pumpAndSettle();
    await tester.drag(catSlider2, const Offset(-180, 0));
    await tester.pumpAndSettle();
    final pctAfter = tester
        .widget<Text>(find.byKey(const ValueKey('gpa_sim_overall_pct')))
        .data;
    expect(pctAfter, isNot(equals(pctBefore)));

    final gradeSlider = find.byKey(const ValueKey('gpa_sim_grade_slider'));
    await tester.ensureVisible(gradeSlider);
    await tester.pumpAndSettle();
    await tester.drag(gradeSlider, const Offset(220, 0));
    await tester.pumpAndSettle();
    expect(find.text('Manual'), findsOneWidget);
  });

  testWidgets(
      'AssignmentDetailScreen shows No comment from instructor when graded without feedback',
      (tester) async {
    final app = FakeAppState();
    const gradedNoComment = Assignment(
      id: '2566::14199',
      assignId: 14199,
      courseId: '2566',
      courseName: 'Engineering Mathematics',
      name: 'Mid Exam',
      due: '',
      dueTimestamp: 0,
      status: 'No submission',
      grade: '24',
      gradeMax: '30',
      feedbackComment: '',
    );
    await tester.pumpWidget(
      _wrap(app, const AssignmentDetailScreen(assignment: gradedNoComment)),
    );
    await tester.pumpAndSettle();

    expect(find.text('No comment from instructor'), findsOneWidget);
    expect(find.text('No deadline set'), findsNothing);
    expect(find.text('Graded'), findsAtLeastNWidgets(1));
  });

  testWidgets(
      'GpaCalculatorScreen updates projected GPA interactively on grade tap',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const GpaCalculatorScreen()));
    await tester.pumpAndSettle();

    expect(find.text('GPA Calculator'), findsOneWidget);
    final projectedFinder =
        find.byKey(const ValueKey('gpa_calc_projected_value'));
    final initialCum = tester.widget<Text>(projectedFinder).data;

    final verticalScroll = find.byWidgetPredicate(
      (w) => w is Scrollable && w.axisDirection == AxisDirection.down,
    );
    final aPlusPill = find.byKey(const ValueKey('gpa_grade_0_A+'));
    await tester.scrollUntilVisible(aPlusPill, 200, scrollable: verticalScroll);
    await tester.ensureVisible(aPlusPill);
    await tester.pumpAndSettle();
    await tester.tap(aPlusPill);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      projectedFinder,
      -200,
      scrollable: verticalScroll,
    );
    await tester.ensureVisible(projectedFinder);
    await tester.pumpAndSettle();
    final updatedCum = tester.widget<Text>(projectedFinder).data;
    expect(updatedCum, isNot(equals(initialCum)));
  });

  testWidgets(
      'Cross-navigation: Courses Next Class -> Timetable tab & Timetable -> CourseDetail',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const CoursesScreen()));
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('courses_glance_card')));
    await tester.pumpAndSettle();
    expect(app.activeTabIndex, 2);

    await tester.pumpWidget(_wrap(app, const TimetableScreen()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Data Structure').first);
    await tester.pumpAndSettle();
    expect(find.text('Course Detail'), findsOneWidget);
    expect(find.text('Data Structures & Algorithms'), findsOneWidget);
  });

  testWidgets(
      'CoursesScreen Next Class card shows countdown, next day, RU copy, and empty group fallback',
      (tester) async {
    final app = FakeAppState();

    // 1. Today's upcoming class (Mon 10:40 -> Operating Systems at 11:00 in A304)
    await tester.pumpWidget(
      _wrap(
        app,
        CoursesScreen(nowOverride: DateTime(2026, 3, 2, 10, 40)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('NEXT CLASS'), findsOneWidget);
    expect(find.text('Operating Systems'), findsOneWidget);
    expect(find.text('11:00 · Room A304'), findsOneWidget);
    expect(find.text('In 20 min'), findsOneWidget);
    expect(find.text('CUMULATIVE GPA'), findsNothing);
    expect(find.text('3.96'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('courses_glance_card')));
    await tester.pumpAndSettle();
    expect(app.activeTabIndex, 2);
    expect(app.consumePendingTimetableDay(), 0);

    // 2. Next-day class (Mon 15:00 -> Data Structure on Tue at 09:00)
    await tester.pumpWidget(
      _wrap(
        app,
        CoursesScreen(nowOverride: DateTime(2026, 3, 2, 15, 0)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Data Structure'), findsOneWidget);
    expect(find.text('09:00 · Room B201'), findsOneWidget);
    expect(find.text('Tue'), findsOneWidget);

    // 3. Russian localization
    app.settings = app.settings.copyWith(language: 'ru');
    await tester.pumpWidget(
      _wrap(
        app,
        CoursesScreen(nowOverride: DateTime(2026, 3, 2, 10, 40)),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('СЛЕДУЮЩАЯ ПАРА'), findsOneWidget);
    expect(find.text('11:00 · Ауд. A304'), findsOneWidget);
    expect(find.text('Через 20 мин'), findsOneWidget);

    // 4. Fallback when no timetable group is selected
    app.settings = app.settings.copyWith(language: 'en', timetableGroup: '');
    app.openTab(0);
    await tester.pumpWidget(_wrap(app, const CoursesScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Select group'), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('courses_glance_card')));
    await tester.pumpAndSettle();
    expect(app.activeTabIndex, 2);
  });

  testWidgets('WidgetGalleryScreen & SettingsScreen v1.1.0 controls render',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const WidgetGalleryScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Next Lecture Glance'), findsOneWidget);
    expect(find.byKey(const ValueKey('widget_theme_toggle')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('pin_widget_next_lecture')), findsOneWidget);
    expect(
        find.byKey(const ValueKey('pin_widget_ins_academic')), findsOneWidget);
    await tester.tap(find.text('Dark Theme'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Light Theme'));
    await tester.pumpAndSettle();

    await tester.pumpWidget(_wrap(app, const SettingsScreen()));
    await tester.pumpAndSettle();
    expect(find.text('Haptic feedback'), findsOneWidget);
    expect(find.text('Home Screen Widgets'), findsOneWidget);

    expect(find.byKey(const ValueKey('test_notifications_btn')), findsNothing);

    final openNotifBtn =
        find.byKey(const ValueKey('open_notification_settings_btn'));
    await tester.scrollUntilVisible(
      openNotifBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(openNotifBtn);
    await tester.pumpAndSettle();
    await tester.tap(openNotifBtn);
    await tester.pumpAndSettle();

    final testNotifBtn =
        find.byKey(const ValueKey('notif_settings_diagnostics_btn'));
    await tester.scrollUntilVisible(
      testNotifBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(testNotifBtn);
    await tester.pumpAndSettle();
    expect(find.text('Test Notifications'), findsOneWidget);

    await tester.tap(testNotifBtn);
    await tester.pumpAndSettle();
    expect(find.text('Notification Diagnostics'), findsOneWidget);
    expect(find.text('Classes'), findsOneWidget);
    expect(find.text('Deadlines'), findsOneWidget);
    expect(find.text('Scheduled'), findsOneWidget);
    expect(find.byKey(const ValueKey('notif_test_10s_btn')), findsOneWidget);

    Navigator.of(tester.element(find.text('Notification Diagnostics'))).pop();
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('Notification Preferences'))).pop();
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('check_updates_btn')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Check for updates'), findsOneWidget);
    expect(
        find.text('Current version v${UpdateService.currentVersion} • GitHub Releases'),
        findsOneWidget);
  });

  testWidgets(
      'WidgetGalleryScreen preview defaults to system brightness and shows notice',
      (tester) async {
    final app = FakeAppState();
    addTearDown(tester.platformDispatcher.clearPlatformBrightnessTestValue);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.dark;
    await tester.pumpWidget(
      _wrap(app, const WidgetGalleryScreen(key: ValueKey('dark_sys')),
          dark: false),
    );
    await tester.pumpAndSettle();

    expect(
      find.byKey(const ValueKey('widget_system_theme_notice')),
      findsOneWidget,
    );
    expect(
      find.text('Home screen widgets follow your Android system theme'),
      findsOneWidget,
    );
    final darkSysToggle = tester.widget<ExpressiveSegmentedControl<bool>>(
      find.byKey(const ValueKey('widget_theme_toggle')),
    );
    expect(darkSysToggle.selected, isTrue);

    tester.platformDispatcher.platformBrightnessTestValue = Brightness.light;
    await tester.pumpWidget(
      _wrap(app, const WidgetGalleryScreen(key: ValueKey('light_sys')),
          dark: true),
    );
    await tester.pumpAndSettle();

    final lightSysToggle = tester.widget<ExpressiveSegmentedControl<bool>>(
      find.byKey(const ValueKey('widget_theme_toggle')),
    );
    expect(lightSysToggle.selected, isFalse);
  });

  test('Assignment isDraft and isSubmitted classify drafts vs submitted', () {
    const draftEn = Assignment(
      id: '1::D1',
      courseId: '1',
      courseName: 'CS',
      name: 'Draft EN',
      due: '2026-11-25',
      status: 'Draft (not submitted)',
    );
    const draftRu = Assignment(
      id: '1::D2',
      courseId: '1',
      courseName: 'CS',
      name: 'Draft RU',
      due: '2026-11-25',
      status: 'Черновик (не отправлен)',
    );
    const submitted = Assignment(
      id: '1::S1',
      courseId: '1',
      courseName: 'CS',
      name: 'Submitted',
      due: '2026-11-25',
      status: 'Submitted for grading',
    );
    const pending = Assignment(
      id: '1::P1',
      courseId: '1',
      courseName: 'CS',
      name: 'Pending',
      due: '2026-11-25',
      status: 'No submission',
    );
    const graded = Assignment(
      id: '1::G1',
      courseId: '1',
      courseName: 'CS',
      name: 'Graded',
      due: '2026-11-25',
      status: 'Graded',
      grade: '95',
      gradeMax: '100',
    );

    expect(draftEn.isDraft, isTrue);
    expect(draftEn.isSubmitted, isFalse);
    expect(draftRu.isDraft, isTrue);
    expect(draftRu.isSubmitted, isFalse);
    expect(submitted.isDraft, isFalse);
    expect(submitted.isSubmitted, isTrue);
    expect(pending.isDraft, isFalse);
    expect(pending.isSubmitted, isFalse);
    expect(graded.isSubmitted, isTrue);
  });

  test('EclassService.parseUploadResponse decodes text/plain JSON & errors',
      () {
    expect(
      EclassService.parseUploadResponse(
        '[{"itemid":123456,"filename":"hw.pdf"}]',
      ),
      123456,
    );
    expect(
      EclassService.parseUploadResponse([
        {'itemid': 987654},
      ]),
      987654,
    );
    expect(
      () => EclassService.parseUploadResponse('[{"error":"File too large"}]'),
      throwsA(
        isA<EclassException>().having(
          (e) => e.message,
          'message',
          contains('File too large'),
        ),
      ),
    );
    expect(
      () => EclassService.parseUploadResponse(
        '{"error":"Invalid token","errorcode":"invalidtoken"}',
      ),
      throwsA(
        isA<EclassException>().having(
          (e) => e.message,
          'message',
          contains('Invalid token'),
        ),
      ),
    );
    expect(
      () => EclassService.parseUploadResponse('[]'),
      throwsA(isA<EclassException>()),
    );
  });

  test('TimetableService.findNextLesson picks remaining Mon class at 10:20',
      () {
    const lessons = [
      ScheduleEntry(
        cardId: 'c1',
        lessonId: 'l1',
        days: ['Mon'],
        periodStart: '09:30',
        periodEnd: '11:00',
        subject: 'Linear Algebra',
        teachers: ['Askarova Ayjamal'],
        classes: ['CSE25-1'],
        classrooms: ['A203'],
      ),
      ScheduleEntry(
        cardId: 'c2',
        lessonId: 'l2',
        days: ['Mon'],
        periodStart: '11:30',
        periodEnd: '13:00',
        subject: 'Application Programming in Java',
        teachers: ['Tarawade Abhijit'],
        classes: ['CSE25-1'],
        classrooms: ['A606'],
      ),
      ScheduleEntry(
        cardId: 'c3',
        lessonId: 'l3',
        days: ['Mon'],
        periodStart: '13:30',
        periodEnd: '15:00',
        subject: 'Application Programming in Java',
        teachers: ['Tarawade Abhijit'],
        classes: ['CSE25-1'],
        classrooms: ['B102 PC Lab'],
      ),
      ScheduleEntry(
        cardId: 'c4',
        lessonId: 'l4',
        days: ['Tue'],
        periodStart: '08:00',
        periodEnd: '09:30',
        subject: 'Engineering Mathematics',
        teachers: ['Ditta Allah'],
        classes: ['CSE25-1'],
        classrooms: ['B210'],
      ),
    ];

    expect(TimetableService.nowTashkent().isUtc, isFalse);

    final next = TimetableService.findNextLesson(
      lessons,
      nowOverride: DateTime(2026, 11, 23, 10, 20),
    );
    expect(next, isNotNull);
    expect(next!.$1.subject, 'Application Programming in Java');
    expect(next.$2, 'Mon');
    expect(next.$3, 70);

    const defaults = AppSettings();
    expect(defaults.bgSyncEnabled, isTrue);
    expect(defaults.notifyAssignments, isTrue);
  });

  testWidgets('PrivacyPolicyScreen renders guarantees without technical jargon',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const PrivacyPolicyScreen()));
    await tester.pumpAndSettle();

    expect(find.text('Zero Developer Access to Your Data'), findsOneWidget);
    expect(find.textContaining('SQLite'), findsNothing);
    expect(find.textContaining('WorkManager'), findsNothing);

    await tester.scrollUntilVisible(
      find.text('eclass.inha.ac.kr'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('eclass.inha.ac.kr'), findsOneWidget);
    expect(find.text('ins.inha.uz'), findsOneWidget);
    expect(find.text('iut.edupage.org'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('privacy_github_btn')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.byKey(const ValueKey('privacy_github_btn')), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('privacy_open_logs_btn')),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('On-Device Logs with Zero Personal Data'), findsOneWidget);
    expect(find.textContaining('enabled by default'), findsOneWidget);
    expect(find.textContaining('SQLite'), findsNothing);
    expect(find.textContaining('WorkManager'), findsNothing);
  });

  testWidgets(
      'DraftsScreen renders eClass drafts, local staged files & filters',
      (tester) async {
    final app = FakeAppState();
    app.allAssignments = [
      ...app.allAssignments,
      const Assignment(
        id: '101::901',
        assignId: 901,
        courseId: '101',
        courseName: 'System Programming',
        name: 'Lab 05 Draft',
        due: '2026-11-28',
        dueTimestamp: 1795860000,
        status: 'Draft (not submitted)',
        submittedFiles: [
          AssignmentFile(
            name: 'lab05_solution.zip',
            link: 'https://eclass.inha.ac.kr/draft_file.zip',
            size: 1024 * 512,
          ),
        ],
      ),
    ];
    app.localDrafts = [
      const LocalDraft(
        id: 1,
        assignmentId: '101::2',
        assignId: 12,
        courseId: '101',
        courseName: 'Data Structures & Algorithms',
        assignmentName: 'Local Project Archive',
        due: '2026-11-30',
        dueTimestamp: 1796030000,
        filePath: '/tmp/bench.tar.gz',
        fileName: 'bench.tar.gz',
        fileSize: 2048 * 1024,
        updatedAt: 1795400000,
      ),
    ];

    await tester.pumpWidget(_wrap(app, const DraftsScreen()));
    await tester.pumpAndSettle();

    await tester.scrollUntilVisible(
      find.text('Lab 05 Draft'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Lab 05 Draft'), findsOneWidget);
    expect(find.text('lab05_solution.zip'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.text('Local Project Archive'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Local Project Archive'), findsOneWidget);
    expect(find.text('bench.tar.gz'), findsOneWidget);

    await tester.scrollUntilVisible(
      find.byKey(const ValueKey('drafts_filter_eclass')),
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.tap(find.byKey(const ValueKey('drafts_filter_eclass')));
    await tester.pumpAndSettle();
    expect(find.text('Lab 05 Draft'), findsOneWidget);
    expect(find.text('Local Project Archive'), findsNothing);

    await tester.tap(find.byKey(const ValueKey('drafts_filter_local')));
    await tester.pumpAndSettle();
    expect(find.text('Lab 05 Draft'), findsNothing);
    await tester.scrollUntilVisible(
      find.text('Local Project Archive'),
      250,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('Local Project Archive'), findsOneWidget);
  });

  test('AppLogger sanitizes secrets/PII & EclassService validates avatar URLs',
      () async {
    AppLogger.instance.persistToDisk = false;
    await AppLogger.instance.clear();
    AppLogger.instance.enabled = false;

    final cleaned = AppLogger.sanitize(
      'Login U2210001 password=MySecret123 wstoken=abcdef0123456789abcdef0123456789 sesskey=abc123XYZ draftitemid=98765 Cookie: MoodleSession=sess12345',
    );
    expect(cleaned, isNot(contains('MySecret123')));
    expect(cleaned, isNot(contains('U2210001')));
    expect(cleaned, isNot(contains('abcdef0123456789abcdef0123456789')));
    expect(cleaned, isNot(contains('abc123XYZ')));
    expect(cleaned, isNot(contains('98765')));
    expect(cleaned, isNot(contains('sess12345')));
    expect(cleaned, contains('U*******'));
    expect(cleaned, contains('***'));

    AppLogger.instance.info('TEST', 'Should be ignored while opt-in is false');
    expect(AppLogger.instance.entries, isEmpty);

    await AppLogger.instance.recordCrash(
      StateError('Crash for U2210001 token=secret999'),
      StackTrace.current,
    );
    expect(AppLogger.instance.hasPendingCrashPrompt, isTrue);
    expect(AppLogger.instance.entries.length, 1);
    expect(
        AppLogger.instance.entries.first.message, isNot(contains('U2210001')));
    expect(
        AppLogger.instance.entries.first.message, isNot(contains('secret999')));

    final issueUri = AppLogger.instance.buildGithubIssueUri(
      repoWebUrl: 'https://github.com/crewles/inha-app',
      appVersion: '1.2.2',
      platformOverride: 'android',
    );
    expect(issueUri.host, 'github.com');
    expect(issueUri.path, '/crewles/inha-app/issues/new');
    expect(issueUri.queryParameters['labels'], 'bug');
    expect(issueUri.queryParameters['title'], startsWith('[Crash]'));
    expect(issueUri.queryParameters['title'], isNot(contains('U2210001')));
    expect(issueUri.queryParameters['body'], isNot(contains('U2210001')));
    expect(issueUri.queryParameters['body'], isNot(contains('secret999')));
    expect(issueUri.toString().length, lessThan(7500));

    expect(
      EclassService.isCustomAvatarUrl(
          'https://eclass.inha.ac.kr/theme/image.php/coursemosv2/core/123/u/f1'),
      isFalse,
    );
    expect(
      EclassService.isCustomAvatarUrl(
          'https://eclass.inha.ac.kr/pluginfile.php/65509/user/icon/coursemosv2/f1?rev=123'),
      isTrue,
    );

    await AppLogger.instance.clear();
    AppLogger.instance.enabled = true;
  });

  testWidgets('LogsScreen & HomeShell insistent crash prompt work cleanly',
      (tester) async {
    AppLogger.instance.persistToDisk = false;
    await AppLogger.instance.clear();
    final app = FakeAppState();
    await AppLogger.instance.recordCrash(Exception('Simulated crash'));

    await tester.pumpWidget(_wrap(app, const HomeShell()));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('crash_prompt_banner')), findsOneWidget);
    expect(find.byKey(const ValueKey('crash_report_github_btn')), findsOneWidget);
    expect(find.byKey(const ValueKey('crash_enable_logs_btn')), findsOneWidget);
    expect(find.byKey(const ValueKey('crash_dismiss_btn')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('crash_dismiss_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('crash_prompt_banner')), findsNothing);
    expect(app.settings.diagnosticsEnabled, isTrue);

    await tester.pumpWidget(_wrap(app, const LogsScreen()));
    await tester.pumpAndSettle();
    final optInSwitch = find.byKey(const ValueKey('logs_opt_in_switch'));
    expect(optInSwitch, findsOneWidget);
    expect(find.byKey(const ValueKey('logs_github_issue_btn')), findsOneWidget);
    expect(find.textContaining('Simulated crash'), findsOneWidget);

    await tester.tap(optInSwitch);
    await tester.pumpAndSettle();
    expect(app.settings.diagnosticsEnabled, isFalse);

    await AppLogger.instance.clear();
  });

  test(
      'EclassService.parsePrivateFilesHtml parses M.form_filemanager.init /user/files.php',
      () {
    const html = '''
      <script>
      M.form_filemanager.init(Y, {
        "itemid": 492817362,
        "client_id": "6512a3b4c5d6e",
        "filepath": "/",
        "list": [
          {
            "filename": ".",
            "fullname": "New folder",
            "filepath": "/New folder/",
            "type": "folder",
            "datemodified": 1760605260,
            "date": "16/10/25, 12:01",
            "children": []
          },
          {
            "filename": "03 -Analyzing Space Complexity(1).pptx",
            "fullname": "03 -Analyzing Space Complexity(1).pptx",
            "filepath": "/",
            "size": 46694,
            "filesize": "45.6KB",
            "datemodified": 1793447040,
            "date": "30/10/26, 16:44",
            "mimetype": "Powerpoint presentation",
            "url": "https://eclass.inha.ac.kr/draftfile.php/65509/user/draft/492817362/03%20-Analyzing%20Space%20Complexity%281%29.pptx?forcedownload=1"
          },
          {
            "filename": "ContactForm.java",
            "fullname": "ContactForm.java",
            "filepath": "/",
            "size": 4710,
            "filesize": "4.6KB",
            "datemodified": 1793608200,
            "date": "02/11/26, 13:30",
            "mimetype": "Text file",
            "url": "https://eclass.inha.ac.kr/draftfile.php/65509/user/draft/492817362/ContactForm.java?forcedownload=1"
          }
        ]
      });
      </script>
    ''';

    final parsed = EclassService.parsePrivateFilesHtml(html);
    expect(parsed.length, 2);
    expect(parsed[0].filename, '03 -Analyzing Space Complexity(1).pptx');
    expect(parsed[0].size, 46694);
    expect(parsed[0].sizeText, '45.6KB');
    expect(parsed[0].modifiedText, '30/10/26, 16:44');
    expect(parsed[1].filename, 'ContactForm.java');
    expect(parsed[1].fileType, 'Text file');
  });

  testWidgets('DraftsScreen displays eClass Private Files & unclipped filters',
      (tester) async {
    final app = FakeAppState();
    app.eclassPrivateFiles = const [
      EclassPrivateFile(
        id: '/ContactForm.java',
        filename: 'ContactForm.java',
        filepath: '/',
        size: 4710,
        sizeText: '4.6KB',
        modifiedAt: 1793608200,
        modifiedText: '02/11/26, 13:30',
        downloadUrl: 'https://eclass.inha.ac.kr/draftfile.php/1/ContactForm.java',
        fileType: 'Text file',
      ),
    ];

    await tester.pumpWidget(_wrap(app, const DraftsScreen()));
    await tester.pumpAndSettle();

    expect(find.text('All Drafts (1)'), findsOneWidget);
    expect(find.text('eClass (1)'), findsOneWidget);
    expect(find.text('On Phone (0)'), findsOneWidget);
    expect(find.text('ECLASS SAVED FILES (1)'), findsOneWidget);
    expect(find.text('ContactForm.java'), findsOneWidget);
    expect(find.text('Attach to Assignment'), findsOneWidget);
  });

  test('TimetableService.detectStudentGroup infers exact group from hints & courses',
      () {
    const entries = [
      ScheduleEntry(
        cardId: 'c1',
        lessonId: 'l1',
        days: ['Mon'],
        periodStart: '11:30',
        periodEnd: '13:00',
        subject: 'Application Programming in Java',
        teachers: ['Tarawade Abhijit'],
        classes: ['CSE25-1', 'CSE25-2', 'CSE25-3'],
        classrooms: ['A606'],
      ),
      ScheduleEntry(
        cardId: 'c2',
        lessonId: 'l2',
        days: ['Tue'],
        periodStart: '09:30',
        periodEnd: '11:00',
        subject: 'Academic English 3',
        teachers: ['Khidayatova Gulkhumor'],
        classes: ['CSE25-1', 'CSE25-2', 'CSE25-3'],
        classrooms: ['B204'],
      ),
      ScheduleEntry(
        cardId: 'c3',
        lessonId: 'l3',
        days: ['Mon'],
        periodStart: '09:30',
        periodEnd: '11:00',
        subject: 'Application Programming in Java',
        teachers: ['Dragunov Andrei'],
        classes: ['CSE25-4', 'CSE25-10'],
        classrooms: ['A402'],
      ),
      ScheduleEntry(
        cardId: 'c4',
        lessonId: 'l4',
        days: ['Wed'],
        periodStart: '09:30',
        periodEnd: '11:00',
        subject: 'Signals and Systems',
        teachers: ['Lee Joon'],
        classes: ['ICE25-1'],
        classrooms: ['B101'],
      ),
      ScheduleEntry(
        cardId: 'c5',
        lessonId: 'l5',
        days: ['Thu'],
        periodStart: '09:30',
        periodEnd: '11:00',
        subject: 'Operating Systems',
        teachers: ['Alimov Bekzod'],
        classes: ['CSE24-1'],
        classrooms: ['A304'],
      ),
    ];

    // 1. Direct hint exact & boundary check (CSE25-10 must not match CSE25-1).
    expect(
      TimetableService.detectStudentGroup(
        entries: entries,
        eclassHints: const ['Group: CSE 25-01'],
      ),
      'CSE25-1',
    );
    expect(
      TimetableService.detectStudentGroup(
        entries: entries,
        eclassHints: const ['CSE25-10'],
      ),
      'CSE25-10',
    );

    // 2. Multi-signal inference for CSE25-1 using cohort + courses + profs + section.
    const courses = [
      Course(
        id: '10',
        name: 'Application Programming in Java',
        isCurrent: true,
        professor: 'Abhijit Tarawade',
      ),
      Course(
        id: '11',
        name: 'Academic English 3',
        isCurrent: true,
        professor: 'Gulkhumor Khidayatova',
      ),
    ];
    expect(
      TimetableService.detectStudentGroup(
        entries: entries,
        studentId: 'U2510042',
        insDepartment: 'SOCIE',
        courses: courses,
        eclassHints: const [
          'Application Programming in Java [CSE2112-001]',
          'Academic English 3 (001)',
        ],
      ),
      'CSE25-1',
    );

    // Same professors with section (002) selects CSE25-2.
    expect(
      TimetableService.detectStudentGroup(
        entries: entries,
        studentId: 'U2510042',
        insDepartment: 'SOCIE',
        courses: courses,
        eclassHints: const ['Application Programming in Java [CSE2112-002]'],
      ),
      'CSE25-2',
    );

    // Different professor Dragunov Andrei + section (004) selects CSE25-4.
    expect(
      TimetableService.detectStudentGroup(
        entries: entries,
        studentId: 'U2510042',
        insDepartment: 'SOCIE',
        courses: const [
          Course(
            id: '10',
            name: 'Application Programming in Java',
            isCurrent: true,
            professor: 'Andrei Dragunov',
          ),
        ],
        eclassHints: const ['[CSE2112-004]'],
      ),
      'CSE25-4',
    );

    // Cohort ID alone with no other signals does not blindly guess.
    expect(
      TimetableService.detectStudentGroup(
        entries: entries,
        studentId: 'U2510042',
      ),
      isNull,
    );
  });

  testWidgets(
      'TimetableScreen shows auto-detected group confirmation banner & Yes/No actions',
      (tester) async {
    final app = FakeAppState();
    app.settings = app.settings.copyWith(timetableGroupAutoDetected: true);

    await tester.pumpWidget(_wrap(app, const TimetableScreen()));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('auto_group_confirm_banner')),
        findsOneWidget);
    expect(find.text('Group SOCIE 22-01 selected automatically'), findsOneWidget);
    expect(find.text('Is this your group?'), findsOneWidget);

    // Tapping No opens the group picker modal sheet.
    await tester.tap(find.byKey(const ValueKey('auto_group_no_btn')));
    await tester.pumpAndSettle();
    expect(find.text('Search group...'), findsOneWidget);

    Navigator.of(tester.element(find.text('Search group...'))).pop();
    await tester.pumpAndSettle();

    // Tapping Yes confirms and dismisses the banner.
    await tester.tap(find.byKey(const ValueKey('auto_group_yes_btn')));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('auto_group_confirm_banner')), findsNothing);
    expect(app.settings.timetableGroupAutoDetected, isFalse);
  });

  testWidgets('SettingsScreen opens custom avatar picker & reset sheet',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const SettingsScreen()));
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('profile_avatar_tap')), findsOneWidget);
    await tester.tap(find.byKey(const ValueKey('profile_avatar_tap')));
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey('avatar_choose_gallery_btn')), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar_upload_eclass_switch')),
        findsOneWidget);
    final switchWidget = tester.widget<SwitchListTile>(
        find.byKey(const ValueKey('avatar_upload_eclass_switch')));
    expect(switchWidget.value, isFalse);
    expect(find.byKey(const ValueKey('avatar_reset_btn')), findsNothing);

    Navigator.of(
            tester.element(find.byKey(const ValueKey('avatar_choose_gallery_btn'))))
        .pop();
    await tester.pumpAndSettle();

    app.hasCustomAvatar = true;
    await tester.tap(find.byKey(const ValueKey('profile_avatar_tap')));
    await tester.pumpAndSettle();

    expect(
        find.byKey(const ValueKey('avatar_choose_gallery_btn')), findsOneWidget);
    expect(find.byKey(const ValueKey('avatar_reset_btn')), findsOneWidget);

    await tester.tap(find.byKey(const ValueKey('avatar_reset_btn')));
    await tester.pumpAndSettle();
    expect(app.hasCustomAvatar, isFalse);
  });

  test('EclassService.parseProfileEditFormFields preserves values without deletepicture', () {
    const html = '''
      <form action="https://eclass.inha.ac.kr/user/user_edit.php" class="mform">
        <input type="hidden" name="id" value="3926" />
        <input type="hidden" name="sesskey" value="abc123" />
        <input type="text" name="firstname" value="ARTEM" />
        <input type="email" name="email" value="a@inha.uz" />
        <select name="lang">
          <option value="ko">Korean</option>
          <option value="en" selected="selected">English</option>
        </select>
        <input type="checkbox" name="deletepicture" value="1" />
        <input type="hidden" name="imagefile" value="99564040" />
        <input type="submit" name="submitbutton" value="Update profile" />
      </form>
    ''';

    final fields = EclassService.parseProfileEditFormFields(html);
    expect(fields['id'], '3926');
    expect(fields['sesskey'], 'abc123');
    expect(fields['firstname'], 'ARTEM');
    expect(fields['email'], 'a@inha.uz');
    expect(fields['lang'], 'en');
    expect(fields.containsKey('deletepicture'), isFalse);
    expect(fields.containsKey('submitbutton'), isFalse);
  });

  test('AppLogger.sanitize masks API keys and Bearer tokens', () {
    final sanitized = AppLogger.sanitize(
      'Authorization: Bearer my.secret.jwt.token '
      'Bearer standalone.jwt.token '
      'api_key=abc123456 '
      'x-goog-api-key=AIzaSyDummyKey1234567890 '
      'openai=sk-proj-secretKey987654321 '
      'groq=gsk_secretGroqKey987654321 '
      'gemini=AIzaSyAnotherFakeKey987654',
    );
    expect(sanitized, isNot(contains('my.secret.jwt.token')));
    expect(sanitized, isNot(contains('standalone.jwt.token')));
    expect(sanitized, isNot(contains('abc123456')));
    expect(sanitized, isNot(contains('AIzaSyDummyKey1234567890')));
    expect(sanitized, isNot(contains('sk-proj-secretKey987654321')));
    expect(sanitized, isNot(contains('gsk_secretGroqKey987654321')));
    expect(sanitized, isNot(contains('AIzaSyAnotherFakeKey987654')));
    expect(sanitized, contains('Bearer ***'));
  });

  test('AiReviewService.parseReviewResponse parses fenced JSON and falls back cleanly',
      () {
    const fenced = '''
Here is your review:
```json
{
  "summary": "Mostly complete, one edge case missing.",
  "estimated_score": "18/20",
  "checklist": [
    {"requirement": "Left rotation", "status": "met", "note": "Implemented properly"},
    {"requirement": "Empty tree guard", "status": "missing", "note": "No null root check"}
  ],
  "issues": ["Possible null dereference when root is null"],
  "suggestions": ["Add an early return for root == nullptr"]
}
```
''';
    final parsed = AiReviewService.parseReviewResponse(
      fenced,
      assignmentId: '101::1',
      mode: AiCheckMode.requirements,
      provider: 'gemini',
      model: 'gemini-2.5-flash',
    );
    expect(parsed.hasStructuredContent, isTrue);
    expect(parsed.summary, 'Mostly complete, one edge case missing.');
    expect(parsed.estimatedScore, '18/20');
    expect(parsed.checklist.length, 2);
    expect(parsed.checklist.first.status, 'met');
    expect(parsed.checklist.last.status, 'missing');
    expect(parsed.issues, ['Possible null dereference when root is null']);
    expect(parsed.suggestions, ['Add an early return for root == nullptr']);

    final fallback = AiReviewService.parseReviewResponse(
      'Plain markdown response without JSON.',
      assignmentId: '101::1',
      mode: AiCheckMode.bugsAndEdgeCases,
      provider: 'openai',
      model: 'gpt-4o-mini',
    );
    expect(fallback.hasStructuredContent, isFalse);
    expect(fallback.rawMarkdown, 'Plain markdown response without JSON.');
  });

  test('AiReviewService.reviewHomework sends proper Gemini and OpenAI-compatible headers',
      () async {
    RequestOptions? capturedGemini;
    final geminiDio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) async {
        capturedGemini = options;
        final payload = jsonEncode({
          'candidates': [
            {
              'content': {
                'parts': [
                  {
                    'text': jsonEncode({
                      'summary': 'Looks solid',
                      'estimated_score': '19/20',
                      'checklist': [
                        {
                          'requirement': 'Complexity',
                          'status': 'met',
                          'note': 'O(log n)'
                        }
                      ],
                      'issues': <String>[],
                      'suggestions': <String>[],
                    }),
                  }
                ],
              },
            }
          ],
        });
        return ResponseBody.fromString(
          payload,
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

    final geminiService = AiReviewService(dio: geminiDio);
    final assignment = FakeAppState().allAssignments.first;
    final geminiRes = await geminiService.reviewHomework(
      settings: const AppSettings(
        language: 'en',
        aiProvider: 'gemini',
        aiApiKey: 'AIzaTestSecretKey123456',
        aiModel: 'gemini-2.5-flash',
      ),
      assignment: assignment,
      mode: AiCheckMode.requirements,
      attachments: const [],
      pastedSolution: 'void rotateLeft() {}',
    );
    expect(capturedGemini, isNotNull);
    expect(capturedGemini!.uri.queryParameters.containsKey('key'), isFalse);
    expect(
      capturedGemini!.headers['x-goog-api-key'],
      'AIzaTestSecretKey123456',
    );
    final genCfg = (capturedGemini!.data as Map)['generationConfig']
        as Map<String, dynamic>;
    expect(genCfg['responseMimeType'], 'application/json');
    expect(genCfg['maxOutputTokens'], 8192);
    expect(geminiRes.summary, 'Looks solid');

    RequestOptions? capturedOpenAi;
    final openaiDio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) async {
        capturedOpenAi = options;
        final payload = jsonEncode({
          'choices': [
            {
              'message': {
                'content': jsonEncode({
                  'summary': 'Checked via OpenAI-compatible',
                  'estimated_score': '17/20',
                  'checklist': [],
                  'issues': ['Missing test'],
                  'suggestions': ['Add unit test'],
                }),
              },
            }
          ],
        });
        return ResponseBody.fromString(
          payload,
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

    final openaiService = AiReviewService(dio: openaiDio);
    final openaiRes = await openaiService.reviewHomework(
      settings: const AppSettings(
        language: 'en',
        aiProvider: 'openrouter',
        aiApiKey: 'sk-or-test-key-123456',
        aiModel: 'google/gemini-2.0-flash-exp:free',
      ),
      assignment: assignment,
      mode: AiCheckMode.strictGrader,
      attachments: const [],
      pastedSolution: 'int main() { return 0; }',
    );
    expect(capturedOpenAi, isNotNull);
    expect(
      capturedOpenAi!.uri.toString(),
      'https://openrouter.ai/api/v1/chat/completions',
    );
    expect(
      capturedOpenAi!.headers['Authorization'],
      'Bearer sk-or-test-key-123456',
    );
    expect(openaiRes.issues, ['Missing test']);
  });

  test('AiReviewService.parseReviewResponse recovers truncated JSON and edge cases',
      () {
    const truncatedGlm = '''
{
  "summary": "Сервер функционально готов: многопоточная архитектура на Runnable.",
  "estimated_score": "9/10",
  "checklist": [
    {"requirement": "Прослушивание порта", "status": "met", "note": "Порт 5000"},
    {"requirement": "Компиляция без изменений", "status": "partial", "note": "Объявление package U2510049 требует, чтобы файл лежал в папке с тем же имен''';

    final glmParsed = AiReviewService.parseReviewResponse(
      truncatedGlm,
      assignmentId: '101::13',
      mode: AiCheckMode.requirements,
      provider: 'openrouter',
      model: 'z-ai/glm-5.3',
    );
    expect(glmParsed.hasStructuredContent, isTrue);
    expect(glmParsed.isTruncated, isTrue);
    expect(
      glmParsed.summary,
      'Сервер функционально готов: многопоточная архитектура на Runnable.',
    );
    expect(glmParsed.estimatedScore, '9/10');
    expect(glmParsed.checklist.length, 2);
    expect(glmParsed.checklist.first.status, 'met');
    expect(glmParsed.checklist.last.status, 'partial');
    expect(glmParsed.checklist.last.note, contains('Объявление package U2510049'));

    const afterComma = '{"summary": "Good", "checklist": [{"requirement": "R1", "status": "met"},';
    final commaParsed = AiReviewService.parseReviewResponse(
      afterComma,
      assignmentId: '1',
      mode: AiCheckMode.requirements,
      provider: 'openrouter',
      model: 'm',
    );
    expect(commaParsed.hasStructuredContent, isTrue);
    expect(commaParsed.isTruncated, isTrue);
    expect(commaParsed.checklist.length, 1);

    const afterColon = '{"summary": "Good", "issues":';
    final colonParsed = AiReviewService.parseReviewResponse(
      afterColon,
      assignmentId: '1',
      mode: AiCheckMode.requirements,
      provider: 'openrouter',
      model: 'm',
    );
    expect(colonParsed.hasStructuredContent, isTrue);
    expect(colonParsed.isTruncated, isTrue);
    expect(colonParsed.summary, 'Good');

    const midKey = '{"summary": "Good", "iss';
    final midKeyParsed = AiReviewService.parseReviewResponse(
      midKey,
      assignmentId: '1',
      mode: AiCheckMode.requirements,
      provider: 'openrouter',
      model: 'm',
    );
    expect(midKeyParsed.hasStructuredContent, isTrue);
    expect(midKeyParsed.summary, 'Good');

    const midLiteral = '{"summary": "Good", "estimated_score": nul';
    final midLiteralParsed = AiReviewService.parseReviewResponse(
      midLiteral,
      assignmentId: '1',
      mode: AiCheckMode.requirements,
      provider: 'openrouter',
      model: 'm',
    );
    expect(midLiteralParsed.hasStructuredContent, isTrue);
    expect(midLiteralParsed.summary, 'Good');

    const trailingEscape = '{"summary": "Path C:\\\\u04';
    final trailingEscapeParsed = AiReviewService.parseReviewResponse(
      trailingEscape,
      assignmentId: '1',
      mode: AiCheckMode.requirements,
      provider: 'openrouter',
      model: 'm',
    );
    expect(trailingEscapeParsed.hasStructuredContent, isTrue);
    expect(trailingEscapeParsed.summary, r'Path C:\u04');

    const incompleteUnicode = r'{"summary": "Text \u04';
    final incompleteUnicodeParsed = AiReviewService.parseReviewResponse(
      incompleteUnicode,
      assignmentId: '1',
      mode: AiCheckMode.requirements,
      provider: 'openrouter',
      model: 'm',
    );
    expect(incompleteUnicodeParsed.hasStructuredContent, isTrue);
    expect(incompleteUnicodeParsed.summary, 'Text');

    const unclosedFence = '```json\n{"summary": "Inside unclosed fence"';
    final unclosedFenceParsed = AiReviewService.parseReviewResponse(
      unclosedFence,
      assignmentId: '1',
      mode: AiCheckMode.requirements,
      provider: 'openrouter',
      model: 'm',
    );
    expect(unclosedFenceParsed.hasStructuredContent, isTrue);
    expect(unclosedFenceParsed.isTruncated, isTrue);
    expect(unclosedFenceParsed.summary, 'Inside unclosed fence');

    const trailingBraces = '{"summary": "Complete JSON", "estimated_score": "10/10"} Extra {braces} here';
    final trailingBracesParsed = AiReviewService.parseReviewResponse(
      trailingBraces,
      assignmentId: '1',
      mode: AiCheckMode.requirements,
      provider: 'openrouter',
      model: 'm',
    );
    expect(trailingBracesParsed.hasStructuredContent, isTrue);
    expect(trailingBracesParsed.isTruncated, isFalse);
    expect(trailingBracesParsed.summary, 'Complete JSON');
    expect(trailingBracesParsed.estimatedScore, '10/10');
  });

  test('AiReviewService OpenRouter sends 16384 tokens, handles length finish_reason, fallback, and rehydration',
      () async {
    final sentTokens = <int>[];
    final dioLength = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) async {
        sentTokens.add((options.data as Map)['max_tokens'] as int);
        return ResponseBody.fromString(
          jsonEncode({
            'choices': [
              {
                'finish_reason': 'length',
                'message': {
                  'content': '{"summary": "Partial summary", "checklist": [{"requirement": "R1", "status": "met"}]',
                },
              }
            ],
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

    final service = AiReviewService(dio: dioLength);
    final assignment = FakeAppState().allAssignments.first;
    final res = await service.reviewHomework(
      settings: const AppSettings(
        language: 'ru',
        aiProvider: 'openrouter',
        aiApiKey: 'sk-or-test-key',
        aiModel: 'z-ai/glm-5.3',
      ),
      assignment: assignment,
      mode: AiCheckMode.requirements,
      attachments: const [],
    );
    expect(sentTokens, [16384]);
    expect(res.isTruncated, isTrue);
    expect(res.summary, 'Partial summary');
    expect(res.checklist.length, 1);

    final fallbackTokens = <int>[];
    final dioFallback = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) async {
        final mt = (options.data as Map)['max_tokens'] as int;
        fallbackTokens.add(mt);
        if (mt > 4096) {
          return ResponseBody.fromString(
            jsonEncode({
              'error': {'message': 'max_tokens exceeds model limit of 4096'}
            }),
            400,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        return ResponseBody.fromString(
          jsonEncode({
            'choices': [
              {
                'finish_reason': 'stop',
                'message': {
                  'content': jsonEncode({'summary': 'Fallback succeeded'}),
                },
              }
            ],
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

    final fallbackRes = await AiReviewService(dio: dioFallback).reviewHomework(
      settings: const AppSettings(
        language: 'en',
        aiProvider: 'openrouter',
        aiApiKey: 'sk-or-test-key',
        aiModel: 'some/capped-model',
      ),
      assignment: assignment,
      mode: AiCheckMode.requirements,
      attachments: const [],
    );
    expect(fallbackTokens, [16384, 4096]);
    expect(fallbackRes.summary, 'Fallback succeeded');
    expect(fallbackRes.isTruncated, isFalse);

    final dioTruncatedEmpty = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) async {
        return ResponseBody.fromString(
          jsonEncode({
            'choices': [
              {
                'finish_reason': 'length',
                'message': {'content': ''},
              }
            ],
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

    await expectLater(
      AiReviewService(dio: dioTruncatedEmpty).reviewHomework(
        settings: const AppSettings(
          language: 'en',
          aiProvider: 'openrouter',
          aiApiKey: 'sk-or-test-key',
          aiModel: 'z-ai/glm-5.3',
        ),
        assignment: assignment,
        mode: AiCheckMode.requirements,
        attachments: const [],
      ),
      throwsA(
        isA<AiServiceException>().having(
          (e) => e.code,
          'code',
          'truncated_empty',
        ),
      ),
    );

    const legacyCached = AiReviewResult(
      assignmentId: '101::13',
      mode: AiCheckMode.requirements,
      provider: 'openrouter',
      model: 'z-ai/glm-5.3',
      rawMarkdown: '{"summary": "Legacy cached", "estimated_score": "9/10", "checklist": [{"requirement": "Port 5000", "status": "met"}',
      createdAt: 1700000123,
    );
    final rehydrated = AiReviewService.rehydrateCachedReview(legacyCached);
    expect(rehydrated.hasStructuredContent, isTrue);
    expect(rehydrated.isTruncated, isTrue);
    expect(rehydrated.summary, 'Legacy cached');
    expect(rehydrated.estimatedScore, '9/10');
    expect(rehydrated.createdAt, 1700000123);
  });

  testWidgets('SettingsScreen renders AI BYOK tile and opens AiConfigSheet',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const SettingsScreen()));
    await tester.pumpAndSettle();

    final tile = find.byKey(const ValueKey('settings_ai_config_tile'));
    await tester.scrollUntilVisible(
      tile,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    expect(tile, findsOneWidget);
    expect(find.text('Not configured'), findsOneWidget);

    await tester.tap(tile);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ai_config_sheet')), findsOneWidget);
    expect(find.byKey(const ValueKey('ai_api_key_field')), findsOneWidget);
    expect(find.byKey(const ValueKey('ai_model_field')), findsOneWidget);

    await tester.enterText(
      find.byKey(const ValueKey('ai_api_key_field')),
      'AIzaWidgetTestKey123456',
    );
    final saveBtn = find.byKey(const ValueKey('ai_save_btn'));
    await tester.ensureVisible(saveBtn);
    await tester.pumpAndSettle();
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(app.settings.isAiConfigured, isTrue);
    expect(app.settings.aiApiKey, 'AIzaWidgetTestKey123456');
    expect(find.text('Configured'), findsOneWidget);
  });

  testWidgets(
      'AssignmentDetailScreen renders AI Homework Check card and opens AiReviewSheet',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(
      _wrap(app, AssignmentDetailScreen(assignment: app.allAssignments.first)),
    );
    await tester.pumpAndSettle();

    final checkBtn = find.byKey(const ValueKey('ad_ai_check_btn'));
    await tester.scrollUntilVisible(
      checkBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(checkBtn);
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('ad_ai_check_card')), findsOneWidget);

    await tester.tap(checkBtn);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ai_review_sheet')), findsOneWidget);
    expect(
      find.byKey(const ValueKey('ai_review_open_config_btn')),
      findsOneWidget,
    );
  });

  testWidgets(
      'AiReviewSheet rehydrates cached truncated JSON and shows truncation banner',
      (tester) async {
    final app = FakeAppState();
    app.settings = app.settings.copyWith(
      aiProvider: 'openrouter',
      aiApiKey: 'sk-or-test-key',
      aiModel: 'z-ai/glm-5.3',
    );
    final assignment = app.allAssignments.first;
    app.aiReviewsByAssignment[assignment.id] = const AiReviewResult(
      assignmentId: '101::1',
      mode: AiCheckMode.requirements,
      provider: 'openrouter',
      model: 'z-ai/glm-5.3',
      rawMarkdown:
          '{"summary": "Rehydrated summary", "estimated_score": "9/10", "checklist": [{"requirement": "Port 5000", "status": "met", "note": "Cut off',
      createdAt: 1700000000,
    );

    await tester.pumpWidget(
      _wrap(app, AssignmentDetailScreen(assignment: assignment)),
    );
    await tester.pumpAndSettle();

    final checkBtn = find.byKey(const ValueKey('ad_ai_check_btn'));
    await tester.scrollUntilVisible(
      checkBtn,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(checkBtn);
    await tester.pumpAndSettle();
    await tester.tap(checkBtn);
    await tester.pumpAndSettle();

    expect(find.byKey(const ValueKey('ai_review_sheet')), findsOneWidget);
    final sheetScrollable = find.descendant(
      of: find.byKey(const ValueKey('ai_review_sheet')),
      matching: find.byType(Scrollable),
    );
    final banner = find.byKey(const ValueKey('ai_review_truncated_banner'));
    await tester.scrollUntilVisible(
      banner,
      200,
      scrollable: sheetScrollable.first,
    );
    expect(banner, findsOneWidget);
    expect(find.text('Rehydrated summary'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Port 5000'),
      200,
      scrollable: sheetScrollable.first,
    );
    expect(find.text('Port 5000'), findsOneWidget);
    expect(find.textContaining('"summary"'), findsNothing);
  });

  test('AiAttachment.fromFile extracts text from docx and zip archives',
      () async {
    Uint8List buildTestZip(Map<String, List<int>> files) {
      final out = BytesBuilder();
      final cd = BytesBuilder();
      int entryCount = 0;

      void writeU16(BytesBuilder b, int v) =>
          b.add([v & 0xff, (v >> 8) & 0xff]);
      void writeU32(BytesBuilder b, int v) => b.add([
            v & 0xff,
            (v >> 8) & 0xff,
            (v >> 16) & 0xff,
            (v >> 24) & 0xff,
          ]);

      for (final e in files.entries) {
        final nameBytes = utf8.encode(e.key);
        final raw = e.value;
        final compressed = ZLibEncoder(raw: true).convert(raw);
        final localOffset = out.length;

        writeU32(out, 0x04034b50);
        writeU16(out, 20);
        writeU16(out, 0);
        writeU16(out, 8);
        writeU16(out, 0);
        writeU16(out, 0);
        writeU32(out, 0);
        writeU32(out, compressed.length);
        writeU32(out, raw.length);
        writeU16(out, nameBytes.length);
        writeU16(out, 0);
        out.add(nameBytes);
        out.add(compressed);

        writeU32(cd, 0x02014b50);
        writeU16(cd, 20);
        writeU16(cd, 20);
        writeU16(cd, 0);
        writeU16(cd, 8);
        writeU16(cd, 0);
        writeU16(cd, 0);
        writeU32(cd, 0);
        writeU32(cd, compressed.length);
        writeU32(cd, raw.length);
        writeU16(cd, nameBytes.length);
        writeU16(cd, 0);
        writeU16(cd, 0);
        writeU16(cd, 0);
        writeU16(cd, 0);
        writeU32(cd, 0);
        writeU32(cd, localOffset);
        cd.add(nameBytes);
        entryCount++;
      }

      final cdOffset = out.length;
      final cdBytes = cd.toBytes();
      out.add(cdBytes);
      writeU32(out, 0x06054b50);
      writeU16(out, 0);
      writeU16(out, 0);
      writeU16(out, entryCount);
      writeU16(out, entryCount);
      writeU32(out, cdBytes.length);
      writeU32(out, cdOffset);
      writeU16(out, 0);
      return out.toBytes();
    }

    final tmpDir = await Directory.systemTemp.createTemp('inhahub_zip_test_');
    try {
      const docXml = '''
<?xml version="1.0" encoding="UTF-8" standalone="yes"?>
<w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">
  <w:body>
    <w:p><w:r><w:t>Lab 11: JDBC CRUD</w:t></w:r></w:p>
    <w:p><w:r><w:t>Use try-with-resources</w:t></w:r></w:p>
  </w:body>
</w:document>
''';
      final docxFile = File('${tmpDir.path}/11Lab_APJ_fall2026.docx');
      await docxFile.writeAsBytes(
        buildTestZip({'word/document.xml': utf8.encode(docXml.trim())}),
      );
      final docxAtt = await AiAttachment.fromFile(
        docxFile.path,
        role: 'spec',
        supportsPdf: false,
      );
      expect(docxAtt.isIncluded, isTrue);
      expect(docxAtt.skippedReason, isNull);
      expect(docxAtt.textContent, contains('Lab 11: JDBC CRUD'));
      expect(docxAtt.textContent, contains('Use try-with-resources'));

      final zipFile = File('${tmpDir.path}/solution.zip');
      await zipFile.writeAsBytes(
        buildTestZip({
          'src/Main.java': utf8.encode('public class Main { }'),
          'build/Main.class': [0xca, 0xfe, 0xba, 0xbe],
        }),
      );
      final zipAtt = await AiAttachment.fromFile(
        zipFile.path,
        role: 'submission',
        supportsPdf: false,
      );
      expect(zipAtt.isIncluded, isTrue);
      expect(zipAtt.textContent, contains('src/Main.java'));
      expect(zipAtt.textContent, contains('public class Main { }'));
      expect(zipAtt.textContent, isNot(contains('Main.class')));

      final pdfFile = File('${tmpDir.path}/HW_9.pdf');
      await pdfFile.writeAsBytes(utf8.encode('%PDF-1.4 fake'));
      final pdfBlocked = await AiAttachment.fromFile(
        pdfFile.path,
        role: 'submission',
        supportsPdf: false,
      );
      expect(pdfBlocked.isIncluded, isFalse);
      expect(pdfBlocked.skippedReason, 'pdf_unsupported');
      expect(pdfBlocked.isUnsupportedMedia, isTrue);

      final pdfAllowed = await AiAttachment.fromFile(
        pdfFile.path,
        role: 'submission',
        supportsPdf: true,
      );
      expect(pdfAllowed.isIncluded, isTrue);
      expect(pdfAllowed.mimeType, 'application/pdf');

      final imgFile = File('${tmpDir.path}/photo.png');
      await imgFile.writeAsBytes([0x89, 0x50, 0x4e, 0x47]);
      final imgBlocked = await AiAttachment.fromFile(
        imgFile.path,
        role: 'submission',
        supportsPdf: false,
        supportsImages: false,
      );
      expect(imgBlocked.isIncluded, isFalse);
      expect(imgBlocked.skippedReason, 'image_unsupported');
      expect(imgBlocked.isUnsupportedMedia, isTrue);
    } finally {
      if (await tmpDir.exists()) {
        await tmpDir.delete(recursive: true);
      }
    }
  });

  test(
      'AiReviewService capabilitiesFor and OpenAI-compatible PDF payload work',
      () async {
    expect(
      AiReviewService.capabilitiesFor(const AppSettings(aiProvider: 'openai')),
      (supportsImages: true, supportsPdf: true),
    );
    expect(
      AiReviewService.capabilitiesFor(
          const AppSettings(aiProvider: 'openrouter')),
      (supportsImages: true, supportsPdf: true),
    );
    expect(
      AiReviewService.capabilitiesFor(const AppSettings(aiProvider: 'groq')),
      (supportsImages: false, supportsPdf: false),
    );
    expect(
      AiReviewService.capabilitiesFor(
        const AppSettings(
          aiProvider: 'custom',
          aiCustomSupportsImages: true,
          aiCustomSupportsPdf: false,
        ),
      ),
      (supportsImages: true, supportsPdf: false),
    );

    RequestOptions? captured;
    final dio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) async {
        captured = options;
        return ResponseBody.fromString(
          jsonEncode({
            'choices': [
              {
                'message': {
                  'content': jsonEncode({
                    'summary': 'PDF reviewed',
                    'estimated_score': '20/20',
                    'checklist': [],
                    'issues': [],
                    'suggestions': [],
                  }),
                },
              }
            ],
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      });

    final service = AiReviewService(dio: dio);
    final res = await service.reviewHomework(
      settings: const AppSettings(
        language: 'en',
        aiProvider: 'openai',
        aiApiKey: 'sk-test-pdf',
        aiModel: 'gpt-4o-mini',
      ),
      assignment: FakeAppState().allAssignments.first,
      mode: AiCheckMode.requirements,
      attachments: [
        AiAttachment(
          name: 'HW_9.pdf',
          role: 'submission',
          sizeBytes: 12,
          base64Data: base64Encode(utf8.encode('%PDF-1.4')),
          mimeType: 'application/pdf',
        ),
      ],
    );
    expect(res.summary, 'PDF reviewed');
    expect(captured, isNotNull);
    final messages = (captured!.data as Map)['messages'] as List;
    final userContent = (messages[1] as Map)['content'] as List;
    final filePart =
        userContent.whereType<Map>().firstWhere((p) => p['type'] == 'file');
    final fileObj = filePart['file'] as Map;
    expect(fileObj['filename'], 'HW_9.pdf');
    expect(
      (fileObj['file_data'] as String).startsWith('data:application/pdf;base64,'),
      isTrue,
    );
  });

  testWidgets('AiConfigSheet saves Custom image and PDF capability toggles',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const SettingsScreen()));
    await tester.pumpAndSettle();

    final tile = find.byKey(const ValueKey('settings_ai_config_tile'));
    await tester.scrollUntilVisible(
      tile,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(tile);
    await tester.pumpAndSettle();
    await tester.tap(tile);
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const ValueKey('ai_provider_chip_custom')));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const ValueKey('ai_base_url_field')),
      'https://my-proxy.example.com/v1',
    );
    await tester.enterText(
      find.byKey(const ValueKey('ai_api_key_field')),
      'sk-custom-key',
    );
    await tester.enterText(
      find.byKey(const ValueKey('ai_model_field')),
      'my-vision-model',
    );

    final imgSwitch =
        find.byKey(const ValueKey('ai_custom_supports_images_switch'));
    final pdfSwitch =
        find.byKey(const ValueKey('ai_custom_supports_pdf_switch'));
    await tester.ensureVisible(imgSwitch);
    await tester.tap(imgSwitch);
    await tester.pumpAndSettle();
    await tester.ensureVisible(pdfSwitch);
    await tester.tap(pdfSwitch);
    await tester.pumpAndSettle();

    final saveBtn = find.byKey(const ValueKey('ai_save_btn'));
    await tester.ensureVisible(saveBtn);
    await tester.tap(saveBtn);
    await tester.pumpAndSettle();

    expect(app.settings.aiProvider, 'custom');
    expect(app.settings.aiCustomSupportsImages, isTrue);
    expect(app.settings.aiCustomSupportsPdf, isTrue);
  });

  test('Assignment.isSubmitted and isDraft handle EN, RU, and KO statuses accurately', () {
    Assignment make(String status, {String? grade}) => Assignment(
          id: '1::1',
          courseId: '1',
          courseName: 'Test',
          name: 'HW',
          due: '',
          status: status,
          grade: grade,
        );

    expect(make('Submitted for grading').isSubmitted, isTrue);
    expect(make('Submitted (Graded)').isSubmitted, isTrue);
    expect(make('Отправлено для оценивания').isSubmitted, isTrue);
    expect(make('Сдано').isSubmitted, isTrue);
    expect(make('Оценено').isSubmitted, isTrue);
    expect(make('제출 완료').isSubmitted, isTrue);
    expect(make('제출됨').isSubmitted, isTrue);
    expect(make('채점 완료').isSubmitted, isTrue);

    expect(make('No submission').isSubmitted, isFalse);
    expect(make('Not submitted').isSubmitted, isFalse);
    expect(make('Не сдано').isSubmitted, isFalse);
    expect(make('Не отправлено').isSubmitted, isFalse);
    expect(make('Нет ответа').isSubmitted, isFalse);
    expect(make('미제출').isSubmitted, isFalse);

    expect(make('Draft (not submitted)').isDraft, isTrue);
    expect(make('Draft (not submitted)').isSubmitted, isFalse);
    expect(make('Черновик (не отправлено)').isDraft, isTrue);
    expect(make('Черновик (не отправлено)').isSubmitted, isFalse);
    expect(make('임시 저장').isDraft, isTrue);
    expect(make('임시 저장').isSubmitted, isFalse);

    expect(make('No submission', grade: '10').isSubmitted, isTrue);
    expect(make('No submission', grade: '10').isGradedOnly, isTrue);
    expect(make('제출 완료', grade: '10').isGradedOnly, isFalse);
  });

  test('EclassService.parseSubmissionStatusResponse handles team, reopened, and graded formats', () {
    final standard = EclassService.parseSubmissionStatusResponse({
      'lastattempt': {
        'submission': {
          'status': 'submitted',
          'plugins': [
            {
              'type': 'file',
              'fileareas': [
                {
                  'files': [
                    {
                      'filename': 'hw3.pdf',
                      'fileurl': 'https://eclass.inha.ac.kr/webservice/pluginfile.php/1/hw3.pdf',
                      'filesize': 1234,
                    }
                  ],
                }
              ],
            }
          ],
        },
        'graded': false,
      },
    });
    expect(standard.valid, isTrue);
    expect(standard.status, 'Submitted for grading');
    expect(standard.submittedFiles.length, 1);
    expect(standard.submittedFiles.first.name, 'hw3.pdf');

    final team = EclassService.parseSubmissionStatusResponse({
      'lastattempt': {
        'submission': {'status': 'new'},
        'teamsubmission': {
          'status': 'submitted',
          'plugins': [
            {
              'type': 'file',
              'fileareas': [
                {
                  'files': [
                    {
                      'filename': 'team_lab.zip',
                      'fileurl': 'https://eclass.inha.ac.kr/webservice/pluginfile.php/2/team_lab.zip',
                      'filesize': 2048,
                    }
                  ],
                }
              ],
            }
          ],
        },
        'graded': 0,
      },
    });
    expect(team.valid, isTrue);
    expect(team.status, 'Submitted for grading');
    expect(team.submittedFiles.map((f) => f.name), ['team_lab.zip']);

    final reopened = EclassService.parseSubmissionStatusResponse({
      'lastattempt': {
        'submission': {'status': 'new'},
        'graded': false,
      },
      'previousattempts': [
        {
          'submission': {
            'status': 'submitted',
            'plugins': [
              {
                'type': 'file',
                'fileareas': [
                  {
                    'files': [
                      {
                        'filename': 'attempt1.pdf',
                        'fileurl': 'https://eclass.inha.ac.kr/webservice/pluginfile.php/3/attempt1.pdf',
                        'filesize': 500,
                      }
                    ],
                  }
                ],
              }
            ],
          },
          'feedback': {
            'grade': {'grade': '8.50000'},
          },
        }
      ],
    });
    expect(reopened.valid, isTrue);
    expect(reopened.status, 'Submitted (Graded)');
    expect(reopened.grade, '8.5');
    expect(reopened.submittedFiles.first.name, 'attempt1.pdf');

    final ungradedSentinel = EclassService.parseSubmissionStatusResponse({
      'lastattempt': {
        'submission': {'status': 'submitted'},
        'graded': false,
      },
      'feedback': {
        'grade': {'grade': '-1.00000'},
      },
    });
    expect(ungradedSentinel.valid, isTrue);
    expect(ungradedSentinel.status, 'Submitted for grading');
    expect(ungradedSentinel.grade, isNull);

    final gradedByStatus = EclassService.parseSubmissionStatusResponse({
      'lastattempt': {
        'submission': {'status': 'submitted'},
        'gradingstatus': 'graded',
      },
      'feedback': {
        'grade': {'grade': '10.00000'},
      },
    });
    expect(gradedByStatus.valid, isTrue);
    expect(gradedByStatus.status, 'Submitted (Graded)');
    expect(gradedByStatus.grade, '10');

    final invalid = EclassService.parseSubmissionStatusResponse({
      'warnings': [
        {'warningcode': 'error'}
      ],
    });
    expect(invalid.valid, isFalse);
  });

  test('EclassService.getAssignmentsViaApi retries transient failures, falls back to HTML, and preserves cached status', () async {
    int statusCallCount11 = 0;
    int statusCallCount12 = 0;
    int statusCallCount13 = 0;

    final dio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) async {
        final uri = options.uri.toString();
        if (uri.contains('webservice/rest/server.php')) {
          final data = options.data as Map;
          final fn = data['wsfunction']?.toString();
          if (fn == 'mod_assign_get_assignments') {
            return ResponseBody.fromString(
              jsonEncode({
                'courses': [
                  {
                    'id': 42,
                    'fullname': 'Application Programming in Java',
                    'assignments': [
                      {
                        'id': 11,
                        'cmid': 110,
                        'name': 'Lab09',
                        'duedate': 1794800000,
                        'grade': 10,
                      },
                      {
                        'id': 12,
                        'cmid': 120,
                        'name': 'Lab10',
                        'duedate': 1794840000,
                        'grade': 10,
                      },
                      {
                        'id': 13,
                        'cmid': 130,
                        'name': 'Homework#3',
                        'duedate': 1795040000,
                        'grade': 5,
                      },
                    ],
                  }
                ],
              }),
              200,
              headers: {
                Headers.contentTypeHeader: [Headers.jsonContentType],
              },
            );
          }

          if (fn == 'mod_assign_get_submission_status') {
            final aid = int.parse(data['assignid'].toString());
            if (aid == 11) {
              statusCallCount11++;
              if (statusCallCount11 == 1) {
                throw DioException(
                  requestOptions: options,
                  type: DioExceptionType.connectionError,
                  message: 'Transient failure',
                );
              }
              return ResponseBody.fromString(
                jsonEncode({
                  'lastattempt': {
                    'submission': {'status': 'submitted'},
                    'graded': false,
                  },
                }),
                200,
                headers: {
                  Headers.contentTypeHeader: [Headers.jsonContentType],
                },
              );
            }
            if (aid == 12) {
              statusCallCount12++;
              throw DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
                message: 'Persistent failure',
              );
            }
            if (aid == 13) {
              statusCallCount13++;
              throw DioException(
                requestOptions: options,
                type: DioExceptionType.connectionError,
                message: 'Persistent failure',
              );
            }
          }
        }

        if (uri.contains('/mod/assign/index.php?id=42')) {
          return ResponseBody.fromString(
            '''
            <html><body>
              <table class="generaltable">
                <tbody>
                  <tr>
                    <td>Week 10</td>
                    <td><a href="view.php?id=120">Lab10</a></td>
                    <td>16.11.2026 15:00</td>
                    <td>제출 완료</td>
                    <td>9.50</td>
                  </tr>
                </tbody>
              </table>
            </body></html>
            ''',
            200,
            headers: {
              Headers.contentTypeHeader: ['text/html; charset=utf-8'],
            },
          );
        }

        return ResponseBody.fromString('ok', 200);
      });

    final service = EclassService(dio: dio);
    service.restoreCredentials(const UserCredentials(
      studentId: '12230001',
      eclassPassword: 'pw',
      eclassToken: 'tok123',
    ));

    const cachedHomework3 = Assignment(
      id: '42::13',
      assignId: 13,
      courseId: '42',
      courseName: 'Application Programming in Java',
      name: 'Homework#3',
      due: '18.11.2026 23:55',
      status: 'Submitted for grading',
      grade: '5',
      gradeMax: '5',
      feedbackComment: 'Great work',
      submittedFiles: [
        AssignmentFile(
          name: 'hw3_sol.pdf',
          link: 'https://eclass.inha.ac.kr/hw3_sol.pdf',
          size: 4096,
        ),
      ],
    );

    final assigns = await service.getAssignmentsViaApi(
      courseIds: ['42'],
      cachedById: {'42::13': cachedHomework3},
    );

    expect(statusCallCount11, 2);
    expect(statusCallCount12, 2);
    expect(statusCallCount13, 2);
    expect(assigns.length, 3);

    final lab09 = assigns.firstWhere((a) => a.assignId == 11);
    final lab10 = assigns.firstWhere((a) => a.assignId == 12);
    final hw3 = assigns.firstWhere((a) => a.assignId == 13);

    expect(lab09.status, 'Submitted for grading');
    expect(lab09.isSubmitted, isTrue);

    expect(lab10.status, 'Submitted (Graded)');
    expect(lab10.grade, '9.50');
    expect(lab10.isSubmitted, isTrue);

    expect(hw3.status, 'Submitted for grading');
    expect(hw3.grade, '5');
    expect(hw3.feedbackComment, 'Great work');
    expect(hw3.submittedFiles.first.name, 'hw3_sol.pdf');
    expect(hw3.isSubmitted, isTrue);
    expect(service.lastAssignmentsStatusFailures, 1);
  });

  group('Accessibility (a11y) guidelines for 7 main screens', () {
    Future<void> checkGuidelines(
      WidgetTester tester,
      AppState Function() buildState,
      Widget Function() buildScreen, {
      Future<void> Function()? cleanup,
    }) async {
      final handle = tester.ensureSemantics();
      try {
        for (final dark in [false, true]) {
          final app = buildState();
          await tester.pumpWidget(_wrap(app, buildScreen(), dark: dark));
          await tester.pumpAndSettle();

          await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
          await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
          await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
          await expectLater(tester, meetsGuideline(textContrastGuideline));
        }

        tester.platformDispatcher.textScaleFactorTestValue = 2.0;
        addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
        final scaledApp = buildState();
        await tester.pumpWidget(_wrap(scaledApp, buildScreen()));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      } finally {
        tester.platformDispatcher.clearTextScaleFactorTestValue();
        handle.dispose();
        if (cleanup != null) await cleanup();
      }
    }

    testWidgets('HomeShell meets a11y guidelines (with crash banner & 2.0x text)',
        (tester) async {
      AppLogger.instance.persistToDisk = false;
      await AppLogger.instance.clear();
      await AppLogger.instance.recordCrash(Exception('Simulated a11y crash'));
      await checkGuidelines(
        tester,
        () => FakeAppState(),
        () => const HomeShell(),
        cleanup: () => AppLogger.instance.clear(),
      );
    });

    testWidgets('LoginScreen meets a11y guidelines (light, dark & 2.0x text)',
        (tester) async {
      await checkGuidelines(
        tester,
        () => FakeAppState(loggedIn: false),
        () => const LoginScreen(),
      );
    });

    testWidgets('CoursesScreen meets a11y guidelines (light, dark & 2.0x text)',
        (tester) async {
      await checkGuidelines(
        tester,
        () => FakeAppState(),
        () => const CoursesScreen(),
      );
    });

    testWidgets(
        'AssignmentsScreen meets a11y guidelines (light, dark & 2.0x text)',
        (tester) async {
      await checkGuidelines(
        tester,
        () => FakeAppState(),
        () => const AssignmentsScreen(),
      );
    });

    testWidgets(
        'TimetableScreen meets a11y guidelines (light, dark & 2.0x text)',
        (tester) async {
      await checkGuidelines(
        tester,
        () {
          final app = FakeAppState();
          app.settings = app.settings.copyWith(timetableGroupAutoDetected: true);
          return app;
        },
        () => const TimetableScreen(),
      );
    });

    testWidgets('InsScreen meets a11y guidelines (light, dark & 2.0x text)',
        (tester) async {
      await checkGuidelines(
        tester,
        () => FakeAppState(),
        () => const InsScreen(),
      );
    });

    testWidgets('SettingsScreen meets a11y guidelines (light, dark & 2.0x text)',
        (tester) async {
      await checkGuidelines(
        tester,
        () => FakeAppState(),
        () => const SettingsScreen(),
      );
    });

    testWidgets(
        'NotificationSettingsScreen meets a11y guidelines (light, dark & 2.0x text)',
        (tester) async {
      await checkGuidelines(
        tester,
        () => FakeAppState(),
        () => const NotificationSettingsScreen(),
      );
    });
  });

  test(
      'EclassService.isConnectionError detects connection failures and skips HTML fallback',
      () async {
    final req = RequestOptions(path: '/webservice/rest/server.php');
    expect(
      EclassService.isConnectionError(const SocketException('host lookup')),
      isTrue,
    );
    expect(
      EclassService.isConnectionError(
        DioException(requestOptions: req, type: DioExceptionType.connectionError),
      ),
      isTrue,
    );
    expect(
      EclassService.isConnectionError(
        DioException(
          requestOptions: req,
          type: DioExceptionType.badResponse,
          response: Response(requestOptions: req, statusCode: 500),
        ),
      ),
      isFalse,
    );

    var htmlFallbackCalled = false;
    final dio = Dio()
      ..httpClientAdapter = _FakeHttpAdapter((options) async {
        final uri = options.uri.toString();
        if (uri.contains('/mod/assign/index.php')) {
          htmlFallbackCalled = true;
          return ResponseBody.fromString('<html></html>', 200);
        }
        throw DioException(
          requestOptions: options,
          type: DioExceptionType.connectionError,
          error: const SocketException('Failed host lookup'),
        );
      });

    final service = EclassService(dio: dio);
    service.restoreCredentials(const UserCredentials(
      studentId: '12230001',
      eclassPassword: 'pw',
      eclassToken: 'tok123',
    ));

    await expectLater(
      service.getAssignments('42', 'Test Course'),
      throwsA(isA<DioException>()),
    );
    expect(htmlFallbackCalled, isFalse);
  });

  testWidgets(
      'HomeShell shows offline banner with Retry and meets a11y guidelines',
      (tester) async {
    final handle = tester.ensureSemantics();
    try {
      for (final dark in [false, true]) {
        final app = FakeAppState()..isOffline = true;
        await tester.pumpWidget(_wrap(app, const HomeShell(), dark: dark));
        await tester.pumpAndSettle();

        expect(find.byKey(const ValueKey('offline_status_banner')), findsOneWidget);
        expect(find.text('Offline mode'), findsOneWidget);
        expect(find.text('Showing cached data'), findsOneWidget);
        expect(find.byKey(const ValueKey('offline_retry_btn')), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }

      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final scaledApp = FakeAppState()..isOffline = true;
      await tester.pumpWidget(_wrap(scaledApp, const HomeShell()));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      tester.platformDispatcher.clearTextScaleFactorTestValue();

      final retryApp = FakeAppState()..isOffline = true;
      await tester.pumpWidget(_wrap(retryApp, const HomeShell()));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('offline_retry_btn')));
      await tester.pumpAndSettle();
      expect(retryApp.syncEverythingCalls, 1);
      expect(retryApp.isOffline, isFalse);
      expect(find.byKey(const ValueKey('offline_status_banner')), findsNothing);
    } finally {
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      handle.dispose();
    }
  });

  test('EclassService.parseSyllabusHtml extracts info, weights, sections, weekly plan, attachments, and fallback',
      () {
    const sampleHtml = '''
    <html><body>
      <div id="region-main">
        <h2>Data Structures & Algorithms</h2>
        <table>
          <tr>
            <th>Course Code</th><td>CSE2010</td>
            <th>Professor</th><td>Kirti Seth</td>
          </tr>
          <tr>
            <th>Credits</th><td>3.0</td>
            <th>Office Hours</th><td>-</td>
          </tr>
          <tr>
            <th>Course Objectives</th>
            <td>Understand asymptotic complexity.<br>Implement trees, heaps, and graph algorithms.</td>
          </tr>
        </table>
        <table>
          <tr><th>Midterm</th><th>Final</th><th>Assignments</th><th>Attendance</th></tr>
          <tr><td>30%</td><td>40%</td><td>20%</td><td>10%</td></tr>
        </table>
        <table>
          <tr><th>Week</th><th>Topic</th><th>Notes</th></tr>
          <tr><td>Week 1</td><td>Asymptotic Analysis</td><td>Big-O &amp; Omega</td></tr>
          <tr><td>Week 2</td><td>Linked Lists &amp; Stacks</td><td>Lab 1</td></tr>
          <tr><td>Week 3</td><td>Trees &amp; Traversals</td><td>Lab 2</td></tr>
        </table>
        <h3>Prerequisites</h3>
        <p>Object-Oriented Programming 1</p>
        <a href="/pluginfile.php/123/mod_resource/content/1/syllabus_2026.pdf">Course Syllabus PDF</a>
      </div>
    </body></html>
    ''';

    final parsed = EclassService.parseSyllabusHtml(sampleHtml, '101');
    expect(parsed.title, 'Data Structures & Algorithms');
    expect(parsed.infoFields.length, 3);
    expect(parsed.infoFields[0].label, 'Course Code');
    expect(parsed.infoFields[0].value, 'CSE2010');
    expect(parsed.infoFields[1].label, 'Professor');
    expect(parsed.infoFields[1].value, 'Kirti Seth');
    expect(parsed.infoFields[2].label, 'Credits');
    expect(parsed.infoFields[2].value, '3.0');

    expect(parsed.weights.length, 4);
    expect(parsed.weights[0].label, 'Midterm');
    expect(parsed.weights[0].percentage, 30);

    expect(parsed.sections.length, 2);
    expect(parsed.sections[0].title, 'Course Objectives');
    expect(parsed.sections[0].body, contains('Understand asymptotic complexity.'));
    expect(parsed.sections[0].body, contains('Implement trees, heaps, and graph algorithms.'));
    expect(parsed.sections[1].title, 'Prerequisites');
    expect(parsed.sections[1].body, 'Object-Oriented Programming 1');

    expect(parsed.weeklyPlan.length, 3);
    expect(parsed.weeklyPlan[0].week, '1');
    expect(parsed.weeklyPlan[0].topic, 'Asymptotic Analysis');
    expect(parsed.weeklyPlan[0].details, 'Big-O & Omega');

    expect(parsed.attachments.length, 1);
    expect(parsed.attachments.first.label, 'Course Syllabus PDF');
    expect(
      parsed.attachments.first.url,
      'https://eclass.inha.ac.kr/pluginfile.php/123/mod_resource/content/1/syllabus_2026.pdf',
    );
    expect(parsed.fallbackText, isEmpty);

    const plainHtml =
        '<html><body><div id="region-main"><p>Syllabus posted as plain text.</p></div></body></html>';
    final fallbackParsed = EclassService.parseSyllabusHtml(plainHtml, '102');
    expect(fallbackParsed.isEmpty, isFalse);
    expect(fallbackParsed.fallbackText, 'Syllabus posted as plain text.');
  });

  testWidgets('SyllabusScreen renders structured syllabus text and meets a11y guidelines',
      (tester) async {
    final handle = tester.ensureSemantics();
    try {
      const course = Course(
        id: '101',
        name: 'Data Structures & Algorithms',
        professor: 'Kirti Seth',
      );
      const syllabus = SyllabusData(
        courseId: '101',
        title: 'Data Structures & Algorithms',
        infoFields: [
          SyllabusField(label: 'Course Code', value: 'CSE2010'),
          SyllabusField(label: 'Credits', value: '3.0'),
        ],
        weights: [
          SyllabusWeight(courseId: '101', label: 'Midterm', percentage: 40),
          SyllabusWeight(courseId: '101', label: 'Final', percentage: 60),
        ],
        sections: [
          SyllabusSection(
            title: 'Course Objectives',
            body: 'Master fundamental data structures and algorithm analysis.',
          ),
        ],
        weeklyPlan: [
          SyllabusWeek(
            week: '1',
            topic: 'Introduction & Big-O',
            details: 'Asymptotic bounds',
          ),
        ],
      );

      for (final dark in [false, true]) {
        final app = FakeAppState();
        app.syllabusByCourse['101'] = syllabus;
        await tester.pumpWidget(
          _wrap(app, const SyllabusScreen(course: course), dark: dark),
        );
        await tester.pumpAndSettle();

        expect(find.text('Course Overview'), findsOneWidget);
        expect(find.text('CSE2010'), findsOneWidget);
        expect(find.text('Syllabus Weight Breakdown'), findsOneWidget);
        expect(find.text('Course Objectives'), findsOneWidget);
        expect(find.byKey(const ValueKey('syllabus_browser_btn')), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));

        await tester.scrollUntilVisible(find.text('Weekly Plan'), 250);
        await tester.pumpAndSettle();
        expect(find.text('Weekly Plan'), findsOneWidget);
        expect(find.text('W1'), findsOneWidget);
        expect(find.text('Introduction & Big-O'), findsOneWidget);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        await expectLater(tester, meetsGuideline(iOSTapTargetGuideline));
        await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
        await expectLater(tester, meetsGuideline(textContrastGuideline));
      }

      tester.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final scaledApp = FakeAppState();
      scaledApp.syllabusByCourse['101'] = syllabus;
      await tester.pumpWidget(
        _wrap(scaledApp, const SyllabusScreen(course: course)),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
    } finally {
      tester.platformDispatcher.clearTextScaleFactorTestValue();
      handle.dispose();
    }
  });

  test('EclassService.parseSyllabusHtml parses real Ubion nested tables and rowspan=3 weeks',
      () {
    const ubionHtml = '''
    <html><body>
      <div id="region-main">
        <div class="local_ubmessage"><h3>Syllabus</h3><div class="well"><div class="course_syllabus">
          <h3 class="text-center">2026 FALL SEMESTER Syllabus</h3>
          <table class="table table-bordered">
            <tbody>
              <tr>
                <th>Course(Kor)</th><td>Academic English 3</td>
                <th>Course(Eng)</th><td></td>
              </tr>
              <tr>
                <th>Course No</th><td>GEN2021</td>
                <th>Class No</th><td>004</td>
              </tr>
              <tr>
                <th>Schedule</th><td>A-308 Tue<BR>Fri 12~14<BR>7~9</td>
                <th>Grade</th><td>2.0</td>
              </tr>
              <tr>
                <th>Grading</th><td colspan="3">Relative Evaluation</td>
              </tr>
            </tbody>
          </table>
          <table>
            <tr><th>Profile (Detail)</th><td></td></tr>
            <tr><th>Course <br/>Objectives</th><td>Technical communication for second-year CSE students.</td></tr>
            <tr><th>Course <br/>Description</th><td>LO1 Interpret technical specs.<BR>LO2 Explain algorithms.</td></tr>
            <tr><th>Class Structure</th><td>Individual Technical Solution Portfolio.</td></tr>
            <tr><th>Mid-term exam<br/>Type(e-learning)</th><td>Etc</td></tr>
          </table>
          <table>
            <tr><th class="text-left">Grading</th></tr>
            <tr><td>
              <table class="table table-bordered">
                <tbody>
                  <tr>
                    <th>Mid-term</th><th>Final exam</th><th>Attendance</th><th>Assignments</th>
                    <th>Quiz</th><th>Discussion</th><th>ETC</th><th>Total</th>
                  </tr>
                  <tr>
                    <td>.0%</td><td>.0%</td><td>10.0%</td><td>35.0%</td>
                    <td>15.0%</td><td>15.0%</td><td>25.0%</td><td>100%</td>
                  </tr>
                  <tr><th>Detail of<br/>Grading</th><td colspan="7"></td></tr>
                </tbody>
              </table>
            </td></tr>
          </table>
          <table>
            <tr><th class="text-left">S y l l a b u s</th></tr>
            <tr><td>
              <table class="table table-bordered">
                <tbody>
                  <tr><th>Week</th><th>Content</th><th>Class</th><th>Notes</th></tr>
                  <tr>
                    <th rowspan="3">1</th><th>Theme</th>
                    <td>What Does a Technical Brief Actually Tell Us?</td><td rowspan="3"></td>
                  </tr>
                  <tr><th>Class Details</th><td>Course Introduction<BR>Workshop on Problem Statement</td></tr>
                  <tr><th>Tests</th><td> </td></tr>
                  <tr>
                    <th rowspan="3">3</th><th>Theme</th>
                    <td>Quiz (15%)<BR>How to formulate research questions</td><td rowspan="3"></td>
                  </tr>
                  <tr><th>Class Details</th><td>Technical Requirements Analysis</td></tr>
                  <tr><th>Tests</th><td>Quiz 15%</td></tr>
                  <tr>
                    <th rowspan="3">4</th><th>Theme</th>
                    <td>Academic Integrity</td><td rowspan="3"></td>
                  </tr>
                  <tr><th>Class Details</th><td>Source credibility</td></tr>
                  <tr><th>Tests</th><td>Assignment 1 (15%): Technical Research Brief</td></tr>
                </tbody>
              </table>
            </td></tr>
          </table>
        </div></div></div>
      </div>
    </body></html>
    ''';

    final parsed = EclassService.parseSyllabusHtml(ubionHtml, '2506');
    expect(parsed.title, '2026 FALL SEMESTER Syllabus');
    expect(
      parsed.infoFields.map((f) => '${f.label}=${f.value}').toList(),
      [
        'Course(Kor)=Academic English 3',
        'Course No=GEN2021',
        'Class No=004',
        'Schedule=A-308 Tue • Fri 12~14 • 7~9',
        'Grade=2.0',
        'Grading=Relative Evaluation',
        'Mid-term exam Type(e-learning)=Etc',
      ],
    );
    expect(parsed.weights.length, 5);
    expect(
      parsed.weights.fold<double>(0, (acc, w) => acc + w.percentage),
      closeTo(100.0, 0.01),
    );
    expect(
      parsed.sections.map((s) => s.title).toList(),
      ['Course Objectives', 'Course Description', 'Class Structure'],
    );
    expect(parsed.weeklyPlan.length, 3);
    expect(parsed.weeklyPlan[0].week, '1');
    expect(
      parsed.weeklyPlan[0].topic,
      'What Does a Technical Brief Actually Tell Us?',
    );
    expect(
      parsed.weeklyPlan[0].details,
      'Course Introduction\nWorkshop on Problem Statement',
    );
    expect(parsed.weeklyPlan[0].tests, isEmpty);
    expect(parsed.weeklyPlan[1].week, '3');
    expect(parsed.weeklyPlan[1].tests, 'Quiz 15%');
    expect(parsed.weeklyPlan[2].week, '4');
    expect(parsed.weeklyPlan[2].tests,
        'Assignment 1 (15%): Technical Research Brief');
  });

  testWidgets(
      'NotificationSettingsScreen toggles all categories, master switch & shared interval',
      (tester) async {
    final app = FakeAppState();
    await tester.pumpWidget(_wrap(app, const SettingsScreen()));
    await tester.pumpAndSettle();

    final openNotifBtn =
        find.byKey(const ValueKey('open_notification_settings_btn'));
    await tester.scrollUntilVisible(
      openNotifBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(openNotifBtn);
    await tester.pumpAndSettle();

    expect(find.text('Notification Preferences'), findsOneWidget);
    expect(find.text('6/6'), findsOneWidget);

    await tester.tap(openNotifBtn);
    await tester.pumpAndSettle();

    expect(find.text('New assignments'), findsOneWidget);
    expect(find.text('Assignment updates'), findsOneWidget);
    expect(find.text('Attendance updates'), findsOneWidget);

    Future<void> tapWithScroll(Finder target, {double delta = 200}) async {
      await tester.scrollUntilVisible(
        target,
        delta,
        scrollable: find.byType(Scrollable).first,
      );
      await tester.ensureVisible(target);
      await tester.pumpAndSettle();
      await tester.tap(target);
      await tester.pumpAndSettle();
    }

    // 1. Toggle independent background sync source chips before changing main switches
    await tapWithScroll(find.byKey(const ValueKey('bg_chip_attendance')));
    expect(app.settings.bgSyncAttendance, isFalse);
    expect(app.settings.notifyAttendance, isTrue);

    await tapWithScroll(find.byKey(const ValueKey('bg_chip_grades')));
    expect(app.settings.bgSyncGrades, isFalse);
    expect(app.settings.notifyGrades, isTrue);

    final intervalControl =
        find.byKey(const ValueKey('bg_sync_interval_control'));
    expect(intervalControl, findsOneWidget);
    await tester.tap(find.descendant(
      of: intervalControl,
      matching: find.text('30m'),
    ));
    await tester.pumpAndSettle();
    expect(app.settings.effectiveBgSyncIntervalMinutes, 30);

    // 2. Scroll back up to toggle individual notification categories
    await tapWithScroll(
      find.byKey(const ValueKey('switch_notify_new_assignments')),
      delta: -200,
    );
    expect(app.settings.notifyNewAssignments, isFalse);

    await tapWithScroll(
        find.byKey(const ValueKey('switch_notify_assignment_updates')));
    expect(app.settings.notifyAssignmentUpdates, isFalse);

    await tapWithScroll(find.byKey(const ValueKey('switch_notify_deadlines')));
    expect(app.settings.notifyAssignments, isFalse);

    await tapWithScroll(find.byKey(const ValueKey('switch_notify_grades')));
    expect(app.settings.notifyGrades, isFalse);

    await tapWithScroll(find.byKey(const ValueKey('switch_notify_attendance')));
    expect(app.settings.notifyAttendance, isFalse);

    await tapWithScroll(find.byKey(const ValueKey('switch_notify_timetable')));
    expect(app.settings.notifyTimetable, isFalse);

    // Verify background chip becomes disabled when its parent category is off
    final newAssignChipFinder =
        find.byKey(const ValueKey('bg_chip_new_assignments'));
    await tester.scrollUntilVisible(
      newAssignChipFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(newAssignChipFinder);
    await tester.pumpAndSettle();
    final newAssignChip = tester.widget<FilterChip>(newAssignChipFinder);
    expect(newAssignChip.onSelected, isNull);

    final masterSwitch =
        find.byKey(const ValueKey('switch_notifications_master'));
    await tester.scrollUntilVisible(
      masterSwitch,
      -250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(masterSwitch);
    await tester.pumpAndSettle();

    await tester.tap(masterSwitch);
    await tester.pumpAndSettle();
    expect(app.settings.notificationsEnabled, isFalse);
    expect(app.settings.enabledNotificationCategoriesCount, 0);
  });
}
