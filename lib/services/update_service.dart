import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart' as shorebird;

import '../models/models.dart';

enum UpdateCheckStatus { available, patchReady, upToDate, unavailable, error }

enum OtaPatchStatus { unavailable, upToDate, outdated, restartRequired, error }

enum ApkInstallResult { started, permissionRequired, failed }

class OtaPatchResult {
  final OtaPatchStatus status;
  final int? currentPatchNumber;
  final int? nextPatchNumber;
  final bool downloadedNow;
  final String? errorMessage;

  const OtaPatchResult({
    required this.status,
    this.currentPatchNumber,
    this.nextPatchNumber,
    this.downloadedNow = false,
    this.errorMessage,
  });
}

class UpdateCheckResult {
  final UpdateCheckStatus status;
  final AppReleaseInfo? release;
  final int? patchNumber;
  final String? errorMessage;

  const UpdateCheckResult({
    required this.status,
    this.release,
    this.patchNumber,
    this.errorMessage,
  });
}

/// Abstraction over OTA patch providers (Shorebird) for testability.
abstract class OtaPatchClient {
  bool get isAvailable;
  Future<OtaPatchStatus> checkForUpdate();
  Future<void> downloadUpdate();
  Future<int?> readCurrentPatchNumber();
  Future<int?> readNextPatchNumber();
}

/// Default [OtaPatchClient] backed by `package:shorebird_code_push`.
class ShorebirdOtaClient implements OtaPatchClient {
  shorebird.ShorebirdUpdater? _updater;

  ShorebirdOtaClient({shorebird.ShorebirdUpdater? updater})
      : _updater = updater;

  shorebird.ShorebirdUpdater get _instance =>
      _updater ??= shorebird.ShorebirdUpdater();

