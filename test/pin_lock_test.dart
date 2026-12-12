import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

import 'package:inhahub/l10n/strings.dart';
import 'package:inhahub/models/models.dart';
import 'package:inhahub/services/pin_lock_service.dart';
import 'package:inhahub/state/app_state.dart';
import 'package:inhahub/ui/screens/pin_lock_screen.dart';
import 'package:inhahub/ui/screens/settings_screen.dart';
import 'package:inhahub/ui/theme/app_theme.dart';

class _FakePinAppState extends AppState {
  String storedHash = '';
  bool logoutCalled = false;
  DateTime? fakeBackgroundedAt;
  String? queuedPayload;

  _FakePinAppState({
    String language = 'en',
    String autoLock = PinLockService.autoLock1Min,
    String? initialPin,
    bool locked = false,
  }) {
    isInitializing = false;
    credentials = const UserCredentials(
      studentId: 'U2310042',
      eclassPassword: 'synthetic-password',
    );
    if (initialPin != null) {
      storedHash = PinLockService.hashPin(initialPin, rounds: 16);
    }
    settings = AppSettings(
      language: language,
      pinEnabled: storedHash.isNotEmpty,
      pinAutoLock: autoLock,
    );
    isAppLocked = locked && storedHash.isNotEmpty;
  }

  @override
  bool get isPinConfigured => storedHash.isNotEmpty && settings.pinEnabled;

  @override
  Future<int> getDownloadsCacheBytes() async => 0;

  @override
  Future<void> updateSettings(AppSettings updated) async {
    settings = updated.copyWith(
      pinEnabled: storedHash.isNotEmpty,
      pinAutoLock: PinLockService.normalizeAutoLockMode(updated.pinAutoLock),
    );
    notifyListeners();
  }

  @override
  Future<void> setPin(String pin) async {
    storedHash = PinLockService.hashPin(pin, rounds: 16);
    pinFailedAttempts = 0;
    pinLockedUntilMs = 0;
    isAppLocked = false;
    fakeBackgroundedAt = null;
    settings = settings.copyWith(pinEnabled: true);
    notifyListeners();
  }

  @override
  Future<bool> verifyPin(String pin, {DateTime? now}) async {
    final nowMs = (now ?? DateTime.now()).millisecondsSinceEpoch;
    if (pinLockedUntilMs > nowMs) return false;
    if (PinLockService.verifyPin(pin, storedHash)) {
      pinFailedAttempts = 0;
      pinLockedUntilMs = 0;
      notifyListeners();
      return true;
    }
    pinFailedAttempts += 1;
    if (pinFailedAttempts >= PinLockService.maxFailedAttempts) {
      pinLockedUntilMs = nowMs + PinLockService.lockoutDuration.inMilliseconds;
      pinFailedAttempts = 0;
    }
    notifyListeners();
    return false;
  }

  @override
  Future<bool> unlockWithPin(String pin, {DateTime? now}) async {
    final ok = await verifyPin(pin, now: now);
    if (!ok) return false;
    isAppLocked = false;
    fakeBackgroundedAt = null;
    notifyListeners();
    final pending = queuedPayload;
    queuedPayload = null;
    if (pending != null && pending.isNotEmpty) {
      handleNotificationPayload(pending);
    }
    return true;
  }

  @override
  Future<bool> changePin(String currentPin, String newPin) async {
    final ok = await verifyPin(currentPin);
    if (!ok) return false;
    await setPin(newPin);
    return true;
  }

  @override
  Future<bool> disablePin(String currentPin) async {
    final ok = await verifyPin(currentPin);
    if (!ok) return false;
    storedHash = '';
    pinFailedAttempts = 0;
    pinLockedUntilMs = 0;
    isAppLocked = false;
    fakeBackgroundedAt = null;
    settings = settings.copyWith(pinEnabled: false);
    notifyListeners();
    return true;
  }

  @override
  void handleNotificationPayload(String payload) {
    if (!isLoggedIn) return;
    if (isAppLocked) {
      queuedPayload = payload;
      return;
    }
    if (payload.startsWith('tab::')) {
      final tab = int.tryParse(payload.substring('tab::'.length));
      if (tab != null) {
        activeTabIndex = tab.clamp(0, 4);
        notifyListeners();
      }
    }
  }

