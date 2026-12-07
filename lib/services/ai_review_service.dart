import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;
import 'package:xml/xml.dart';

import '../models/models.dart';

class AiProviderPreset {
  final String id;
  final String label;
  final String defaultBaseUrl;
  final String defaultModel;
  final List<String> suggestedModels;
  final bool supportsImages;
  final bool supportsPdf;
  final bool isCustom;

  const AiProviderPreset({
    required this.id,
    required this.label,
    required this.defaultBaseUrl,
    required this.defaultModel,
    required this.suggestedModels,
    this.supportsImages = false,
    this.supportsPdf = false,
    this.isCustom = false,
  });
}

class AiServiceException implements Exception {
  final String message;
  final int? statusCode;
  final String? code;

  const AiServiceException(
    this.message, {
    this.statusCode,
    this.code,
  });

  @override
  String toString() => message;
}

class AiAttachment {
  final String name;
  final String role; // 'spec' | 'submission'
  final int sizeBytes;
  final String? textContent;
  final String? base64Data;
  final String? mimeType;
  final String? skippedReason;

  const AiAttachment({
    required this.name,
    required this.role,
    this.sizeBytes = 0,
    this.textContent,
    this.base64Data,
    this.mimeType,
    this.skippedReason,
  });

  bool get isIncluded =>
      skippedReason == null && (textContent != null || base64Data != null);

  bool get isBinary => base64Data != null;

  bool get isUnsupportedMedia =>
      skippedReason == 'pdf_unsupported' ||
      skippedReason == 'pdf_requires_gemini' ||
      skippedReason == 'image_unsupported';

  static const int maxTextChars = 40000;
  static const int maxImageBytes = 4 * 1024 * 1024;
  static const int maxPdfBytes = 8 * 1024 * 1024;
  static const int maxArchiveBytes = 10 * 1024 * 1024;
  static const int maxRawTextReadBytes = 2 * 1024 * 1024;

  static const Set<String> _textExtensions = {
    '.txt',
    '.md',
    '.markdown',
    '.csv',
    '.json',
    '.xml',
    '.yaml',
    '.yml',
    '.html',
    '.htm',
    '.css',
    '.js',
    '.jsx',
    '.ts',
    '.tsx',
    '.dart',
    '.py',
    '.java',
    '.kt',
    '.kts',
    '.c',
    '.h',
    '.cpp',
    '.hpp',
    '.cc',
    '.cs',
    '.go',
    '.rs',
    '.rb',
    '.php',
    '.sql',
    '.sh',
    '.bash',
    '.zsh',
    '.ps1',
    '.r',
    '.m',
    '.swift',
    '.tex',
    '.log',
    '.ini',
    '.cfg',
    '.conf',
    '.toml',
    '.gradle',
    '.properties',
  };

  static const Map<String, String> _imageMimeTypes = {
    '.png': 'image/png',
    '.jpg': 'image/jpeg',
    '.jpeg': 'image/jpeg',
    '.webp': 'image/webp',
  };

