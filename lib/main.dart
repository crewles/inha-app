import 'dart:ui';

import 'package:dynamic_color/dynamic_color.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'services/app_logger.dart';
import 'state/app_state.dart';
import 'ui/screens/home_shell.dart';
import 'ui/screens/login_screen.dart';
import 'ui/screens/pin_lock_screen.dart';
import 'ui/theme/app_theme.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
    AppLogger.instance.recordCrash(
      details.exception,
      details.stack,
      'FLUTTER_ERROR',
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AppLogger.instance.recordCrash(error, stack, 'UNCAUGHT_ERROR');
    return false;
  };
  runApp(
    ChangeNotifierProvider(
      create: (_) => AppState()..init(),
      child: const InhaApp(),
    ),
  );
}

class InhaApp extends StatefulWidget {
  const InhaApp({super.key});

  @override
  State<InhaApp> createState() => _InhaAppState();
}

class _InhaAppState extends State<InhaApp> with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    context.read<AppState>().handleAppLifecycleState(state);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();

    return DynamicColorBuilder(
      builder: (ColorScheme? lightDynamic, ColorScheme? darkDynamic) {
        final useDynamic = app.settings.dynamicColor;
        final lightScheme = (useDynamic && lightDynamic != null)
            ? lightDynamic.harmonized()
            : AppTheme.lightColorScheme;
        final darkScheme = (useDynamic && darkDynamic != null)
            ? darkDynamic.harmonized()
            : AppTheme.darkColorScheme;

        return MaterialApp(
          navigatorKey: AppState.navigatorKey,
          title: 'Inha App',
          debugShowCheckedModeBanner: false,
          themeMode: app.themeMode,
          theme: AppTheme.buildTheme(lightScheme),
          darkTheme: AppTheme.buildTheme(darkScheme),
          builder: (context, child) {
            final content = child ?? const SizedBox.shrink();
            final showLock =
                !app.isInitializing && app.isLoggedIn && app.isAppLocked;
            if (!showLock) return content;
            return Stack(
              children: [
                ExcludeSemantics(
                  child: IgnorePointer(
                    child: FocusScope(
                      canRequestFocus: false,
                      child: content,
                    ),
                  ),
                ),
                const Positioned.fill(
                  child: PinLockScreen.unlock(),
                ),
              ],
            );
          },
          home: app.isInitializing
              ? const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                )
              : (app.isLoggedIn ? const HomeShell() : const LoginScreen()),
        );
      },
    );
  }
}