  @override
  void handleAppLifecycleState(AppLifecycleState state, {DateTime? now}) {
    if (!isLoggedIn || !isPinConfigured) {
      fakeBackgroundedAt = null;
      return;
    }
    final ts = now ?? DateTime.now();
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.hidden) {
      if (PinLockService.isAutoLockSuppressedAt(ts)) return;
      fakeBackgroundedAt ??= ts;
    } else if (state == AppLifecycleState.resumed) {
      if (PinLockService.consumeResumeAutoLockSuppression(now: ts)) {
        fakeBackgroundedAt = null;
        return;
      }
      final shouldLock = PinLockService.shouldLockOnResume(
        mode: settings.pinAutoLock,
        backgroundedAt: fakeBackgroundedAt,
        now: ts,
      );
      fakeBackgroundedAt = null;
      if (shouldLock && !isAppLocked) {
        isAppLocked = true;
        notifyListeners();
      }
    }
  }

  @override
  Future<void> logout() async {
    logoutCalled = true;
    storedHash = '';
    credentials = null;
    isAppLocked = false;
    pinFailedAttempts = 0;
    pinLockedUntilMs = 0;
    settings = settings.copyWith(
      pinEnabled: false,
      pinAutoLock: PinLockService.defaultAutoLockMode,
    );
    notifyListeners();
  }
}

Future<void> _enterDigits(WidgetTester tester, String digits) async {
  for (var i = 0; i < digits.length; i++) {
    await tester.tap(find.byKey(ValueKey('pin_key_${digits[i]}')));
    await tester.pump();
  }
  await tester.pumpAndSettle();
}

