import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:inhahub/models/models.dart';
import 'package:inhahub/services/update_service.dart';
import 'package:inhahub/state/app_state.dart';
import 'package:inhahub/ui/screens/courses_screen.dart';
import 'package:inhahub/ui/screens/settings_screen.dart';
import 'package:inhahub/ui/theme/app_theme.dart';
import 'package:inhahub/ui/widgets/expressive_sheets.dart';

class _FakeOtaClient implements OtaPatchClient {
  @override
  bool isAvailable;
  OtaPatchStatus status;
  int? currentPatch;
  int? nextPatch;
  Object? checkError;
  Object? downloadError;
  Duration downloadDelay = Duration.zero;
  int checkCalls = 0;
  int downloadCalls = 0;

  _FakeOtaClient({
    this.isAvailable = true,
    this.status = OtaPatchStatus.upToDate,
    this.currentPatch,
    this.nextPatch,
    this.downloadDelay = Duration.zero,
  });

  @override
  Future<OtaPatchStatus> checkForUpdate() async {
    checkCalls++;
    if (checkError != null) throw checkError!;
    return status;
  }

  @override
  Future<void> downloadUpdate() async {
    downloadCalls++;
    if (downloadDelay > Duration.zero) {
      await Future<void>.delayed(downloadDelay);
    }
    if (downloadError != null) throw downloadError!;
    status = OtaPatchStatus.restartRequired;
    nextPatch ??= (currentPatch ?? 0) + 1;
  }

  @override
  Future<int?> readCurrentPatchNumber() async => currentPatch;

  @override
  Future<int?> readNextPatchNumber() async => nextPatch;
}

class _StubHttpAdapter implements HttpClientAdapter {
  final Future<ResponseBody> Function(RequestOptions options) handler;

  _StubHttpAdapter(this.handler);

  @override
  void close({bool force = false}) {}

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<List<int>>? requestStream,
    Future<void>? cancelFuture,
  ) =>
      handler(options);
}

class _TestAppState extends AppState {
  _TestAppState({super.updater}) {
    isInitializing = false;
    settings = const AppSettings(language: 'en');
    credentials = const UserCredentials(
      studentId: 'U2210001',
      eclassPassword: 'secret',
    );
    courses = const [
      Course(
        id: '101',
        name: 'Algorithms',
        isCurrent: true,
        overviewGrade: '95%',
      ),
    ];
  }

  @override
  Future<int> getDownloadsCacheBytes() async => 0;
}

Widget _wrapScreen(AppState app, Widget child) {
  return ChangeNotifierProvider<AppState>.value(
    value: app,
    child: MaterialApp(
      theme: AppTheme.buildTheme(AppTheme.lightColorScheme),
      home: child,
    ),
  );
}

