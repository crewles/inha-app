import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:inhahub/models/models.dart';
import 'package:inhahub/services/timetable_service.dart';
import 'package:inhahub/state/app_state.dart';
import 'package:inhahub/ui/screens/timetable_screen.dart';
import 'package:inhahub/ui/theme/app_theme.dart';

class InMemoryTimetableAppState extends AppState {
  int clearCacheCalls = 0;

  InMemoryTimetableAppState({
    String group = 'SOCIE 22-01',
    List<ScheduleEntry>? entries,
  }) {
    isInitializing = false;
    credentials = const UserCredentials(
      studentId: 'U2210001',
      eclassPassword: 'secret',
    );
    settings = AppSettings(
      language: 'en',
      timetableGroup: group,
    );
    courses = const [
      Course(id: '101', name: 'Data Structures & Algorithms', isCurrent: true),
      Course(id: '102', name: 'Operating Systems', isCurrent: true),
      Course(id: '103', name: 'Computer Networks', isCurrent: true),
    ];
    timetableEntries = entries ??
        const [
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
          ScheduleEntry(
            cardId: 'c2',
            lessonId: 'l2',
            days: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
            periodStart: '10:30',
            periodEnd: '11:50',
            subject: 'Operating Systems',
            teachers: ['Prof. Alimov'],
            classes: ['SOCIE 22-01'],
            classrooms: ['A304 (45)'],
          ),
          ScheduleEntry(
            cardId: 'c_other',
            lessonId: 'l_other',
            days: ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
            periodStart: '13:30',
            periodEnd: '14:50',
            subject: 'Computer Networks',
            teachers: ['Prof. Lee'],
            classes: ['SOCIE 22-02'],
            classrooms: ['B305 (60)'],
          ),
        ];
  }

  @override
  Future<void> updateSettings(AppSettings updated) async {
    settings = updated;
    notifyListeners();
  }

  @override
  Future<void> syncTimetable({bool silent = false}) async {}

  @override
  Future<void> autoDetectTimetableGroupIfNeeded({
    bool refreshHints = false,
  }) async {}

  @override
  Future<void> clearCache() async {
    clearCacheCalls++;
    timetableEntries = [];
    notifyListeners();
  }

