import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

import 'package:inhahub/models/models.dart';
import 'package:inhahub/services/app_logger.dart';
import 'package:inhahub/services/update_service.dart';
import 'package:inhahub/state/app_state.dart';
import 'package:inhahub/ui/screens/assignment_detail_screen.dart';
import 'package:inhahub/ui/screens/course_detail_screen.dart';
import 'package:inhahub/ui/screens/gpa_calculator_screen.dart';
import 'package:inhahub/ui/screens/home_shell.dart';
import 'package:inhahub/ui/screens/widget_gallery_screen.dart';
import 'package:inhahub/ui/theme/app_theme.dart';

class _DemoAppState extends AppState {
  int downloadsBytes = 48 * 1024 * 1024;

  _DemoAppState() {
    isInitializing = false;
    isSyncing = false;
    isSyncingPrivateFiles = false;
    isInsLoading = false;
    isTimetableLoading = false;
    isCheckingUpdate = false;
    isOffline = false;

    settings = const AppSettings(
      language: 'en',
      themeMode: 'light',
      dynamicColor: false,
      timetableGroup: 'SOCIE 22-01',
      bgSyncEnabled: true,
      bgSyncIntervalHours: 2,
      notifyTimetable: true,
      notifyAssignments: true,
      notifyGrades: true,
      notifyAttendance: true,
      notifyNewAssignments: true,
      notifyAssignmentUpdates: true,
      reminderOffsetMinutes: 15,
      aiProvider: 'gemini',
      aiApiKey: 'demo-key',
      aiModel: 'gemini-2.5-flash',
    );

    credentials = const UserCredentials(
      studentId: 'U2310042',
      eclassPassword: 'demo',
      insPassword: 'demo',
    );

    const c1 = Course(
      id: '101',
      name: 'Data Structures & Algorithms',
      isCurrent: true,
      overviewGrade: '95.4%',
      professor: 'Prof. Kim Dong-Hyun',
    );
    const c2 = Course(
      id: '102',
      name: 'Operating Systems',
      isCurrent: true,
      overviewGrade: '89.2%',
      professor: 'Prof. Bekzod Alimov',
    );
    const c3 = Course(
      id: '103',
      name: 'Computer Networks',
      isCurrent: true,
      overviewGrade: '92.8%',
      professor: 'Prof. Sardor Umarov',
    );
    const c4 = Course(
      id: '104',
      name: 'Software Engineering',
      isCurrent: true,
      overviewGrade: '91.5%',
      professor: 'Prof. Choi Min-Soo',
    );
    const c5 = Course(
      id: '105',
      name: 'Calculus III',
      isCurrent: false,
      overviewGrade: '88.0%',
      professor: 'Prof. Lee Hyun',
    );
    courses = [c1, c2, c3, c4, c5];

    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final soon18h = nowSec + 18 * 3600;
    final soon3d = nowSec + 3 * 86400;
    final soon5d = nowSec + 5 * 86400;
    final past4d = nowSec - 4 * 86400;
    final past6d = nowSec - 6 * 86400;

    allAssignments = [
      Assignment(
        id: '101::1',
        assignId: 1,
        courseId: '101',
        courseName: 'Data Structures & Algorithms',
        name: 'Assignment 4: Red-Black Trees',
        due: '21.11.2026 23:59',
        dueTimestamp: soon18h,
        status: 'No submission',
        intro:
            'Implement insertion and rebalancing for a Left-Leaning Red-Black tree (LLRB): '
            'left/right rotations, color flips, and black-height invariant checks across all tests.',
        maxPoints: '20',
        files: const [
          AssignmentFile(
            name: 'spec_rbt.pdf',
            link: 'https://example.com/spec_rbt.pdf',
            size: 1468006,
          ),
          AssignmentFile(
            name: 'starter_code.zip',
            link: 'https://example.com/starter_code.zip',
            size: 430080,
          ),
        ],
      ),
      Assignment(
        id: '102::1',
        assignId: 2,
        courseId: '102',
        courseName: 'Operating Systems',
        name: 'Lab 3: POSIX Thread Scheduler',
        due: '24.11.2026 23:59',
        dueTimestamp: soon3d,
        status: 'No submission',
        intro:
            'Simulate a priority-based POSIX thread scheduler with mutex locks.',
        maxPoints: '30',
        files: const [
          AssignmentFile(
            name: 'lab3_guide.pdf',
            link: 'https://example.com/lab3_guide.pdf',
            size: 840000,
          ),
        ],
      ),
      Assignment(
        id: '103::1',
        assignId: 3,
        courseId: '103',
        courseName: 'Computer Networks',
        name: 'Wireshark TCP Analysis Report',
        due: '26.11.2026 23:59',
        dueTimestamp: soon5d,
        status: 'Draft (not submitted)',
        intro: 'Analyze TCP 3-way handshakes and TLS 1.3 packet overhead.',
        maxPoints: '15',
      ),
      Assignment(
        id: '101::2',
        assignId: 4,
        courseId: '101',
        courseName: 'Data Structures & Algorithms',
        name: 'Lab 2: Binary Search Trees',
        due: '15.11.2026 23:59',
        dueTimestamp: past4d,
        status: 'Submitted (Graded)',
        grade: '19.5',
        gradeMax: '20',
        feedbackComment:
            'Clean O(h) implementation and thorough edge-case tests.',
        submittedFiles: const [
          AssignmentFile(
            name: 'bst_solution.cpp',
            link: 'https://example.com/bst_solution.cpp',
            size: 6420,
          ),
        ],
      ),
      Assignment(
        id: '104::1',
        assignId: 5,
        courseId: '104',
        courseName: 'Software Engineering',
        name: 'Sprint 2: UML & Architecture',
        due: '13.11.2026 23:59',
        dueTimestamp: past6d,
        status: 'Submitted (Graded)',
        grade: '28',
        gradeMax: '30',
      ),
    ];

    aiReviewsByAssignment['101::1'] = AiReviewResult(
      assignmentId: '101::1',
      mode: AiCheckMode.requirements,
      provider: 'gemini',
      model: 'gemini-2.5-flash',
      summary:
          'Core insertion and rotation logic matches the specification. '
          'Add an empty-tree guard in deleteMin() before submitting.',
      estimatedScore: '18/20',
      checklist: const [
        AiRequirementItem(
          requirement: 'Left and right rotations with color updates',
          status: 'met',
          note: 'Implemented in rotateLeft / rotateRight.',
        ),
        AiRequirementItem(
          requirement: 'Root invariant enforced after insert()',
          status: 'met',
          note: 'Root is explicitly recolored black.',
        ),
        AiRequirementItem(
          requirement: 'Edge-case tests (duplicates, deletion)',
          status: 'partial',
          note: 'Missing test for deleting from a single-node tree.',
        ),
      ],
      issues: const [
        'deleteMin() does not guard against nullptr on an empty tree.',
      ],
      suggestions: const [
        'Add a unit test covering sequential deletion of all nodes.',
      ],
      createdAt: nowSec - 1800,
    );

    syllabusWeightsByCourse['101'] = const [
      SyllabusWeight(courseId: '101', label: 'Midterm', percentage: 30),
      SyllabusWeight(courseId: '101', label: 'Final', percentage: 35),
      SyllabusWeight(courseId: '101', label: 'Assignments', percentage: 20),
      SyllabusWeight(courseId: '101', label: 'Quizzes', percentage: 5),
      SyllabusWeight(courseId: '101', label: 'Attendance', percentage: 10),
    ];
    syllabusWeightsByCourse['102'] = const [
      SyllabusWeight(courseId: '102', label: 'Midterm', percentage: 30),
      SyllabusWeight(courseId: '102', label: 'Final', percentage: 40),
      SyllabusWeight(courseId: '102', label: 'Labs', percentage: 20),
      SyllabusWeight(courseId: '102', label: 'Attendance', percentage: 10),
    ];
    syllabusWeightsByCourse['103'] = const [
      SyllabusWeight(courseId: '103', label: 'Midterm', percentage: 30),
      SyllabusWeight(courseId: '103', label: 'Final', percentage: 40),
      SyllabusWeight(courseId: '103', label: 'Project', percentage: 20),
      SyllabusWeight(courseId: '103', label: 'Attendance', percentage: 10),
    ];
    syllabusWeightsByCourse['104'] = const [
      SyllabusWeight(courseId: '104', label: 'Midterm', percentage: 25),
      SyllabusWeight(courseId: '104', label: 'Final', percentage: 35),
      SyllabusWeight(courseId: '104', label: 'Sprints', percentage: 30),
      SyllabusWeight(courseId: '104', label: 'Attendance', percentage: 10),
    ];

    gradesByCourse['101'] = const [
      GradeItem(
        courseId: '101',
        name: 'Midterm Exam',
        value: '28.50',
        category: 'Midterm',
        weight: '30.00 %',
        range: '0-30',
        percentage: '95.00 %',
        itemType: 'item',
      ),
      GradeItem(
        courseId: '101',
        name: 'Midterm SUM',
        value: '28.50',
        category: 'Midterm',
        weight: '30.00 %',
        range: '0-30',
        percentage: '95.00 %',
        itemType: 'sum',
      ),
      GradeItem(
        courseId: '101',
        name: 'Lab 1: Asymptotic Complexity',
        value: '10.00',
        category: 'Assignments',
        weight: '10.00 %',
        range: '0-10',
        percentage: '100.00 %',
        itemType: 'item',
      ),
      GradeItem(
        courseId: '101',
        name: 'Lab 2: Binary Search Trees',
        value: '19.50',
        category: 'Assignments',
        weight: '10.00 %',
        range: '0-20',
        percentage: '97.50 %',
        itemType: 'item',
      ),
      GradeItem(
        courseId: '101',
        name: 'Assignments SUM',
        value: '19.60',
        category: 'Assignments',
        weight: '20.00 %',
        range: '0-20',
        percentage: '98.00 %',
        itemType: 'sum',
      ),
      GradeItem(
        courseId: '101',
        name: 'Quiz 1 & 2',
        value: '4.60',
        category: 'Quizzes',
        weight: '5.00 %',
        range: '0-5',
        percentage: '92.00 %',
        itemType: 'item',
      ),
      GradeItem(
        courseId: '101',
        name: 'Attendance',
        value: '9.50',
        category: 'Attendance',
        weight: '10.00 %',
        range: '0-10',
        percentage: '95.00 %',
        itemType: 'item',
      ),
      GradeItem(
        courseId: '101',
        name: 'Final Exam',
        value: '-',
        category: 'Final',
        weight: '35.00 %',
        range: '0-35',
        percentage: '-',
        itemType: 'sum',
      ),
      GradeItem(
        courseId: '101',
        name: 'Course total',
        value: '62.20',
        range: '0-65',
        percentage: '95.40 %',
        itemType: 'total',
      ),
    ];

    attendanceByCourse['101'] = const AttendanceData(
      courseId: '101',
      attendanceCount: 24,
      absenceCount: 1,
      lateCount: 1,
      othersCount: 0,
      records: [
        AttendanceRecord(
          date: '2026-11-19',
          className: 'Lecture 18',
          attendance: '○',
          absence: '',
          late: '',
          others: '',
        ),
      ],
    );

    insData = InsGradeData(
      courses: const [
        InsCourseGrade(
          courseNumber: 'CSE301',
          title: 'Data Structures & Algorithms',
          credit: '3.0',
          grade: 'A+',
          courseType: 'Major Core',
          semester: 'Spring 2026',
          professor: 'Prof. Kim Dong-Hyun',
        ),
        InsCourseGrade(
          courseNumber: 'CSE312',
          title: 'Operating Systems',
          credit: '3.0',
          grade: 'A0',
          courseType: 'Major Core',
          semester: 'Spring 2026',
          professor: 'Prof. Bekzod Alimov',
        ),
        InsCourseGrade(
          courseNumber: 'CSE320',
          title: 'Computer Networks',
          credit: '3.0',
          grade: 'A+',
          courseType: 'Major Core',
          semester: 'Spring 2026',
          professor: 'Prof. Sardor Umarov',
        ),
        InsCourseGrade(
          courseNumber: 'SWE204',
          title: 'Software Engineering',
          credit: '3.0',
          grade: 'A0',
          courseType: 'Major',
          semester: 'Fall 2025',
          professor: 'Prof. Choi Min-Soo',
        ),
        InsCourseGrade(
          courseNumber: 'MTH201',
          title: 'Calculus III',
          credit: '3.0',
          grade: 'B+',
          courseType: 'Basic Science',
          semester: 'Fall 2025',
          professor: 'Prof. Lee Hyun',
        ),
        InsCourseGrade(
          courseNumber: 'CSE210',
          title: 'Database Systems',
          credit: '3.0',
          grade: 'A+',
          courseType: 'Major Core',
          semester: 'Spring 2025',
          professor: 'Prof. Park Ji-Hoon',
        ),
      ],
      gpaInfo: const {
        'gpa': '3.940000',
        'credits_acquired': '96.00',
        'credits_attempted': '96.00',
      },
      studentInfo: const {
        'id': 'U2310042',
        'name': 'TIMUR ALIMOV',
        'dept': 'SOCIE',
        'grade_year': '3',
        'rank': '8',
      },
      updatedAt: DateTime.now().millisecondsSinceEpoch - 300000,
    );

    timetableEntries = const [
      ScheduleEntry(
        cardId: 'c1',
        lessonId: 'l1',
        days: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
        periodStart: '09:00',
        periodEnd: '10:30',
        subject: 'Data Structures & Algorithms',
        teachers: ['Prof. Kim Dong-Hyun'],
        classes: ['SOCIE 22-01'],
        classrooms: ['B201'],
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
        classrooms: ['A304'],
      ),
      ScheduleEntry(
        cardId: 'c3',
        lessonId: 'l3',
        days: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
        periodStart: '14:00',
        periodEnd: '15:30',
        subject: 'Computer Networks',
        teachers: ['Prof. Sardor Umarov'],
        classes: ['SOCIE 22-01'],
        classrooms: ['C105'],
      ),
      ScheduleEntry(
        cardId: 'c4',
        lessonId: 'l4',
        days: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
        periodStart: '16:00',
        periodEnd: '17:30',
        subject: 'Software Engineering',
        teachers: ['Prof. Choi Min-Soo'],
        classes: ['SOCIE 22-01'],
        classrooms: ['Lab 4'],
      ),
    ];

    localDrafts = [
      LocalDraft(
        id: 1,
        assignmentId: '101::1',
        assignId: 1,
        courseId: '101',
        courseName: 'Data Structures & Algorithms',
        assignmentName: 'Assignment 4: Red-Black Trees',
        filePath: '/tmp/dsa_rbt_U2310042.pdf',
        fileName: 'dsa_rbt_U2310042.pdf',
        fileSize: 824000,
        updatedAt: nowSec - 3600,
      ),
    ];

    eclassPrivateFiles = [
      EclassPrivateFile(
        id: 'pf1',
        filename: 'algorithm_notes.pdf',
        size: 1240000,
        sizeText: '1.2 MB',
        modifiedAt: nowSec - 7200,
        modifiedText: 'Today, 14:20',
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
  Future<void> syncEverything() async {}

  @override
  Future<SyllabusData?> loadSyllabus(
    String courseId, {
    bool forceRefresh = false,
  }) async =>
      syllabusByCourse[courseId];

  @override
  Future<void> autoDetectTimetableGroupIfNeeded({
    bool refreshHints = false,
  }) async {}

  @override
  Future<int> getDownloadsCacheBytes() async => downloadsBytes;

  @override
  Future<UpdateCheckResult> checkForUpdate({bool silent = false}) async =>
      const UpdateCheckResult(status: UpdateCheckStatus.upToDate);

  @override
  Future<AiReviewResult?> loadAiReview(String assignmentId) async =>
      aiReviewsByAssignment[assignmentId];

  @override
  Future<void> saveAiReview(AiReviewResult review) async {
    aiReviewsByAssignment[review.assignmentId] = review;
    notifyListeners();
  }
}

Directory _findMaterialFontsDir() {
  var dir = File(Platform.resolvedExecutable).parent;
  for (var i = 0; i < 8; i++) {
    final candidate =
        Directory(p.join(dir.path, 'bin', 'cache', 'artifacts', 'material_fonts'));
    if (candidate.existsSync()) return candidate;
    final parent = dir.parent;
    if (parent.path == dir.path) break;
    dir = parent;
  }
  return Directory(r'C:\flutter\bin\cache\artifacts\material_fonts');
}

Future<void> _loadFont(String family, List<String> paths) async {
  final loader = FontLoader(family);
  for (final filePath in paths) {
    final file = File(filePath);
    if (!file.existsSync()) {
      throw StateError('Missing font file: $filePath');
    }
    final bytes = await file.readAsBytes();
    loader.addFont(Future.value(ByteData.view(bytes.buffer)));
  }
  await loader.load();
}

Future<void> _captureScreen(
  WidgetTester tester, {
  required _DemoAppState state,
  required Widget screen,
  required String outputPath,
  Duration settleDuration = const Duration(milliseconds: 500),
}) async {
  debugDefaultTargetPlatformOverride = TargetPlatform.android;
  const logicalSize = Size(412, 915);
  const dpr = 2.5;
  tester.view.physicalSize = logicalSize * dpr;
  tester.view.devicePixelRatio = dpr;
  tester.view.padding = const FakeViewPadding(top: 24 * dpr, bottom: 16 * dpr);

  final boundaryKey = GlobalKey();
  try {
    await tester.pumpWidget(
      RepaintBoundary(
        key: boundaryKey,
        child: ChangeNotifierProvider<AppState>.value(
          value: state,
          child: MaterialApp(
            debugShowCheckedModeBanner: false,
            theme: AppTheme.buildTheme(AppTheme.lightColorScheme),
            home: screen,
          ),
        ),
      ),
    );
    await tester.pump();
    await tester.pump(settleDuration);
    await tester.pump(const Duration(milliseconds: 200));

    final bytes = await tester.runAsync(() async {
      final boundary =
          boundaryKey.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: dpr);
      final data = await image.toByteData(format: ui.ImageByteFormat.png);
      return data!.buffer.asUint8List();
    });

    final outFile = File(outputPath);
    outFile.parent.createSync(recursive: true);
    outFile.writeAsBytesSync(bytes!);
  } finally {
    tester.view.reset();
    debugDefaultTargetPlatformOverride = null;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    await _loadFont('PlusJakartaSans', [
      'assets/fonts/PlusJakartaSans-Regular.ttf',
      'assets/fonts/PlusJakartaSans-Medium.ttf',
      'assets/fonts/PlusJakartaSans-SemiBold.ttf',
      'assets/fonts/PlusJakartaSans-Bold.ttf',
      'assets/fonts/PlusJakartaSans-ExtraBold.ttf',
    ]);

    final matDir = _findMaterialFontsDir();
    await _loadFont('Roboto', [
      p.join(matDir.path, 'roboto-regular.ttf'),
      p.join(matDir.path, 'roboto-medium.ttf'),
      p.join(matDir.path, 'roboto-bold.ttf'),
      p.join(matDir.path, 'roboto-black.ttf'),
      p.join(matDir.path, 'roboto-light.ttf'),
      p.join(matDir.path, 'roboto-thin.ttf'),
    ]);
    await _loadFont('MaterialIcons', [
      p.join(matDir.path, 'materialicons-regular.otf'),
    ]);
  });

  testWidgets('generate README screenshots from real app UI', (tester) async {
    final state = _DemoAppState();

    state.activeTabIndex = 0;
    await _captureScreen(
      tester,
      state: state,
      screen: const HomeShell(),
      outputPath: 'docs/screenshots/courses.png',
    );

    state.activeTabIndex = 1;
    await _captureScreen(
      tester,
      state: state,
      screen: const HomeShell(),
      outputPath: 'docs/screenshots/assignments.png',
    );

    await _captureScreen(
      tester,
      state: state,
      screen: AssignmentDetailScreen(assignment: state.allAssignments.first),
      outputPath: 'docs/screenshots/assignment_detail.png',
    );

    state.activeTabIndex = 2;
    await _captureScreen(
      tester,
      state: state,
      screen: const HomeShell(),
      outputPath: 'docs/screenshots/timetable.png',
    );

    state.activeTabIndex = 3;
    await _captureScreen(
      tester,
      state: state,
      screen: const HomeShell(),
      outputPath: 'docs/screenshots/ins_portal.png',
    );

    await _captureScreen(
      tester,
      state: state,
      screen: GpaCalculatorScreen(
        focusedCourse: state.courses.first,
        focusedWeights: state.syllabusWeightsByCourse['101']!,
        focusedGrades: state.gradesByCourse['101']!,
      ),
      outputPath: 'docs/screenshots/gpa_calculator.png',
    );

    await _captureScreen(
      tester,
      state: state,
      screen: CourseDetailScreen(
        course: state.courses.first,
        initialTab: 1,
      ),
      outputPath: 'docs/screenshots/course_grades.png',
    );

    await _captureScreen(
      tester,
      state: state,
      screen: const WidgetGalleryScreen(),
      outputPath: 'docs/screenshots/widgets.png',
    );

    state.activeTabIndex = 4;
    await _captureScreen(
      tester,
      state: state,
      screen: const HomeShell(),
      outputPath: 'docs/screenshots/settings.png',
    );
  });
}