void main() {
  group('UpdateService.compareVersions', () {
    test('compares semantic versions with v prefix and build metadata', () {
      expect(UpdateService.compareVersions('v1.2.12+19', '1.2.11'), greaterThan(0));
      expect(UpdateService.compareVersions('1.2.11', 'v1.2.11+18'), 0);
      expect(UpdateService.compareVersions('1.2.10', '1.2.11'), lessThan(0));
      expect(UpdateService.compareVersions('v1.3.0-beta.1', '1.2.99'), greaterThan(0));
    });
  });

  group('UpdateService OTA patching', () {
    test('returns unavailable when OTA client is unavailable', () async {
      final service = UpdateService(
        otaClient: _FakeOtaClient(isAvailable: false),
      );
      final res = await service.checkAndDownloadOtaPatch();
      expect(res.status, OtaPatchStatus.unavailable);
      expect(res.downloadedNow, isFalse);
    });

    test('returns upToDate with current patch number', () async {
      final service = UpdateService(
        otaClient: _FakeOtaClient(
          isAvailable: true,
          status: OtaPatchStatus.upToDate,
          currentPatch: 3,
        ),
      );
      final res = await service.checkAndDownloadOtaPatch();
      expect(res.status, OtaPatchStatus.upToDate);
      expect(res.currentPatchNumber, 3);
      expect(res.downloadedNow, isFalse);
    });

    test('downloads patch when outdated and reports restartRequired', () async {
      final ota = _FakeOtaClient(
        isAvailable: true,
        status: OtaPatchStatus.outdated,
        currentPatch: 2,
      );
      final service = UpdateService(otaClient: ota);

      final res = await service.checkAndDownloadOtaPatch();
      expect(ota.downloadCalls, 1);
      expect(res.status, OtaPatchStatus.restartRequired);
      expect(res.currentPatchNumber, 2);
      expect(res.nextPatchNumber, 3);
      expect(res.downloadedNow, isTrue);
    });

    test('reports restartRequired without re-downloading when already staged',
        () async {
      final ota = _FakeOtaClient(
        isAvailable: true,
        status: OtaPatchStatus.restartRequired,
        currentPatch: 2,
        nextPatch: 3,
      );
      final service = UpdateService(otaClient: ota);

      final res = await service.checkAndDownloadOtaPatch();
      expect(ota.downloadCalls, 0);
      expect(res.status, OtaPatchStatus.restartRequired);
      expect(res.nextPatchNumber, 3);
      expect(res.downloadedNow, isFalse);
    });

    test('returns error result if OTA download throws', () async {
      final ota = _FakeOtaClient(
        isAvailable: true,
        status: OtaPatchStatus.outdated,
      )..downloadError = StateError('network dropped');
      final service = UpdateService(otaClient: ota);

      final res = await service.checkAndDownloadOtaPatch();
      expect(res.status, OtaPatchStatus.error);
      expect(res.errorMessage, contains('network dropped'));
    });
  });

  group('UpdateService APK download cache & cleanup', () {
    late Directory tempDir;

    setUp(() async {
      tempDir = await Directory.systemTemp.createTemp('inha_update_test_');
    });

    tearDown(() async {
      if (await tempDir.exists()) {
        await tempDir.delete(recursive: true);
      }
    });

    test('downloads atomically via .part, reuses verified cache, and cleans up',
        () async {
      var requests = 0;
      final payload = List<int>.generate(128, (i) => i % 256);
      final dio = Dio()
        ..httpClientAdapter = _StubHttpAdapter((_) async {
          requests++;
          return ResponseBody.fromBytes(
            payload,
            200,
            headers: {
              Headers.contentLengthHeader: ['${payload.length}'],
            },
          );
        });

      final service = UpdateService(
        dio: dio,
        otaClient: _FakeOtaClient(isAvailable: false),
        tempDirProvider: () async => tempDir,
      );

      const release = AppReleaseInfo(
        version: '9.9.9',
        tagName: 'v9.9.9',
        title: 'Release 9.9.9',
        notes: 'Fixes',
        htmlUrl: 'https://example.com/releases/v9.9.9',
        apkUrl: 'https://example.com/app.apk',
        apkName: 'inha-app-v9.9.9-arm64.apk',
        apkSize: 128,
      );

      final path1 = await service.downloadApk(release);
      expect(requests, 1);
      expect(await File(path1).exists(), isTrue);
      expect(await File('$path1.part').exists(), isFalse);
      expect(await File(path1).length(), 128);

      // Second call reuses already verified file without another HTTP request.
      int? lastProgress;
      final path2 = await service.downloadApk(
        release,
        onProgress: (r, t) => lastProgress = r,
      );
      expect(path2, path1);
      expect(requests, 1);
      expect(lastProgress, 128);

      // Newer freshly downloaded APK (> currentVersion) is preserved across restart,
      // while .part and obsolete (<= currentVersion) APKs are cleaned up.
      final updatesDir =
          Directory('${tempDir.path}${Platform.pathSeparator}updates');
      final stalePart =
          File('${updatesDir.path}${Platform.pathSeparator}stale.apk.part');
      final oldApk = File(
        '${updatesDir.path}${Platform.pathSeparator}inha-app-v${UpdateService.currentVersion}-arm64.apk',
      );
      await stalePart.writeAsBytes([1, 2, 3]);
      await oldApk.writeAsBytes([4, 5, 6]);

      await service.cleanupCachedApks();
      expect(await File(path1).exists(), isTrue);
      expect(await stalePart.exists(), isFalse);
      expect(await oldApk.exists(), isFalse);
    });

    test('rejects HTTP 403 error responses even when validateStatus allows all',
        () async {
      final dio = Dio(BaseOptions(validateStatus: (_) => true))
        ..httpClientAdapter = _StubHttpAdapter((_) async {
          return ResponseBody.fromString(
            '<html>Rate limited</html>',
            403,
            headers: {
              Headers.contentTypeHeader: ['text/html'],
            },
          );
        });

      final service = UpdateService(
        dio: dio,
        otaClient: _FakeOtaClient(isAvailable: false),
        tempDirProvider: () async => tempDir,
      );

      const release = AppReleaseInfo(
        version: '1.2.12',
        tagName: 'v1.2.12',
        title: 'Release 1.2.12',
        notes: 'Fixes',
        htmlUrl: 'https://example.com/releases/v1.2.12',
        apkUrl: 'https://example.com/app.apk',
        apkName: 'inha-app-v1.2.12-arm64.apk',
        apkSize: 0,
      );

      await expectLater(service.downloadApk(release), throwsException);
      final updatesDir =
          Directory('${tempDir.path}${Platform.pathSeparator}updates');
      if (await updatesDir.exists()) {
        expect(await updatesDir.list().toList(), isEmpty);
      }
    });

    test('removes .part file when download size mismatches expected apkSize',
        () async {
      final dio = Dio()
        ..httpClientAdapter = _StubHttpAdapter((_) async {
          return ResponseBody.fromBytes([1, 2, 3], 200);
        });

      final service = UpdateService(
        dio: dio,
        otaClient: _FakeOtaClient(isAvailable: false),
        tempDirProvider: () async => tempDir,
      );

      const release = AppReleaseInfo(
        version: '1.2.12',
        tagName: 'v1.2.12',
        title: 'Release 1.2.12',
        notes: 'Fixes',
        htmlUrl: 'https://example.com/releases/v1.2.12',
        apkUrl: 'https://example.com/app.apk',
        apkName: 'broken.apk',
        apkSize: 9999,
      );

      await expectLater(service.downloadApk(release), throwsException);
      final updatesDir = Directory('${tempDir.path}${Platform.pathSeparator}updates');
      if (await updatesDir.exists()) {
        expect(await updatesDir.list().toList(), isEmpty);
      }
    });
  });

  group('AppState.checkForUpdate two-tier coordination', () {
    Dio buildReleaseDio(String tagName) {
      return Dio()
        ..httpClientAdapter = _StubHttpAdapter((_) async {
          final body = '''
          {
            "tag_name": "$tagName",
            "name": "Inha App $tagName",
            "body": "Bug fixes",
            "html_url": "https://github.com/crewles/inha-app/releases/tag/$tagName",
            "assets": [
              {
                "name": "inha-app-$tagName-arm64.apk",
                "browser_download_url": "https://github.com/crewles/inha-app/releases/download/$tagName/inha-app-$tagName-arm64.apk",
                "size": 1024
              }
            ]
          }
          ''';
          return ResponseBody.fromString(
            body,
            200,
            headers: {
              Headers.contentTypeHeader: ['application/json'],
            },
          );
        });
    }

    test('returns patchReady when OTA patch downloads and no newer APK exists',
        () async {
      final ota = _FakeOtaClient(
        isAvailable: true,
        status: OtaPatchStatus.outdated,
        currentPatch: 1,
      );
      final updater = UpdateService(
        dio: buildReleaseDio('v${UpdateService.currentVersion}'),
        otaClient: ota,
      );
      final app = _TestAppState(updater: updater);

      final res = await app.checkForUpdate();
      expect(res.status, UpdateCheckStatus.patchReady);
      expect(res.patchNumber, 2);
      expect(app.currentPatchNumber, 1);
      expect(app.pendingPatchNumber, 2);
      expect(app.isOtaPatchReady, isTrue);
      expect(app.availableUpdate, isNull);
    });

    test('prioritizes full APK update over OTA patch when newer tag exists',
        () async {
      final ota = _FakeOtaClient(
        isAvailable: true,
        status: OtaPatchStatus.outdated,
      );
      final updater = UpdateService(
        dio: buildReleaseDio('v9.9.9'),
        otaClient: ota,
      );
      final app = _TestAppState(updater: updater);

      final res = await app.checkForUpdate();
      expect(res.status, UpdateCheckStatus.available);
      expect(app.availableUpdate?.version, '9.9.9');
    });

    test('checks OTA once per call and deduplicates concurrent OTA checks',
        () async {
      final ota = _FakeOtaClient(
        isAvailable: true,
        status: OtaPatchStatus.outdated,
        currentPatch: 1,
        downloadDelay: const Duration(milliseconds: 50),
      );
      final updater = UpdateService(
        dio: buildReleaseDio('v${UpdateService.currentVersion}'),
        otaClient: ota,
      );
      final app = _TestAppState(updater: updater);

      final results = await Future.wait([
        app.checkForUpdate(silent: true),
        app.checkForUpdate(silent: false),
      ]);

      expect(ota.checkCalls, 1);
      expect(ota.downloadCalls, 1);
      expect(results[0].status, UpdateCheckStatus.patchReady);
      expect(results[1].status, UpdateCheckStatus.patchReady);
    });
  });

  group('Two-tier update UI widgets', () {
    testWidgets('CoursesScreen shows OTA restart banner and dismisses it',
        (tester) async {
      final app = _TestAppState()
        ..isOtaPatchReady = true
        ..pendingPatchNumber = 4;

      await tester.pumpWidget(_wrapScreen(app, const CoursesScreen()));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('ota_patch_banner')), findsOneWidget);
      expect(find.text('Quick Update Ready'), findsOneWidget);
      expect(find.byKey(const ValueKey('ota_restart_btn')), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('ota_dismiss_btn')));
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('ota_patch_banner')), findsNothing);
    });

    testWidgets('SettingsScreen displays patch number and Restart pill',
        (tester) async {
      final app = _TestAppState()
        ..currentPatchNumber = 5
        ..isOtaPatchReady = true
        ..pendingPatchNumber = 6;

      await tester.pumpWidget(_wrapScreen(app, const SettingsScreen()));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.byKey(const ValueKey('check_updates_btn')),
        300,
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Current version v${UpdateService.currentVersion} (patch #5) • GitHub Releases',
        ),
        findsOneWidget,
      );
      expect(find.text('Restart'), findsOneWidget);
    });

    testWidgets('UpdateAvailableSheet renders release details and install button',
        (tester) async {
      final app = _TestAppState();
      const release = AppReleaseInfo(
        version: '1.3.0',
        tagName: 'v1.3.0',
        title: 'Inha App v1.3.0',
        notes: 'Faster timetable sync',
        htmlUrl: 'https://github.com/crewles/inha-app/releases/tag/v1.3.0',
        apkUrl: 'https://github.com/crewles/inha-app/releases/download/v1.3.0/app.apk',
        apkName: 'app.apk',
        apkSize: 15 * 1024 * 1024,
      );

      await tester.pumpWidget(
        _wrapScreen(
          app,
          Builder(
            builder: (context) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  onPressed: () => showUpdateAvailableSheet(context, release),
                  child: const Text('Open Sheet'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Sheet'));
      await tester.pumpAndSettle();

      expect(find.text('Update Available'), findsOneWidget);
      expect(find.text('v1.3.0'), findsOneWidget);
      expect(find.text('Faster timetable sync'), findsOneWidget);
      expect(find.text('Download & Install'), findsOneWidget);
    });
  });
}