  @override
  bool get isAvailable {
    if (kIsWeb) return false;
    try {
      return _instance.isAvailable;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<OtaPatchStatus> checkForUpdate() async {
    if (!isAvailable) return OtaPatchStatus.unavailable;
    final status = await _instance.checkForUpdate();
    switch (status) {
      case shorebird.UpdateStatus.upToDate:
        return OtaPatchStatus.upToDate;
      case shorebird.UpdateStatus.outdated:
        return OtaPatchStatus.outdated;
      case shorebird.UpdateStatus.restartRequired:
        return OtaPatchStatus.restartRequired;
      case shorebird.UpdateStatus.unavailable:
        return OtaPatchStatus.unavailable;
    }
  }

  @override
  Future<void> downloadUpdate() async {
    await _instance.update();
  }

  @override
  Future<int?> readCurrentPatchNumber() async {
    if (!isAvailable) return null;
    try {
      return (await _instance.readCurrentPatch())?.number;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<int?> readNextPatchNumber() async {
    if (!isAvailable) return null;
    try {
      return (await _instance.readNextPatch())?.number;
    } catch (_) {
      return null;
    }
  }
}

/// Checks GitHub Releases and Shorebird OTA patches for `crewles/inha-app`,
/// and bridges native Android platform actions (APK installer, app restart,
/// home-screen widget updates/pinning).
class UpdateService {
  static const String currentVersion = '1.2.11';
  static const String repoOwner = 'crewles';
  static const String repoName = 'inha-app';
  static const String latestReleaseApi =
      'https://api.github.com/repos/$repoOwner/$repoName/releases/latest';
  static const String repoWebUrl = 'https://github.com/$repoOwner/$repoName';
  static const String releasesWebUrl =
      'https://github.com/$repoOwner/$repoName/releases';

  static const MethodChannel _platformChannel =
      MethodChannel('uz.inha.inhahub/app_platform');

  final Dio _dio;
  final OtaPatchClient _otaClient;
  final Future<Directory> Function() _tempDirProvider;

  UpdateService({
    Dio? dio,
    OtaPatchClient? otaClient,
    Future<Directory> Function()? tempDirProvider,
  })  : _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 10),
                receiveTimeout: const Duration(seconds: 15),
                validateStatus: (_) => true,
                headers: const {
                  'Accept': 'application/vnd.github+json',
                  'User-Agent': 'InhaApp/$currentVersion',
                },
              ),
            ),
        _otaClient = otaClient ?? ShorebirdOtaClient(),
        _tempDirProvider = tempDirProvider ?? getTemporaryDirectory;

  bool get isOtaAvailable => _otaClient.isAvailable;

  /// Compares two semantic version strings (`v1.0.3+4` vs `1.0.2`).
  /// Returns `> 0` if [a] > [b], `< 0` if [a] < [b], `0` if equal.
  static int compareVersions(String a, String b) {
    List<int> parse(String raw) {
      var clean = raw.trim();
      if (clean.startsWith('v') || clean.startsWith('V')) {
        clean = clean.substring(1);
      }
      clean = clean.split('+').first.split('-').first;
      return clean
          .split('.')
          .map((part) => int.tryParse(part.trim()) ?? 0)
          .toList();
    }

    final pa = parse(a);
    final pb = parse(b);
    final len = pa.length > pb.length ? pa.length : pb.length;
    for (int i = 0; i < len; i++) {
      final va = i < pa.length ? pa[i] : 0;
      final vb = i < pb.length ? pb[i] : 0;
      if (va != vb) return va.compareTo(vb);
    }
    return 0;
  }

  Future<int?> readCurrentPatchNumber() async {
    try {
      return await _otaClient.readCurrentPatchNumber();
    } catch (_) {
      return null;
    }
  }

  Future<OtaPatchStatus> checkOtaStatus() async {
    try {
      if (!_otaClient.isAvailable) return OtaPatchStatus.unavailable;
      return await _otaClient.checkForUpdate();
    } catch (_) {
      return OtaPatchStatus.error;
    }
  }

  Future<OtaPatchResult> checkAndDownloadOtaPatch({
    void Function()? onDownloading,
  }) async {
    if (!_otaClient.isAvailable) {
      return const OtaPatchResult(status: OtaPatchStatus.unavailable);
    }
    try {
      final current = await _otaClient.readCurrentPatchNumber();
      final status = await _otaClient.checkForUpdate();
      if (status == OtaPatchStatus.outdated) {
        onDownloading?.call();
        await _otaClient.downloadUpdate();
        final next = await _otaClient.readNextPatchNumber();
        return OtaPatchResult(
          status: OtaPatchStatus.restartRequired,
          currentPatchNumber: current,
          nextPatchNumber: next,
          downloadedNow: true,
        );
      }
      if (status == OtaPatchStatus.restartRequired) {
        final next = await _otaClient.readNextPatchNumber();
        return OtaPatchResult(
          status: OtaPatchStatus.restartRequired,
          currentPatchNumber: current,
          nextPatchNumber: next,
          downloadedNow: false,
        );
      }
      return OtaPatchResult(
        status: status,
        currentPatchNumber: current,
      );
    } catch (e) {
      return OtaPatchResult(
        status: OtaPatchStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<UpdateCheckResult> checkForUpdate() async {
    try {
      final resp = await _dio.get<dynamic>(latestReleaseApi);
      final code = resp.statusCode ?? 0;
      if (code == 404 || code == 403) {
        return const UpdateCheckResult(status: UpdateCheckStatus.unavailable);
      }
      if (code != 200 || resp.data is! Map) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.error,
          errorMessage: 'HTTP $code',
        );
      }

      final data = Map<String, dynamic>.from(resp.data as Map);
      final tag = (data['tag_name'] ?? '').toString().trim();
      final name = (data['name'] ?? tag).toString().trim();
      final body = (data['body'] ?? '').toString().trim();
      final htmlUrl = (data['html_url'] ?? releasesWebUrl).toString().trim();

      String? apkUrl;
      String? apkName;
      int apkSize = 0;
      final isIos = !kIsWeb && Platform.isIOS;
      final assets = (data['assets'] as List?) ?? [];
      for (final asset in assets) {
        if (asset is! Map) continue;
        final aName = (asset['name'] ?? '').toString();
        final lowerName = aName.toLowerCase();
        final dlUrl = (asset['browser_download_url'] ?? '').toString();
        final aSize = (asset['size'] as int?) ?? 0;
        if (dlUrl.isEmpty) continue;
        if (isIos) {
          if (!lowerName.endsWith('.ipa')) continue;
          apkUrl = dlUrl;
          apkName = aName;
          apkSize = aSize;
          break;
        } else {
          if (!lowerName.endsWith('.apk')) continue;
          if (apkUrl == null || lowerName.contains('arm64')) {
            apkUrl = dlUrl;
            apkName = aName;
            apkSize = aSize;
            if (lowerName.contains('arm64')) break;
          }
        }
      }

      final cleanTag =
          tag.startsWith('v') || tag.startsWith('V') ? tag.substring(1) : tag;
      final info = AppReleaseInfo(
        version: cleanTag.isNotEmpty ? cleanTag : tag,
        tagName: tag,
        title: name,
        notes: body,
        htmlUrl: htmlUrl,
        apkUrl: apkUrl,
        apkName: apkName,
        apkSize: apkSize,
      );

      if (tag.isNotEmpty && compareVersions(tag, currentVersion) > 0) {
        return UpdateCheckResult(
          status: UpdateCheckStatus.available,
          release: info,
        );
      }
      return UpdateCheckResult(
        status: UpdateCheckStatus.upToDate,
        release: info,
      );
    } catch (e) {
      return UpdateCheckResult(
        status: UpdateCheckStatus.error,
        errorMessage: e.toString(),
      );
    }
  }

  Future<Directory> _getUpdatesDir() async {
    final tempDir = await _tempDirProvider();
    return Directory(p.join(tempDir.path, 'updates'));
  }

  /// Removes stale `.part` and obsolete `.apk` files from previous updates.
  ///
  /// Freshly downloaded APKs for a version newer than [currentVersion] are
  /// preserved for up to [maxAge] so they survive Android 11+ killing the app
  /// process when the user grants "Install unknown apps".
  Future<void> cleanupCachedApks({
    Duration maxAge = const Duration(hours: 24),
  }) async {
    try {
      final updatesDir = await _getUpdatesDir();
      if (!await updatesDir.exists()) return;
      final now = DateTime.now();
      final versionRe = RegExp(r'(\d+\.\d+\.\d+)');
      await for (final entity in updatesDir.list()) {
        if (entity is! File) continue;
        try {
          final name = p.basename(entity.path).toLowerCase();
          if (name.endsWith('.apk')) {
            final match = versionRe.firstMatch(name);
            final isNewer = match != null &&
                compareVersions(match.group(1)!, currentVersion) > 0;
            if (isNewer) {
              final modified = await entity.lastModified();
              if (now.difference(modified) < maxAge) {
                continue;
              }
            }
          }
          await entity.delete();
        } catch (_) {}
      }
    } catch (_) {}
  }

  Future<String> downloadApk(
    AppReleaseInfo release, {
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
  }) async {
    final url = release.apkUrl;
    if (url == null || url.isEmpty) {
      throw Exception('APK asset not found in release ${release.tagName}');
    }
    final updatesDir = await _getUpdatesDir();
    if (!await updatesDir.exists()) {
      await updatesDir.create(recursive: true);
    }
    final rawName = release.apkName?.isNotEmpty == true
        ? release.apkName!
        : 'inha-app-${release.version}.apk';
    final safeName = p.basename(rawName).replaceAll(RegExp(r'[^\w.\-]'), '_');
    final outPath = p.join(updatesDir.path, safeName);
    final outFile = File(outPath);

    // Reuse an already verified cached APK (e.g. after returning from Settings).
    if (await outFile.exists()) {
      final existingLen = await outFile.length();
      if (existingLen > 0 &&
          (release.apkSize <= 0 || existingLen == release.apkSize)) {
        onProgress?.call(existingLen, existingLen);
        return outPath;
      }
    }

    final partPath = '$outPath.part';
    final partFile = File(partPath);
    if (await partFile.exists()) {
      try {
        await partFile.delete();
      } catch (_) {}
    }

    try {
      await _dio.download(
        url,
        partPath,
        cancelToken: cancelToken,
        onReceiveProgress: onProgress,
        options: Options(
          receiveTimeout: const Duration(minutes: 5),
          headers: const {'Accept': 'application/octet-stream'},
          validateStatus: (status) =>
              status != null && status >= 200 && status < 300,
        ),
      );
      if (!await partFile.exists()) {
        throw Exception('Downloaded APK file is missing');
      }
      final downloadedLen = await partFile.length();
      if (downloadedLen <= 0 ||
          (release.apkSize > 0 && downloadedLen != release.apkSize)) {
        throw Exception('Incomplete APK download ($downloadedLen bytes)');
      }
      if (await outFile.exists()) {
        await outFile.delete();
      }
      await partFile.rename(outPath);
      return outPath;
    } catch (_) {
      if (await partFile.exists()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      rethrow;
    }
  }

  static Future<bool> canRequestPackageInstalls() async {
    try {
      final res =
          await _platformChannel.invokeMethod<bool>('canRequestPackageInstalls');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<bool> openUnknownSourcesSettings() async {
    try {
      final res = await _platformChannel
          .invokeMethod<bool>('openUnknownSourcesSettings');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<ApkInstallResult> installApk(String filePath) async {
    try {
      final res = await _platformChannel
          .invokeMethod<dynamic>('installApk', {'path': filePath});
      if (res == 'started' || res == true) {
        return ApkInstallResult.started;
      }
      if (res == 'permission_required') {
        return ApkInstallResult.permissionRequired;
      }
      return ApkInstallResult.failed;
    } catch (_) {
      return ApkInstallResult.failed;
    }
  }

  static Future<bool> restartApp() async {
    try {
      final res = await _platformChannel.invokeMethod<bool>('restartApp');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<void> refreshHomeWidgets() async {
    try {
      await _platformChannel.invokeMethod<bool>('updateWidgets');
    } catch (_) {}
  }

  static Future<bool> requestPinWidget(String widgetKey) async {
    try {
      final res = await _platformChannel
          .invokeMethod<bool>('requestPinWidget', {'widget': widgetKey});
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<int?> getInitialTab() async {
    try {
      return await _platformChannel.invokeMethod<int>('getInitialTab');
    } catch (_) {
      return null;
    }
  }

  static void setOnOpenTabHandler(void Function(int tabIndex) onOpenTab) {
    try {
      _platformChannel.setMethodCallHandler((call) async {
        if (call.method == 'openTab' && call.arguments is int) {
          onOpenTab(call.arguments as int);
        }
      });
    } catch (_) {}
  }
}
