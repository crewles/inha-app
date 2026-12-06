import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:inhahub/models/models.dart';
import 'package:inhahub/state/app_state.dart';
import 'package:inhahub/ui/screens/assignments_screen.dart';
import 'package:inhahub/ui/theme/app_theme.dart';

class _SemesterTestAppState extends AppState {
  _SemesterTestAppState({
    required List<Course> testCourses,
    required List<Assignment> testAssignments,
    Set<String> hiddenIds = const {},
    bool showAllCourses = false,
  }) {
    isInitializing = false;
    settings = AppSettings(
      language: 'en',
      showAllCourses: showAllCourses,
    );
    credentials = const UserCredentials(
      studentId: 'U2210001',
      eclassPassword: 'secret',
    );
    courses = testCourses;
    allAssignments = testAssignments;
    hiddenAssignmentIds = {...hiddenIds};
  }
}

void main() {
  const currentCourse = Course(
    id: '201',
    name: 'Academic English 3',
    isCurrent: true,
  );
  const pastCourse = Course(
    id: '101',
    name: 'Creative Engineering Design',
    isCurrent: false,
  );

  const currentAssign = Assignment(
    id: '201::1',
    assignId: 1,
    courseId: '201',
    courseName: 'Academic English 3',
    name: 'Solution Comparison Brief',
    due: '04.12.2026 23:55',
    dueTimestamp: 1796400000,
    status: 'No submission',
  );
  const pastAssign = Assignment(
    id: '101::9',
    assignId: 9,
    courseId: '101',
    courseName: 'Creative Engineering Design',
    name: 'Project 3',
    due: '24.05.2026 23:55',
    dueTimestamp: 1779600000,
    status: 'No submission',
  );
  const hiddenPastAssign = Assignment(
    id: '101::10',
    assignId: 10,
    courseId: '101',
    courseName: 'Creative Engineering Design',
    name: 'Old Hidden Project',
    due: '01.05.2026 23:55',
    dueTimestamp: 1777600000,
    status: 'No submission',
  );

  group('Current-semester assignment filtering', () {
    test('excludes past course assignments even when showAllCourses is true',
        () {
      final app = _SemesterTestAppState(
        testCourses: const [currentCourse, pastCourse],
        testAssignments: const [currentAssign, pastAssign, hiddenPastAssign],
        hiddenIds: const {'101::10'},
        showAllCourses: true,
      );

      expect(app.currentCourses.map((c) => c.id), ['201']);
      expect(app.activeAssignments.map((a) => a.id), ['201::1']);
      expect(app.hiddenAssignments, isEmpty);
      // Historical assignments remain available in allAssignments for CourseDetailScreen.
      expect(app.allAssignments.length, 3);
    });

    test('falls back to all assignments when courses list is empty or none current',
        () {
      final noCoursesApp = _SemesterTestAppState(
        testCourses: const [],
        testAssignments: const [currentAssign, pastAssign],
      );
      expect(noCoursesApp.activeAssignments.length, 2);

      final allArchivedApp = _SemesterTestAppState(
        testCourses: const [pastCourse],
        testAssignments: const [pastAssign],
      );
      expect(allArchivedApp.activeAssignments.map((a) => a.id), ['101::9']);
    });

    testWidgets('AssignmentsScreen hides past-semester course tasks',
        (tester) async {
      final app = _SemesterTestAppState(
        testCourses: const [currentCourse, pastCourse],
        testAssignments: const [currentAssign, pastAssign],
        showAllCourses: true,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: app,
          child: MaterialApp(
            theme: AppTheme.buildTheme(AppTheme.lightColorScheme),
            home: const AssignmentsScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Solution Comparison Brief'), findsOneWidget);
      expect(find.text('Project 3'), findsNothing);
      expect(find.text('Creative Engineering Design'), findsNothing);
    });
  });
}
