import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:inhahub/models/models.dart';
import 'package:inhahub/services/timetable_service.dart';
import 'package:inhahub/state/app_state.dart';
import 'package:inhahub/ui/screens/courses_screen.dart';
import 'package:inhahub/ui/screens/timetable_screen.dart';
import 'package:inhahub/ui/theme/app_theme.dart';

class _BreakTestAppState extends AppState {
  _BreakTestAppState({String language = 'en', String group = 'SOCIE 22-01'}) {
    isInitializing = false;
    credentials = const UserCredentials(
      studentId: 'U2210001',
      eclassPassword: 'secret',
    );
    settings = AppSettings(
      language: language,
      timetableGroup: group,
    );
    courses = const [
      Course(id: '101', name: 'Data Structures & Algorithms', isCurrent: true),
    ];
    timetableEntries = const [
      ScheduleEntry(
        cardId: 'c1',
        lessonId: 'l1',
        days: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
        periodStart: '09:00',
        periodEnd: '10:20',
        subject: 'Data Structure',
        teachers: ['Prof. Kim'],
        classes: ['SOCIE 22-01'],
        classrooms: ['B201 (90)'],
      ),
    ];
  }

  @override
  Future<void> syncCourses({bool silent = false}) async {}

  @override
  Future<void> syncTimetable({bool silent = false}) async {}

  @override
  Future<void> updateSettings(AppSettings updated) async {
    settings = updated;
    notifyListeners();
  }
}

Widget _wrap(AppState app, Widget child, {bool dark = false}) {
  return ChangeNotifierProvider<AppState>.value(
    value: app,
    child: MaterialApp(
      theme: AppTheme.buildTheme(AppTheme.lightColorScheme),
      darkTheme: AppTheme.buildTheme(AppTheme.darkColorScheme),
      themeMode: dark ? ThemeMode.dark : ThemeMode.light,
      home: child,
    ),
  );
}