  @override
  Future<void> hideTimetableEntry(ScheduleEntry entry) async {
    if (entry.source == ScheduleEntrySource.custom) {
      final targetId = entry.customizationId ?? entry.cardId;
      timetableCustomizations =
          timetableCustomizations.where((c) => c.id != targetId).toList();
      notifyListeners();
      return;
    }
    final existing = timetableCustomizations
        .where((c) => c.id == entry.customizationId)
        .firstOrNull;
    if (existing != null &&
        existing.type == TimetableCustomizationType.importEntry) {
      timetableCustomizations =
          timetableCustomizations.where((c) => c.id != existing.id).toList();
      notifyListeners();
      return;
    }
    final base = timetableEntries
            .where((e) => e.cardId == entry.cardId)
            .firstOrNull ??
        entry;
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
    );
    timetableCustomizations = [
      ...timetableCustomizations.where((c) => c.id != item.id),
      item,
    ];
    notifyListeners();
  }

  @override
  Future<void> unhideTimetableEntry(String customizationId) async {
    timetableCustomizations =
        timetableCustomizations.where((c) => c.id != customizationId).toList();
    notifyListeners();
  }

  @override
  Future<void> restoreAllHiddenTimetableEntries() async {
    timetableCustomizations = timetableCustomizations
        .where((c) => c.type != TimetableCustomizationType.hide)
        .toList();
    notifyListeners();
  }

  @override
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
    final cleanDays = TimetableService.sanitizeDays(days);
    final existing = timetableCustomizations
        .where((c) => c.id == original.customizationId)
        .firstOrNull;
    if (existing != null &&
        (existing.type == TimetableCustomizationType.custom ||
            existing.type == TimetableCustomizationType.importEntry)) {
      final updated = existing.copyWith(
        subject: subject.trim(),
        days: cleanDays,
        periodStart: periodStart.trim(),
        periodEnd: periodEnd.trim(),
        classrooms: classrooms,
        teachers: teachers,
        note: note.trim(),
        hasFieldEdits: true,
      );
      timetableCustomizations = [
        for (final c in timetableCustomizations)
          if (c.id == updated.id) updated else c,
      ];
      notifyListeners();
      return;
    }

    final base = timetableEntries
            .where((e) => e.cardId == original.cardId)
            .firstOrNull ??
        original;
    final item = TimetableCustomization(
      id: 'override::${base.cardId}',
      type: TimetableCustomizationType.override,
      targetCardId: base.cardId,
      signature: TimetableService.entrySignature(base),
      subject: subject.trim(),
      days: cleanDays,
      periodStart: periodStart.trim(),
      periodEnd: periodEnd.trim(),
      teachers: teachers,
      classrooms: classrooms,
      classes: base.classes,
      note: note.trim(),
      hasFieldEdits: true,
    );
    timetableCustomizations = [
      ...timetableCustomizations.where((c) => c.id != item.id),
      item,
    ];
    notifyListeners();
  }

  @override
  Future<bool> revertTimetableEntry(ScheduleEntry entry) async {
    final existing = timetableCustomizations
        .where((c) => c.id == entry.customizationId)
        .firstOrNull;
    if (existing == null) return false;
    if (existing.type == TimetableCustomizationType.override) {
      timetableCustomizations =
          timetableCustomizations.where((c) => c.id != existing.id).toList();
      notifyListeners();
      return true;
    }
    if (existing.type == TimetableCustomizationType.importEntry) {
      final live = timetableEntries
              .where((e) => e.cardId == existing.targetCardId)
              .firstOrNull ??
          timetableEntries
              .where((e) =>
                  TimetableService.entrySignature(e) == existing.signature)
              .firstOrNull;
      if (live == null) return false;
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
      );
      timetableCustomizations = [
        for (final c in timetableCustomizations)
          if (c.id == reverted.id) reverted else c,
      ];
      notifyListeners();
      return true;
    }
    return false;
  }

  @override
  Future<void> addCustomTimetableEntry({
    required String subject,
    required List<String> days,
    required String periodStart,
    required String periodEnd,
    required List<String> classrooms,
    required List<String> teachers,
    required String note,
  }) async {
    final id = 'custom::${DateTime.now().microsecondsSinceEpoch}';
    final item = TimetableCustomization(
      id: id,
      type: TimetableCustomizationType.custom,
      subject: subject.trim(),
      days: TimetableService.sanitizeDays(days),
      periodStart: periodStart.trim(),
      periodEnd: periodEnd.trim(),
      teachers: teachers,
      classrooms: classrooms,
      note: note.trim(),
      hasFieldEdits: true,
    );
    timetableCustomizations = [...timetableCustomizations, item];
    notifyListeners();
  }

  @override
  Future<int> importTimetableEntries(List<ScheduleEntry> entries) async {
    var added = 0;
    final next = List<TimetableCustomization>.from(timetableCustomizations);
    for (final e in entries) {
      final id = 'import::${e.cardId}';
      if (next.any((c) => c.id == id)) continue;
      next.add(
        TimetableCustomization(
          id: id,
          type: TimetableCustomizationType.importEntry,
          targetCardId: e.cardId,
          signature: TimetableService.entrySignature(e),
          subject: e.subject,
          days: TimetableService.sanitizeDays(e.days),
          periodStart: e.periodStart,
          periodEnd: e.periodEnd,
          teachers: e.teachers,
          classrooms: e.classrooms,
          classes: e.classes,
          hasFieldEdits: false,
        ),
      );
      added++;
    }
    timetableCustomizations = next;
    notifyListeners();
    return added;
  }

  @override
  Future<void> resetTimetableCustomizations({bool keepCustom = false}) async {
    timetableCustomizations = keepCustom
        ? timetableCustomizations
            .where((c) => c.type == TimetableCustomizationType.custom)
            .toList()
        : [];
    timetableUpdateNoticeTtNum = '';
    notifyListeners();
  }

  @override
  Future<void> dismissTimetableUpdateNotice() async {
    timetableUpdateNoticeTtNum = '';
    notifyListeners();
  }

  @override
  Future<void> changeTimetableGroup(
    String newGroup, {
    bool resetCustomizations = false,
  }) async {
    if (resetCustomizations) {
      timetableCustomizations = [];
      timetableUpdateNoticeTtNum = '';
    }
    await updateSettings(
      settings.copyWith(
        timetableGroup: newGroup,
        timetableGroupAutoDetected: false,
      ),
    );
  }
}

