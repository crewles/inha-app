import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:inhahub/models/models.dart';
import 'package:inhahub/services/document_scanner_service.dart';
import 'package:inhahub/state/app_state.dart';
import 'package:inhahub/ui/screens/assignment_detail_screen.dart';
import 'package:inhahub/ui/screens/document_scanner_screen.dart';
import 'package:path/path.dart' as p;
import 'package:provider/provider.dart';

class _TestAppState extends AppState {
  _TestAppState() {
    isInitializing = false;
    settings = const AppSettings(language: 'en');
    credentials = const UserCredentials(
      studentId: 'u2210001',
      eclassPassword: 'secret',
    );
    final soonTs = (DateTime.now().millisecondsSinceEpoch ~/ 1000) + 7200;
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
      ),
      Assignment(
        id: '102::2',
        assignId: 2,
        courseId: '102',
        courseName: 'Operating Systems',
        name: 'Lab 2',
        due: '25.11.2026 23:59',
        dueTimestamp: soonTs + 3600,
        status: 'No submission',
      ),
    ];
  }

  @override
  Future<void> syncAllAssignments({bool silent = false}) async {}

  @override
  Future<void> syncPrivateFiles({bool silent = false}) async {}
}

Widget _wrapApp(AppState app, Widget child) {
  return ChangeNotifierProvider<AppState>.value(
    value: app,
    child: MaterialApp(home: child),
  );
}

Future<void> _settleWithRealIo(WidgetTester tester) async {
  await tester.pump();
  for (var i = 0; i < 40; i++) {
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 15)),
    );
    await tester.pump(const Duration(milliseconds: 20));
    if (find.byType(CircularProgressIndicator).evaluate().isEmpty) {
      break;
    }
  }
  await tester.pumpAndSettle();
}