void main() {
  group('TimetableService break window', () {
    test('activeBreakPeriod matches exam week and winter break boundaries', () {
      expect(
        TimetableService.activeBreakPeriod(
          nowOverride: DateTime(2026, 12, 13, 23, 59),
        ),
        isNull,
      );
      expect(
        TimetableService.activeBreakPeriod(
          nowOverride: DateTime(2026, 12, 14, 0, 0),
        ),
        TimetableBreakPeriod.exams,
      );
      expect(
        TimetableService.activeBreakPeriod(
          nowOverride: DateTime(2026, 12, 20, 23, 59),
        ),
        TimetableBreakPeriod.exams,
      );
      expect(
        TimetableService.activeBreakPeriod(
          nowOverride: DateTime(2026, 12, 21, 0, 0),
        ),
        TimetableBreakPeriod.winterBreak,
      );
      expect(
        TimetableService.activeBreakPeriod(
          nowOverride: DateTime(2027, 1, 10, 23, 59),
        ),
        TimetableBreakPeriod.winterBreak,
      );
      expect(
        TimetableService.activeBreakPeriod(
          nowOverride: DateTime(2027, 1, 11, 0, 0),
        ),
        isNull,
      );
    });

    test('findNextLesson returns null during break and resumes on Jan 11', () {
      const entries = [
        ScheduleEntry(
          cardId: 'c1',
          lessonId: 'l1',
          days: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
          periodStart: '09:00',
          periodEnd: '10:20',
          subject: 'Data Structure',
          teachers: ['Prof. Kim'],
          classes: ['SOCIE 22-01'],
          classrooms: ['B201'],
        ),
      ];

      expect(
        TimetableService.findNextLesson(
          entries,
          nowOverride: DateTime(2026, 12, 15, 8, 30),
        ),
        isNull,
      );
      expect(
        TimetableService.findNextLesson(
          entries,
          nowOverride: DateTime(2026, 12, 22, 8, 30),
        ),
        isNull,
      );

      final resumed = TimetableService.findNextLesson(
        entries,
        nowOverride: DateTime(2027, 1, 11, 8, 30),
      );
      expect(resumed, isNotNull);
      expect(resumed!.$1.subject, 'Data Structure');
      expect(resumed.$2, 'Mon');
      expect(resumed.$3, 30);
    });
  });

  group('Break UI on TimetableScreen and CoursesScreen', () {
    testWidgets(
        'TimetableScreen hides classes and shows exam/break wishes in RU/EN, then restores on Jan 11',
        (tester) async {
      final app = _BreakTestAppState(language: 'ru');

      // Exam week (Dec 15, 2026) - RU
      await tester.pumpWidget(
        _wrap(app, TimetableScreen(nowOverride: DateTime(2026, 12, 15, 10, 0))),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('timetable_break_card')), findsOneWidget);
      expect(find.text('Экзаменационная неделя'), findsOneWidget);
      expect(find.textContaining('отличной сдачи всех экзаменов'), findsOneWidget);
      expect(find.text('Data Structure'), findsNothing);
      expect(find.byKey(const ValueKey('timetable_edit_mode_btn')), findsNothing);

      // Winter break (Dec 22, 2026) - RU (dark)
      await tester.pumpWidget(
        _wrap(
          app,
          TimetableScreen(nowOverride: DateTime(2026, 12, 22, 10, 0)),
          dark: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Каникулы до 11.01'), findsOneWidget);
      expect(find.textContaining('хорошо провести каникулы'), findsOneWidget);
      expect(find.text('Data Structure'), findsNothing);

      // Winter break (Dec 22, 2026) - EN
      app.settings = app.settings.copyWith(language: 'en');
      await tester.pumpWidget(
        _wrap(app, TimetableScreen(nowOverride: DateTime(2026, 12, 22, 10, 0))),
      );
      await tester.pumpAndSettle();

      expect(find.text('Winter Break until Jan 11'), findsOneWidget);
      expect(find.textContaining('restful break'), findsOneWidget);
      expect(find.text('Data Structure'), findsNothing);

      // Post-break (Jan 11, 2027) - classes return automatically
      await tester.pumpWidget(
        _wrap(app, TimetableScreen(nowOverride: DateTime(2027, 1, 11, 8, 30))),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('timetable_break_card')), findsNothing);
      expect(find.text('Data Structure'), findsAtLeastNWidgets(1));
      expect(find.byKey(const ValueKey('timetable_edit_mode_btn')), findsOneWidget);
    });

    testWidgets('CoursesScreen glance card shows exam and winter break wishes in RU/EN',
        (tester) async {
      final app = _BreakTestAppState(language: 'ru');

      await tester.pumpWidget(
        _wrap(app, CoursesScreen(nowOverride: DateTime(2026, 12, 15, 10, 0))),
      );
      await tester.pumpAndSettle();

      expect(find.text('ЭКЗАМЕНЫ'), findsOneWidget);
      expect(find.text('Экзаменационная неделя'), findsOneWidget);
      expect(find.textContaining('отличной сдачи всех экзаменов'), findsOneWidget);

      await tester.pumpWidget(
        _wrap(app, CoursesScreen(nowOverride: DateTime(2026, 12, 22, 10, 0))),
      );
      await tester.pumpAndSettle();

      expect(find.text('КАНИКУЛЫ'), findsOneWidget);
      expect(find.text('Каникулы до 11.01'), findsOneWidget);
      expect(find.textContaining('хорошо провести каникулы'), findsOneWidget);

      app.settings = app.settings.copyWith(language: 'en');
      await tester.pumpWidget(
        _wrap(app, CoursesScreen(nowOverride: DateTime(2026, 12, 15, 10, 0))),
      );
      await tester.pumpAndSettle();

      expect(find.text('EXAMS'), findsOneWidget);
      expect(find.text('Exam Week'), findsOneWidget);
    });

    testWidgets(
        'TimetableScreen break cards meet a11y guidelines (light, dark & 2.0x text)',
        (tester) async {
      for (final date in [
        DateTime(2026, 12, 15, 10, 0),
        DateTime(2026, 12, 22, 10, 0),
      ]) {
        for (final scenario in [
          (dark: false, scale: 1.0),
          (dark: true, scale: 1.0),
          (dark: false, scale: 2.0),
        ]) {
          final app = _BreakTestAppState(language: 'ru');
          final handle = tester.ensureSemantics();
          tester.view.physicalSize = const Size(412, 915);
          tester.view.devicePixelRatio = 1.0;
          tester.platformDispatcher.textScaleFactorTestValue = scenario.scale;
          try {
            await tester.pumpWidget(
              _wrap(
                app,
                TimetableScreen(nowOverride: date),
                dark: scenario.dark,
              ),
            );
            await tester.pumpAndSettle();

            await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
            await expectLater(tester, meetsGuideline(labeledTapTargetGuideline));
            await expectLater(tester, meetsGuideline(textContrastGuideline));
          } finally {
            tester.view.resetPhysicalSize();
            tester.view.resetDevicePixelRatio();
            tester.platformDispatcher.clearTextScaleFactorTestValue();
            handle.dispose();
          }
        }
      }
    });
  });
}