  static Future<AiAttachment> fromFile(
    String path, {
    required String role,
    required bool supportsPdf,
    bool supportsImages = true,
  }) async {
    final name = p.basename(path);
    final ext = p.extension(name).toLowerCase();
    final file = File(path);
    if (!await file.exists()) {
      return AiAttachment(
        name: name,
        role: role,
        skippedReason: 'file_missing',
      );
    }

    final sizeBytes = await file.length();

    if (_textExtensions.contains(ext)) {
      if (sizeBytes > maxRawTextReadBytes) {
        return AiAttachment(
          name: name,
          role: role,
          sizeBytes: sizeBytes,
          skippedReason: 'too_large',
        );
      }
      final bytes = await file.readAsBytes();
      String text;
      try {
        text = utf8.decode(bytes);
      } catch (_) {
        text = latin1.decode(bytes);
      }
      if (text.length > maxTextChars) {
        text = '${text.substring(0, maxTextChars)}\n... [truncated]';
      }
      return AiAttachment(
        name: name,
        role: role,
        sizeBytes: sizeBytes,
        textContent: text,
        mimeType: 'text/plain',
      );
    }

    final imgMime = _imageMimeTypes[ext];
    if (imgMime != null) {
      if (!supportsImages) {
        return AiAttachment(
          name: name,
          role: role,
          sizeBytes: sizeBytes,
          mimeType: imgMime,
          skippedReason: 'image_unsupported',
        );
      }
      if (sizeBytes > maxImageBytes) {
        return AiAttachment(
          name: name,
          role: role,
          sizeBytes: sizeBytes,
          skippedReason: 'too_large',
        );
      }
      final bytes = await file.readAsBytes();
      return AiAttachment(
        name: name,
        role: role,
        sizeBytes: sizeBytes,
        base64Data: base64Encode(bytes),
        mimeType: imgMime,
      );
    }

    if (ext == '.pdf') {
      if (!supportsPdf) {
        return AiAttachment(
          name: name,
          role: role,
          sizeBytes: sizeBytes,
          mimeType: 'application/pdf',
          skippedReason: 'pdf_unsupported',
        );
      }
      if (sizeBytes > maxPdfBytes) {
        return AiAttachment(
          name: name,
          role: role,
          sizeBytes: sizeBytes,
          skippedReason: 'too_large',
        );
      }
      final bytes = await file.readAsBytes();
      return AiAttachment(
        name: name,
        role: role,
        sizeBytes: sizeBytes,
        base64Data: base64Encode(bytes),
        mimeType: 'application/pdf',
      );
    }

    if (ext == '.docx') {
      if (sizeBytes > maxArchiveBytes) {
        return AiAttachment(
          name: name,
          role: role,
          sizeBytes: sizeBytes,
          skippedReason: 'too_large',
        );
      }
      final bytes = await file.readAsBytes();
      final extracted = _extractDocxText(bytes);
      if (extracted == null || extracted.trim().isEmpty) {
        return AiAttachment(
          name: name,
          role: role,
          sizeBytes: sizeBytes,
          skippedReason: 'unsupported_format',
        );
      }
      return AiAttachment(
        name: name,
        role: role,
        sizeBytes: sizeBytes,
        textContent: _capText(extracted),
        mimeType: 'text/plain',
      );
    }

    if (ext == '.zip') {
      if (sizeBytes > maxArchiveBytes) {
        return AiAttachment(
          name: name,
          role: role,
          sizeBytes: sizeBytes,
          skippedReason: 'too_large',
        );
      }
      final bytes = await file.readAsBytes();
      final extracted = _extractZipText(bytes);
      if (extracted == null || extracted.trim().isEmpty) {
        return AiAttachment(
          name: name,
          role: role,
          sizeBytes: sizeBytes,
          skippedReason: 'unsupported_format',
        );
      }
      return AiAttachment(
        name: name,
        role: role,
        sizeBytes: sizeBytes,
        textContent: extracted,
        mimeType: 'text/plain',
      );
    }

    return AiAttachment(
      name: name,
      role: role,
      sizeBytes: sizeBytes,
      skippedReason: 'unsupported_format',
    );
  }

  static String _capText(String text) {
    if (text.length <= maxTextChars) return text;
    return '${text.substring(0, maxTextChars)}\n... [truncated]';
  }

  static String? _extractDocxText(Uint8List bytes) {
    final entries = _readZipEntries(bytes);
    for (final entry in entries) {
      if (entry.name.toLowerCase() == 'word/document.xml') {
        try {
          final xmlStr = utf8.decode(entry.bytes, allowMalformed: true);
          final doc = XmlDocument.parse(xmlStr);
          final lines = <String>[];

          void collectParagraphText(XmlNode node, XmlElement rootP, StringBuffer sb) {
            if (node is XmlElement) {
              final local = node.name.local;
              if (node != rootP && local == 'p') return;
              if (local == 't') {
                sb.write(node.innerText);
                return;
              }
              if (local == 'tab') {
                sb.write('\t');
                return;
              }
              if (local == 'br' || local == 'cr') {
                sb.write('\n');
                return;
              }
              for (final child in node.children) {
                collectParagraphText(child, rootP, sb);
              }
            }
          }

          for (final pEl
              in doc.descendants.whereType<XmlElement>().where((e) => e.name.local == 'p')) {
            final sb = StringBuffer();
            collectParagraphText(pEl, pEl, sb);
            final line = sb.toString().trim();
            if (line.isNotEmpty) {
              lines.add(line);
            }
          }
          if (lines.isEmpty) return null;
          return lines.join('\n');
        } catch (_) {
          return null;
        }
      }
    }
    return null;
  }

  static String? _extractZipText(Uint8List bytes) {
    final entries = _readZipEntries(bytes);
    if (entries.isEmpty) return null;

    const ignoredSegments = {
      '__macosx',
      '.git',
      'node_modules',
      'build',
      '.gradle',
      '.idea',
    };

    final buf = StringBuffer();
    for (final entry in entries) {
      final normalized = entry.name.replaceAll('\\', '/');
      final segments = normalized
          .toLowerCase()
          .split('/')
          .where((s) => s.isNotEmpty)
          .toList();
      if (segments.any(ignoredSegments.contains)) continue;

      final ext = p.extension(entry.name).toLowerCase();
      String? content;
      if (ext == '.docx') {
        content = _extractDocxText(entry.bytes);
      } else if (_textExtensions.contains(ext)) {
        try {
          content = utf8.decode(entry.bytes);
        } catch (_) {
          content = latin1.decode(entry.bytes);
        }
      }
      if (content == null || content.trim().isEmpty) continue;

      buf.writeln('// === ${entry.name} ===');
      buf.writeln(content.trimRight());
      buf.writeln();
      if (buf.length >= maxTextChars) break;
    }

    final out = buf.toString().trim();
    if (out.isEmpty) return null;
    return _capText(out);
  }

