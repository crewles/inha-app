import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../state/app_state.dart';
import '../widgets/app_haptics.dart';
import '../widgets/expressive_sheets.dart';
import '../widgets/expressive_widgets.dart';

class NotificationSettingsScreen extends StatelessWidget {
  const NotificationSettingsScreen({super.key});

  static const List<int> _classLeadMinutes = [5, 10, 15, 30, 60];
  static const List<int> _syncIntervalsMinutes = [30, 60, 120, 240];

  int _normalizeSyncInterval(int minutes) {
    if (_syncIntervalsMinutes.contains(minutes)) return minutes;
    if (minutes <= 45) return 30;
    if (minutes <= 90) return 60;
    if (minutes <= 180) return 120;
    return 240;
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final settings = app.settings;
    final masterOn = settings.notificationsEnabled;
    final isIos = !kIsWeb && Platform.isIOS;
    final activeCount = settings.enabledNotificationCategoriesCount;
    final selectedInterval =
        _normalizeSyncInterval(settings.effectiveBgSyncIntervalMinutes);

    return Scaffold(
      appBar: ExpressiveAppBar(
        title: s.customNotificationsTitle,
        overline: s.notificationsSection,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          ExpressiveCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(16),
            child: _buildSwitchRow(
              switchKey: const ValueKey('switch_notifications_master'),
              icon: masterOn
                  ? Icons.notifications_active_rounded
                  : Icons.notifications_off_outlined,
              title: s.notificationsMasterTitle,
              subtitle: masterOn
                  ? s.notificationsMasterOnSub(
                      activeCount,
                      AppSettings.totalNotificationCategories,
                    )
                  : s.notificationsMasterOffSub,
              value: masterOn,
              enabled: true,
              onChanged: (v) {
                AppHaptics.selection();
                app.updateSettings(
                  settings.copyWith(notificationsEnabled: v),
                );
              },
              cs: cs,
              tt: tt,
            ),
          ),
          const SizedBox(height: 20),

          _sectionLabel(tt, cs, s.notifAssignmentsGroup),
          ExpressiveCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSwitchRow(
                  switchKey: const ValueKey('switch_notify_new_assignments'),
                  icon: Icons.fiber_new_rounded,
                  title: s.notifyNewAssignmentsTitle,
                  subtitle: s.notifyNewAssignmentsSub,
                  value: settings.notifyNewAssignments,
                  enabled: masterOn,
                  onChanged: masterOn
                      ? (v) {
                          AppHaptics.selection();
                          app.updateSettings(
                            settings.copyWith(notifyNewAssignments: v),
                          );
                        }
                      : null,
                  cs: cs,
                  tt: tt,
                ),
                _divider(cs),
                _buildSwitchRow(
                  switchKey: const ValueKey('switch_notify_assignment_updates'),
                  icon: Icons.edit_calendar_rounded,
                  title: s.notifyAssignmentUpdatesTitle,
                  subtitle: s.notifyAssignmentUpdatesSub,
                  value: settings.notifyAssignmentUpdates,
                  enabled: masterOn,
                  onChanged: masterOn
                      ? (v) {
                          AppHaptics.selection();
                          app.updateSettings(
                            settings.copyWith(notifyAssignmentUpdates: v),
                          );
                        }
                      : null,
                  cs: cs,
                  tt: tt,
                ),
                _divider(cs),
                _buildSwitchRow(
                  switchKey: const ValueKey('switch_notify_deadlines'),
                  icon: Icons.timer_outlined,
                  title: s.deadlineRemindersTitle,
                  subtitle: s.deadlineRemindersSub,
                  value: settings.notifyAssignments,
                  enabled: masterOn,
                  onChanged: masterOn
                      ? (v) {
                          AppHaptics.selection();
                          app.updateSettings(
                            settings.copyWith(notifyAssignments: v),
                          );
                        }
                      : null,
                  cs: cs,
                  tt: tt,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          _sectionLabel(tt, cs, s.notifAcademicsGroup),
          ExpressiveCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSwitchRow(
                  switchKey: const ValueKey('switch_notify_grades'),
                  icon: Icons.grade_outlined,
                  title: s.gradeAlertsTitle,
                  subtitle: s.gradeAlertsSub,
                  value: settings.notifyGrades,
                  enabled: masterOn,
                  onChanged: masterOn
                      ? (v) {
                          AppHaptics.selection();
                          app.updateSettings(
                            settings.copyWith(notifyGrades: v),
                          );
                        }
                      : null,
                  cs: cs,
                  tt: tt,
                ),
                _divider(cs),
                _buildSwitchRow(
                  switchKey: const ValueKey('switch_notify_attendance'),
                  icon: Icons.how_to_reg_rounded,
                  title: s.notifyAttendanceTitle,
                  subtitle: s.notifyAttendanceSub,
                  value: settings.notifyAttendance,
                  enabled: masterOn,
                  onChanged: masterOn
                      ? (v) {
                          AppHaptics.selection();
                          app.updateSettings(
                            settings.copyWith(notifyAttendance: v),
                          );
                        }
                      : null,
                  cs: cs,
                  tt: tt,
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          _sectionLabel(tt, cs, s.notifScheduleGroup),
          ExpressiveCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSwitchRow(
                  switchKey: const ValueKey('switch_notify_timetable'),
                  icon: Icons.schedule_rounded,
                  title: s.classRemindersTitle,
                  subtitle:
                      s.classRemindersBefore(settings.reminderOffsetMinutes),
                  value: settings.notifyTimetable,
                  enabled: masterOn,
                  onChanged: masterOn
                      ? (v) {
                          AppHaptics.selection();
                          app.updateSettings(
                            settings.copyWith(notifyTimetable: v),
                          );
                        }
                      : null,
                  cs: cs,
                  tt: tt,
                ),
                if (masterOn && settings.notifyTimetable) ...[
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: ExpressiveSegmentedControl<int>(
                      expand: false,
                      scrollable: true,
                      semanticsLabel: s.classRemindersTitle,
                      itemPadding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 6,
                      ),
                      segments: [
                        for (final m in _classLeadMinutes)
                          ExpressiveSegment(
                            value: m,
                            label: s.syncIntervalShort(m),
                            semanticLabel: s.syncIntervalSemantic(m),
                          ),
                      ],
                      selected: _classLeadMinutes
                              .contains(settings.reminderOffsetMinutes)
                          ? settings.reminderOffsetMinutes
                          : 15,
                      onChanged: (m) => app.updateSettings(
                        settings.copyWith(reminderOffsetMinutes: m),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),

          if (!isIos) ...[
            const SizedBox(height: 20),
            _sectionLabel(tt, cs, s.notifBgSyncGroup),
            ExpressiveCard(
              borderRadius: 24,
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildSwitchRow(
                    switchKey: const ValueKey('switch_bg_sync'),
                    icon: Icons.sync_rounded,
                    title: s.sharedSyncIntervalLabel,
                    subtitle: s.sharedSyncIntervalSub,
                    value: settings.bgSyncEnabled,
                    enabled: masterOn,
                    onChanged: masterOn
                        ? (v) {
                            AppHaptics.selection();
                            app.updateSettings(
                              settings.copyWith(bgSyncEnabled: v),
                            );
                          }
                        : null,
                    cs: cs,
                    tt: tt,
                  ),
                  if (masterOn && settings.bgSyncEnabled) ...[
                    const SizedBox(height: 12),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ExpressiveSegmentedControl<int>(
                        key: const ValueKey('bg_sync_interval_control'),
                        expand: false,
                        scrollable: true,
                        semanticsLabel: s.sharedSyncIntervalLabel,
                        itemPadding: const EdgeInsets.symmetric(
                          horizontal: 12,
                          vertical: 6,
                        ),
                        segments: [
                          for (final mins in _syncIntervalsMinutes)
                            ExpressiveSegment(
                              value: mins,
                              label: s.syncIntervalShort(mins),
                              semanticLabel: s.syncIntervalSemantic(mins),
                            ),
                        ],
                        selected: selectedInterval,
                        onChanged: (mins) => app.updateSettings(
                          settings.copyWith(
                            bgSyncIntervalMinutes: mins,
                            bgSyncIntervalHours: (mins / 60).ceil(),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.bgSyncSelectSourcesTitle,
                            style: tt.labelMedium?.copyWith(
                              color: cs.onSurface,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            s.bgSyncSelectSourcesSub,
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            children: [
                              _buildBgSourceChip(
                                chipKey:
                                    const ValueKey('bg_chip_new_assignments'),
                                label: s.notifyNewAssignmentsShort,
                                selected: settings.effectiveBgSyncNewAssignments,
                                enabled: settings.notifyNewAssignments,
                                onSelected: (v) {
                                  AppHaptics.selection();
                                  app.updateSettings(
                                    settings.copyWith(bgSyncNewAssignments: v),
                                  );
                                },
                                cs: cs,
                                tt: tt,
                              ),
                              _buildBgSourceChip(
                                chipKey: const ValueKey(
                                    'bg_chip_assignment_updates'),
                                label: s.notifyAssignmentUpdatesShort,
                                selected:
                                    settings.effectiveBgSyncAssignmentUpdates,
                                enabled: settings.notifyAssignmentUpdates,
                                onSelected: (v) {
                                  AppHaptics.selection();
                                  app.updateSettings(
                                    settings.copyWith(
                                        bgSyncAssignmentUpdates: v),
                                  );
                                },
                                cs: cs,
                                tt: tt,
                              ),
                              _buildBgSourceChip(
                                chipKey: const ValueKey('bg_chip_grades'),
                                label: s.notifyGradesShort,
                                selected: settings.effectiveBgSyncGrades,
                                enabled: settings.notifyGrades,
                                onSelected: (v) {
                                  AppHaptics.selection();
                                  app.updateSettings(
                                    settings.copyWith(bgSyncGrades: v),
                                  );
                                },
                                cs: cs,
                                tt: tt,
                              ),
                              _buildBgSourceChip(
                                chipKey: const ValueKey('bg_chip_attendance'),
                                label: s.notifyAttendanceShort,
                                selected: settings.effectiveBgSyncAttendance,
                                enabled: settings.notifyAttendance,
                                onSelected: (v) {
                                  AppHaptics.selection();
                                  app.updateSettings(
                                    settings.copyWith(bgSyncAttendance: v),
                                  );
                                },
                                cs: cs,
                                tt: tt,
                              ),
                            ],
                          ),
                          if (!settings.hasAnyBgSyncCheck) ...[
                            const SizedBox(height: 8),
                            Text(
                              s.sharedSyncNoneTrackedHint,
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],

          const SizedBox(height: 20),
          _sectionLabel(tt, cs, s.notifDiagnosticsGroup),
          ExpressiveCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(16),
            child: MergeSemantics(
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const ValueKey('notif_settings_diagnostics_btn'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    AppHaptics.light();
                    showNotificationDiagnosticsSheet(context, app);
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 6),
                      child: Row(
                        children: [
                          ExcludeSemantics(
                            child: SquircleIcon(
                              size: 40,
                              radius: 14,
                              iconSize: 20,
                              icon: Icons.notifications_paused_outlined,
                              backgroundColor: cs.primaryFixed,
                              iconColor: cs.onPrimaryFixed,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  s.testNotificationsTitle,
                                  style: tt.titleSmall?.copyWith(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  s.testNotificationsSub,
                                  style: tt.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          ExcludeSemantics(
                            child: Icon(
                              Icons.chevron_right_rounded,
                              size: 20,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBgSourceChip({
    required Key chipKey,
    required String label,
    required bool selected,
    required bool enabled,
    required ValueChanged<bool> onSelected,
    required ColorScheme cs,
    required TextTheme tt,
  }) {
    return FilterChip(
      key: chipKey,
      label: Text(
        label,
        style: tt.labelMedium?.copyWith(
          fontWeight: FontWeight.w700,
          color: enabled
              ? (selected ? cs.onSecondaryContainer : cs.onSurface)
              : cs.onSurfaceVariant,
        ),
      ),
      selected: selected,
      onSelected: enabled ? onSelected : null,
      materialTapTargetSize: MaterialTapTargetSize.padded,
      selectedColor: cs.secondaryContainer,
      checkmarkColor: cs.onSecondaryContainer,
      backgroundColor: cs.surfaceContainerLowest,
      disabledColor: cs.surfaceContainerHigh,
      side: BorderSide(
        color: selected && enabled ? Colors.transparent : cs.outlineVariant,
      ),
      shape: const StadiumBorder(),
    );
  }

  Widget _buildSwitchRow({
    Key? switchKey,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required bool enabled,
    required ValueChanged<bool>? onChanged,
    required ColorScheme cs,
    required TextTheme tt,
  }) {
    return MergeSemantics(
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 48),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
          child: Row(
            children: [
              ExcludeSemantics(
                child: SquircleIcon(
                  size: 40,
                  radius: 14,
                  iconSize: 20,
                  icon: icon,
                  backgroundColor:
                      enabled ? cs.primaryFixed : cs.surfaceContainerHigh,
                  iconColor:
                      enabled ? cs.onPrimaryFixed : cs.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: enabled ? cs.onSurface : cs.onSurfaceVariant,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: tt.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Switch(
                key: switchKey,
                value: value,
                onChanged: onChanged,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sectionLabel(TextTheme tt, ColorScheme cs, String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 6, bottom: 8),
      child: Semantics(
        header: true,
        label: text,
        child: ExcludeSemantics(
          child: Text(
            text.toUpperCase(),
            style: tt.labelMedium?.copyWith(
              color: cs.onSurfaceVariant,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }

  Widget _divider(ColorScheme cs) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Container(
        height: 1,
        color: cs.surfaceContainerHighest,
      ),
    );
  }
}
