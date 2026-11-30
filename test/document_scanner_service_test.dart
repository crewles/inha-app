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
}