  static List<({String name, Uint8List bytes})> _readZipEntries(
      Uint8List bytes) {
    if (bytes.length < 22) return const [];
    final bd = ByteData.sublistView(bytes);

    final minOffset =
        bytes.length > 65557 ? bytes.length - 65557 : 0;
    int eocdOffset = -1;
    for (int i = bytes.length - 22; i >= minOffset; i--) {
      if (bd.getUint32(i, Endian.little) == 0x06054b50) {
        final commentLen = bd.getUint16(i + 20, Endian.little);
        if (i + 22 + commentLen == bytes.length) {
          eocdOffset = i;
          break;
        }
      }
    }
    if (eocdOffset == -1) return const [];

    final entryCount = bd.getUint16(eocdOffset + 10, Endian.little);
    final cdOffset = bd.getUint32(eocdOffset + 16, Endian.little);
    if (cdOffset >= bytes.length) return const [];

    final result = <({String name, Uint8List bytes})>[];
    int pos = cdOffset;
    for (int idx = 0; idx < entryCount && pos + 46 <= bytes.length; idx++) {
      if (bd.getUint32(pos, Endian.little) != 0x02014b50) break;

      final method = bd.getUint16(pos + 10, Endian.little);
      final compSize = bd.getUint32(pos + 20, Endian.little);
      final uncompSize = bd.getUint32(pos + 24, Endian.little);
      final nameLen = bd.getUint16(pos + 28, Endian.little);
      final extraLen = bd.getUint16(pos + 30, Endian.little);
      final commentLen = bd.getUint16(pos + 32, Endian.little);
      final localOffset = bd.getUint32(pos + 42, Endian.little);

      if (pos + 46 + nameLen > bytes.length) break;
      final name = utf8.decode(
        bytes.sublist(pos + 46, pos + 46 + nameLen),
        allowMalformed: true,
      );
      pos += 46 + nameLen + extraLen + commentLen;

      if (name.endsWith('/')) continue;
      if (compSize > maxArchiveBytes || uncompSize > maxArchiveBytes) continue;
      if (localOffset + 30 > bytes.length) continue;
      if (bd.getUint32(localOffset, Endian.little) != 0x04034b50) continue;

      final lNameLen = bd.getUint16(localOffset + 26, Endian.little);
      final lExtraLen = bd.getUint16(localOffset + 28, Endian.little);
      final dataStart = localOffset + 30 + lNameLen + lExtraLen;
      if (dataStart < 0 || dataStart + compSize > bytes.length) continue;

      final slice = bytes.sublist(dataStart, dataStart + compSize);
      try {
        if (method == 0) {
          result.add((name: name, bytes: slice));
        } else if (method == 8) {
          final decoded = ZLibDecoder(raw: true).convert(slice);
          result.add((name: name, bytes: Uint8List.fromList(decoded)));
        }
      } catch (_) {
        // Skip corrupted or unsupported entry.
      }
    }
    return result;
  }
}

class AiReviewService {
  static const List<AiProviderPreset> presets = [
    AiProviderPreset(
      id: 'gemini',
      label: 'Google Gemini',
      defaultBaseUrl: 'https://generativelanguage.googleapis.com',
      defaultModel: 'gemini-2.5-flash',
      suggestedModels: [
        'gemini-2.5-flash',
        'gemini-2.5-pro',
        'gemini-2.0-flash',
      ],
      supportsImages: true,
      supportsPdf: true,
    ),
    AiProviderPreset(
      id: 'openai',
      label: 'OpenAI',
      defaultBaseUrl: 'https://api.openai.com/v1',
      defaultModel: 'gpt-4o-mini',
      suggestedModels: [
        'gpt-4o-mini',
        'gpt-4o',
        'o4-mini',
      ],
      supportsImages: true,
      supportsPdf: true,
    ),
    AiProviderPreset(
      id: 'openrouter',
      label: 'OpenRouter',
      defaultBaseUrl: 'https://openrouter.ai/api/v1',
      defaultModel: 'google/gemini-2.0-flash-exp:free',
      suggestedModels: [
        'google/gemini-2.0-flash-exp:free',
        'meta-llama/llama-3.3-70b-instruct:free',
        'openai/gpt-4o-mini',
      ],
      supportsImages: true,
      supportsPdf: true,
    ),
    AiProviderPreset(
      id: 'groq',
      label: 'Groq',
      defaultBaseUrl: 'https://api.groq.com/openai/v1',
      defaultModel: 'llama-3.3-70b-versatile',
      suggestedModels: [
        'llama-3.3-70b-versatile',
        'llama-3.1-8b-instant',
      ],
    ),
    AiProviderPreset(
      id: 'custom',
      label: 'Custom',
      defaultBaseUrl: '',
      defaultModel: '',
      suggestedModels: [],
      isCustom: true,
    ),
  ];

  static AiProviderPreset presetFor(String id) {
    return presets.firstWhere(
      (p) => p.id == id,
      orElse: () => presets.first,
    );
  }

