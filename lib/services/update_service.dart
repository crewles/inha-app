import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:shorebird_code_push/shorebird_code_push.dart' as shorebird;

import '../models/models.dart';
import 'pin_lock_service.dart';

enum UpdateCheckStatus { available, patchReady, upToDate, unavailable, error }

enum OtaPatchStatus { unavailable, upToDate, outdated, restartRequired, error }

enum ApkInstallStatus { launched, permissionRequired, cancelled, failed }

class ApkInstallResult {
  final ApkInstallStatus status;
  final String? apkPath;
  final String? errorMessage;

  const ApkInstallResult({
    required this.status,
    this.apkPath,
    this.errorMessage,
  });
}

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
/// and bridges native Android platform actions (app restart and home-screen
/// widget updates/pinning).
class UpdateService {
  static const String currentVersion = '1.3.0';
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

  UpdateService({
    Dio? dio,
    OtaPatchClient? otaClient,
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
        _otaClient = otaClient ?? ShorebirdOtaClient();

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

  static bool hasApkZipMagicBytes(List<int> bytes) {
    return bytes.length >= 4 &&
        bytes[0] == 0x50 &&
        bytes[1] == 0x4B &&
        bytes[2] == 0x03 &&
        bytes[3] == 0x04;
  }

  static bool isAllowedApkDownloadUrl(String rawUrl) {
    final uri = Uri.tryParse(rawUrl.trim());
    if (uri == null || uri.scheme != 'https') return false;
    final host = uri.host.toLowerCase();
    return host == 'github.com' ||
        host == 'githubusercontent.com' ||
        host.endsWith('.githubusercontent.com');
  }

  Future<ApkInstallResult> downloadAndInstallApk({
    required AppReleaseInfo release,
    void Function(int received, int total)? onProgress,
    CancelToken? cancelToken,
    Future<Directory> Function()? cacheDirProvider,
    Future<String> Function(String path)? installerOverride,
    Future<bool> Function()? canInstallOverride,
  }) async {
    final apkUrl = release.apkUrl?.trim() ?? '';
    if (!isAllowedApkDownloadUrl(apkUrl)) {
      return const ApkInstallResult(
        status: ApkInstallStatus.failed,
        errorMessage: 'Invalid APK URL',
      );
    }

    final canInstall = canInstallOverride != null
        ? await canInstallOverride()
        : (installerOverride != null
            ? true
            : await canRequestPackageInstalls());
    if (!canInstall) {
      return const ApkInstallResult(
        status: ApkInstallStatus.permissionRequired,
      );
    }

    File? partFile;
    try {
      final baseCache = await (cacheDirProvider ?? getTemporaryDirectory)();
      final updatesDir = Directory(p.join(baseCache.path, 'updates'));
      if (!await updatesDir.exists()) {
        await updatesDir.create(recursive: true);
      } else {
        await for (final entity in updatesDir.list(followLinks: false)) {
          if (entity is File) {
            final lower = p.basename(entity.path).toLowerCase();
            if (lower.endsWith('.apk') || lower.endsWith('.part')) {
              try {
                await entity.delete();
              } catch (_) {}
            }
          }
        }
      }

      final rawName = (release.apkName ?? 'inha-app-update.apk').trim();
      final safeBase = rawName
          .replaceAll(RegExp(r'[^a-zA-Z0-9._-]'), '_')
          .replaceAll(RegExp(r'^\.+'), '');
      final fileName = safeBase.toLowerCase().endsWith('.apk')
          ? safeBase
          : '${safeBase.isEmpty ? "update" : safeBase}.apk';
      final apkPath = p.join(updatesDir.path, fileName);
      final partPath = '$apkPath.part';
      partFile = File(partPath);

      await _dio.download(
        apkUrl,
        partPath,
        cancelToken: cancelToken,
        onReceiveProgress: onProgress,
        options: Options(
          receiveTimeout: const Duration(minutes: 5),
          responseType: ResponseType.stream,
          headers: const {'Accept': '*/*'},
          validateStatus: (s) => s != null && s >= 200 && s < 400,
        ),
      );

      if (!await partFile.exists()) {
        return const ApkInstallResult(
          status: ApkInstallStatus.failed,
          errorMessage: 'Downloaded file missing',
        );
      }
      final length = await partFile.length();
      if (length < 4) {
        await partFile.delete();
        return const ApkInstallResult(
          status: ApkInstallStatus.failed,
          errorMessage: 'Downloaded APK is empty',
        );
      }
      final raf = await partFile.open();
      final header = await raf.read(4);
      await raf.close();
      if (!hasApkZipMagicBytes(header)) {
        await partFile.delete();
        return const ApkInstallResult(
          status: ApkInstallStatus.failed,
          errorMessage: 'Downloaded file is not a valid APK archive',
        );
      }

      final finalFile = await partFile.rename(apkPath);
      final installer = installerOverride ?? installApk;
      if (installerOverride == null) {
        PinLockService.suppressNextResumeAutoLock();
      }
      final res = await installer(finalFile.path);
      if (installerOverride == null && res != 'launched') {
        PinLockService.clearResumeAutoLockSuppression();
      }
      if (res == 'launched') {
        return ApkInstallResult(
          status: ApkInstallStatus.launched,
          apkPath: finalFile.path,
        );
      }
      if (res == 'permission_required') {
        return ApkInstallResult(
          status: ApkInstallStatus.permissionRequired,
          apkPath: finalFile.path,
        );
      }
      try {
        await finalFile.delete();
      } catch (_) {}
      return ApkInstallResult(
        status: ApkInstallStatus.failed,
        errorMessage: 'Installer returned $res',
      );
    } on DioException catch (e) {
      if (partFile != null && await partFile.exists()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      if (CancelToken.isCancel(e)) {
        return const ApkInstallResult(status: ApkInstallStatus.cancelled);
      }
      return ApkInstallResult(
        status: ApkInstallStatus.failed,
        errorMessage: e.message ?? e.toString(),
      );
    } catch (e) {
      if (partFile != null && await partFile.exists()) {
        try {
          await partFile.delete();
        } catch (_) {}
      }
      return ApkInstallResult(
        status: ApkInstallStatus.failed,
        errorMessage: e.toString(),
      );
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

  static Future<bool> openInstallPermissionSettings() async {
    try {
      final res = await _platformChannel
          .invokeMethod<bool>('openInstallPermissionSettings');
      return res ?? false;
    } catch (_) {
      return false;
    }
  }

  static Future<String> installApk(String apkPath) async {
    try {
      final res = await _platformChannel
          .invokeMethod<String>('installApk', {'path': apkPath});
      return res ?? 'error';
    } catch (_) {
      return 'error';
    }
  }

  static Future<int> cleanupCachedUpdates() async {
    try {
      final res =
          await _platformChannel.invokeMethod<int>('cleanupCachedUpdates');
      return res ?? 0;
    } catch (_) {
      return 0;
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
