import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../services/ai_review_service.dart';
import '../../services/update_service.dart';
import '../../state/app_state.dart';
import '../widgets/ai_config_sheet.dart';
import '../widgets/app_haptics.dart';
import '../widgets/expressive_sheets.dart';
import '../widgets/expressive_widgets.dart';
import 'document_scanner_screen.dart';
import 'drafts_screen.dart';
import 'logs_screen.dart';
import 'privacy_policy_screen.dart';
import 'widget_gallery_screen.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  int _cacheBytes = 0;

  @override
  void initState() {
    super.initState();
    _loadCacheSize();
  }

  Future<void> _loadCacheSize() async {
    final bytes = await context.read<AppState>().getDownloadsCacheBytes();
    if (mounted) setState(() => _cacheBytes = bytes);
  }

  Future<void> _showAvatarSheet(
    BuildContext context,
    AppState app,
    String displayName,
  ) async {
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    var uploadToEclass = false;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: cs.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        return StatefulBuilder(
          builder: (sheetCtx, setSheetState) {
            return SafeArea(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: InitialsAvatar(
                        name: displayName,
                        imagePath: app.profileAvatarPath,
                        size: 72,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Semantics(
                      header: true,
                      child: Text(
                        s.avatarSheetTitle,
                        style: tt.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      s.avatarSheetSub,
                      textAlign: TextAlign.center,
                      style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 16),
                    Material(
                      color: cs.surfaceContainerHigh,
                      borderRadius: BorderRadius.circular(18),
                      clipBehavior: Clip.antiAlias,
                      child: SwitchListTile.adaptive(
                        key: const ValueKey('avatar_upload_eclass_switch'),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 2),
                        value: uploadToEclass,
                        onChanged: (v) {
                          AppHaptics.selection();
                          setSheetState(() => uploadToEclass = v);
                        },
                        title: Text(
                          s.avatarUploadEclassTitle,
                          style: tt.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        subtitle: Text(
                          s.avatarUploadEclassSub,
                          style: tt.bodySmall
                              ?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        key: const ValueKey('avatar_choose_gallery_btn'),
                        onPressed: () async {
                          AppHaptics.selection();
                          final picked = await FilePicker.platform.pickFiles(
                            type: FileType.image,
                            allowMultiple: false,
                          );
                          final files = picked?.files;
                          final path = (files != null && files.isNotEmpty)
                              ? files.first.path
                              : null;
                          if (path == null || path.isEmpty) return;
                          if (sheetCtx.mounted) Navigator.of(sheetCtx).pop();
                          final ok = await app.setCustomAvatar(path);
                          if (!ok) {
                            if (context.mounted) {
                              showQuickToast(context, s.avatarErrorToast);
                            }
                            return;
                          }
                          if (uploadToEclass) {
                            final err = await app.uploadProfilePhotoToEclass(
                                app.profileAvatarPath ?? path);
                            if (context.mounted) {
                              showQuickToast(
                                context,
                                err == null
                                    ? s.avatarUploadedEclassToast
                                    : s.avatarUploadEclassFailedToast,
                              );
                            }
                          } else if (context.mounted) {
                            showQuickToast(context, s.avatarUpdatedToast);
                          }
                        },
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          tapTargetSize: MaterialTapTargetSize.padded,
                          shape: const StadiumBorder(),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        icon:
                            const Icon(Icons.photo_library_outlined, size: 19),
                        label: Text(
                          s.avatarChooseGallery,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                    if (app.hasCustomAvatar) ...[
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        child: OutlinedButton.icon(
                          key: const ValueKey('avatar_reset_btn'),
                          onPressed: () async {
                            AppHaptics.medium();
                            Navigator.of(sheetCtx).pop();
                            await app.resetCustomAvatar();
                            if (context.mounted) {
                              showQuickToast(context, s.avatarResetToast);
                            }
                          },
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            tapTargetSize: MaterialTapTargetSize.padded,
                            shape: const StadiumBorder(),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
                          icon: const Icon(Icons.restore_rounded, size: 19),
                          label: Text(
                            s.avatarResetBtn,
                            style: const TextStyle(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Future<void> _confirmLogout(BuildContext context, AppState app) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(app.s.logout),
        content: Text(app.s.logoutConfirm),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(app.s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ),
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(app.s.confirm),
          ),
        ],
      ),
    );
    if (ok == true) {
      await app.logout();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final settings = app.settings;

    final studentId = app.credentials?.studentId ?? '';
    final studentName =
        formatPersonName(app.insData?.studentInfo['name'] ?? '');
    final gradeYear = (app.insData?.studentInfo['grade_year'] ?? '').trim();
    final displayName = studentName.isNotEmpty ? studentName : studentId;
    final hasCustomIns = (app.credentials?.insPassword ?? '').trim().isNotEmpty;
    final isIos = !kIsWeb && Platform.isIOS;

    return Scaffold(
      appBar: ExpressiveAppBar(
        title: s.navSettings,
        overline: s.portalHeader,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
        children: [
          Text(
            s.preferencesOverline,
            style: tt.labelSmall?.copyWith(
              color: cs.primary,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.9,
            ),
          ),
          const SizedBox(height: 2),
          Semantics(
            header: true,
            child: Text(
              s.navSettings,
              style: tt.headlineMedium?.copyWith(fontWeight: FontWeight.w700),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            s.settingsSubtitle,
            style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
          ),
          const SizedBox(height: 20),

          // ── ACCOUNT ──────────────────────────────────────────
          _sectionLabel(tt, cs, s.accountSection),
          ExpressiveCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                Row(
                  children: [
                    Semantics(
                      button: true,
                      label: s.avatarSheetTitle,
                      excludeSemantics: true,
                      child: Tooltip(
                        message: s.avatarSheetTitle,
                        excludeFromSemantics: true,
                        child: Material(
                          color: Colors.transparent,
                          shape: const CircleBorder(),
                          clipBehavior: Clip.none,
                          child: InkWell(
                            key: const ValueKey('profile_avatar_tap'),
                            customBorder: const CircleBorder(),
                            onTap: () {
                              AppHaptics.selection();
                              _showAvatarSheet(context, app, displayName);
                            },
                            child: InitialsAvatar(
                              name: displayName,
                              imagePath: app.profileAvatarPath,
                              size: 48,
                              badgeIcon: Icons.camera_alt_rounded,
                            ),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            displayName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            gradeYear.isNotEmpty
                                ? 'Student ID: $studentId • ${s.yearLabel(gradeYear)}'
                                : 'Student ID: $studentId',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (studentId.isNotEmpty)
                      IconButton(
                        tooltip: s.copyStudentId,
                        constraints: const BoxConstraints(
                          minWidth: 48,
                          minHeight: 48,
                        ),
                        icon: Icon(
                          Icons.copy_rounded,
                          size: 18,
                          color: cs.onSurfaceVariant,
                        ),
                        onPressed: () async {
                          AppHaptics.medium();
                          await Clipboard.setData(
                              ClipboardData(text: studentId));
                          if (context.mounted) {
                            showQuickToast(context, s.copiedToast(studentId));
                          }
                        },
                      ),
                  ],
                ),
                _divider(cs),
                MergeSemantics(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(14),
                    onTap: () => showInsPasswordDialog(context, app),
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 4),
                        child: Row(
                          children: [
                            ExcludeSemantics(
                              child: SquircleIcon(
                                size: 40,
                                radius: 14,
                                iconSize: 20,
                                icon: Icons.key_rounded,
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
                                    s.changeInsPassword,
                                    style: tt.titleSmall?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    s.updateInsSub,
                                    style: tt.bodySmall?.copyWith(
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            ExpressivePill(
                              icon: hasCustomIns
                                  ? Icons.check_circle_rounded
                                  : Icons.sync_rounded,
                              label: hasCustomIns
                                  ? s.insOverrideBadge
                                  : s.insAutoPasswordBadge,
                              backgroundColor: hasCustomIns
                                  ? cs.primaryFixed
                                  : cs.secondaryFixed,
                              foregroundColor: hasCustomIns
                                  ? cs.onPrimaryFixed
                                  : cs.onSecondaryFixed,
                              fontWeight: FontWeight.w700,
                            ),
                            const SizedBox(width: 6),
                            ExcludeSemantics(
                              child: Icon(
                                Icons.edit_outlined,
                                size: 18,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── APPEARANCE ───────────────────────────────────────
          _sectionLabel(tt, cs, s.appearanceSection),
          ExpressiveCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(Icons.palette_outlined,
                          size: 20, color: cs.primary),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.themeModeTitle,
                        style: tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ExpressiveSegmentedControl<String>(
                  semanticsLabel: s.themeModeTitle,
                  segments: [
                    ExpressiveSegment(
                      value: 'system',
                      label: s.themeSystem,
                      icon: Icons.settings_brightness_rounded,
                    ),
                    ExpressiveSegment(
                      value: 'light',
                      label: s.themeLight,
                      icon: Icons.light_mode_rounded,
                    ),
                    ExpressiveSegment(
                      value: 'dark',
                      label: s.themeDark,
                      icon: Icons.dark_mode_rounded,
                    ),
                  ],
                  selected: settings.themeMode,
                  onChanged: (mode) => app.updateSettings(
                    settings.copyWith(themeMode: mode),
                  ),
                ),
                if (!isIos) ...[
                  _divider(cs),
                  _buildSwitchRow(
                    icon: Icons.wallpaper_rounded,
                    title: s.matchWallpaperTitle,
                    subtitle: s.matchWallpaperSub,
                    value: settings.dynamicColor,
                    onChanged: (v) => app.updateSettings(
                      settings.copyWith(dynamicColor: v),
                    ),
                    cs: cs,
                    tt: tt,
                  ),
                ],
                _divider(cs),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final textScale =
                        MediaQuery.textScalerOf(context).scale(1.0);
                    final stackVertical =
                        textScale > 1.3 || constraints.maxWidth < 330;
                    final langControl = ExpressiveSegmentedControl<String>(
                      expand: false,
                      semanticsLabel: s.displayLanguageTitle,
                      itemPadding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 7),
                      segments: const [
                        ExpressiveSegment(
                          value: 'ru',
                          label: 'RU',
                          semanticLabel: 'Русский',
                        ),
                        ExpressiveSegment(
                          value: 'en',
                          label: 'EN',
                          semanticLabel: 'English',
                        ),
                      ],
                      selected: settings.language,
                      onChanged: (lang) => app.updateSettings(
                        settings.copyWith(language: lang),
                      ),
                    );

                    final labelRow = Row(
                      children: [
                        ExcludeSemantics(
                          child: SquircleIcon(
                            size: 40,
                            radius: 14,
                            iconSize: 20,
                            icon: Icons.language_rounded,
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
                                s.displayLanguageTitle,
                                style: tt.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              Text(
                                s.displayLanguageSub,
                                style: tt.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    );

                    if (stackVertical) {
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          labelRow,
                          const SizedBox(height: 10),
                          Align(
                            alignment: Alignment.centerRight,
                            child: langControl,
                          ),
                        ],
                      );
                    }

                    return Row(
                      children: [
                        Expanded(child: labelRow),
                        const SizedBox(width: 8),
                        langControl,
                      ],
                    );
                  },
                ),
                _divider(cs),
                _buildSwitchRow(
                  switchKey: const ValueKey('switch_haptics'),
                  icon: Icons.vibration_rounded,
                  title: s.hapticsTitle,
                  subtitle: s.hapticsSub,
                  value: settings.hapticsEnabled,
                  onChanged: (v) async {
                    await app.updateSettings(
                      settings.copyWith(hapticsEnabled: v),
                    );
                    if (v) AppHaptics.medium();
                  },
                  cs: cs,
                  tt: tt,
                ),
                if (!isIos) ...[
                  _divider(cs),
                  MergeSemantics(
                    child: Material(
                      color: Colors.transparent,
                      borderRadius: BorderRadius.circular(14),
                      clipBehavior: Clip.antiAlias,
                      child: InkWell(
                        key: const ValueKey('open_widget_gallery_btn'),
                        borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          AppHaptics.light();
                          Navigator.of(context).push(
                            MaterialPageRoute(
                              builder: (_) => const WidgetGalleryScreen(),
                            ),
                          );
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
                                    icon: Icons.widgets_outlined,
                                    backgroundColor: cs.primaryFixed,
                                    iconColor: cs.onPrimaryFixed,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        s.homeWidgetsTitle,
                                        style: tt.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                      Text(
                                        s.homeWidgetsSub,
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
                ],
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── NOTIFICATIONS & SYNC ─────────────────────────────
          _sectionLabel(tt, cs, s.notificationsSection),
          ExpressiveCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildSwitchRow(
                  icon: Icons.timer_outlined,
                  title: s.deadlineRemindersTitle,
                  subtitle: s.deadlineRemindersSub,
                  value: settings.notifyAssignments,
                  onChanged: (v) => app.updateSettings(
                    settings.copyWith(notifyAssignments: v),
                  ),
                  cs: cs,
                  tt: tt,
                ),
                _divider(cs),
                _buildSwitchRow(
                  icon: Icons.notifications_active_outlined,
                  title: s.classRemindersTitle,
                  subtitle:
                      s.classRemindersBefore(settings.reminderOffsetMinutes),
                  value: settings.notifyTimetable,
                  onChanged: (v) => app.updateSettings(
                    settings.copyWith(notifyTimetable: v),
                  ),
                  cs: cs,
                  tt: tt,
                ),
                if (settings.notifyTimetable) ...[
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
                        ExpressiveSegment(
                          value: 5,
                          label: s.isRu ? '5м' : '5m',
                          semanticLabel: s.isRu ? '5 минут' : '5 minutes',
                        ),
                        ExpressiveSegment(
                          value: 10,
                          label: s.isRu ? '10м' : '10m',
                          semanticLabel: s.isRu ? '10 минут' : '10 minutes',
                        ),
                        ExpressiveSegment(
                          value: 15,
                          label: s.isRu ? '15м' : '15m',
                          semanticLabel: s.isRu ? '15 минут' : '15 minutes',
                        ),
                        ExpressiveSegment(
                          value: 30,
                          label: s.isRu ? '30м' : '30m',
                          semanticLabel: s.isRu ? '30 минут' : '30 minutes',
                        ),
                        ExpressiveSegment(
                          value: 60,
                          label: s.isRu ? '1ч' : '1h',
                          semanticLabel: s.isRu ? '1 час' : '1 hour',
                        ),
                      ],
                      selected: settings.reminderOffsetMinutes,
                      onChanged: (m) => app.updateSettings(
                        settings.copyWith(reminderOffsetMinutes: m),
                      ),
                    ),
                  ),
                ],
                if (!isIos) ...[
                  _divider(cs),
                  _buildSwitchRow(
                    icon: Icons.sync_rounded,
                    title: s.autoCheckTasksTitle,
                    subtitle: s.autoCheckTasksSub,
                    value: settings.bgSyncEnabled,
                    onChanged: (v) => app.updateSettings(
                      settings.copyWith(bgSyncEnabled: v),
                    ),
                    cs: cs,
                    tt: tt,
                  ),
                  if (settings.bgSyncEnabled) ...[
                    const SizedBox(height: 10),
                    Align(
                      alignment: Alignment.centerRight,
                      child: ExpressiveSegmentedControl<int>(
                        expand: false,
                        scrollable: true,
                        semanticsLabel: s.autoCheckTasksTitle,
                        itemPadding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 6),
                        segments: [
                          ExpressiveSegment(
                            value: 1,
                            label: s.isRu ? '1ч' : '1h',
                            semanticLabel: s.isRu ? '1 час' : '1 hour',
                          ),
                          ExpressiveSegment(
                            value: 2,
                            label: s.isRu ? '2ч' : '2h',
                            semanticLabel: s.isRu ? '2 часа' : '2 hours',
                          ),
                          ExpressiveSegment(
                            value: 4,
                            label: s.isRu ? '4ч' : '4h',
                            semanticLabel: s.isRu ? '4 часа' : '4 hours',
                          ),
                        ],
                        selected: settings.bgSyncIntervalHours,
                        onChanged: (h) => app.updateSettings(
                          settings.copyWith(bgSyncIntervalHours: h),
                        ),
                      ),
                    ),
                  ],
                ],
                _divider(cs),
                _buildSwitchRow(
                  icon: Icons.grade_outlined,
                  title: s.gradeAlertsTitle,
                  subtitle: s.gradeAlertsSub,
                  value: settings.notifyGrades,
                  onChanged: (v) {
                    AppHaptics.selection();
                    app.updateSettings(
                      settings.copyWith(notifyGrades: v),
                    );
                  },
                  cs: cs,
                  tt: tt,
                ),
                _divider(cs),
                MergeSemantics(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const ValueKey('test_notifications_btn'),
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
                _divider(cs),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 48),
                  child: FilledButton.tonal(
                    onPressed: app.isSyncing ? null : () => app.syncEverything(),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 48),
                      tapTargetSize: MaterialTapTargetSize.padded,
                      backgroundColor: cs.primaryFixed,
                      foregroundColor: cs.onPrimaryFixed,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (app.isSyncing)
                          SizedBox(
                            width: 18,
                            height: 18,
                            child: ExcludeSemantics(
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: cs.onPrimaryFixed,
                              ),
                            ),
                          )
                        else
                          const ExcludeSemantics(
                            child: Icon(Icons.refresh_rounded, size: 18),
                          ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            s.refreshAllNow,
                            textAlign: TextAlign.center,
                            style: tt.titleSmall?.copyWith(
                              color: cs.onPrimaryFixed,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),

          // ── AI ASSISTANT (BYOK) ──────────────────────────────
          _sectionLabel(tt, cs, s.aiAssistantSection),
          ExpressiveCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(16),
            child: MergeSemantics(
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(14),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  key: const ValueKey('settings_ai_config_tile'),
                  borderRadius: BorderRadius.circular(14),
                  onTap: () {
                    AppHaptics.selection();
                    showAiConfigSheet(context);
                  },
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 4, vertical: 6),
                      child: Builder(
                        builder: (context) {
                          final textScale =
                              MediaQuery.textScalerOf(context).scale(1.0);
                          final aiBadge = ExpressivePill(
                            label: settings.isAiConfigured
                                ? s.aiConfiguredBadge
                                : s.aiNotConfiguredBadge,
                            backgroundColor: settings.isAiConfigured
                                ? cs.secondaryFixed
                                : cs.surfaceContainerHigh,
                            foregroundColor: settings.isAiConfigured
                                ? cs.onSecondaryFixed
                                : cs.onSurfaceVariant,
                            fontWeight: FontWeight.w700,
                          );
                          final aiInfoRow = Row(
                            children: [
                              ExcludeSemantics(
                                child: SquircleIcon(
                                  size: 40,
                                  radius: 14,
                                  iconSize: 20,
                                  icon: Icons.auto_awesome_rounded,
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
                                      s.aiAssistantTitle,
                                      style: tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      settings.isAiConfigured
                                          ? '${AiReviewService.presetFor(settings.aiProvider).label} • ${settings.aiModel}'
                                          : s.aiAssistantSub,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: tt.bodySmall?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (textScale <= 1.3) ...[
                                const SizedBox(width: 8),
                                ConstrainedBox(
                                  constraints:
                                      const BoxConstraints(maxWidth: 140),
                                  child: aiBadge,
                                ),
                              ],
                            ],
                          );
                          if (textScale > 1.3) {
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                aiInfoRow,
                                const SizedBox(height: 8),
                                Padding(
                                  padding: const EdgeInsets.only(left: 52),
                                  child: aiBadge,
                                ),
                              ],
                            );
                          }
                          return aiInfoRow;
                        },
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(height: 20),

          // ── DATA & PRIVACY ───────────────────────────────────
          _sectionLabel(tt, cs, s.dataPrivacySection),
          ExpressiveCard(
            borderRadius: 24,
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MergeSemantics(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const ValueKey('check_updates_btn'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        if (app.isCheckingUpdate) return;
                        AppHaptics.light();
                        final res = await app.checkForUpdate();
                        if (!context.mounted) return;
                        if (res.status == UpdateCheckStatus.available &&
                            res.release != null) {
                          await showUpdateAvailableSheet(
                              context, res.release!);
                        } else if (res.status == UpdateCheckStatus.upToDate) {
                          showQuickToast(context, s.upToDateToast);
                        } else if (res.status ==
                            UpdateCheckStatus.unavailable) {
                          showQuickToast(context, s.updateRepoPrivateToast);
                        } else {
                          showQuickToast(context, s.updateCheckFailedToast);
                        }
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
                                  icon: Icons.system_update_rounded,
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
                                      s.checkUpdatesTitle,
                                      style: tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      s.checkUpdatesSub(
                                          UpdateService.currentVersion),
                                      style: tt.bodySmall?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (app.isCheckingUpdate)
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: cs.primary,
                                    semanticsLabel: s.loadingLabel,
                                  ),
                                )
                              else if (app.availableUpdate != null)
                                ExpressivePill(
                                  label: s.updateAvailableBadge(
                                      app.availableUpdate!.version),
                                  backgroundColor: cs.primary,
                                  foregroundColor: cs.onPrimary,
                                  fontWeight: FontWeight.w700,
                                )
                              else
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
                _divider(cs),
                MergeSemantics(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const ValueKey('settings_drafts_btn'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        AppHaptics.selection();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DraftsScreen(),
                          ),
                        );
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
                                  icon: Icons.folder_copy_outlined,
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
                                      s.draftsTitle,
                                      style: tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      s.draftsSub,
                                      style: tt.bodySmall?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              if (app.totalDraftsCount > 0)
                                Semantics(
                                  label: s.draftsCountLabel(
                                      app.totalDraftsCount),
                                  excludeSemantics: true,
                                  child: ExpressivePill(
                                    label: '${app.totalDraftsCount}',
                                    backgroundColor: cs.tertiaryFixed,
                                    foregroundColor: cs.onTertiaryFixed,
                                    fontWeight: FontWeight.w700,
                                  ),
                                )
                              else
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
                _divider(cs),
                MergeSemantics(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const ValueKey('settings_doc_scanner_btn'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        AppHaptics.selection();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const DocumentScannerScreen(),
                          ),
                        );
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
                                  icon: Icons.document_scanner_outlined,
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
                                      s.docScannerTitle,
                                      style: tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      s.docScannerSub,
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
                _divider(cs),
                MergeSemantics(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const ValueKey('privacy_policy_btn'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        AppHaptics.selection();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const PrivacyPolicyScreen(),
                          ),
                        );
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
                                  icon: Icons.verified_user_outlined,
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
                                      s.privacyPolicyTitle,
                                      style: tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      s.privacyPolicySub,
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
                _divider(cs),
                MergeSemantics(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const ValueKey('settings_logs_btn'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        AppHaptics.selection();
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const LogsScreen(),
                          ),
                        );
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
                                  icon: Icons.bug_report_outlined,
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
                                      s.logsTitle,
                                      style: tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      s.logsSub,
                                      style: tt.bodySmall?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(width: 8),
                              ExpressivePill(
                                label: app.settings.diagnosticsEnabled
                                    ? s.logsStatusOn
                                    : s.logsStatusOff,
                                backgroundColor:
                                    app.settings.diagnosticsEnabled
                                        ? cs.primaryFixed
                                        : cs.surfaceContainerHigh,
                                foregroundColor:
                                    app.settings.diagnosticsEnabled
                                        ? cs.onPrimaryFixed
                                        : cs.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _divider(cs),
                MergeSemantics(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      key: const ValueKey('github_repo_btn'),
                      borderRadius: BorderRadius.circular(14),
                      onTap: () {
                        AppHaptics.selection();
                        launchUrl(
                          Uri.parse(UpdateService.repoWebUrl),
                          mode: LaunchMode.externalApplication,
                        );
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
                                  icon: Icons.code_rounded,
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
                                      s.githubRepoTitle,
                                      style: tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      s.githubRepoSub,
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
                                  Icons.open_in_new_rounded,
                                  size: 18,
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
                _divider(cs),
                MergeSemantics(
                  child: Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(14),
                      onTap: () async {
                        await app.clearCache();
                        await _loadCacheSize();
                        if (context.mounted) {
                          showQuickToast(context, s.cacheCleared);
                        }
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
                                  icon: Icons.delete_sweep_outlined,
                                  backgroundColor: cs.errorContainer,
                                  iconColor: cs.onErrorContainer,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.clearOfflineCacheTitle,
                                      style: tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                    Text(
                                      _cacheBytes > 0
                                          ? s.offlineCacheSub(
                                              formatFileSize(_cacheBytes))
                                          : s.offlineCache,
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
                                  Icons.delete_outline_rounded,
                                  size: 20,
                                  color: cs.error,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                _divider(cs),
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 50),
                  child: FilledButton.tonal(
                    onPressed: () => _confirmLogout(context, app),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size(48, 50),
                      tapTargetSize: MaterialTapTargetSize.padded,
                      backgroundColor: cs.errorContainer,
                      foregroundColor: cs.onErrorContainer,
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const ExcludeSemantics(
                          child: Icon(Icons.logout_rounded, size: 20),
                        ),
                        const SizedBox(width: 8),
                        Flexible(
                          child: Text(
                            s.logoutPortal,
                            textAlign: TextAlign.center,
                            style: tt.titleSmall?.copyWith(
                              color: cs.onErrorContainer,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),

          // ── FOOTER ───────────────────────────────────────────
          MergeSemantics(
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        Icons.school_outlined,
                        size: 14,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        s.appVersionFooter,
                        textAlign: TextAlign.center,
                        style: tt.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  s.localStorageFooter,
                  textAlign: TextAlign.center,
                  style: tt.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSwitchRow({
    Key? switchKey,
    required IconData icon,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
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
                      title,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w600,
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
