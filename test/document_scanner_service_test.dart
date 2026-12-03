import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:inhahub/services/document_scanner_service.dart';
import 'package:path/path.dart' as p;

void main() {
  late Directory tempRoot;

  setUp(() async {
    tempRoot = await Directory.systemTemp.createTemp('inha_doc_scanner_test_');
  });

  tearDown(() async {
    if (await tempRoot.exists()) {
      await tempRoot.delete(recursive: true);
    }
  });

  test('sanitizeStem strips invalid chars and .pdf suffix', () {
    expect(
      DocumentScannerService.sanitizeStem('  HW: 1 / Calculus?.pdf  '),
      'HW_ 1 _ Calculus_',
    );
    expect(DocumentScannerService.sanitizeStem('Notes.PDF'), 'Notes');
  });

  test('scanDocument persists PDF and preview thumbnail, then lists/renames/deletes', () async {
    final cacheDir = await Directory(p.join(tempRoot.path, 'cache')).create();
    final fakePdf = File(p.join(cacheDir.path, 'mlkit_out.pdf'));
    await fakePdf.writeAsBytes([0x25, 0x50, 0x44, 0x46, 0x2d, 0x31, 0x2e, 0x34]);
    final fakeThumb = File(p.join(cacheDir.path, 'page1.jpg'));
    await fakeThumb.writeAsBytes([0xff, 0xd8, 0xff, 0xd9]);

    final service = DocumentScannerService(
      baseDirectoryProvider: () async => tempRoot,
      isAndroidPlatform: () => true,
      scanRunner: (options) async {
        expect(options.documentFormats, contains(DocumentFormat.pdf));
        expect(options.mode, ScannerMode.full);
        return DocumentScanningResult(
          pdf: DocumentScanningResultPdf(pageCount: 2, uri: fakePdf.path),
          images: [fakeThumb.path],
        );
      },
    );

    final doc = await service.scanDocument(suggestedName: 'Lab 3');
    expect(doc, isNotNull);
    expect(doc!.pageCount, 2);
    expect(doc.name, startsWith('Lab 3_'));
    expect(doc.name, endsWith('.pdf'));
    expect(await File(doc.path).exists(), isTrue);
    expect(doc.previewImagePath, isNotNull);
    expect(await File(doc.previewImagePath!).exists(), isTrue);

    final listed = await service.listScans();
    expect(listed.length, 1);
    expect(listed.first.path, doc.path);

    final renamed = await service.renameScan(doc, 'Physics Lab 3');
    expect(renamed.name, 'Physics Lab 3.pdf');
    expect(await File(renamed.path).exists(), isTrue);
    expect(await File(doc.path).exists(), isFalse);
    expect(renamed.previewImagePath, isNotNull);
    expect(await File(renamed.previewImagePath!).exists(), isTrue);

    await service.deleteScan(renamed);
    expect(await File(renamed.path).exists(), isFalse);
    expect(await File(renamed.previewImagePath!).exists(), isFalse);
    expect(await service.listScans(), isEmpty);
  });

  test('scanDocument returns null when user cancels ML Kit flow', () async {
    final service = DocumentScannerService(
      baseDirectoryProvider: () async => tempRoot,
      isAndroidPlatform: () => true,
      scanRunner: (_) async {
        throw PlatformException(
          code: 'DocumentScanner',
          message: 'Operation cancelled',
        );
      },
    );

    final doc = await service.scanDocument();
    expect(doc, isNull);
  });

  test('scanDocument throws clean exception on non-Android platform', () async {
    final service = DocumentScannerService(
      baseDirectoryProvider: () async => tempRoot,
      isAndroidPlatform: () => false,
    );

    expect(
      () => service.scanDocument(),
      throwsA(isA<DocumentScannerException>()),
    );
  });

  test('shortCourseName derives concise abbreviations and preserves codes', () {
    expect(
      DocumentScannerService.shortCourseName('Data Structures & Algorithms'),
      'DSA',
    );
    expect(
      DocumentScannerService.shortCourseName('Operating Systems'),
      'OS',
    );
    expect(
      DocumentScannerService.shortCourseName('Academic English 3'),
      'AE3',
    );
    expect(
      DocumentScannerService.shortCourseName('Object-Oriented Programming 2'),
      'OOP2',
    );
    expect(
      DocumentScannerService.shortCourseName('Introduction to IT'),
      'IIT',
    );
    expect(
      DocumentScannerService.shortCourseName('CSE301 Computer Algorithms'),
      'CSE301',
    );
    expect(
      DocumentScannerService.shortCourseName('GEN 2021 Academic English'),
      'GEN2021',
    );
    expect(
      DocumentScannerService.shortCourseName('Calculus 2'),
      'Calculus2',
    );
    expect(
      DocumentScannerService.shortCourseName('Database'),
      'Database',
    );
    expect(
      DocumentScannerService.shortCourseName('Calculus II'),
      'CalculusII',
    );
    expect(
      DocumentScannerService.shortCourseName(
        '[2026-1] Academic English 3 (004)',
      ),
      'AE3',
    );
    expect(
      DocumentScannerService.shortCourseName('Математический анализ 2'),
      'МА2',
    );
  });

  test('buildAssignmentScanStem and FileName format and sanitize segments', () {
    expect(
      DocumentScannerService.buildAssignmentScanFileName(
        courseName: 'Data Structures & Algorithms',
        assignmentName: 'Assignment 4: Red-Black Trees',
        studentId: 'u2210001',
      ),
      'DSA_Assignment_4_Red-Black_Trees_U2210001.pdf',
    );

    final longName = DocumentScannerService.buildAssignmentScanFileName(
      courseName: 'Data Structures & Algorithms',
      assignmentName:
          'Very Long Assignment Title With Many Words That Exceeds Forty Eight Characters',
      studentId: 'u2210001',
    );
    expect(longName, endsWith('_U2210001.pdf'));
    expect(longName.length, lessThanOrEqualTo(84));

    expect(
      DocumentScannerService.buildAssignmentScanFileName(
        courseName: '',
        assignmentName: 'Lab 1 / Intro?',
        studentId: null,
      ),
      'Lab_1_Intro.pdf',
    );
    expect(
      DocumentScannerService.buildAssignmentScanFileName(
        courseName: 'Operating Systems',
        assignmentName: 'HW 2',
        studentId: '',
      ),
      'OS_HW_2.pdf',
    );
  });

  test('isDefaultScanName detects timestamped default scan filenames', () {
    expect(
      DocumentScannerService.isDefaultScanName('Scan_2026-12-03_17-00.pdf'),
      isTrue,
    );
    expect(
      DocumentScannerService.isDefaultScanName('Scan_2026-12-03_17-00_2.pdf'),
      isTrue,
    );
    expect(
      DocumentScannerService.isDefaultScanName('DSA_Lab_1_U2210001.pdf'),
      isFalse,
    );
  });

  test('scanDocument with appendTimestamp=false uses exact stem and _2 on duplicate',
      () async {
    final cacheDir = await Directory(p.join(tempRoot.path, 'cache')).create();
    final fakePdf = File(p.join(cacheDir.path, 'mlkit_out.pdf'));
    await fakePdf.writeAsBytes([0x25, 0x50, 0x44, 0x46]);

    final service = DocumentScannerService(
      baseDirectoryProvider: () async => tempRoot,
      isAndroidPlatform: () => true,
      scanRunner: (_) async => DocumentScanningResult(
        pdf: DocumentScanningResultPdf(pageCount: 1, uri: fakePdf.path),
        images: const [],
      ),
    );

    final stem = DocumentScannerService.buildAssignmentScanStem(
      courseName: 'Data Structures & Algorithms',
      assignmentName: 'Assignment 4: Red-Black Trees',
      studentId: 'U2210001',
    );
    final first = await service.scanDocument(
      suggestedName: stem,
      appendTimestamp: false,
    );
    expect(first, isNotNull);
    expect(first!.name, 'DSA_Assignment_4_Red-Black_Trees_U2210001.pdf');

    final second = await service.scanDocument(
      suggestedName: stem,
      appendTimestamp: false,
    );
    expect(second, isNotNull);
    expect(second!.name, 'DSA_Assignment_4_Red-Black_Trees_U2210001_2.pdf');
  });
}