void main() {
  late Directory tempRoot;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('inha_attach_picker_');
  });

  tearDown(() async {
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  testWidgets(
      'AssignmentDetailScreen scan button names PDF as SHORTCOURSE_ASSIGNMENT_USERID.pdf',
      (tester) async {
    final cacheDir = await tester.runAsync(
      () => Directory(p.join(tempRoot.path, 'cache')).create(),
    );
    final fakePdf = File(p.join(cacheDir!.path, 'scanned.pdf'));
    await tester.runAsync(
      () => fakePdf.writeAsBytes([0x25, 0x50, 0x44, 0x46, 0x2d, 0x31, 0x2e, 0x34]),
    );

    final scanner = DocumentScannerService(
      baseDirectoryProvider: () async => tempRoot,
      isAndroidPlatform: () => true,
      scanRunner: (_) async => DocumentScanningResult(
        pdf: DocumentScanningResultPdf(pageCount: 1, uri: fakePdf.path),
        images: const [],
      ),
    );

    final app = _TestAppState();
    await tester.pumpWidget(
      _wrapApp(
        app,
        AssignmentDetailScreen(
          assignment: app.allAssignments.first,
          scannerService: scanner,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final scanBtn = find.byKey(const ValueKey('ad_scan_pdf_btn'));
    await tester.scrollUntilVisible(
      scanBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(scanBtn);
    await tester.pumpAndSettle();

    await tester.tap(scanBtn);
    await _settleWithRealIo(tester);

    expect(
      find.textContaining('DSA_Assignment_4_Red-Black_Trees_U2210001.pdf'),
      findsOneWidget,
    );
    final scans = await tester.runAsync(() => scanner.listScans());
    expect(scans!.length, 1);
    expect(scans.first.name, 'DSA_Assignment_4_Red-Black_Trees_U2210001.pdf');
  });

  testWidgets(
      'AssignmentDetailScreen picker sheet lists scans/drafts, filters, and attaches scan with formatted name',
      (tester) async {
    final scanner = DocumentScannerService(
      baseDirectoryProvider: () async => tempRoot,
      isAndroidPlatform: () => true,
    );
    final scansDir = await tester.runAsync(() => scanner.getScansDirectory());
    final savedScan =
        File(p.join(scansDir!.path, 'Scan_2026-12-03_17-00.pdf'));
    await tester.runAsync(
      () => savedScan.writeAsBytes([0x25, 0x50, 0x44, 0x46, 0x2d, 0x31]),
    );

    final draftFile = File(p.join(tempRoot.path, 'solution.cpp'));
    await tester.runAsync(
      () => draftFile.writeAsString('int main() { return 0; }'),
    );
    final draftLen = await tester.runAsync(() => draftFile.length());

    final app = _TestAppState();
    app.localDrafts = [
      LocalDraft(
        id: 1,
        assignmentId: '101::1',
        assignId: 1,
        courseId: '101',
        courseName: 'Data Structures & Algorithms',
        assignmentName: 'Assignment 4: Red-Black Trees',
        filePath: draftFile.path,
        fileName: 'solution.cpp',
        fileSize: draftLen!,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    ];
    app.eclassPrivateFiles = const [
      EclassPrivateFile(
        id: 'pf1',
        filename: 'report_notes.pdf',
        filepath: '/',
        size: 1024,
        sizeText: '1 KB',
      ),
    ];

    await tester.pumpWidget(
      _wrapApp(
        app,
        AssignmentDetailScreen(
          assignment: app.allAssignments.first,
          scannerService: scanner,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final pickBtn =
        find.byKey(const ValueKey('ad_pick_from_scans_drafts_btn'));
    await tester.scrollUntilVisible(
      pickBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(pickBtn);
    await tester.pumpAndSettle();

    await tester.tap(pickBtn);
    await _settleWithRealIo(tester);

    expect(find.text('Attach from scans & drafts'), findsOneWidget);
    expect(find.text('Scan_2026-12-03_17-00'), findsOneWidget);
    expect(find.text('solution.cpp'), findsOneWidget);
    expect(find.text('This assignment'), findsOneWidget);
    expect(find.text('report_notes.pdf'), findsOneWidget);

    // Filter to Drafts only
    await tester.tap(find.text('Drafts'));
    await tester.pumpAndSettle();
    expect(find.text('Scan_2026-12-03_17-00'), findsNothing);
    expect(find.text('solution.cpp'), findsOneWidget);

    // Filter to Scans only and pick the scan
    await tester.tap(find.text('Scans'));
    await tester.pumpAndSettle();
    expect(find.text('solution.cpp'), findsNothing);
    expect(find.text('Scan_2026-12-03_17-00'), findsOneWidget);

    await tester.tap(
      find.byKey(const ValueKey('picker_scan_Scan_2026-12-03_17-00.pdf')),
    );
    await tester.pumpAndSettle();

    expect(
      find.textContaining('DSA_Assignment_4_Red-Black_Trees_U2210001.pdf'),
      findsOneWidget,
    );
  });

  testWidgets(
      'AssignmentDetailScreen picker sheet attaches local draft with its original filename',
      (tester) async {
    final scanner = DocumentScannerService(
      baseDirectoryProvider: () async => tempRoot,
      isAndroidPlatform: () => true,
    );

    final draftFile = File(p.join(tempRoot.path, 'solution.cpp'));
    await tester.runAsync(
      () => draftFile.writeAsString('int main() { return 0; }'),
    );
    final draftLen = await tester.runAsync(() => draftFile.length());

    final app = _TestAppState();
    app.localDrafts = [
      LocalDraft(
        id: 1,
        assignmentId: '101::1',
        assignId: 1,
        courseId: '101',
        courseName: 'Data Structures & Algorithms',
        assignmentName: 'Assignment 4: Red-Black Trees',
        filePath: draftFile.path,
        fileName: 'solution.cpp',
        fileSize: draftLen!,
        updatedAt: DateTime.now().millisecondsSinceEpoch,
      ),
    ];

    await tester.pumpWidget(
      _wrapApp(
        app,
        AssignmentDetailScreen(
          assignment: app.allAssignments.first,
          scannerService: scanner,
        ),
      ),
    );
    await tester.pumpAndSettle();

    final pickBtn =
        find.byKey(const ValueKey('ad_pick_from_scans_drafts_btn'));
    await tester.scrollUntilVisible(
      pickBtn,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.ensureVisible(pickBtn);
    await tester.pumpAndSettle();

    await tester.tap(pickBtn);
    await _settleWithRealIo(tester);

    await tester.tap(find.byKey(const ValueKey('picker_local_draft_1')));
    await tester.pumpAndSettle();

    expect(find.textContaining('solution.cpp'), findsOneWidget);
  });

  testWidgets(
      'DocumentScannerScreen renames default scan to SHORTCOURSE_ASSIGNMENT_USERID.pdf when attaching',
      (tester) async {
    final scanner = DocumentScannerService(
      baseDirectoryProvider: () async => tempRoot,
      isAndroidPlatform: () => true,
    );
    final scansDir = await tester.runAsync(() => scanner.getScansDirectory());
    final savedScan =
        File(p.join(scansDir!.path, 'Scan_2026-12-03_17-00.pdf'));
    await tester.runAsync(
      () => savedScan.writeAsBytes([0x25, 0x50, 0x44, 0x46, 0x2d, 0x31]),
    );

    final app = _TestAppState();
    await tester.pumpWidget(
      _wrapApp(
        app,
        DocumentScannerScreen(scannerService: scanner),
      ),
    );
    await _settleWithRealIo(tester);

    expect(find.text('Scan_2026-12-03_17-00'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.more_vert_rounded));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Attach to assignment'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Assignment 4: Red-Black Trees'));
    for (var i = 0; i < 40; i++) {
      await tester.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 15)),
      );
      await tester.pump(const Duration(milliseconds: 20));
      if (find.byType(AssignmentDetailScreen).evaluate().isNotEmpty) {
        break;
      }
    }
    await tester.pumpAndSettle();
    expect(find.byType(AssignmentDetailScreen), findsOneWidget);

    // Scroll to Submission Portal on the navigated AssignmentDetailScreen
    final detailScrollable = find
        .descendant(
          of: find.byType(AssignmentDetailScreen),
          matching: find.byType(Scrollable),
        )
        .first;
    final attachedFinder =
        find.textContaining('DSA_Assignment_4_Red-Black_Trees_U2210001.pdf');
    await tester.scrollUntilVisible(
      attachedFinder,
      250,
      scrollable: detailScrollable,
    );
    await tester.pumpAndSettle();

    expect(attachedFinder, findsOneWidget);

    final renamedScans = await tester.runAsync(() => scanner.listScans());
    expect(renamedScans!.length, 1);
    expect(
      renamedScans.first.name,
      'DSA_Assignment_4_Red-Black_Trees_U2210001.pdf',
    );
  });
}