Widget _wrapTimetable(AppState app, Widget child, {bool dark = false}) {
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
  group('TimetableCustomization unit tests', () {
    test('toMap and fromMap roundtrip preserves all 4 types', () {
      for (final type in TimetableCustomizationType.values) {
        final orig = TimetableCustomization(
          id: '${type.dbValue}::1',
          type: type,
          targetCardId:
              type == TimetableCustomizationType.custom ? null : 'card_1',
          signature: 'algorithms|socie 22-01|Mon|09:00|10:20',
          subject: 'Algorithms',
          days: const ['Mon', 'Wed'],
          periodStart: '09:00',
          periodEnd: '10:20',
          teachers: const ['Prof. Kim'],
          classrooms: const ['B201'],
          classes: const ['SOCIE 22-01'],
          note: 'Bring laptop',
          hasFieldEdits: type == TimetableCustomizationType.override ||
              type == TimetableCustomizationType.custom,
          createdAt: 100,
          updatedAt: 200,
        );
        final roundtrip = TimetableCustomization.fromMap(orig.toMap());
        expect(roundtrip.id, orig.id);
        expect(roundtrip.type, orig.type);
        expect(roundtrip.targetCardId, orig.targetCardId);
        expect(roundtrip.signature, orig.signature);
        expect(roundtrip.subject, orig.subject);
        expect(roundtrip.days, orig.days);
        expect(roundtrip.periodStart, orig.periodStart);
        expect(roundtrip.periodEnd, orig.periodEnd);
        expect(roundtrip.teachers, orig.teachers);
        expect(roundtrip.classrooms, orig.classrooms);
        expect(roundtrip.classes, orig.classes);
        expect(roundtrip.note, orig.note);
        expect(roundtrip.hasFieldEdits, orig.hasFieldEdits);
        expect(roundtrip.createdAt, orig.createdAt);
        expect(roundtrip.updatedAt, orig.updatedAt);
      }
    });

    test('entrySignature is deterministic regardless of class/day ordering', () {
      const a = ScheduleEntry(
        cardId: 'c1',
        lessonId: 'l1',
        days: ['Fri', 'Mon', 'Sun'],
        periodStart: ' 09:00 ',
        periodEnd: '10:20',
        subject: '  Data   Structures ',
        teachers: ['Prof. Kim'],
        classes: ['SOCIE 22-02', 'socie 22-01'],
        classrooms: ['B201'],
      );
      const b = ScheduleEntry(
        cardId: 'c99',
        lessonId: 'l99',
        days: ['Mon', 'Fri'],
        periodStart: '09:00',
        periodEnd: '10:20',
        subject: 'data structures',
        teachers: ['Other'],
        classes: ['SOCIE 22-01', 'SOCIE 22-02'],
        classrooms: ['A101'],
      );
      expect(TimetableService.entrySignature(a),
          TimetableService.entrySignature(b));
      expect(TimetableService.entrySignature(a),
          'data structures|socie 22-01,socie 22-02|Mon,Fri|09:00|10:20');
    });

    test(
        'resolveEffectiveTimetable applies hide, override, import (live + fallback), and custom',
        () {
      const e1 = ScheduleEntry(
        cardId: 'c1',
        lessonId: 'l1',
        days: ['Mon', 'Wed'],
        periodStart: '09:00',
        periodEnd: '10:20',
        subject: 'Data Structure',
        teachers: ['Prof. Kim'],
        classes: ['SOCIE 22-01'],
        classrooms: ['B201'],
      );
      const e2 = ScheduleEntry(
        cardId: 'c2',
        lessonId: 'l2',
        days: ['Tue'],
        periodStart: '10:30',
        periodEnd: '11:50',
        subject: 'Operating Systems',
        teachers: ['Prof. Alimov'],
        classes: ['SOCIE 22-01'],
        classrooms: ['A304'],
      );
      const eOtherLive = ScheduleEntry(
        cardId: 'c3',
        lessonId: 'l3',
        days: ['Thu'],
        periodStart: '13:30',
        periodEnd: '14:50',
        subject: 'Computer Networks',
        teachers: ['Prof. Lee Updated'],
        classes: ['SOCIE 22-02'],
        classrooms: ['B305'],
      );
      const vanishedCard = ScheduleEntry(
        cardId: 'c_gone',
        lessonId: 'l_gone',
        days: ['Fri'],
        periodStart: '15:00',
        periodEnd: '16:20',
        subject: 'AI Seminar',
        teachers: ['Prof. Pak'],
        classes: ['CSE 23-01'],
        classrooms: ['A101'],
      );

      final customizations = [
        TimetableCustomization(
          id: 'hide::c2',
          type: TimetableCustomizationType.hide,
          targetCardId: 'c2',
          signature: TimetableService.entrySignature(e2),
          subject: e2.subject,
          days: e2.days,
          periodStart: e2.periodStart,
          periodEnd: e2.periodEnd,
          classes: e2.classes,
        ),
        TimetableCustomization(
          id: 'override::c1',
          type: TimetableCustomizationType.override,
          targetCardId: 'c1',
          signature: TimetableService.entrySignature(e1),
          subject: 'Algorithms (My Section)',
          days: const ['Mon'],
          periodStart: '09:00',
          periodEnd: '10:20',
          teachers: const ['Prof. Kim'],
          classrooms: const ['B205'],
          classes: e1.classes,
          note: 'Bring laptop',
          hasFieldEdits: true,
        ),
        TimetableCustomization(
          id: 'import::c3',
          type: TimetableCustomizationType.importEntry,
          targetCardId: 'c3',
          signature: 'old_sig',
          subject: 'Computer Networks',
          days: const ['Thu'],
          periodStart: '13:30',
          periodEnd: '14:50',
          teachers: const ['Prof. Lee Old'],
          classrooms: const ['B100'],
          classes: const ['SOCIE 22-02'],
          hasFieldEdits: false,
        ),
        TimetableCustomization(
          id: 'import::c_gone',
          type: TimetableCustomizationType.importEntry,
          targetCardId: 'c_gone',
          signature: TimetableService.entrySignature(vanishedCard),
          subject: vanishedCard.subject,
          days: vanishedCard.days,
          periodStart: vanishedCard.periodStart,
          periodEnd: vanishedCard.periodEnd,
          teachers: vanishedCard.teachers,
          classrooms: vanishedCard.classrooms,
          classes: vanishedCard.classes,
          hasFieldEdits: false,
        ),
        const TimetableCustomization(
          id: 'custom::1',
          type: TimetableCustomizationType.custom,
          subject: 'Capstone Sync',
          days: ['Fri', 'Sat', 'Sun'],
          periodStart: '12:00',
          periodEnd: '13:00',
          teachers: ['Mentor'],
          classrooms: ['Lab 2'],
          note: 'Team meeting',
          hasFieldEdits: true,
        ),
      ];

      final resolved = TimetableService.resolveEffectiveTimetable(
        allEntries: [e1, e2, eOtherLive],
        group: 'SOCIE 22-01',
        customizations: customizations,
      );

      expect(resolved.length, 4);
      expect(resolved.any((e) => e.cardId == 'c2'), isFalse);

      final edited = resolved.firstWhere((e) => e.cardId == 'c1');
      expect(edited.source, ScheduleEntrySource.edited);
      expect(edited.subject, 'Algorithms (My Section)');
      expect(edited.classrooms, ['B205']);
      expect(edited.note, 'Bring laptop');

      // Live EduPage updates flow into unedited imported cards.
      final importedLive = resolved.firstWhere((e) => e.cardId == 'c3');
      expect(importedLive.source, ScheduleEntrySource.imported);
      expect(importedLive.teachers, ['Prof. Lee Updated']);
      expect(importedLive.classrooms, ['B305']);
      expect(importedLive.sourceGroup, 'SOCIE 22-02');

      // Missing EduPage card falls back to stored snapshot.
      final importedFallback = resolved.firstWhere((e) => e.cardId == 'c_gone');
      expect(importedFallback.subject, 'AI Seminar');

      // Custom class strips Sat/Sun (Mon-Fri only).
      final custom = resolved.firstWhere((e) => e.cardId == 'custom::1');
      expect(custom.source, ScheduleEntrySource.custom);
      expect(custom.days, ['Fri']);
      expect(custom.note, 'Team meeting');
    });

    test('resolveEffectiveTimetable works with empty group (no base group)', () {
      const customOnly = TimetableCustomization(
        id: 'custom::10',
        type: TimetableCustomizationType.custom,
        subject: 'Independent Study',
        days: ['Wed'],
        periodStart: '14:00',
        periodEnd: '15:20',
        hasFieldEdits: true,
      );
      final resolved = TimetableService.resolveEffectiveTimetable(
        allEntries: const [],
        group: '',
        customizations: const [customOnly],
      );
      expect(resolved.length, 1);
      expect(resolved.first.subject, 'Independent Study');
    });

    test('rebindCustomizations rebinds shifted card_ids via signature/relaxed match',
        () {
      const oldCard = ScheduleEntry(
        cardId: 'old_1',
        lessonId: 'l1',
        days: ['Mon'],
        periodStart: '09:00',
        periodEnd: '10:20',
        subject: 'Data Structure',
        teachers: ['Prof. Kim'],
        classes: ['SOCIE 22-01'],
        classrooms: ['B201'],
      );
      const newCard = ScheduleEntry(
        cardId: 'new_99',
        lessonId: 'l99',
        days: ['Mon'],
        periodStart: '09:00',
        periodEnd: '10:20',
        subject: 'Data Structure',
        teachers: ['Prof. Kim'],
        classes: ['SOCIE 22-01'],
        classrooms: ['B209'],
      );
      final imp = TimetableCustomization(
        id: 'import::old_1',
        type: TimetableCustomizationType.importEntry,
        targetCardId: 'old_1',
        signature: TimetableService.entrySignature(oldCard),
        subject: oldCard.subject,
        days: oldCard.days,
        periodStart: oldCard.periodStart,
        periodEnd: oldCard.periodEnd,
        teachers: oldCard.teachers,
        classrooms: oldCard.classrooms,
        classes: oldCard.classes,
      );

      final (rebound, changed) = TimetableService.rebindCustomizations(
        customizations: [imp],
        freshEntries: const [newCard],
      );
      expect(changed.length, 1);
      expect(rebound.first.targetCardId, 'new_99');
      expect(rebound.first.classrooms, ['B209']);
    });

    test('findOverlappingEntries detects overlaps and ignores adjacent slots', () {
      const existing = [
        ScheduleEntry(
          cardId: 'c1',
          lessonId: 'l1',
          days: ['Mon', 'Wed'],
          periodStart: '09:00',
          periodEnd: '10:20',
          subject: 'Math',
          teachers: [],
          classes: ['G1'],
          classrooms: [],
        ),
      ];

      expect(
        TimetableService.findOverlappingEntries(
          existing: existing,
          days: const ['Mon'],
          periodStart: '10:20',
          periodEnd: '11:40',
        ),
        isEmpty,
      );
      expect(
        TimetableService.findOverlappingEntries(
          existing: existing,
          days: const ['Tue'],
          periodStart: '09:30',
          periodEnd: '10:30',
        ),
        isEmpty,
      );
      final hits = TimetableService.findOverlappingEntries(
        existing: existing,
        days: const ['Wed'],
        periodStart: '10:00',
        periodEnd: '11:00',
      );
      expect(hits.length, 1);
      expect(hits.first.subject, 'Math');

      // Excludes self when editing.
      expect(
        TimetableService.findOverlappingEntries(
          existing: existing,
          days: const ['Mon'],
          periodStart: '09:00',
          periodEnd: '10:20',
          excludeCardId: 'c1',
        ),
        isEmpty,
      );
    });

    test(
        'rebindCustomizations rebinds edited override and import via original signature when card_id shifts',
        () {
      const origBase = ScheduleEntry(
        cardId: 'old_base',
        lessonId: 'l1',
        days: ['Mon', 'Wed'],
        periodStart: '09:00',
        periodEnd: '10:20',
        subject: 'Data Structure',
        teachers: ['Prof. Kim'],
        classes: ['SOCIE 22-01'],
        classrooms: ['B201'],
      );
      const origImport = ScheduleEntry(
        cardId: 'old_imp',
        lessonId: 'l2',
        days: ['Tue'],
        periodStart: '13:30',
        periodEnd: '14:50',
        subject: 'Computer Networks',
        teachers: ['Prof. Lee'],
        classes: ['SOCIE 22-02'],
        classrooms: ['B305'],
      );
      // Fresh EduPage export shifted card_ids and changed end time / days slightly,
      // forcing relaxed matching via original signature.
      const freshBase = ScheduleEntry(
        cardId: 'new_base',
        lessonId: 'l1',
        days: ['Mon'],
        periodStart: '09:00',
        periodEnd: '10:25',
        subject: 'Data Structure',
        teachers: ['Prof. Kim'],
        classes: ['SOCIE 22-01'],
        classrooms: ['B201'],
      );
      const freshImport = ScheduleEntry(
        cardId: 'new_imp',
        lessonId: 'l2',
        days: ['Tue', 'Thu'],
        periodStart: '13:30',
        periodEnd: '14:55',
        subject: 'Computer Networks',
        teachers: ['Prof. Lee'],
        classes: ['SOCIE 22-02'],
        classrooms: ['B305'],
      );

      final editedOverride = TimetableCustomization(
        id: 'override::old_base',
        type: TimetableCustomizationType.override,
        targetCardId: 'old_base',
        signature: TimetableService.entrySignature(origBase),
        subject: 'Renamed Algo Lab',
        days: const ['Fri'],
        periodStart: '16:30',
        periodEnd: '17:50',
        teachers: const ['Prof. Kim'],
        classrooms: const ['Lab 1'],
        classes: origBase.classes,
        hasFieldEdits: true,
      );
      final editedImport = TimetableCustomization(
        id: 'import::old_imp',
        type: TimetableCustomizationType.importEntry,
        targetCardId: 'old_imp',
        signature: TimetableService.entrySignature(origImport),
        subject: 'Custom Networks Slot',
        days: const ['Thu'],
        periodStart: '15:00',
        periodEnd: '16:20',
        teachers: const ['Prof. Lee'],
        classrooms: const ['A101'],
        classes: origImport.classes,
        hasFieldEdits: true,
      );

      final (rebound, changed) = TimetableService.rebindCustomizations(
        customizations: [editedOverride, editedImport],
        freshEntries: const [freshBase, freshImport],
      );

      expect(changed.length, 2);
      expect(rebound[0].targetCardId, 'new_base');
      expect(rebound[0].subject, 'Renamed Algo Lab');
      expect(rebound[0].days, ['Fri']);
      expect(rebound[1].targetCardId, 'new_imp');
      expect(rebound[1].subject, 'Custom Networks Slot');
      expect(rebound[1].days, ['Thu']);
    });

    test(
        'revertTimetableEntry returns false and preserves edits when live entry is missing',
        () async {
      final app = InMemoryTimetableAppState();
      final other = app.timetableEntries.last;
      await app.importTimetableEntries([other]);
      final imported = app.effectiveTimetableEntries
          .firstWhere((e) => e.cardId == other.cardId);

      await app.saveEditedTimetableEntry(
        original: imported,
        subject: 'Edited Networks',
        days: const ['Fri'],
        periodStart: '15:00',
        periodEnd: '16:20',
        classrooms: const ['A101'],
        teachers: const ['Prof. Lee'],
        note: 'Important',
      );

      await app.clearCache();
      final editedEntry = app.effectiveTimetableEntries
          .firstWhere((e) => e.cardId == other.cardId);
      final ok = await app.revertTimetableEntry(editedEntry);

      expect(ok, isFalse);
      final after = app.effectiveTimetableEntries
          .firstWhere((e) => e.cardId == other.cardId);
      expect(after.source, ScheduleEntrySource.edited);
      expect(after.subject, 'Edited Networks');
      expect(after.note, 'Important');
    });

    test('effectiveTimetableEntries memoization returns consistent results across mutations',
        () async {
      final app = InMemoryTimetableAppState();
      final first = app.effectiveTimetableEntries;
      final second = app.effectiveTimetableEntries;
      expect(identical(first, second), isTrue);

      await app.addCustomTimetableEntry(
        subject: 'Memoized Lab',
        days: const ['Fri'],
        periodStart: '15:00',
        periodEnd: '16:20',
        classrooms: const ['C101'],
        teachers: const ['Dr. B'],
        note: '',
      );
      final third = app.effectiveTimetableEntries;
      expect(identical(first, third), isFalse);
      expect(third.any((e) => e.subject == 'Memoized Lab'), isTrue);
    });

    test('matchCourse reflects edited room/time when treatEntriesAsStudentSchedule is true',
        () {
      const customSchedule = [
        ScheduleEntry(
          cardId: 'c1',
          lessonId: 'l1',
          days: ['Tue'],
          periodStart: '14:00',
          periodEnd: '15:20',
          subject: 'Operating Systems',
          teachers: ['Prof. Custom'],
          classes: ['SOCIE 22-01'],
          classrooms: ['Z999'],
          source: ScheduleEntrySource.edited,
        ),
      ];
      final info = TimetableService.matchCourse(
        'Operating Systems',
        customSchedule,
        treatEntriesAsStudentSchedule: true,
      );
      expect(info, isNotNull);
      expect(info!.teacher, 'Prof. Custom');
      expect(info.classrooms, ['Z999']);
      expect(info.daySummaries, ['Tue 14:00']);
    });
  });

  group('TimetableScreen customization widget tests', () {
    final regularSchoolDay = DateTime(2026, 11, 23, 10, 0);

    void setTallPortrait(WidgetTester tester) {
      tester.view.physicalSize = const Size(412, 1400);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    }

    testWidgets('Edit mode hides and restores a class via Hidden sheet',
        (tester) async {
      setTallPortrait(tester);
      final app = InMemoryTimetableAppState();
      await tester.pumpWidget(_wrapTimetable(
          app, TimetableScreen(nowOverride: regularSchoolDay)));
      await tester.pumpAndSettle();

      expect(find.text('Data Structure'), findsAtLeastNWidgets(1));
      expect(find.text('Operating Systems'), findsAtLeastNWidgets(1));

      // Enter Edit Mode.
      await tester.tap(find.byKey(const ValueKey('timetable_edit_mode_btn')));
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('timetable_edit_toolbar')),
          findsOneWidget);

      // Hide Operating Systems.
      final removeC2 = find.byKey(const ValueKey('remove_row_btn_c2'));
      await tester.tap(removeC2);
      await tester.pumpAndSettle();
      expect(find.text('Operating Systems'), findsNothing);
      final hiddenBtn =
          find.byKey(const ValueKey('timetable_hidden_classes_btn'));
      expect(hiddenBtn, findsOneWidget);

      // Open Hidden sheet and restore it.
      await tester.tap(hiddenBtn);
      await tester.pumpAndSettle();
      expect(find.byKey(const ValueKey('restore_hidden_c2')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('restore_hidden_c2')));
      await tester.pumpAndSettle();
      // Close sheet by popping route.
      Navigator.of(tester.element(find.byType(TimetableScreen))).pop();
      await tester.pumpAndSettle();

      expect(find.text('Operating Systems'), findsAtLeastNWidgets(1));
    });

    testWidgets(
        'Custom class note is visible in normal mode while badges stay hidden until Edit Mode',
        (tester) async {
      setTallPortrait(tester);
      final app = InMemoryTimetableAppState();
      await app.addCustomTimetableEntry(
        subject: 'Robotics Lab',
        days: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
        periodStart: '15:00',
        periodEnd: '16:20',
        classrooms: const ['Lab 4'],
        teachers: const ['Dr. Uz'],
        note: 'Bring soldering kit',
      );

      await tester.pumpWidget(_wrapTimetable(
          app, TimetableScreen(nowOverride: regularSchoolDay)));
      await tester.pumpAndSettle();

      expect(find.text('Robotics Lab'), findsAtLeastNWidgets(1));
      expect(find.text('Bring soldering kit'), findsOneWidget);
      expect(find.text('Custom'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('timetable_edit_mode_btn')));
      await tester.pumpAndSettle();
      expect(find.text('Custom'), findsOneWidget);
    });

    testWidgets('EduPage class picker searches and multi-selects classes',
        (tester) async {
      setTallPortrait(tester);
      final app = InMemoryTimetableAppState();
      await tester.pumpWidget(_wrapTimetable(
          app, TimetableScreen(nowOverride: regularSchoolDay)));
      await tester.pumpAndSettle();

      expect(find.text('Computer Networks'), findsNothing);

      await tester.tap(find.byKey(const ValueKey('timetable_edit_mode_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('timetable_add_class_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('add_choice_edupage')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('edupage_picker_search')),
        'Networks',
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('picker_item_c_other')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('edupage_picker_add_btn')));
      await tester.pumpAndSettle();

      expect(find.text('Computer Networks'), findsOneWidget);
    });

    testWidgets('Manual custom class creation via Editor sheet saves and renders',
        (tester) async {
      setTallPortrait(tester);
      final app = InMemoryTimetableAppState();
      await tester.pumpWidget(_wrapTimetable(
          app, TimetableScreen(nowOverride: regularSchoolDay)));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('timetable_edit_mode_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('timetable_add_class_btn')));
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('add_choice_custom')));
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byKey(const ValueKey('editor_subject_field')),
        'Thesis Club',
      );
      await tester.enterText(
        find.byKey(const ValueKey('editor_note_field')),
        'Draft slides',
      );
      await tester.pumpAndSettle();

      final saveBtn = find.byKey(const ValueKey('editor_save_btn'));
      await tester.ensureVisible(saveBtn);
      await tester.tap(saveBtn);
      await tester.pumpAndSettle();

      expect(find.text('Thesis Club'), findsOneWidget);
      expect(find.text('Draft slides'), findsOneWidget);
    });

    testWidgets('Group switch shows keep/reset edits dialog when customizations exist',
        (tester) async {
      setTallPortrait(tester);
      final app = InMemoryTimetableAppState();
      await app.addCustomTimetableEntry(
        subject: 'Personal Lab',
        days: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
        periodStart: '16:30',
        periodEnd: '17:50',
        classrooms: const ['B102'],
        teachers: const [],
        note: '',
      );

      await tester.pumpWidget(_wrapTimetable(
          app, TimetableScreen(nowOverride: regularSchoolDay)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('SOCIE 22-01'));
      await tester.pumpAndSettle();

      await tester.tap(find.text('SOCIE 22-02'));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('group_switch_keep_btn')),
          findsOneWidget);
      expect(find.byKey(const ValueKey('group_switch_reset_btn')),
          findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('group_switch_keep_btn')));
      await tester.pumpAndSettle();

      expect(app.settings.timetableGroup, 'SOCIE 22-02');
      expect(find.text('Personal Lab'), findsAtLeastNWidgets(1));
    });

    testWidgets('Long press opens quick action sheet in normal mode',
        (tester) async {
      final app = InMemoryTimetableAppState();
      await tester.pumpWidget(_wrapTimetable(
          app, TimetableScreen(nowOverride: regularSchoolDay)));
      await tester.pumpAndSettle();

      await tester.longPress(find.text('Operating Systems').last);
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('entry_action_edit')), findsOneWidget);
      expect(find.byKey(const ValueKey('entry_action_remove')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('entry_action_remove')));
      await tester.pumpAndSettle();

      expect(find.text('Operating Systems'), findsNothing);
    });

    testWidgets('No-group user with custom class sees timetable instead of empty state',
        (tester) async {
      final app = InMemoryTimetableAppState(group: '');
      await app.addCustomTimetableEntry(
        subject: 'Personal Seminar',
        days: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
        periodStart: '12:00',
        periodEnd: '13:20',
        classrooms: const ['C101'],
        teachers: const ['Dr. A'],
        note: '',
      );

      await tester.pumpWidget(_wrapTimetable(
          app, TimetableScreen(nowOverride: regularSchoolDay)));
      await tester.pumpAndSettle();

      expect(find.text('No group'), findsOneWidget);
      expect(find.text('Personal Seminar'), findsAtLeastNWidgets(1));
    });

    testWidgets('EduPage update notice banner shows and dismisses cleanly',
        (tester) async {
      final app = InMemoryTimetableAppState();
      await app.hideTimetableEntry(app.timetableEntries.first);
      app.timetableUpdateNoticeTtNum = '2026_v2';

      await tester.pumpWidget(_wrapTimetable(
          app, TimetableScreen(nowOverride: regularSchoolDay)));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('timetable_updated_notice_banner')),
          findsOneWidget);
      await tester
          .tap(find.byKey(const ValueKey('timetable_updated_keep_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('timetable_updated_notice_banner')),
          findsNothing);
    });

    testWidgets(
        'TimetableScreen Edit Mode meets a11y guidelines (light, dark & 2.0x text)',
        (tester) async {
      for (final scenario in [
        (dark: false, scale: 1.0),
        (dark: true, scale: 1.0),
        (dark: false, scale: 2.0),
      ]) {
        final app = InMemoryTimetableAppState();
        await app.addCustomTimetableEntry(
          subject: 'Custom AI Lab',
          days: const ['Mon', 'Tue', 'Wed', 'Thu', 'Fri'],
          periodStart: '09:30',
          periodEnd: '10:45',
          classrooms: const ['B202'],
          teachers: const ['Prof. Test'],
          note: 'Bring laptop',
        );
        await app.hideTimetableEntry(app.timetableEntries[1]);
        app.timetableUpdateNoticeTtNum = '2026_v2';

        final handle = tester.ensureSemantics();
        tester.view.physicalSize = const Size(412, 915);
        tester.view.devicePixelRatio = 1.0;
        tester.platformDispatcher.textScaleFactorTestValue = scenario.scale;
        try {
          await tester.pumpWidget(
            _wrapTimetable(
              app,
              TimetableScreen(nowOverride: regularSchoolDay),
              dark: scenario.dark,
            ),
          );
          await tester.pumpAndSettle();
          await tester
              .tap(find.byKey(const ValueKey('timetable_edit_mode_btn')));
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
    });
  });
}
