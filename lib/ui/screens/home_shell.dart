import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/app_logger.dart';
import '../../state/app_state.dart';
import '../widgets/app_haptics.dart';
import '../widgets/expressive_sheets.dart';
import 'assignments_screen.dart';
import 'courses_screen.dart';
import 'ins_screen.dart';
import 'logs_screen.dart';
import 'settings_screen.dart';
import 'timetable_screen.dart';

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  bool _batteryPromptOpened = false;

  static const _pages = <Widget>[
    CoursesScreen(),
    AssignmentsScreen(),
    TimetableScreen(),
    InsScreen(),
    SettingsScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final index = app.activeTabIndex.clamp(0, _pages.length - 1);

    if (app.batteryOptPromptPending &&
        !app.isAppLocked &&
        !_batteryPromptOpened) {
      _batteryPromptOpened = true;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        app.markBatteryOptimizationPromptShown();
        showBatteryOptimizationPromptSheet(context);
      });
    }

    final labelScale =
        (MediaQuery.textScalerOf(context).scale(12) / 12).clamp(1.0, 1.3);
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return FocusTraversalGroup(
      policy: OrderedTraversalPolicy(),
      child: Scaffold(
        body: AnimatedBuilder(
          animation: AppLogger.instance,
          builder: (context, _) {
            final showCrashBanner = AppLogger.instance.hasPendingCrashPrompt;
            return Column(
              children: [
                if (showCrashBanner)
                  FocusTraversalOrder(
                    order: const NumericFocusOrder(1),
                    child: FocusTraversalGroup(
                      child: SafeArea(
                        bottom: false,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(
                            maxHeight: MediaQuery.sizeOf(context).height * 0.45,
                          ),
                          child: SingleChildScrollView(
                            child: Container(
                              key: const ValueKey('crash_prompt_banner'),
                              margin: const EdgeInsets.fromLTRB(12, 8, 12, 6),
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: cs.errorContainer,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Semantics(
                                    container: true,
                                    liveRegion: true,
                                    child: Row(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        ExcludeSemantics(
                                          child: Icon(
                                            Icons.report_problem_rounded,
                                            color: cs.onErrorContainer,
                                            size: 22,
                                          ),
                                        ),
                                        const SizedBox(width: 10),
                                        Expanded(
                                          child: MergeSemantics(
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Semantics(
                                                  header: true,
                                                  child: Text(
                                                    s.crashBannerTitle,
                                                    style: tt.titleSmall
                                                        ?.copyWith(
                                                      color:
                                                          cs.onErrorContainer,
                                                      fontWeight:
                                                          FontWeight.w800,
                                                    ),
                                                  ),
                                                ),
                                                const SizedBox(height: 3),
                                                Text(
                                                  s.crashBannerDesc,
                                                  style: tt.bodySmall?.copyWith(
                                                    color: cs.onErrorContainer
                                                        .withValues(alpha: 0.9),
                                                  ),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 10,
                                    children: [
                                      FilledButton.icon(
                                        key: const ValueKey(
                                            'crash_report_github_btn'),
                                        onPressed: () async {
                                          AppHaptics.medium();
                                          await LogsScreen.openGithubIssue(
                                            context,
                                            fallbackToast:
                                                s.logsReportOpenFailedToast,
                                          );
                                          await AppLogger.instance
                                              .dismissCrashPrompt();
                                        },
                                        style: FilledButton.styleFrom(
                                          backgroundColor: cs.error,
                                          foregroundColor: cs.onError,
                                          shape: const StadiumBorder(),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 8),
                                          minimumSize: const Size(48, 48),
                                          tapTargetSize:
                                              MaterialTapTargetSize.padded,
                                        ),
                                        icon: const ExcludeSemantics(
                                          child: Icon(Icons.open_in_new_rounded,
                                              size: 16),
                                        ),
                                        label: Text(
                                          s.crashBannerReportBtn,
                                          style: tt.labelMedium?.copyWith(
                                            color: cs.onError,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      FilledButton.tonalIcon(
                                        key: const ValueKey(
                                            'crash_enable_logs_btn'),
                                        onPressed: () async {
                                          AppHaptics.medium();
                                          await app.updateSettings(
                                            app.settings.copyWith(
                                                diagnosticsEnabled: true),
                                          );
                                          await AppLogger.instance
                                              .dismissCrashPrompt();
                                          if (context.mounted) {
                                            Navigator.of(context).push(
                                              MaterialPageRoute(
                                                builder: (_) =>
                                                    const LogsScreen(),
                                              ),
                                            );
                                          }
                                        },
                                        style: FilledButton.styleFrom(
                                          backgroundColor: cs.onErrorContainer
                                              .withValues(alpha: 0.14),
                                          foregroundColor: cs.onErrorContainer,
                                          shape: const StadiumBorder(),
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 12, vertical: 8),
                                          minimumSize: const Size(48, 48),
                                          tapTargetSize:
                                              MaterialTapTargetSize.padded,
                                        ),
                                        icon: const ExcludeSemantics(
                                          child: Icon(Icons.bug_report_rounded,
                                              size: 16),
                                        ),
                                        label: Text(
                                          app.settings.diagnosticsEnabled
                                              ? s.crashBannerOpenReportBtn
                                              : s.crashBannerEnableBtn,
                                          style: tt.labelMedium?.copyWith(
                                            color: cs.onErrorContainer,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      if (!app.settings.diagnosticsEnabled)
                                        OutlinedButton(
                                          onPressed: () async {
                                            AppHaptics.selection();
                                            await AppLogger.instance
                                                .dismissCrashPrompt();
                                            if (context.mounted) {
                                              Navigator.of(context).push(
                                                MaterialPageRoute(
                                                  builder: (_) =>
                                                      const LogsScreen(),
                                                ),
                                              );
                                            }
                                          },
                                          style: OutlinedButton.styleFrom(
                                            foregroundColor: cs.onErrorContainer,
                                            side: BorderSide(
                                              color: cs.onErrorContainer
                                                  .withValues(alpha: 0.7),
                                            ),
                                            shape: const StadiumBorder(),
                                            padding: const EdgeInsets.symmetric(
                                                horizontal: 12, vertical: 8),
                                            minimumSize: const Size(48, 48),
                                            tapTargetSize:
                                                MaterialTapTargetSize.padded,
                                          ),
                                          child: Text(
                                            s.crashBannerViewOnlyBtn,
                                            style: tt.labelMedium?.copyWith(
                                              color: cs.onErrorContainer,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ),
                                      TextButton(
                                        key:
                                            const ValueKey('crash_dismiss_btn'),
                                        onPressed: () {
                                          AppHaptics.light();
                                          AppLogger.instance
                                              .dismissCrashPrompt();
                                        },
                                        style: TextButton.styleFrom(
                                          foregroundColor: cs.onErrorContainer,
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 10, vertical: 8),
                                          minimumSize: const Size(48, 48),
                                          tapTargetSize:
                                              MaterialTapTargetSize.padded,
                                        ),
                                        child: Text(
                                          s.crashBannerDismissBtn,
                                          style: tt.labelMedium?.copyWith(
                                            color: cs.onErrorContainer,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                Expanded(
                  child: FocusTraversalOrder(
                    order: const NumericFocusOrder(2),
                    child: IndexedStack(
                      index: index,
                      children: [
                        for (final page in _pages)
                          FocusTraversalGroup(child: page),
                      ],
                    ),
                  ),
                ),
                AnimatedSize(
                  duration: const Duration(milliseconds: 200),
                  curve: Curves.easeOutCubic,
                  child: app.isOffline
                      ? FocusTraversalOrder(
                          order: const NumericFocusOrder(2.5),
                          child: FocusTraversalGroup(
                            child: Container(
                              key: const ValueKey('offline_status_banner'),
                              width: double.infinity,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 6,
                              ),
                              decoration: BoxDecoration(
                                color: cs.surfaceContainerHighest,
                                border: Border(
                                  top: BorderSide(
                                    color: cs.outlineVariant,
                                    width: 1,
                                  ),
                                ),
                              ),
                              child: Builder(
                                builder: (_) {
                                  final badge = ExcludeSemantics(
                                    child: Container(
                                      width: 32,
                                      height: 32,
                                      decoration: BoxDecoration(
                                        color: cs.errorContainer,
                                        shape: BoxShape.circle,
                                      ),
                                      child: Icon(
                                        Icons.cloud_off_rounded,
                                        size: 17,
                                        color: cs.onErrorContainer,
                                      ),
                                    ),
                                  );
                                  final labels = Semantics(
                                    container: true,
                                    liveRegion: true,
                                    child: MergeSemantics(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Text(
                                            s.offlineBannerTitle,
                                            style: tt.labelLarge?.copyWith(
                                              color: cs.onSurface,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                          Text(
                                            s.offlineBannerSubtitle,
                                            style: tt.bodySmall?.copyWith(
                                              color: cs.onSurfaceVariant,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  );
                                  final retryBtn = TextButton.icon(
                                    key: const ValueKey('offline_retry_btn'),
                                    onPressed: app.isSyncing
                                        ? null
                                        : () {
                                            AppHaptics.light();
                                            app.syncEverything();
                                          },
                                    style: TextButton.styleFrom(
                                      foregroundColor: cs.primary,
                                      minimumSize: const Size(48, 48),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 8,
                                      ),
                                      tapTargetSize:
                                          MaterialTapTargetSize.padded,
                                    ),
                                    icon: app.isSyncing
                                        ? ExcludeSemantics(
                                            child: SizedBox(
                                              width: 14,
                                              height: 14,
                                              child:
                                                  CircularProgressIndicator(
                                                strokeWidth: 2,
                                                color: cs.primary,
                                              ),
                                            ),
                                          )
                                        : const ExcludeSemantics(
                                            child: Icon(
                                              Icons.refresh_rounded,
                                              size: 18,
                                            ),
                                          ),
                                    label: Text(
                                      s.retryLabel,
                                      style: tt.labelLarge?.copyWith(
                                        color: cs.primary,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  );
                                  if (textScale > 1.3) {
                                    return Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Row(
                                          children: [
                                            badge,
                                            const SizedBox(width: 10),
                                            Expanded(child: labels),
                                          ],
                                        ),
                                        Align(
                                          alignment: Alignment.centerRight,
                                          child: retryBtn,
                                        ),
                                      ],
                                    );
                                  }
                                  return Row(
                                    children: [
                                      badge,
                                      const SizedBox(width: 10),
                                      Expanded(child: labels),
                                      const SizedBox(width: 8),
                                      retryBtn,
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        )
                      : const SizedBox.shrink(),
                ),
              ],
            );
          },
        ),
        bottomNavigationBar: FocusTraversalOrder(
          order: const NumericFocusOrder(3),
          child: FocusTraversalGroup(
            child: Container(
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(
                    color: cs.outlineVariant.withValues(alpha: 0.8),
                    width: 1,
                  ),
                ),
              ),
              child: NavigationBar(
                height: 80 + (labelScale - 1.0) * 24,
                selectedIndex: index,
                onDestinationSelected: (i) {
                  AppHaptics.selection();
                  ScaffoldMessenger.maybeOf(context)?.hideCurrentSnackBar();
                  app.openTab(i);
                },
                destinations: [
                  NavigationDestination(
                    icon: const Icon(Icons.school_outlined),
                    selectedIcon: const Icon(Icons.school_rounded),
                    label: s.navCourses,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.assignment_outlined),
                    selectedIcon: const Icon(Icons.assignment_rounded),
                    label: s.navAssignments,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.calendar_today_outlined),
                    selectedIcon: const Icon(Icons.calendar_today_rounded),
                    label: s.navTimetable,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.analytics_outlined),
                    selectedIcon: const Icon(Icons.analytics_rounded),
                    label: s.navIns,
                    tooltip: s.insPortalTooltip,
                  ),
                  NavigationDestination(
                    icon: const Icon(Icons.settings_outlined),
                    selectedIcon: const Icon(Icons.settings_rounded),
                    label: s.navSettings,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