  static ({bool supportsImages, bool supportsPdf}) capabilitiesFor(
    AppSettings settings,
  ) {
    final preset = presetFor(settings.aiProvider);
    if (preset.isCustom) {
      return (
        supportsImages: settings.aiCustomSupportsImages,
        supportsPdf: settings.aiCustomSupportsPdf,
      );
    }
    return (
      supportsImages: preset.supportsImages,
      supportsPdf: preset.supportsPdf,
    );
  }

  static int reviewMaxTokensFor(AppSettings settings) {
    return switch (settings.aiProvider) {
      'openrouter' || 'openai' => 16384,
      _ => 8192,
    };
  }

  final Dio _dio;

  AiReviewService({Dio? dio})
      : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 25),
                receiveTimeout: const Duration(seconds: 120),
                sendTimeout: const Duration(seconds: 60),
                validateStatus: (status) => status != null && status < 600,
              ),
            );

  static String resolveBaseUrl(AppSettings settings) {
    final preset = presetFor(settings.aiProvider);
    final raw = preset.isCustom
        ? settings.aiBaseUrl.trim()
        : (settings.aiBaseUrl.trim().isNotEmpty
            ? settings.aiBaseUrl.trim()
            : preset.defaultBaseUrl);
    return raw.replaceAll(RegExp(r'/+$'), '');
  }

  static ({String systemPrompt, String userPrompt}) buildPrompts({
    required Assignment assignment,
    required AiCheckMode mode,
    required String language,
    required List<AiAttachment> attachments,
    String pastedSolution = '',
  }) {
    final outLang = language == 'ru' ? 'Russian' : 'English';
    final modeInstructions = switch (mode) {
      AiCheckMode.requirements =>
        'Focus on checking every explicit and implicit requirement in the assignment description and attached specification.',
      AiCheckMode.bugsAndEdgeCases =>
        'Focus on finding logic bugs, boundary/edge cases, runtime failures, formatting errors, and missing validations.',
      AiCheckMode.strictGrader =>
        'Evaluate strictly like a university grader against max points (or 100 if unspecified), noting exact reasons points could be deducted.',
    };

    final systemPrompt = '''
You are an academic pre-submission homework reviewer for a university student.
Your job is to verify the student's work against the assignment prompt and specifications, identify gaps, errors, or edge cases, and give actionable hints.
Academic integrity rule: DO NOT write or rewrite the complete homework solution for the student; point out what is missing or broken and how they can fix it themselves.
$modeInstructions
Write all human-readable text in $outLang.
Keep summary, checklist notes, issues, and suggestions concise (1-2 short sentences each) so the full JSON fits comfortably.
Respond ONLY with a valid JSON object matching this exact schema (no markdown fences, no extra text):
{
  "summary": "2-4 sentence overall readiness summary",
  "estimated_score": "string like '17/20' or null if impossible to estimate",
  "checklist": [
    {"requirement": "short requirement title", "status": "met|partial|missing", "note": "brief evidence or gap"}
  ],
  "issues": ["concrete bug, mistake, or missing requirement"],
  "suggestions": ["actionable next step before submitting"]
}
'''.trim();

    final buf = StringBuffer();
    if (assignment.courseName.isNotEmpty) {
      buf.writeln('Course: ${assignment.courseName}');
    }
    buf.writeln('Assignment: ${assignment.name}');
    if (assignment.due.isNotEmpty) {
      buf.writeln('Deadline: ${assignment.due}');
    }
    if (assignment.effectiveMaxPoints != null) {
      buf.writeln('Max Points: ${assignment.effectiveMaxPoints}');
    }
    buf.writeln('\n--- ASSIGNMENT INSTRUCTIONS ---');
    buf.writeln(
      assignment.intro.trim().isNotEmpty
          ? assignment.intro.trim()
          : '(No written description provided in eClass.)',
    );

    final specTexts =
        attachments.where((a) => a.role == 'spec' && a.textContent != null);
    for (final spec in specTexts) {
      buf.writeln('\n--- SPEC FILE: ${spec.name} ---');
      buf.writeln(spec.textContent);
    }

    final subTexts = attachments
        .where((a) => a.role == 'submission' && a.textContent != null);
    for (final sub in subTexts) {
      buf.writeln('\n--- STUDENT SUBMISSION FILE: ${sub.name} ---');
      buf.writeln(sub.textContent);
    }

    if (pastedSolution.trim().isNotEmpty) {
      buf.writeln('\n--- PASTED STUDENT SOLUTION ---');
      buf.writeln(pastedSolution.trim());
    }

    final binaries = attachments.where((a) => a.isBinary).toList();
    if (binaries.isNotEmpty) {
      buf.writeln('\n--- ATTACHED BINARY FILES ---');
      for (final b in binaries) {
        buf.writeln('- ${b.name} (${b.role}, ${b.mimeType})');
      }
    }

    return (systemPrompt: systemPrompt, userPrompt: buf.toString().trim());
  }

  static AiReviewResult parseReviewResponse(
    String rawText, {
    required String assignmentId,
    required AiCheckMode mode,
    required String provider,
    required String model,
    bool truncated = false,
    int? createdAt,
  }) {
    final ts = createdAt ?? DateTime.now().millisecondsSinceEpoch;
    final decoded = _decodeReviewJson(rawText);
    if (decoded != null) {
      final map = decoded.map;
      final summary = (map['summary'] ?? '').toString().trim();
      final rawScore = map['estimated_score'];
      final estimatedScore =
          rawScore == null || rawScore.toString().trim().isEmpty
              ? null
              : rawScore.toString().trim();

      final checklist = <AiRequirementItem>[];
      final rawChecklist = map['checklist'];
      if (rawChecklist is List) {
        for (final item in rawChecklist) {
          if (item is Map) {
            final parsed =
                AiRequirementItem.fromJson(Map<String, dynamic>.from(item));
            if (parsed.requirement.isNotEmpty) {
              checklist.add(parsed);
            }
          }
        }
      }

      final issues = <String>[];
      final rawIssues = map['issues'];
      if (rawIssues is List) {
        for (final item in rawIssues) {
          final text = item.toString().trim();
          if (text.isNotEmpty) issues.add(text);
        }
      }

      final suggestions = <String>[];
      final rawSuggestions = map['suggestions'];
      if (rawSuggestions is List) {
        for (final item in rawSuggestions) {
          final text = item.toString().trim();
          if (text.isNotEmpty) suggestions.add(text);
        }
      }

      final result = AiReviewResult(
        assignmentId: assignmentId,
        mode: mode,
        provider: provider,
        model: model,
        summary: summary,
        estimatedScore: estimatedScore,
        checklist: checklist,
        issues: issues,
        suggestions: suggestions,
        rawMarkdown: rawText.trim(),
        isTruncated: truncated || decoded.repaired,
        createdAt: ts,
      );
      if (result.hasStructuredContent) {
        return result;
      }
    }

    return AiReviewResult(
      assignmentId: assignmentId,
      mode: mode,
      provider: provider,
      model: model,
      rawMarkdown: rawText.trim(),
      isTruncated: truncated,
      createdAt: ts,
    );
  }

  static AiReviewResult rehydrateCachedReview(AiReviewResult cached) {
    final raw = cached.rawMarkdown.trim();
    if (!cached.hasStructuredContent && raw.isNotEmpty) {
      final reparsed = parseReviewResponse(
        raw,
        assignmentId: cached.assignmentId,
        mode: cached.mode,
        provider: cached.provider,
        model: cached.model,
        truncated: cached.isTruncated,
        createdAt: cached.createdAt,
      );
      if (reparsed.hasStructuredContent) {
        return reparsed;
      }
    } else if (cached.hasStructuredContent &&
        !cached.isTruncated &&
        raw.isNotEmpty) {
      if (_decodeReviewJson(raw)?.repaired == true) {
        return cached.copyWith(isTruncated: true);
      }
    }
    return cached;
  }

  static ({Map<String, dynamic> map, bool repaired})? _decodeReviewJson(
    String input,
  ) {
    var text = input.trim();
    if (text.isEmpty) return null;

    final fenceMatch =
        RegExp(r'```(?:json)?\s*([\s\S]*?)\s*```', caseSensitive: false)
            .firstMatch(text);
    if (fenceMatch != null) {
      text = fenceMatch.group(1)!.trim();
    } else if (text.startsWith('```')) {
      text = text.replaceFirst(RegExp(r'^```[a-zA-Z0-9_-]*\s*\n?'), '').trim();
    }

    final start = text.indexOf('{');
    if (start == -1) return null;

    final end = _findBalancedObjectEnd(text, start);
    if (end > start) {
      try {
        final decoded = jsonDecode(text.substring(start, end + 1));
        if (decoded is Map) {
          return (map: Map<String, dynamic>.from(decoded), repaired: false);
        }
      } catch (_) {
        // Fall through to truncated recovery.
      }
    }

    final repaired = _repairTruncatedJson(text.substring(start));
    if (repaired != null) {
      return (map: repaired, repaired: true);
    }
    return null;
  }

  static int _findBalancedObjectEnd(String text, int start) {
    var inString = false;
    var escaped = false;
    var depth = 0;

    for (var i = start; i < text.length; i++) {
      final ch = text[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (ch == r'\') {
          escaped = true;
        } else if (ch == '"') {
          inString = false;
        }
        continue;
      }

      if (ch == '"') {
        inString = true;
      } else if (ch == '{') {
        depth++;
      } else if (ch == '}') {
        depth--;
        if (depth == 0) {
          return i;
        }
      }
    }
    return -1;
  }

  static Map<String, dynamic>? _repairTruncatedJson(String fragment) {
    final direct = _tryCloseJsonSlice(fragment);
    if (direct != null) return direct;

    final cutpoints = <int>[];
    var inString = false;
    var escaped = false;

    for (var i = 0; i < fragment.length; i++) {
      final ch = fragment[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (ch == r'\') {
          escaped = true;
        } else if (ch == '"') {
          inString = false;
        }
        continue;
      }

      if (ch == '"') {
        inString = true;
      } else if (ch == ',') {
        cutpoints.add(i);
      } else if (ch == '{' || ch == '[') {
        cutpoints.add(i + 1);
      }
    }

    var attempts = 0;
    for (var idx = cutpoints.length - 1; idx >= 0 && attempts < 24; idx--) {
      final cut = cutpoints[idx];
      if (cut <= 0 || cut >= fragment.length) continue;
      attempts++;
      final repaired = _tryCloseJsonSlice(fragment.substring(0, cut));
      if (repaired != null) return repaired;
    }
    return null;
  }

  static Map<String, dynamic>? _tryCloseJsonSlice(String slice) {
    var inString = false;
    var escaped = false;
    final stack = <String>[];

    for (var i = 0; i < slice.length; i++) {
      final ch = slice[i];
      if (inString) {
        if (escaped) {
          escaped = false;
        } else if (ch == r'\') {
          escaped = true;
        } else if (ch == '"') {
          inString = false;
        }
        continue;
      }

      if (ch == '"') {
        inString = true;
      } else if (ch == '{' || ch == '[') {
        stack.add(ch);
      } else if (ch == '}' && stack.isNotEmpty && stack.last == '{') {
        stack.removeLast();
      } else if (ch == ']' && stack.isNotEmpty && stack.last == '[') {
        stack.removeLast();
      }
    }

    var buf = slice;
    if (inString) {
      if (escaped && buf.isNotEmpty) {
        buf = buf.substring(0, buf.length - 1);
      }
      final unicodeEscapeMatch =
          RegExp(r'\\u[0-9a-fA-F]{0,3}$').firstMatch(buf);
      if (unicodeEscapeMatch != null) {
        var backslashes = 0;
        for (var j = unicodeEscapeMatch.start - 1; j >= 0; j--) {
          if (buf[j] == r'\') {
            backslashes++;
          } else {
            break;
          }
        }
        if (backslashes.isEven) {
          buf = buf.substring(0, unicodeEscapeMatch.start);
        }
      }
      buf = '$buf"';
    }

    buf = buf.trimRight();
    if (buf.endsWith(',')) {
      buf = buf.substring(0, buf.length - 1).trimRight();
    }

    if (stack.isNotEmpty) {
      final closing = StringBuffer();
      for (var i = stack.length - 1; i >= 0; i--) {
        closing.write(stack[i] == '{' ? '}' : ']');
      }
      buf = '$buf$closing';
    }

    try {
      final decoded = jsonDecode(buf);
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return null;
  }

  Future<String> testConnection(AppSettings settings) async {
    _validateSettings(settings);
    final res = await _sendCompletion(
      settings: settings,
      systemPrompt: 'You are a connectivity probe.',
      userPrompt: 'Reply with OK.',
      attachments: const [],
      maxTokens: 1024,
      expectJson: false,
    );
    return res.text.trim().isEmpty ? 'OK' : res.text.trim();
  }

  Future<AiReviewResult> reviewHomework({
    required AppSettings settings,
    required Assignment assignment,
    required AiCheckMode mode,
    required List<AiAttachment> attachments,
    String pastedSolution = '',
  }) async {
    _validateSettings(settings);
    final included = attachments.where((a) => a.isIncluded).toList();
    final prompts = buildPrompts(
      assignment: assignment,
      mode: mode,
      language: settings.language,
      attachments: included,
      pastedSolution: pastedSolution,
    );

    final res = await _sendCompletion(
      settings: settings,
      systemPrompt: prompts.systemPrompt,
      userPrompt: prompts.userPrompt,
      attachments: included,
      maxTokens: reviewMaxTokensFor(settings),
      expectJson: true,
    );

    return parseReviewResponse(
      res.text,
      assignmentId: assignment.id,
      mode: mode,
      provider: settings.aiProvider,
      model: settings.aiModel.trim(),
      truncated: res.truncated,
    );
  }

  void _validateSettings(AppSettings settings) {
    if (settings.aiApiKey.trim().isEmpty) {
      throw const AiServiceException(
        'API key is missing. Add your key in Settings.',
        code: 'config',
      );
    }
    if (settings.aiModel.trim().isEmpty) {
      throw const AiServiceException(
        'Model name is missing. Specify a model in Settings.',
        code: 'config',
      );
    }
    final baseUrl = resolveBaseUrl(settings);
    final uri = Uri.tryParse(baseUrl);
    if (baseUrl.isEmpty ||
        uri == null ||
        !(uri.scheme == 'https' || uri.scheme == 'http') ||
        uri.host.isEmpty) {
      throw const AiServiceException(
        'Invalid Base URL. Use a valid http(s) endpoint.',
        code: 'config',
      );
    }
  }

  Future<({String text, bool truncated})> _sendCompletion({
    required AppSettings settings,
    required String systemPrompt,
    required String userPrompt,
    required List<AiAttachment> attachments,
    required int maxTokens,
    bool expectJson = false,
  }) async {
    if (settings.aiProvider == 'gemini') {
      return _sendGemini(
        settings: settings,
        systemPrompt: systemPrompt,
        userPrompt: userPrompt,
        attachments: attachments,
        maxTokens: maxTokens,
        expectJson: expectJson,
      );
    }
    return _sendOpenAiCompatible(
      settings: settings,
      systemPrompt: systemPrompt,
      userPrompt: userPrompt,
      attachments: attachments,
      maxTokens: maxTokens,
      expectJson: expectJson,
    );
  }

  Future<({String text, bool truncated})> _sendGemini({
    required AppSettings settings,
    required String systemPrompt,
    required String userPrompt,
    required List<AiAttachment> attachments,
    required int maxTokens,
    bool expectJson = false,
  }) async {
    final baseUrl = resolveBaseUrl(settings);
    final model = Uri.encodeComponent(settings.aiModel.trim());
    final url = '$baseUrl/v1beta/models/$model:generateContent';

    final parts = <Map<String, dynamic>>[
      {'text': userPrompt},
      for (final att in attachments)
        if (att.isBinary && att.base64Data != null && att.mimeType != null)
          {
            'inlineData': {
              'mimeType': att.mimeType,
              'data': att.base64Data,
            },
          },
    ];

    final body = {
      'systemInstruction': {
        'parts': [
          {'text': systemPrompt},
        ],
      },
      'contents': [
        {
          'role': 'user',
          'parts': parts,
        },
      ],
      'generationConfig': {
        'temperature': 0.2,
        'maxOutputTokens': maxTokens,
        if (expectJson) 'responseMimeType': 'application/json',
      },
    };

    try {
      final res = await _dio.post<dynamic>(
        url,
        data: body,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'x-goog-api-key': settings.aiApiKey.trim(),
          },
        ),
      );
      _throwIfErrorResponse(res);
      final data = _decodeJsonMap(res.data);
      final candidates = data['candidates'];
      var truncated = false;
      if (candidates is List && candidates.isNotEmpty) {
        final first = candidates.first;
        if (first is Map) {
          final finishReason =
              (first['finishReason'] ?? '').toString().toUpperCase();
          truncated = finishReason == 'MAX_TOKENS';
          final content = first['content'];
          if (content is Map && content['parts'] is List) {
            final textParts = (content['parts'] as List)
                .whereType<Map>()
                .map((p) => (p['text'] ?? '').toString())
                .where((t) => t.isNotEmpty)
                .join('\n');
            if (textParts.trim().isNotEmpty) {
              return (text: textParts, truncated: truncated);
            }
          }
        }
      }
      if (truncated) {
        throw const AiServiceException(
          'The AI model hit its output token limit before producing a response. Try again or choose another model.',
          code: 'truncated_empty',
        );
      }
      throw const AiServiceException(
        'The AI model returned an empty response.',
        code: 'empty_response',
      );
    } on DioException catch (e) {
      throw _mapDioException(e);
    }
  }

  Future<({String text, bool truncated})> _sendOpenAiCompatible({
    required AppSettings settings,
    required String systemPrompt,
    required String userPrompt,
    required List<AiAttachment> attachments,
    required int maxTokens,
    bool expectJson = false,
    bool allowTokenFallback = true,
  }) async {
    final baseUrl = resolveBaseUrl(settings);
    final url = baseUrl.endsWith('/chat/completions')
        ? baseUrl
        : '$baseUrl/chat/completions';

    final imageAttachments = attachments
        .where((a) =>
            a.isBinary &&
            a.base64Data != null &&
            (a.mimeType?.startsWith('image/') ?? false))
        .toList();
    final pdfAttachments = attachments
        .where((a) =>
            a.isBinary &&
            a.base64Data != null &&
            a.mimeType == 'application/pdf')
        .toList();

    final dynamic userContent =
        (imageAttachments.isEmpty && pdfAttachments.isEmpty)
            ? userPrompt
            : <Map<String, dynamic>>[
                {'type': 'text', 'text': userPrompt},
                for (final img in imageAttachments)
                  {
                    'type': 'image_url',
                    'image_url': {
                      'url': 'data:${img.mimeType};base64,${img.base64Data}',
                    },
                  },
                for (final pdf in pdfAttachments)
                  {
                    'type': 'file',
                    'file': {
                      'filename': pdf.name,
                      'file_data':
                          'data:application/pdf;base64,${pdf.base64Data}',
                    },
                  },
              ];

    final body = {
      'model': settings.aiModel.trim(),
      'messages': [
        {'role': 'system', 'content': systemPrompt},
        {'role': 'user', 'content': userContent},
      ],
      'temperature': 0.2,
      'max_tokens': maxTokens,
    };

    try {
      final res = await _dio.post<dynamic>(
        url,
        data: body,
        options: Options(
          headers: {
            'Content-Type': 'application/json',
            'Authorization': 'Bearer ${settings.aiApiKey.trim()}',
          },
        ),
      );
      if (allowTokenFallback &&
          maxTokens > 4096 &&
          _shouldFallbackMaxTokens(res.statusCode, res.data)) {
        return await _sendOpenAiCompatible(
          settings: settings,
          systemPrompt: systemPrompt,
          userPrompt: userPrompt,
          attachments: attachments,
          maxTokens: 4096,
          expectJson: expectJson,
          allowTokenFallback: false,
        );
      }
      _throwIfErrorResponse(res);
      final data = _decodeJsonMap(res.data);
      final choices = data['choices'];
      var truncated = false;
      if (choices is List && choices.isNotEmpty) {
        final first = choices.first;
        if (first is Map) {
          final finishReason =
              (first['finish_reason'] ?? '').toString().toLowerCase();
          truncated = finishReason == 'length';
          final message = first['message'];
          if (message is Map) {
            final content = message['content'];
            if (content is String && content.trim().isNotEmpty) {
              return (text: content, truncated: truncated);
            }
            if (content is List) {
              final text = content
                  .whereType<Map>()
                  .map((p) => (p['text'] ?? '').toString())
                  .where((t) => t.isNotEmpty)
                  .join('\n');
              if (text.trim().isNotEmpty) {
                return (text: text, truncated: truncated);
              }
            }
          }
        }
      }
      if (truncated) {
        throw const AiServiceException(
          'The AI model ran out of output tokens while reasoning before finishing the answer. Try again or choose another model.',
          code: 'truncated_empty',
        );
      }
      throw const AiServiceException(
        'The AI model returned an empty response.',
        code: 'empty_response',
      );
    } on DioException catch (e) {
      if (allowTokenFallback &&
          maxTokens > 4096 &&
          e.response != null &&
          _shouldFallbackMaxTokens(e.response!.statusCode, e.response!.data)) {
        return _sendOpenAiCompatible(
          settings: settings,
          systemPrompt: systemPrompt,
          userPrompt: userPrompt,
          attachments: attachments,
          maxTokens: 4096,
          expectJson: expectJson,
          allowTokenFallback: false,
        );
      }
      throw _mapDioException(e);
    }
  }

  bool _shouldFallbackMaxTokens(int? statusCode, dynamic rawData) {
    if (statusCode != 400 && statusCode != 422) return false;
    final providerMsg = _extractProviderMessage(rawData);
    return providerMsg != null &&
        providerMsg.toLowerCase().contains('max_tokens');
  }

  Map<String, dynamic> _decodeJsonMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.trim().isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }
    throw const AiServiceException(
      'Unexpected response format from AI provider.',
      code: 'bad_response',
    );
  }

  String? _extractProviderMessage(dynamic raw) {
    try {
      final map = _decodeJsonMap(raw);
      final err = map['error'];
      if (err is Map && err['message'] != null) {
        return err['message'].toString().trim();
      }
      if (map['message'] != null) {
        return map['message'].toString().trim();
      }
    } catch (_) {}
    return null;
  }

  void _throwIfErrorResponse(Response<dynamic> res) {
    final code = res.statusCode ?? 0;
    if (code < 400) return;

    final providerMsg = _extractProviderMessage(res.data);
    throw _buildStatusException(code, providerMsg);
  }

  AiServiceException _mapDioException(DioException e) {
    if (e.response != null) {
      final code = e.response!.statusCode ?? 0;
      String? providerMsg;
      try {
        final map = _decodeJsonMap(e.response!.data);
        final err = map['error'];
        if (err is Map && err['message'] != null) {
          providerMsg = err['message'].toString().trim();
        }
      } catch (_) {}
      if (code >= 400) {
        return _buildStatusException(code, providerMsg);
      }
    }
    if (e.type == DioExceptionType.connectionTimeout ||
        e.type == DioExceptionType.sendTimeout ||
        e.type == DioExceptionType.receiveTimeout) {
      return const AiServiceException(
        'Request timed out. Try smaller files or check your connection.',
        code: 'timeout',
      );
    }
    return const AiServiceException(
      'Network error while contacting the AI provider.',
      code: 'network',
    );
  }

  AiServiceException _buildStatusException(int status, String? providerMsg) {
    final suffix = (providerMsg != null && providerMsg.isNotEmpty)
        ? ' ($providerMsg)'
        : '';
    return switch (status) {
      401 => AiServiceException(
          'Invalid API key (401). Check your key in Settings.$suffix',
          statusCode: status,
          code: 'unauthorized',
        ),
      403 => AiServiceException(
          'Access denied (403). Verify key permissions or region access.$suffix',
          statusCode: status,
          code: 'forbidden',
        ),
      404 => AiServiceException(
          'Model or endpoint not found (404). Check model name and Base URL.$suffix',
          statusCode: status,
          code: 'not_found',
        ),
      429 => AiServiceException(
          'Rate limit or quota exceeded (429). Try again later or check provider billing.$suffix',
          statusCode: status,
          code: 'rate_limited',
        ),
      400 || 413 || 422 => AiServiceException(
          'Provider rejected the request ($status) — payload may be too large or the selected model does not support attached PDF/images. Try another model or disable PDF/image support in AI Settings.$suffix',
          statusCode: status,
          code: 'bad_request',
        ),
      _ => AiServiceException(
          'AI provider returned HTTP $status.$suffix',
          statusCode: status,
          code: 'http_$status',
        ),
    };
  }
}
