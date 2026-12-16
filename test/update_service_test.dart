import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:inhahub/models/models.dart';
import 'package:inhahub/services/ins_service.dart';
import 'package:inhahub/services/update_service.dart';
import 'package:inhahub/state/app_state.dart';
import 'package:inhahub/ui/screens/courses_screen.dart';
import 'package:inhahub/ui/screens/privacy_policy_screen.dart';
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
        version: '1.4.0',
        tagName: 'v1.4.0',
        title: 'Inha App v1.4.0',
        notes: 'Faster timetable sync',
        htmlUrl: 'https://github.com/crewles/inha-app/releases/tag/v1.4.0',
        apkUrl: 'https://github.com/crewles/inha-app/releases/download/v1.4.0/app.apk',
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
      expect(find.text('v1.4.0'), findsOneWidget);
      expect(find.text('Faster timetable sync'), findsOneWidget);
      expect(find.text('Download & Install'), findsOneWidget);
    });

    testWidgets(
        'PrivacyPolicyScreen discloses GitHub, Shorebird, AI, and ML Kit in EN/RU and dark theme',
        (tester) async {
      final app = _TestAppState();
      await tester.pumpWidget(_wrapScreen(app, const PrivacyPolicyScreen()));
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Document Scanner (Google ML Kit)'),
        250,
      );
      await tester.pumpAndSettle();

      expect(find.text('api.github.com • api.shorebird.dev'), findsOneWidget);
      expect(find.text('Updates'), findsOneWidget);
      expect(find.text('Your chosen AI provider'), findsOneWidget);
      expect(find.text('Optional'), findsOneWidget);
      expect(find.text('Document Scanner (Google ML Kit)'), findsOneWidget);
      expect(find.text('On-device'), findsOneWidget);

      app.settings = const AppSettings(language: 'ru');
      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: app,
          child: MaterialApp(
            theme: AppTheme.buildTheme(AppTheme.darkColorScheme),
            home: const PrivacyPolicyScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.scrollUntilVisible(
        find.text('Сканер документов (Google ML Kit)'),
        250,
      );
      await tester.pumpAndSettle();

      expect(find.text('Выбранный вами AI-провайдер'), findsOneWidget);
      expect(find.text('По выбору'), findsOneWidget);
      expect(find.text('Сканер документов (Google ML Kit)'), findsOneWidget);
      expect(find.text('На устройстве'), findsOneWidget);
    });
  });

  group('UpdateService in-app APK downloader', () {
    test('hasApkZipMagicBytes accepts PK header and rejects HTML/short data',
        () {
      expect(UpdateService.hasApkZipMagicBytes([0x50, 0x4B, 0x03, 0x04]),
          isTrue);
      expect(UpdateService.hasApkZipMagicBytes([0x3C, 0x68, 0x74, 0x6D]),
          isFalse);
      expect(UpdateService.hasApkZipMagicBytes([0x50, 0x4B]), isFalse);
    });

    test('downloads valid APK, reports progress, and invokes installer',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('inha_upd_ok_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final apkBytes = Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 1, 2, 3, 4]);
      final dio = Dio();
      RequestOptions? capturedOptions;
      dio.httpClientAdapter = _StubHttpAdapter((options) async {
        capturedOptions = options;
        return ResponseBody.fromBytes(
          apkBytes,
          200,
          headers: {
            Headers.contentLengthHeader: ['${apkBytes.length}'],
          },
        );
      });
      final svc = UpdateService(dio: dio, otaClient: _FakeOtaClient());
      String? installedPath;
      final progressEvents = <int>[];

      final res = await svc.downloadAndInstallApk(
        release: const AppReleaseInfo(
          version: '1.3.0',
          tagName: 'v1.3.0',
          title: 'v1.3.0',
          notes: '',
          htmlUrl: 'https://github.com/crewles/inha-app/releases/tag/v1.3.0',
          apkUrl:
              'https://github.com/crewles/inha-app/releases/download/v1.3.0/app.apk',
          apkName: 'app.apk',
          apkSize: 8,
        ),
        cacheDirProvider: () async => tempDir,
        onProgress: (r, _) => progressEvents.add(r),
        installerOverride: (path) async {
          installedPath = path;
          return 'launched';
        },
      );

      expect(res.status, ApkInstallStatus.launched);
      expect(capturedOptions?.headers['Accept'], '*/*');
      expect(capturedOptions?.responseType, ResponseType.stream);
      expect(installedPath, isNotNull);
      expect(File(installedPath!).existsSync(), isTrue);
      expect(progressEvents, isNotEmpty);
    });

    test('returns permissionRequired before downloading when install permission denied',
        () async {
      var httpCalls = 0;
      final dio = Dio();
      dio.httpClientAdapter = _StubHttpAdapter((_) async {
        httpCalls++;
        return ResponseBody.fromBytes(const <int>[], 200);
      });
      final svc = UpdateService(dio: dio, otaClient: _FakeOtaClient());

      final res = await svc.downloadAndInstallApk(
        release: const AppReleaseInfo(
          version: '1.3.0',
          tagName: 'v1.3.0',
          title: 'v1.3.0',
          notes: '',
          htmlUrl: 'https://github.com/crewles/inha-app/releases/tag/v1.3.0',
          apkUrl:
              'https://github.com/crewles/inha-app/releases/download/v1.3.0/app.apk',
          apkName: 'app.apk',
        ),
        canInstallOverride: () async => false,
      );

      expect(res.status, ApkInstallStatus.permissionRequired);
      expect(res.apkPath, isNull);
      expect(httpCalls, 0);
    });

    test('returns permissionRequired and preserves APK for retry', () async {
      final tempDir = await Directory.systemTemp.createTemp('inha_upd_perm_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final apkBytes = Uint8List.fromList([0x50, 0x4B, 0x03, 0x04, 9, 8]);
      final dio = Dio();
      dio.httpClientAdapter = _StubHttpAdapter(
        (_) async => ResponseBody.fromBytes(apkBytes, 200),
      );
      final svc = UpdateService(dio: dio, otaClient: _FakeOtaClient());

      final res = await svc.downloadAndInstallApk(
        release: const AppReleaseInfo(
          version: '1.3.0',
          tagName: 'v1.3.0',
          title: 'v1.3.0',
          notes: '',
          htmlUrl: 'https://github.com/crewles/inha-app/releases/tag/v1.3.0',
          apkUrl:
              'https://github.com/crewles/inha-app/releases/download/v1.3.0/app.apk',
          apkName: 'app.apk',
        ),
        cacheDirProvider: () async => tempDir,
        installerOverride: (_) async => 'permission_required',
      );

      expect(res.status, ApkInstallStatus.permissionRequired);
      expect(res.apkPath, isNotNull);
      expect(File(res.apkPath!).existsSync(), isTrue);
    });

    test('isTrustedInsHost restricts TLS override strictly to ins.inha.uz', () {
      expect(InsService.isTrustedInsHost('ins.inha.uz'), isTrue);
      expect(InsService.isTrustedInsHost('INS.INHA.UZ'), isTrue);
      expect(InsService.isTrustedInsHost('eclass.inha.ac.kr'), isFalse);
      expect(InsService.isTrustedInsHost('evil.ins.inha.uz'), isFalse);
      expect(InsService.isTrustedInsHost('ins.inha.uz.evil.com'), isFalse);
    });

    test('isAllowedApkDownloadUrl accepts only GitHub HTTPS hosts', () {
      expect(
        UpdateService.isAllowedApkDownloadUrl(
          'https://github.com/crewles/inha-app/releases/download/v1.3.0/app.apk',
        ),
        isTrue,
      );
      expect(
        UpdateService.isAllowedApkDownloadUrl(
          'https://objects.githubusercontent.com/github-production-release-asset/app.apk',
        ),
        isTrue,
      );
      expect(
        UpdateService.isAllowedApkDownloadUrl(
          'http://github.com/crewles/inha-app/releases/download/v1.3.0/app.apk',
        ),
        isFalse,
      );
      expect(
        UpdateService.isAllowedApkDownloadUrl('https://evil.example.com/app.apk'),
        isFalse,
      );
      expect(
        UpdateService.isAllowedApkDownloadUrl(
          'https://github.com.evil.com/app.apk',
        ),
        isFalse,
      );
    });

    test('rejects non-GitHub APK URL before making any HTTP call', () async {
      var httpCalls = 0;
      final dio = Dio();
      dio.httpClientAdapter = _StubHttpAdapter((_) async {
        httpCalls++;
        return ResponseBody.fromBytes(const <int>[], 200);
      });
      final svc = UpdateService(dio: dio, otaClient: _FakeOtaClient());

      final res = await svc.downloadAndInstallApk(
        release: const AppReleaseInfo(
          version: '1.3.0',
          tagName: 'v1.3.0',
          title: 'v1.3.0',
          notes: '',
          htmlUrl: 'https://github.com/crewles/inha-app/releases/tag/v1.3.0',
          apkUrl: 'https://evil.example.com/app.apk',
          apkName: 'app.apk',
        ),
      );

      expect(res.status, ApkInstallStatus.failed);
      expect(res.errorMessage, 'Invalid APK URL');
      expect(httpCalls, 0);
    });

    test('rejects corrupted non-APK payload and deletes part file', () async {
      final tempDir = await Directory.systemTemp.createTemp('inha_upd_bad_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final dio = Dio();
      dio.httpClientAdapter = _StubHttpAdapter(
        (_) async => ResponseBody.fromString('<html>404</html>', 200),
      );
      final svc = UpdateService(dio: dio, otaClient: _FakeOtaClient());

      final res = await svc.downloadAndInstallApk(
        release: const AppReleaseInfo(
          version: '1.3.0',
          tagName: 'v1.3.0',
          title: 'v1.3.0',
          notes: '',
          htmlUrl: 'https://github.com/crewles/inha-app/releases/tag/v1.3.0',
          apkUrl:
              'https://github.com/crewles/inha-app/releases/download/v1.3.0/app.apk',
          apkName: 'app.apk',
        ),
        cacheDirProvider: () async => tempDir,
        installerOverride: (_) async => 'launched',
      );

      expect(res.status, ApkInstallStatus.failed);
      final updatesDir = Directory('${tempDir.path}${Platform.pathSeparator}updates');
      expect(updatesDir.listSync(), isEmpty);
    });
  });
}
