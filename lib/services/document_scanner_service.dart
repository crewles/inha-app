import 'dart:io';

import 'package:flutter/services.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'pin_lock_service.dart';

/// Represents a locally persisted scanned PDF document.
class ScannedDocument {
  final String path;
  final String name;
  final int sizeBytes;
  final DateTime modifiedAt;
  final int? pageCount;
  final String? previewImagePath;

  const ScannedDocument({
    required this.path,
    required this.name,
    required this.sizeBytes,
    required this.modifiedAt,
    this.pageCount,
    this.previewImagePath,
  });

  String get displayName =>
      name.toLowerCase().endsWith('.pdf') ? name.substring(0, name.length - 4) : name;
}

class DocumentScannerException implements Exception {
  final String message;
  const DocumentScannerException(this.message);

  @override
  String toString() => message;
}

typedef ScanRunner = Future<DocumentScanningResult> Function(
  DocumentScannerOptions options,
);

/// Manages Google ML Kit Document Scanner sessions and local PDF storage.
class DocumentScannerService {
  DocumentScannerService({
    Future<Directory> Function()? baseDirectoryProvider,
    ScanRunner? scanRunner,
    bool Function()? isAndroidPlatform,
  })  : _baseDirectoryProvider =
            baseDirectoryProvider ?? getApplicationDocumentsDirectory,
        _scanRunner = scanRunner ?? _defaultScanRunner,
        _isAndroidPlatform = isAndroidPlatform ?? (() => Platform.isAndroid);

  static final DocumentScannerService instance = DocumentScannerService();

  final Future<Directory> Function() _baseDirectoryProvider;
  final ScanRunner _scanRunner;
  final bool Function() _isAndroidPlatform;

  static Future<DocumentScanningResult> _defaultScanRunner(
    DocumentScannerOptions options,
  ) async {
    final scanner = DocumentScanner(options: options);
    try {
      return await scanner.scanDocument();
    } finally {
      try {
        await scanner.close();
      } catch (_) {
        // Ignore cleanup errors if the platform channel is already closed.
      }
    }
  }