void main() {
  setUp(() {
    PinLockService.resetSuppressionForTest();
  });

  group('PinLockService SHA-256 NIST vectors', () {
    test('matches standard FIPS 180-4 test vectors', () {
      expect(
        PinLockService.sha256Hex(utf8.encode('')),
        'e3b0c44298fc1c149afbf4c8996fb92427ae41e4649b934ca495991b7852b855',
      );
      expect(
        PinLockService.sha256Hex(utf8.encode('abc')),
        'ba7816bf8f01cfea414140de5dae2223b00361a396177a9cb410ff61f20015ad',
      );
      expect(
        PinLockService.sha256Hex(
          utf8.encode('abcdbcdecdefdefgefghfghighijhijkijkljklmklmnlmnomnopnopq'),
        ),
        '248d6a61d20638b8e5c026930c3e6039a33ce45964ff2167f6ecedd419db06c1',
      );
    });
  });

  group('PinLockService PIN hashing & verification', () {
    test('validates 4-digit format strictly', () {
      expect(PinLockService.isValidPin('0000'), isTrue);
      expect(PinLockService.isValidPin('1234'), isTrue);
      expect(PinLockService.isValidPin('123'), isFalse);
      expect(PinLockService.isValidPin('12345'), isFalse);
      expect(PinLockService.isValidPin('12a4'), isFalse);
      expect(PinLockService.isValidPin(''), isFalse);
    });

    test('hashes with random salt and verifies in constant time', () {
      final h1 = PinLockService.hashPin('2580', rounds: 64);
      final h2 = PinLockService.hashPin('2580', rounds: 64);

      expect(h1, isNot(h2));
      expect(PinLockService.verifyPin('2580', h1), isTrue);
      expect(PinLockService.verifyPin('2580', h2), isTrue);
      expect(PinLockService.verifyPin('0000', h1), isFalse);
      expect(PinLockService.verifyPin('123', h1), isFalse);
      expect(PinLockService.verifyPin('2580', ''), isFalse);
      expect(PinLockService.verifyPin('2580', 'invalid:hash'), isFalse);
      expect(PinLockService.verifyPin('2580', 'v1:0:abc:${'a' * 64}'), isFalse);
    });
  });

  group('PinLockService auto-lock policy & suppression', () {
    final t0 = DateTime(2026, 12, 8, 12, 0, 0);

    test('shouldLockOnResume obeys all 4 modes', () {
      expect(
        PinLockService.shouldLockOnResume(
          mode: PinLockService.autoLockImmediate,
          backgroundedAt: t0,
          now: t0,
        ),
        isTrue,
      );
      expect(
        PinLockService.shouldLockOnResume(
          mode: PinLockService.autoLockImmediate,
          backgroundedAt: t0,
          now: t0.add(const Duration(seconds: 1)),
        ),
        isTrue,
      );

      expect(
        PinLockService.shouldLockOnResume(
          mode: PinLockService.autoLock1Min,
          backgroundedAt: t0,
          now: t0.add(const Duration(seconds: 59)),
        ),
        isFalse,
      );
      expect(
        PinLockService.shouldLockOnResume(
          mode: PinLockService.autoLock1Min,
          backgroundedAt: t0,
          now: t0.add(const Duration(seconds: 60)),
        ),
        isTrue,
      );

      expect(
        PinLockService.shouldLockOnResume(
          mode: PinLockService.autoLock5Min,
          backgroundedAt: t0,
          now: t0.add(const Duration(minutes: 4, seconds: 59)),
        ),
        isFalse,
      );
      expect(
        PinLockService.shouldLockOnResume(
          mode: PinLockService.autoLock5Min,
          backgroundedAt: t0,
          now: t0.add(const Duration(minutes: 5)),
        ),
        isTrue,
      );

      expect(
        PinLockService.shouldLockOnResume(
          mode: PinLockService.autoLockColdStart,
          backgroundedAt: t0,
          now: t0.add(const Duration(hours: 2)),
        ),
        isFalse,
      );

      expect(
        PinLockService.shouldLockOnResume(
          mode: PinLockService.autoLockImmediate,
          backgroundedAt: null,
          now: t0,
        ),
        isFalse,
      );
      expect(
        PinLockService.shouldLockOnResume(
          mode: PinLockService.autoLock1Min,
          backgroundedAt: t0.add(const Duration(seconds: 10)),
          now: t0,
        ),
        isFalse,
      );
    });

    test('runWithoutAutoLock suppresses resume lock and cleans up on throw',
        () async {
      expect(PinLockService.isAutoLockSuppressed, isFalse);
      await expectLater(
        PinLockService.runWithoutAutoLock<void>(() async {
          expect(PinLockService.isAutoLockSuppressed, isTrue);
          throw StateError('picker error');
        }),
        throwsStateError,
      );
      expect(PinLockService.isAutoLockSuppressed, isFalse);

      final app = _FakePinAppState(
        autoLock: PinLockService.autoLockImmediate,
        initialPin: '1357',
      );
      await PinLockService.runWithoutAutoLock<void>(() async {
        app.handleAppLifecycleState(AppLifecycleState.paused);
        app.handleAppLifecycleState(AppLifecycleState.resumed);
      });
      expect(app.isAppLocked, isFalse);
    });

    test('suppressNextResumeAutoLock waives one cycle then locks, and expires after window',
        () {
      final t1 = DateTime(2026, 12, 11, 14, 0, 0);
      final app = _FakePinAppState(
        autoLock: PinLockService.autoLockImmediate,
        initialPin: '1357',
      );

      PinLockService.suppressNextResumeAutoLock(now: t1);
      app.handleAppLifecycleState(AppLifecycleState.paused, now: t1);
      app.handleAppLifecycleState(
        AppLifecycleState.resumed,
        now: t1.add(const Duration(seconds: 20)),
      );
      expect(app.isAppLocked, isFalse);

      // Suppression was consumed on first resume; next pause->resume must lock.
      app.handleAppLifecycleState(
        AppLifecycleState.paused,
        now: t1.add(const Duration(seconds: 30)),
      );
      app.handleAppLifecycleState(
        AppLifecycleState.resumed,
        now: t1.add(const Duration(seconds: 31)),
      );
      expect(app.isAppLocked, isTrue);

      // Expired window also locks on resume.
      final app2 = _FakePinAppState(
        autoLock: PinLockService.autoLockImmediate,
        initialPin: '1357',
      );
      PinLockService.suppressNextResumeAutoLock(
        maxWindow: const Duration(seconds: 15),
        now: t1,
      );
      // Paused outside window, resumed outside window -> locks.
      app2.handleAppLifecycleState(
        AppLifecycleState.paused,
        now: t1.add(const Duration(seconds: 20)),
      );
      app2.handleAppLifecycleState(
        AppLifecycleState.resumed,
        now: t1.add(const Duration(seconds: 25)),
      );
      expect(app2.isAppLocked, isTrue);

      // Explicit clear cancels suppression immediately before any pause/resume.
      PinLockService.suppressNextResumeAutoLock(now: t1);
      expect(PinLockService.isAutoLockSuppressedAt(t1), isTrue);
      PinLockService.clearResumeAutoLockSuppression();
      expect(PinLockService.isAutoLockSuppressedAt(t1), isFalse);
    });
  });

  group('AppState PIN lifecycle, lockout & notification queue', () {
    test('5 failed attempts trigger 30s lockout and queues notifications while locked',
        () async {
      final app = _FakePinAppState(initialPin: '1234', locked: true);
      app.handleNotificationPayload('tab::2');
      expect(app.activeTabIndex, 0);

      for (var i = 0; i < 4; i++) {
        expect(await app.unlockWithPin('9999'), isFalse);
        expect(app.isPinTemporarilyLocked, isFalse);
        expect(app.pinFailedAttempts, i + 1);
      }

      // 5th wrong attempt triggers lockout
      expect(await app.unlockWithPin('9999'), isFalse);
      expect(app.isPinTemporarilyLocked, isTrue);
      expect(app.isAppLocked, isTrue);

      // Even correct PIN is rejected during active lockout
      expect(await app.unlockWithPin('1234'), isFalse);
      expect(app.isAppLocked, isTrue);

      // Once lockout expires, correct PIN unlocks and flushes pending payload
      final afterLockout = DateTime.now().add(const Duration(seconds: 31));
      expect(await app.unlockWithPin('1234', now: afterLockout), isTrue);
      expect(app.isAppLocked, isFalse);
      expect(app.isPinTemporarilyLocked, isFalse);
      expect(app.activeTabIndex, 2);
    });

    test('lifecycle transitions obey immediate/1m/5m/cold_start and ignore inactive',
        () async {
      final app = _FakePinAppState(
        autoLock: PinLockService.autoLock1Min,
        initialPin: '4321',
      );
      final t0 = DateTime(2026, 12, 8, 15, 0, 0);

      // inactive alone does not lock
      app.handleAppLifecycleState(AppLifecycleState.inactive, now: t0);
      app.handleAppLifecycleState(AppLifecycleState.resumed,
          now: t0.add(const Duration(minutes: 10)));
      expect(app.isAppLocked, isFalse);

      // paused < 1m does not lock in 1m mode
      app.handleAppLifecycleState(AppLifecycleState.paused, now: t0);
      app.handleAppLifecycleState(AppLifecycleState.resumed,
          now: t0.add(const Duration(seconds: 40)));
      expect(app.isAppLocked, isFalse);

      // paused >= 1m locks in 1m mode
      app.handleAppLifecycleState(AppLifecycleState.paused, now: t0);
      app.handleAppLifecycleState(AppLifecycleState.resumed,
          now: t0.add(const Duration(minutes: 1)));
      expect(app.isAppLocked, isTrue);

      // unlock and switch to cold_start: never locks on resume
      expect(await app.unlockWithPin('4321'), isTrue);
      await app.updateSettings(
        app.settings.copyWith(pinAutoLock: PinLockService.autoLockColdStart),
      );
      app.handleAppLifecycleState(AppLifecycleState.paused, now: t0);
      app.handleAppLifecycleState(AppLifecycleState.resumed,
          now: t0.add(const Duration(hours: 1)));
      expect(app.isAppLocked, isFalse);
    });
  });

  group('PinLockScreen & SettingsScreen widget tests', () {
    testWidgets('PinLockScreen.setup handles mismatch and saves matching PIN',
        (tester) async {
      final app = _FakePinAppState(language: 'en');
      bool? popResult;

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: app,
          child: MaterialApp(
            theme: AppTheme.buildTheme(AppTheme.lightColorScheme),
            home: Builder(
              builder: (context) => Scaffold(
                body: Center(
                  child: ElevatedButton(
                    onPressed: () async {
                      popResult = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => const PinLockScreen.setup(),
                        ),
                      );
                    },
                    child: const Text('Open'),
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      // First step: enter 1234
      await _enterDigits(tester, '1234');
      expect(find.text(S('en').pinConfirmTitle), findsOneWidget);

      // Confirm mismatch: enter 9999 -> resets to confirm step with error
      await _enterDigits(tester, '9999');
      expect(find.text(S('en').pinMismatchError), findsOneWidget);

      // Enter matching 1234 -> saves and pops true
      await _enterDigits(tester, '1234');
      expect(popResult, isTrue);
      expect(app.isPinConfigured, isTrue);
      expect(PinLockService.verifyPin('1234', app.storedHash), isTrue);
    });

    testWidgets(
        'PinLockScreen.unlock shows RU attempts pluralization, lockout, and inline Forgot PIN logout',
        (tester) async {
      final app = _FakePinAppState(
        language: 'ru',
        initialPin: '2468',
        locked: true,
      );

      await tester.pumpWidget(
        ChangeNotifierProvider<AppState>.value(
          value: app,
          child: MaterialApp(
            theme: AppTheme.buildTheme(AppTheme.darkColorScheme),
            builder: (context, child) {
              final cur = context.watch<AppState>();
              if (cur.isAppLocked) {
                return const PinLockScreen.unlock();
              }
              return child ?? const SizedBox.shrink();
            },
            home: const Scaffold(body: Text('Unlocked Home')),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1st wrong attempt -> 4 left (RU plural: 4 попытки)
      await _enterDigits(tester, '0000');
      expect(find.text(S('ru').pinWrongAttemptsLeft(4)), findsOneWidget);

      // Forgot PIN inline card (no showDialog above Navigator)
      final forgotBtn = find.byKey(const ValueKey('pin_forgot_btn'));
      await tester.ensureVisible(forgotBtn);
      await tester.pumpAndSettle();
      await tester.tap(forgotBtn);
      await tester.pumpAndSettle();
      expect(
          find.byKey(const ValueKey('pin_forgot_confirm_card')), findsOneWidget);
      expect(find.byKey(const ValueKey('pin_dot_0')), findsNothing);

      // Cancel keeps unlock screen and brings back PIN dots
      final cancelBtn = find.byKey(const ValueKey('pin_forgot_cancel_btn'));
      await tester.ensureVisible(cancelBtn);
      await tester.pumpAndSettle();
      await tester.tap(cancelBtn);
      await tester.pumpAndSettle();
      expect(
          find.byKey(const ValueKey('pin_forgot_confirm_card')), findsNothing);
      expect(find.byKey(const ValueKey('pin_dot_0')), findsOneWidget);

      // Confirm triggers logout
      await tester.ensureVisible(forgotBtn);
      await tester.pumpAndSettle();
      await tester.tap(forgotBtn);
      await tester.pumpAndSettle();
      final confirmBtn = find.byKey(const ValueKey('pin_forgot_confirm_btn'));
      await tester.ensureVisible(confirmBtn);
      await tester.pumpAndSettle();
      await tester.tap(confirmBtn);
      await tester.pumpAndSettle();
      expect(app.logoutCalled, isTrue);
    });

    testWidgets(
        'SettingsScreen renders Security card & auto-lock Expressive bottom sheet in RU/EN Light/Dark',
        (tester) async {
      for (final lang in ['ru', 'en']) {
        for (final isDark in [false, true]) {
          final app = _FakePinAppState(
            language: lang,
            initialPin: '1234',
          );
          final s = S(lang);

          await tester.pumpWidget(
            ChangeNotifierProvider<AppState>.value(
              value: app,
              child: MaterialApp(
                theme: AppTheme.buildTheme(
                  isDark ? AppTheme.darkColorScheme : AppTheme.lightColorScheme,
                ),
                home: const SettingsScreen(),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final switchFinder = find.byKey(const ValueKey('switch_pin_lock'));
          await tester.scrollUntilVisible(switchFinder, 200);
          expect(switchFinder, findsOneWidget);
          expect(find.text(s.pinLockTitle), findsOneWidget);
          expect(find.byKey(const ValueKey('change_pin_btn')), findsOneWidget);

          final selectorFinder =
              find.byKey(const ValueKey('pin_autolock_selector'));
          await tester.scrollUntilVisible(selectorFinder, 200);
          await tester.ensureVisible(selectorFinder);
          await tester.pumpAndSettle();
          expect(selectorFinder, findsOneWidget);
          expect(
            find.text(s.pinAutoLockLabel(PinLockService.autoLock1Min)),
            findsOneWidget,
          );

          await tester.tap(selectorFinder);
          await tester.pumpAndSettle();

          for (final mode in PinLockService.allAutoLockModes) {
            expect(
              find.byKey(ValueKey('pin_autolock_$mode')),
              findsOneWidget,
            );
            expect(find.text(s.pinAutoLockLabel(mode)), findsAtLeastNWidgets(1));
            expect(find.text(s.pinAutoLockDesc(mode)), findsOneWidget);
          }

          final item5m = find.byKey(const ValueKey('pin_autolock_5m'));
          await tester.ensureVisible(item5m);
          await tester.pumpAndSettle();
          await tester.tap(item5m);
          await tester.pumpAndSettle();
          expect(app.settings.pinAutoLock, PinLockService.autoLock5Min);
          expect(
            find.text(s.pinAutoLockLabel(PinLockService.autoLock5Min)),
            findsOneWidget,
          );
          expect(tester.takeException(), isNull);
        }
      }
    });
  });
}