  Future<Directory> getScansDirectory() async {
    final base = await _baseDirectoryProvider();
    final dir = Directory(p.join(base.path, 'scanned_documents'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  Future<Directory> _getThumbsDirectory(Directory scansDir) async {
    final dir = Directory(p.join(scansDir.path, '.thumbs'));
    if (!await dir.exists()) {
      await dir.create(recursive: true);
    }
    return dir;
  }

  /// Starts Google ML Kit Document Scanner and persists the resulting PDF.
  ///
  /// Returns `null` if the user cancels the scanning flow.
  Future<ScannedDocument?> scanDocument({
    int pageLimit = 30,
    ScannerMode mode = ScannerMode.full,
    bool allowGalleryImport = true,
    String? suggestedName,
    bool appendTimestamp = true,
  }) async {
    if (!_isAndroidPlatform()) {
      throw const DocumentScannerException(
        'Document scanner is only supported on Android devices.',
      );
    }

    final options = DocumentScannerOptions(
      documentFormats: const {DocumentFormat.pdf, DocumentFormat.jpeg},
      pageLimit: pageLimit,
      mode: mode,
      isGalleryImport: allowGalleryImport,
    );

    final DocumentScanningResult result;
    try {
      result = await PinLockService.runWithoutAutoLock(
        () => _scanRunner(options),
      );
    } on PlatformException catch (e) {
      final msg = (e.message ?? '').toLowerCase();
      if (msg.contains('cancel')) {
        return null;
      }
      throw DocumentScannerException(
        e.message?.isNotEmpty == true
            ? e.message!
            : 'Failed to launch document scanner.',
      );
    }

    final pdf = result.pdf;
    if (pdf == null || pdf.uri.isEmpty) {
      return null;
    }

    final sourcePdfPath = _normalizeFilePath(pdf.uri);
    final sourcePdf = File(sourcePdfPath);
    if (!await sourcePdf.exists()) {
      throw const DocumentScannerException(
        'Scanned PDF file could not be read from device cache.',
      );
    }

    final scansDir = await getScansDirectory();
    final baseName = _buildBaseName(
      suggestedName,
      appendTimestamp: appendTimestamp,
    );
    final targetPdf = await _resolveUniqueFile(scansDir, baseName, '.pdf');
    await sourcePdf.copy(targetPdf.path);

    String? thumbPath;
    final images = result.images;
    if (images != null && images.isNotEmpty) {
      final firstImagePath = _normalizeFilePath(images.first);
      final firstImage = File(firstImagePath);
      if (await firstImage.exists()) {
        final thumbsDir = await _getThumbsDirectory(scansDir);
        final pdfStem = p.basenameWithoutExtension(targetPdf.path);
        final targetThumb = File(p.join(thumbsDir.path, '$pdfStem.jpg'));
        await firstImage.copy(targetThumb.path);
        thumbPath = targetThumb.path;
      }
    }

    final stat = await targetPdf.stat();
    return ScannedDocument(
      path: targetPdf.path,
      name: p.basename(targetPdf.path),
      sizeBytes: stat.size,
      modifiedAt: stat.modified,
      pageCount: pdf.pageCount,
      previewImagePath: thumbPath,
    );
  }

  /// Lists all locally saved scanned PDFs, newest first.
  Future<List<ScannedDocument>> listScans() async {
    final scansDir = await getScansDirectory();
    final thumbsDir = Directory(p.join(scansDir.path, '.thumbs'));
    final hasThumbs = await thumbsDir.exists();

    final docs = <ScannedDocument>[];
    await for (final entity in scansDir.list(followLinks: false)) {
      if (entity is! File) continue;
      if (!entity.path.toLowerCase().endsWith('.pdf')) continue;

      final stat = await entity.stat();
      final stem = p.basenameWithoutExtension(entity.path);
      String? thumbPath;
      if (hasThumbs) {
        final candidate = File(p.join(thumbsDir.path, '$stem.jpg'));
        if (await candidate.exists()) {
          thumbPath = candidate.path;
        }
      }

      docs.add(
        ScannedDocument(
          path: entity.path,
          name: p.basename(entity.path),
          sizeBytes: stat.size,
          modifiedAt: stat.modified,
          previewImagePath: thumbPath,
        ),
      );
    }

    docs.sort((a, b) => b.modifiedAt.compareTo(a.modifiedAt));
    return docs;
  }

  /// Renames a scanned PDF and its preview thumbnail if present.
  Future<ScannedDocument> renameScan(
    ScannedDocument doc,
    String newName,
  ) async {
    final scansDir = await getScansDirectory();
    final cleanStem = sanitizeStem(newName);
    if (cleanStem.isEmpty) {
      throw const DocumentScannerException('Document name cannot be empty.');
    }

    final currentFile = File(doc.path);
    if (!await currentFile.exists()) {
      throw const DocumentScannerException('Scanned document not found.');
    }

    final currentStem = p.basenameWithoutExtension(doc.path);
    if (currentStem == cleanStem) {
      return doc;
    }

    final targetFile = await _resolveUniqueFile(scansDir, cleanStem, '.pdf');
    final renamed = await currentFile.rename(targetFile.path);

    String? newThumbPath = doc.previewImagePath;
    if (doc.previewImagePath != null) {
      final oldThumb = File(doc.previewImagePath!);
      if (await oldThumb.exists()) {
        final thumbsDir = await _getThumbsDirectory(scansDir);
        final newStem = p.basenameWithoutExtension(renamed.path);
        final targetThumb = p.join(thumbsDir.path, '$newStem.jpg');
        await oldThumb.rename(targetThumb);
        newThumbPath = targetThumb;
      }
    }

    final stat = await renamed.stat();
    return ScannedDocument(
      path: renamed.path,
      name: p.basename(renamed.path),
      sizeBytes: stat.size,
      modifiedAt: stat.modified,
      pageCount: doc.pageCount,
      previewImagePath: newThumbPath,
    );
  }

  /// Deletes a scanned PDF and its preview thumbnail.
  Future<void> deleteScan(ScannedDocument doc) async {
    final pdfFile = File(doc.path);
    if (await pdfFile.exists()) {
      await pdfFile.delete();
    }
    if (doc.previewImagePath != null) {
      final thumbFile = File(doc.previewImagePath!);
      if (await thumbFile.exists()) {
        await thumbFile.delete();
      }
    }
  }

  /// Sanitizes a file name stem (without `.pdf` extension).
  static String sanitizeStem(String raw) {
    var trimmed = raw.trim();
    if (trimmed.toLowerCase().endsWith('.pdf')) {
      trimmed = trimmed.substring(0, trimmed.length - 4);
    }
    final cleaned = trimmed
        .replaceAll(RegExp(r'[\\/:*?"<>|\r\n]+'), '_')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (cleaned.length > 80) {
      return cleaned.substring(0, 80).trim();
    }
    return cleaned;
  }

  static const Set<String> _courseStopWords = {
    'and',
    'of',
    'the',
    'in',
    'to',
    'for',
    'with',
    'a',
    'an',
    'on',
    'at',
    'by',
    'и',
    'в',
    'на',
    'по',
    'для',
    'с',
    'о',
  };

  /// Derives a concise course abbreviation or short name for scan filenames.
  static String shortCourseName(String courseName) {
    final cleaned = courseName
        .replaceAll(RegExp(r'\[[^\]]*\]|\(\s*[\d-]+\s*\)'), ' ')
        .trim();
    if (cleaned.isEmpty) return '';

    final codeMatch =
        RegExp(r'\b([A-Za-z]{2,4}\s?\d{3,4}[A-Za-z]?)\b').firstMatch(cleaned);
    if (codeMatch != null) {
      return codeMatch
          .group(1)!
          .replaceAll(RegExp(r'\s+'), '')
          .toUpperCase();
    }

    final rawTokens = cleaned
        .replaceAll(RegExp(r'[^\p{L}\p{N}\s]+', unicode: true), ' ')
        .split(RegExp(r'\s+'))
        .where(
          (t) => t.isNotEmpty && !_courseStopWords.contains(t.toLowerCase()),
        )
        .toList();
    if (rawTokens.isEmpty) return '';

    final words = <String>[];
    var level = '';
    for (final token in rawTokens) {
      if (RegExp(r'^[1-9]\d?$').hasMatch(token)) {
        level = token;
      } else if (RegExp(r'^\d+$').hasMatch(token)) {
        continue;
      } else if (words.isNotEmpty &&
          RegExp(r'^(I|II|III|IV|V)$', caseSensitive: false).hasMatch(token)) {
        level = token.toUpperCase();
      } else {
        words.add(token);
      }
    }

    if (words.isEmpty) return '';
    if (words.length == 1) {
      final w = words.first;
      final truncated = w.length > 16 ? w.substring(0, 16) : w;
      return '$truncated$level';
    }

    final buf = StringBuffer();
    final upperTokenRx = RegExp(r'^\p{Lu}{2,4}$', unicode: true);
    for (final w in words) {
      if (buf.length >= 5) break;
      if (upperTokenRx.hasMatch(w) && buf.length + w.length <= 5) {
        buf.write(w);
      } else {
        buf.write(w[0].toUpperCase());
      }
    }
    return '${buf.toString()}$level';
  }

  static String _sanitizeSegment(String raw, {required int maxLength}) {
    var trimmed = raw.trim();
    if (trimmed.toLowerCase().endsWith('.pdf')) {
      trimmed = trimmed.substring(0, trimmed.length - 4);
    }
    var cleaned = trimmed
        .replaceAll(RegExp(r'[\\/:*?"<>|\r\n,;]+'), ' ')
        .replaceAll(RegExp(r'[\s_]+'), '_')
        .replaceAll(RegExp(r'^[_.\-]+|[_.\-]+$'), '');
    if (cleaned.length > maxLength) {
      cleaned = cleaned
          .substring(0, maxLength)
          .replaceAll(RegExp(r'[_.\-]+$'), '');
    }
    return cleaned;
  }

  /// Builds a filename stem formatted as `SHORTCOURSENAME_ASSIGNMENTNAME_USERID`.
  static String buildAssignmentScanStem({
    required String courseName,
    required String assignmentName,
    String? studentId,
  }) {
    final coursePart = _sanitizeSegment(
      shortCourseName(courseName),
      maxLength: 16,
    );
    final assignPart = _sanitizeSegment(assignmentName, maxLength: 48);
    final userPart = studentId != null
        ? _sanitizeSegment(studentId.trim().toUpperCase(), maxLength: 14)
        : '';

    final parts = <String>[
      if (coursePart.isNotEmpty) coursePart,
      if (assignPart.isNotEmpty) assignPart,
      if (userPart.isNotEmpty) userPart,
    ];
    if (parts.isEmpty) return '';
    return sanitizeStem(parts.join('_'));
  }

  /// Builds a `.pdf` filename formatted as `SHORTCOURSENAME_ASSIGNMENTNAME_USERID.pdf`.
  static String buildAssignmentScanFileName({
    required String courseName,
    required String assignmentName,
    String? studentId,
    String fallback = 'Scan.pdf',
  }) {
    final stem = buildAssignmentScanStem(
      courseName: courseName,
      assignmentName: assignmentName,
      studentId: studentId,
    );
    return stem.isEmpty ? fallback : '$stem.pdf';
  }

  /// Returns whether [name] matches the default timestamped `Scan_YYYY-MM-DD_HH-MM` pattern.
  static bool isDefaultScanName(String name) {
    var stem = name.trim();
    if (stem.toLowerCase().endsWith('.pdf')) {
      stem = stem.substring(0, stem.length - 4);
    }
    return RegExp(r'^Scan_\d{4}-\d{2}-\d{2}_\d{2}-\d{2}(_\d+)?$')
        .hasMatch(stem);
  }

  static String _buildBaseName(
    String? suggestedName, {
    bool appendTimestamp = true,
  }) {
    final now = DateTime.now();
    final stamp =
        '${now.year}-${_two(now.month)}-${_two(now.day)}_${_two(now.hour)}-${_two(now.minute)}';
    if (suggestedName != null && suggestedName.trim().isNotEmpty) {
      final stem = sanitizeStem(suggestedName);
      if (stem.isNotEmpty) {
        return appendTimestamp ? '${stem}_$stamp' : stem;
      }
    }
    return 'Scan_$stamp';
  }

  static String _two(int n) => n.toString().padLeft(2, '0');

  static String _normalizeFilePath(String uriOrPath) {
    if (uriOrPath.startsWith('file://')) {
      return Uri.parse(uriOrPath).toFilePath();
    }
    return uriOrPath;
  }

  static Future<File> _resolveUniqueFile(
    Directory dir,
    String stem,
    String extension,
  ) async {
    var candidate = File(p.join(dir.path, '$stem$extension'));
    var counter = 2;
    while (await candidate.exists()) {
      candidate = File(p.join(dir.path, '${stem}_$counter$extension'));
      counter++;
    }
    return candidate;
  }
}
