import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/notification_service.dart';
import '../../services/pin_lock_service.dart';
import '../../services/timetable_service.dart';
import '../../services/update_service.dart';
import '../../state/app_state.dart';
import 'app_haptics.dart';
import 'expressive_widgets.dart';

const _sheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
);

Future<void> _copyWithFeedback(
  BuildContext context,
  String value,
  String toastLabel,
) async {
  AppHaptics.medium();
  await Clipboard.setData(ClipboardData(text: value));
  if (!context.mounted) return;
  showQuickToast(context, toastLabel);
}

Future<void> showCompletionBreakdownSheet(
  BuildContext context, {
  required List<Assignment> activeAssignments,
  required int hiddenCount,
  required List<Course> courses,
  required ValueChanged<String> onSelectFilter,
  required ValueChanged<Course> onOpenCourse,
  bool scopedToCourse = false,
}) async {
  final app = context.read<AppState>();
  final s = app.s;
  final cs = Theme.of(context).colorScheme;
  final tt = Theme.of(context).textTheme;

  final totalCount = activeAssignments.length;
  final submittedAllCount = activeAssignments.where((a) => a.isSubmitted).length;
  final gradedCount =
      activeAssignments.where((a) => a.gradeDisplay != null).length;
  final pendingCount = totalCount - submittedAllCount;
  final pct =
      totalCount > 0 ? ((submittedAllCount / totalCount) * 100).round() : 0;
  final progress =
      totalCount > 0 ? (submittedAllCount / totalCount).clamp(0.0, 1.0) : 0.0;

  final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;
  final dueSoonCount = activeAssignments
      .where((a) =>
          !a.isSubmitted &&
          a.dueTimestamp > nowSec &&
          a.dueTimestamp - nowSec <= 7 * 86400)
      .length;

  final courseById = {for (final c in courses) c.id: c};
  final byCourse = <String, ({String name, int pending, int urgent, int total})>{};
  for (final a in activeAssignments) {
    final prev = byCourse[a.courseId];
    final isPend = !a.isSubmitted;
    final isUrg = isPend &&
        a.dueTimestamp > 0 &&
        (a.dueTimestamp - nowSec <= 48 * 3600);
    byCourse[a.courseId] = (
      name: courseById[a.courseId]?.name ?? a.courseName,
      pending: (prev?.pending ?? 0) + (isPend ? 1 : 0),
      urgent: (prev?.urgent ?? 0) + (isUrg ? 1 : 0),
      total: (prev?.total ?? 0) + 1,
    );
  }
  final courseRows = byCourse.entries.toList()
    ..sort((a, b) {
      final pCmp = b.value.pending.compareTo(a.value.pending);
      return pCmp != 0 ? pCmp : a.value.name.compareTo(b.value.name);
    });

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: _sheetShape,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(ctx).size.height * 0.82,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: SquircleIcon(
                      size: 42,
                      radius: 14,
                      iconSize: 22,
                      icon: Icons.pie_chart_rounded,
                      backgroundColor: cs.primaryFixed,
                      iconColor: cs.onPrimaryFixed,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Semantics(
                          header: true,
                          child: Text(
                            s.progressBreakdownTitle,
                            style: tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        Text(
                          s.tapToFilterHint,
                          style: tt.bodySmall?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(22),
                ),
                child: Row(
                  children: [
                    Builder(builder: (context) {
                      final ringSize = MediaQuery.textScalerOf(context)
                          .scale(66)
                          .clamp(66.0, 120.0);
                      return Semantics(
                        label: s.percentFinished(pct),
                        child: ExcludeSemantics(
                          child: SizedBox(
                            width: ringSize,
                            height: ringSize,
                            child: Stack(
                              alignment: Alignment.center,
                              children: [
                                SizedBox(
                                  width: ringSize,
                                  height: ringSize,
                                  child: CircularProgressIndicator(
                                    value: progress,
                                    strokeWidth: 6,
                                    strokeCap: StrokeCap.round,
                                    backgroundColor:
                                        cs.surfaceContainerHighest,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                        cs.primary),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(8),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: Text(
                                      '$pct%',
                                      style: tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: cs.primary,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      );
                    }),
                    const SizedBox(width: 16),
                    Expanded(
                      child: MergeSemantics(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              s.completedOf(submittedAllCount, totalCount),
                              style: tt.titleMedium?.copyWith(
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              '${s.tasksDueCount(pendingCount)} • ${s.dueIn7Days(dueSoonCount)}',
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              Semantics(
                header: true,
                child: Text(
                  s.byStatusLabel,
                  style: tt.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  ExpressivePill(
                    icon: Icons.hourglass_top_rounded,
                    label: '${s.filterPending} ($pendingCount)',
                    backgroundColor: cs.tertiaryFixed,
                    foregroundColor: cs.onTertiaryFixed,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    fontWeight: FontWeight.w700,
                    onTap: () {
                      AppHaptics.selection();
                      Navigator.pop(ctx);
                      onSelectFilter('pending');
                    },
                  ),
                  ExpressivePill(
                    icon: Icons.check_circle_outline_rounded,
                    label: '${s.filterSubmitted} ($submittedAllCount)',
                    backgroundColor: cs.secondaryFixed,
                    foregroundColor: cs.onSecondaryFixed,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    fontWeight: FontWeight.w700,
                    onTap: () {
                      AppHaptics.selection();
                      Navigator.pop(ctx);
                      onSelectFilter('submitted');
                    },
                  ),
                  ExpressivePill(
                    icon: Icons.grade_outlined,
                    label: '${s.filterGraded} ($gradedCount)',
                    backgroundColor: cs.primaryFixed,
                    foregroundColor: cs.onPrimaryFixed,
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                    fontWeight: FontWeight.w700,
                    onTap: () {
                      AppHaptics.selection();
                      Navigator.pop(ctx);
                      onSelectFilter('graded');
                    },
                  ),
                  if (hiddenCount > 0)
                    ExpressivePill(
                      icon: Icons.visibility_off_outlined,
                      label: '${s.hiddenFilter} ($hiddenCount)',
                      backgroundColor: cs.surfaceContainerHigh,
                      foregroundColor: cs.onSurfaceVariant,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      fontWeight: FontWeight.w700,
                      onTap: () {
                        AppHaptics.selection();
                        Navigator.pop(ctx);
                        onSelectFilter('hidden');
                      },
                    ),
                ],
              ),
              if (!scopedToCourse && courseRows.isNotEmpty) ...[
                const SizedBox(height: 18),
                Semantics(
                  header: true,
                  child: Text(
                    s.byCourseLabel,
                    style: tt.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                      letterSpacing: 0.7,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                for (final entry in courseRows) ...[
                  Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Semantics(
                      container: true,
                      button: courseById[entry.key] != null,
                      child: MergeSemantics(
                        child: ExpressiveCard(
                          borderRadius: 18,
                          color: cs.surfaceContainerLow,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 14, vertical: 12),
                          onTap: courseById[entry.key] == null
                              ? null
                              : () {
                                  AppHaptics.light();
                                  Navigator.pop(ctx);
                                  onOpenCourse(courseById[entry.key]!);
                                },
                          child: Row(
                            children: [
                              ExcludeSemantics(
                                child: SquircleIcon(
                                  size: 38,
                                  radius: 12,
                                  iconSize: 20,
                                  icon: entry.value.urgent > 0
                                      ? Icons.priority_high_rounded
                                      : (entry.value.pending > 0
                                          ? Icons.menu_book_rounded
                                          : Icons.task_alt_rounded),
                                  backgroundColor: entry.value.urgent > 0
                                      ? cs.errorContainer
                                      : (entry.value.pending > 0
                                          ? cs.primaryFixed
                                          : cs.secondaryFixed),
                                  iconColor: entry.value.urgent > 0
                                      ? cs.onErrorContainer
                                      : (entry.value.pending > 0
                                          ? cs.onPrimaryFixed
                                          : cs.onSecondaryFixed),
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      entry.value.name,
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                      style: tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    Text(
                                      entry.value.pending > 0
                                          ? (entry.value.urgent > 0
                                              ? '${s.tasksDueCount(entry.value.pending)} • ${s.dueSoonLabel}'
                                              : s.tasksDueCount(
                                                  entry.value.pending))
                                          : s.noPendingInCourse,
                                      style: tt.labelSmall?.copyWith(
                                        color: entry.value.urgent > 0
                                            ? cs.error
                                            : cs.onSurfaceVariant,
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              if (courseById[entry.key] != null)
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
                ],
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showUpdateAvailableSheet(
  BuildContext context,
  AppReleaseInfo release,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: _sheetShape,
    builder: (ctx) => _UpdateAvailableSheetBody(release: release),
  );
}

class _UpdateAvailableSheetBody extends StatefulWidget {
  final AppReleaseInfo release;
  const _UpdateAvailableSheetBody({required this.release});

  @override
  State<_UpdateAvailableSheetBody> createState() =>
      _UpdateAvailableSheetBodyState();
}

class _UpdateAvailableSheetBodyState extends State<_UpdateAvailableSheetBody>
    with WidgetsBindingObserver {
  String? _error;
  bool _downloading = false;
  int _receivedBytes = 0;
  int _totalBytes = 0;
  CancelToken? _cancelToken;
  String? _pendingApkPath;
  bool _waitingForPermission = false;
  bool _installFailed = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelToken?.cancel();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && _waitingForPermission) {
      if (_pendingApkPath != null) {
        _retryPendingInstall();
      } else {
        _resumeDownloadAfterPermission();
      }
    }
  }

  Future<void> _resumeDownloadAfterPermission() async {
    final canInstall = await UpdateService.canRequestPackageInstalls();
    if (!canInstall || !mounted) return;
    setState(() {
      _waitingForPermission = false;
      _error = null;
    });
    await _downloadAndInstall();
  }

  Future<void> _retryPendingInstall() async {
    final path = _pendingApkPath;
    if (path == null) return;
    final canInstall = await UpdateService.canRequestPackageInstalls();
    if (!canInstall || !mounted) return;
    _waitingForPermission = false;
    PinLockService.suppressNextResumeAutoLock();
    final res = await UpdateService.installApk(path);
    if (!mounted) return;
    if (res == 'launched') {
      Navigator.pop(context);
    } else {
      setState(() {
        _installFailed = true;
        _error = context.read<AppState>().s.installFailedFallback;
      });
    }
  }

  Future<void> _downloadAndInstall() async {
    AppHaptics.medium();
    final app = context.read<AppState>();
    final s = app.s;
    final rel = widget.release;
    final isAndroid = !kIsWeb && Platform.isAndroid;

    if (!isAndroid || rel.apkUrl == null) {
      final url = rel.apkUrl ?? rel.htmlUrl;
      try {
        await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
        if (!mounted) return;
        Navigator.pop(context);
      } catch (e) {
        if (mounted) {
          setState(() => _error = e.toString());
        }
      }
      return;
    }

    if (_pendingApkPath != null) {
      final canInstall = await UpdateService.canRequestPackageInstalls();
      if (!canInstall) {
        _waitingForPermission = true;
        PinLockService.suppressNextResumeAutoLock();
        await UpdateService.openInstallPermissionSettings();
        return;
      }
      await _retryPendingInstall();
      return;
    }

    final token = CancelToken();
    setState(() {
      _downloading = true;
      _receivedBytes = 0;
      _totalBytes = rel.apkSize;
      _error = null;
      _installFailed = false;
      _cancelToken = token;
    });

    final result = await app.updater.downloadAndInstallApk(
      release: rel,
      cancelToken: token,
      onProgress: (received, total) {
        if (!mounted) return;
        setState(() {
          _receivedBytes = received;
          if (total > 0) _totalBytes = total;
        });
      },
    );

    if (!mounted) return;
    setState(() {
      _downloading = false;
      _cancelToken = null;
    });

    switch (result.status) {
      case ApkInstallStatus.launched:
        Navigator.pop(context);
      case ApkInstallStatus.permissionRequired:
        setState(() {
          _pendingApkPath = result.apkPath;
          _waitingForPermission = true;
          _error = s.installPermissionPrompt;
        });
        PinLockService.suppressNextResumeAutoLock();
        await UpdateService.openInstallPermissionSettings();
      case ApkInstallStatus.cancelled:
        break;
      case ApkInstallStatus.failed:
        setState(() {
          _installFailed = true;
          _error = s.installFailedFallback;
        });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final rel = widget.release;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: SquircleIcon(
                    size: 46,
                    radius: 15,
                    iconSize: 24,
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
                      Semantics(
                        header: true,
                        child: Text(
                          s.updateAvailableTitle,
                          style: tt.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                      const SizedBox(height: 4),
                      Semantics(
                        label: 'v${UpdateService.currentVersion} → v${rel.version}'
                            '${rel.apkSize > 0 ? ', ${formatFileSize(rel.apkSize)}' : ''}',
                        child: ExcludeSemantics(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              ExpressivePill(
                                label: 'v${UpdateService.currentVersion}',
                                backgroundColor: cs.surfaceContainerHigh,
                                foregroundColor: cs.onSurfaceVariant,
                              ),
                              Icon(Icons.arrow_forward_rounded,
                                  size: 14, color: cs.onSurfaceVariant),
                              ExpressivePill(
                                label: 'v${rel.version}',
                                backgroundColor: cs.primaryFixed,
                                foregroundColor: cs.onPrimaryFixed,
                                fontWeight: FontWeight.w800,
                              ),
                              if (rel.apkSize > 0)
                                Text(
                                  formatFileSize(rel.apkSize),
                                  style: tt.labelSmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Container(
              constraints: const BoxConstraints(maxHeight: 200),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.whatsNewLabel.toUpperCase(),
                      style: tt.labelSmall?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 0.7,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      rel.notes.isNotEmpty ? rel.notes : rel.title,
                      style: tt.bodySmall?.copyWith(
                        color: cs.onSurface,
                        height: 1.45,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            if (_downloading) ...[
              const SizedBox(height: 14),
              Builder(
                builder: (_) {
                  final total = _totalBytes > 0 ? _totalBytes : rel.apkSize;
                  final progress = total > 0
                      ? (_receivedBytes / total).clamp(0.0, 1.0)
                      : null;
                  final pct = progress != null ? (progress * 100).round() : 0;
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(999),
                        child: LinearProgressIndicator(
                          value: progress,
                          minHeight: 8,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(
                            total > 0
                                ? s.downloadingUpdatePct(pct)
                                : s.installingUpdateLabel,
                            style: tt.labelMedium?.copyWith(
                              color: cs.primary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (total > 0)
                            Text(
                              '${formatFileSize(_receivedBytes)} / ${formatFileSize(total)}',
                              style: tt.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        s.apkAutoCleanupHint,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  );
                },
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: tt.bodySmall?.copyWith(
                  color: (_pendingApkPath != null || _waitingForPermission) &&
                          !_installFailed
                      ? cs.primary
                      : cs.error,
                ),
              ),
            ],
            const SizedBox(height: 18),
            if (_downloading) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: OutlinedButton.icon(
                  onPressed: () {
                    AppHaptics.selection();
                    _cancelToken?.cancel();
                  },
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    tapTargetSize: MaterialTapTargetSize.padded,
                    shape: const StadiumBorder(),
                  ),
                  icon: const ExcludeSemantics(
                    child: Icon(Icons.close_rounded, size: 18),
                  ),
                  label: Text(s.cancelDownloadBtn),
                ),
              ),
              const SizedBox(height: 8),
            ] else if (rel.apkUrl != null) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: FilledButton.icon(
                  onPressed: _downloadAndInstall,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    tapTargetSize: MaterialTapTargetSize.padded,
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    shape: const StadiumBorder(),
                  ),
                  icon: ExcludeSemantics(
                    child: Icon(
                      _pendingApkPath != null
                          ? Icons.install_mobile_rounded
                          : Icons.download_rounded,
                      size: 20,
                    ),
                  ),
                  label: Text(
                    _pendingApkPath != null
                        ? s.retryInstallBtn
                        : s.downloadAndInstallBtn,
                    textAlign: TextAlign.center,
                    style: tt.titleSmall?.copyWith(
                      color: cs.onPrimary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            if (_installFailed && rel.apkUrl != null) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: FilledButton.tonalIcon(
                  onPressed: () {
                    AppHaptics.selection();
                    launchUrl(
                      Uri.parse(rel.apkUrl!),
                      mode: LaunchMode.externalApplication,
                    );
                  },
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    tapTargetSize: MaterialTapTargetSize.padded,
                    shape: const StadiumBorder(),
                  ),
                  icon: const ExcludeSemantics(
                    child: Icon(Icons.open_in_browser_rounded, size: 18),
                  ),
                  label: Text(
                    s.fallbackBrowserBtn,
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
              const SizedBox(height: 8),
            ],
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: FilledButton.tonalIcon(
                onPressed: () {
                  AppHaptics.selection();
                  launchUrl(
                    Uri.parse(rel.htmlUrl),
                    mode: LaunchMode.externalApplication,
                  );
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  backgroundColor: cs.surfaceContainerHigh,
                  foregroundColor: cs.onSurface,
                  shape: const StadiumBorder(),
                ),
                icon: const ExcludeSemantics(
                  child: Icon(Icons.open_in_new_rounded, size: 18),
                ),
                label: Text(
                  s.openOnGithubBtn,
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showBatteryOptimizationPromptSheet(BuildContext context) async {
  final s = context.read<AppState>().s;
  final cs = Theme.of(context).colorScheme;
  final tt = Theme.of(context).textTheme;

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    shape: _sheetShape,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: SquircleIcon(
                    size: 46,
                    radius: 15,
                    iconSize: 24,
                    icon: Icons.battery_saver_rounded,
                    backgroundColor: cs.primaryFixed,
                    iconColor: cs.onPrimaryFixed,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: Text(
                      s.batteryOptPromptTitle,
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Text(
                s.batteryOptPromptBody,
                style: tt.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                  height: 1.45,
                ),
              ),
            ),
            const SizedBox(height: 18),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: FilledButton.icon(
                onPressed: () {
                  AppHaptics.medium();
                  Navigator.pop(ctx);
                  NotificationService.instance
                      .openBatteryOptimizationSettings();
                },
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  backgroundColor: cs.primary,
                  foregroundColor: cs.onPrimary,
                  shape: const StadiumBorder(),
                ),
                icon: const ExcludeSemantics(
                  child: Icon(Icons.tune_rounded, size: 18),
                ),
                label: Text(
                  s.batteryOptConfigure,
                  style: tt.titleSmall?.copyWith(
                    color: cs.onPrimary,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: TextButton(
                onPressed: () {
                  AppHaptics.selection();
                  Navigator.pop(ctx);
                },
                style: TextButton.styleFrom(
                  minimumSize: const Size(48, 48),
                  tapTargetSize: MaterialTapTargetSize.padded,
                  shape: const StadiumBorder(),
                ),
                child: Text(s.batteryOptPromptLaterBtn),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}

Future<void> showNotificationDiagnosticsSheet(
  BuildContext context,
  AppState app,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: _sheetShape,
    builder: (_) => const _NotificationDiagnosticsSheetBody(),
  );
}

class _NotificationDiagnosticsSheetBody extends StatefulWidget {
  const _NotificationDiagnosticsSheetBody();

  @override
  State<_NotificationDiagnosticsSheetBody> createState() =>
      _NotificationDiagnosticsSheetBodyState();
}

class _NotificationDiagnosticsSheetBodyState
    extends State<_NotificationDiagnosticsSheetBody>
    with WidgetsBindingObserver {
  bool? _granted;
  bool? _exactAlarmsGranted;
  bool? _batteryUnrestricted;
  BgSyncStatus? _bgSyncStatus;
  List<PendingNotificationRequest> _pending = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _reload();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _reload(rescheduleIfExactJustGranted: true);
    }
  }

  Future<void> _reload({bool rescheduleIfExactJustGranted = false}) async {
    final prevExact = _exactAlarmsGranted;
    try {
      final ok = await NotificationService.instance.areNotificationsEnabled();
      final pending =
          await NotificationService.instance.getPendingNotifications();
      bool? exact;
      bool? batteryUnrestricted;
      BgSyncStatus? bgStatus;
      if (!kIsWeb && Platform.isAndroid) {
        try {
          exact = await NotificationService.instance.canScheduleExactAlarms();
        } catch (_) {}
        try {
          batteryUnrestricted = await NotificationService.instance
              .isIgnoringBatteryOptimizations();
        } catch (_) {}
        try {
          bgStatus =
              await NotificationService.instance.getBackgroundSyncStatus();
        } catch (_) {}
      }
      if (!mounted) return;
      setState(() {
        _granted = ok;
        _exactAlarmsGranted = exact;
        _batteryUnrestricted = batteryUnrestricted;
        _bgSyncStatus = bgStatus;
        _pending = pending;
        _loading = false;
      });
      if (rescheduleIfExactJustGranted && prevExact == false && exact == true) {
        await context.read<AppState>().rescheduleAllNotifications();
        if (mounted) _reload();
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  String _formatBgSyncAgo(dynamic s, int tsMs) {
    if (tsMs <= 0) return s.bgSyncNeverRun as String;
    final diff = DateTime.now().millisecondsSinceEpoch - tsMs;
    if (diff < 60000) return s.justNow as String;
    final mins = diff ~/ 60000;
    if (mins < 60) return s.minutesAgo(mins) as String;
    final hours = mins ~/ 60;
    if (hours < 24) return s.hoursAgo(hours) as String;
    return s.daysAgo(hours ~/ 24) as String;
  }

  Future<void> _sendInstantTest(bool isRu) async {
    final s = context.read<AppState>().s;
    AppHaptics.medium();
    try {
      await NotificationService.instance
          .sendInstantTestNotification(isRu: isRu);
      if (!mounted) return;
      showQuickToast(context, s.instantTestSentToast);
    } catch (e, st) {
      debugPrint('Instant test notification error: $e\n$st');
      if (!mounted) return;
      showQuickToast(context, 'Notification error: $e');
    }
  }

  Future<void> _schedule10sTest(bool isRu) async {
    final s = context.read<AppState>().s;
    AppHaptics.medium();
    try {
      final exact = await NotificationService.instance
          .scheduleDelayedTestNotification(isRu: isRu, delaySeconds: 10);
      await _reload();
      if (!mounted) return;
      showQuickToast(
        context,
        exact ? s.delayedTestScheduledToast : s.delayedTestInexactToast,
        duration: Duration(milliseconds: exact ? 2400 : 3200),
      );
    } catch (e, st) {
      debugPrint('Delayed 10s test notification error: $e\n$st');
      if (!mounted) return;
      showQuickToast(context, 'Notification error: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final classCount =
        _pending.where((p) => p.id >= 1000 && p.id < 1200).length;
    final deadlineCount =
        _pending.where((p) => p.id >= 2000 && p.id < 2300).length;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.of(context).size.height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  ExcludeSemantics(
                    child: SquircleIcon(
                      size: 44,
                      radius: 14,
                      iconSize: 22,
                      icon: Icons.notifications_active_rounded,
                      backgroundColor: cs.primaryFixed,
                      iconColor: cs.onPrimaryFixed,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        s.notifDiagnosticsTitle,
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (_granted != null)
                    ExpressivePill(
                      icon: _granted == true
                          ? Icons.check_circle_rounded
                          : Icons.warning_amber_rounded,
                      label: _granted == true
                          ? s.permissionGranted
                          : s.permissionDenied,
                      semanticHint:
                          _granted == false ? s.tapToRequestPermission : null,
                      backgroundColor: _granted == true
                          ? cs.secondaryFixed
                          : cs.errorContainer,
                      foregroundColor: _granted == true
                          ? cs.onSecondaryFixed
                          : cs.onErrorContainer,
                      fontWeight: FontWeight.w700,
                      onTap: _granted == false
                          ? () async {
                              AppHaptics.selection();
                              PinLockService.suppressNextResumeAutoLock();
                              await NotificationService.instance
                                  .requestPermission();
                              await _reload();
                            }
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 14),
              if (!kIsWeb &&
                  Platform.isAndroid &&
                  (_exactAlarmsGranted != null ||
                      _bgSyncStatus != null ||
                      _batteryUnrestricted != null)) ...[
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      if (_exactAlarmsGranted != null)
                        Row(
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                _exactAlarmsGranted == true
                                    ? Icons.alarm_on_rounded
                                    : Icons.alarm_off_rounded,
                                size: 18,
                                color: _exactAlarmsGranted == true
                                    ? cs.primary
                                    : cs.error,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.exactAlarmsTitle,
                                style: tt.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            ExpressivePill(
                              label: _exactAlarmsGranted == true
                                  ? s.exactAlarmsGranted
                                  : s.grantPermissionBtn,
                              backgroundColor: _exactAlarmsGranted == true
                                  ? cs.secondaryFixed
                                  : cs.errorContainer,
                              foregroundColor: _exactAlarmsGranted == true
                                  ? cs.onSecondaryFixed
                                  : cs.onErrorContainer,
                              fontWeight: FontWeight.w700,
                              onTap: _exactAlarmsGranted == false
                                  ? () async {
                                      AppHaptics.selection();
                                      PinLockService
                                          .suppressNextResumeAutoLock();
                                      await NotificationService.instance
                                          .requestExactAlarmPermission();
                                      await _reload(
                                          rescheduleIfExactJustGranted: true);
                                    }
                                  : null,
                            ),
                          ],
                        ),
                      if (_exactAlarmsGranted != null && _bgSyncStatus != null)
                        const SizedBox(height: 8),
                      if (_bgSyncStatus != null)
                        Row(
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                Icons.sync_rounded,
                                size: 18,
                                color: cs.primary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                '${s.bgSyncStatusLabel}: ${_bgSyncStatus!.hasRun ? "${switch (_bgSyncStatus!.lastResult) {
                                    "ok" => s.bgSyncStatusOk,
                                    "retry" => s.bgSyncStatusRetry,
                                    "error" => s.bgSyncStatusError,
                                    _ => _bgSyncStatus!.lastResult,
                                  }} (${_formatBgSyncAgo(s, _bgSyncStatus!.lastRunAtMs)})" : s.bgSyncNeverRun}',
                                style: tt.bodySmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                            ),
                          ],
                        ),
                      if ((_exactAlarmsGranted != null ||
                              _bgSyncStatus != null) &&
                          _batteryUnrestricted != null)
                        const SizedBox(height: 8),
                      if (_batteryUnrestricted != null)
                        Row(
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                _batteryUnrestricted == true
                                    ? Icons.battery_std_rounded
                                    : Icons.battery_saver_rounded,
                                size: 18,
                                color: _batteryUnrestricted == true
                                    ? cs.primary
                                    : cs.tertiary,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                s.batteryOptTitle,
                                style: tt.labelMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            ExpressivePill(
                              label: _batteryUnrestricted == true
                                  ? s.batteryOptUnrestricted
                                  : s.batteryOptConfigure,
                              backgroundColor: _batteryUnrestricted == true
                                  ? cs.secondaryFixed
                                  : cs.tertiaryFixed,
                              foregroundColor: _batteryUnrestricted == true
                                  ? cs.onSecondaryFixed
                                  : cs.onTertiaryFixed,
                              fontWeight: FontWeight.w700,
                              onTap: _batteryUnrestricted == false
                                  ? () async {
                                      AppHaptics.selection();
                                      await NotificationService.instance
                                          .openBatteryOptimizationSettings();
                                      await _reload();
                                    }
                                  : null,
                            ),
                          ],
                        ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
              ],
              Row(
                children: [
                  Expanded(
                    child: _metricTile(
                      label: s.classesMetricLabel,
                      value: '$classCount',
                      cs: cs,
                      tt: tt,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _metricTile(
                      label: s.deadlinesMetricLabel,
                      value: '$deadlineCount',
                      cs: cs,
                      tt: tt,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _metricTile(
                      label: s.scheduledMetricLabel,
                      value: '${_pending.length}',
                      cs: cs,
                      tt: tt,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cs.surfaceContainerLow,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.whatWeNotifyTitle,
                      style: tt.labelMedium?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    for (final item in s.whatWeNotifyItems) ...[
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(
                            child: Text('• ', style: TextStyle(color: cs.primary)),
                          ),
                          Expanded(
                            child: Text(
                              item,
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 3),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 14),
              Text(
                s.upcomingScheduledLabel,
                style: tt.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 8),
              if (_loading)
                const Center(
                  child: Padding(
                    padding: EdgeInsets.all(12),
                    child: CircularProgressIndicator(),
                  ),
                )
              else if (_pending.isEmpty)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: cs.surfaceContainerLow,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Text(
                    s.noScheduledAlerts,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                )
              else
                for (final req in _pending.take(4))
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.schedule_rounded,
                              size: 16, color: cs.primary),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  req.title ?? '#${req.id}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: tt.labelMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                if (req.body != null && req.body!.isNotEmpty)
                                  Text(
                                    req.body!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: tt.labelSmall?.copyWith(
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: FilledButton.icon(
                        onPressed: () => _sendInstantTest(s.isRu),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          tapTargetSize: MaterialTapTargetSize.padded,
                          backgroundColor: cs.primary,
                          foregroundColor: cs.onPrimary,
                          shape: const StadiumBorder(),
                        ),
                        icon: const ExcludeSemantics(
                          child: Icon(Icons.send_rounded, size: 17),
                        ),
                        label: Text(
                          s.sendInstantTestBtn,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(minHeight: 48),
                      child: FilledButton.tonalIcon(
                        key: const ValueKey('notif_test_10s_btn'),
                        onPressed: () => _schedule10sTest(s.isRu),
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 48),
                          tapTargetSize: MaterialTapTargetSize.padded,
                          backgroundColor: cs.primaryFixed,
                          foregroundColor: cs.onPrimaryFixed,
                          shape: const StadiumBorder(),
                        ),
                        icon: const ExcludeSemantics(
                          child: Icon(Icons.timer_10_rounded, size: 18),
                        ),
                        label: Text(
                          s.schedule10sTestBtn,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricTile({
    required String label,
    required String value,
    required ColorScheme cs,
    required TextTheme tt,
  }) {
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
        ),
        child: Column(
          children: [
            Text(
              value,
              style: tt.titleLarge?.copyWith(
                color: cs.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}

Future<void> showClassInfoSheet(
  BuildContext context,
  ScheduleEntry entry,
) async {
  final s = context.read<AppState>().s;
  final cs = Theme.of(context).colorScheme;
  final tt = Theme.of(context).textTheme;
  final rooms = entry.classrooms.map(TimetableService.cleanClassroomName).join(', ');
  final teachers = entry.teachers.join(', ');
  final groups = entry.classes.join(', ');

  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: _sheetShape,
    builder: (ctx) => SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(ctx).height * 0.85,
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                s.classDetailsTitle,
                style: tt.labelSmall?.copyWith(
                  color: cs.primary,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.7,
                ),
              ),
              const SizedBox(height: 4),
              Semantics(
                header: true,
                child: Text(
                  entry.subject,
                  style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(height: 12),
              ExpressivePill(
                icon: Icons.schedule_rounded,
                label:
                    '${entry.days.join(', ')} • ${entry.periodStart}–${entry.periodEnd}',
                maxLines: 2,
                backgroundColor: cs.primaryFixed,
                foregroundColor: cs.onPrimaryFixed,
                fontWeight: FontWeight.w700,
              ),
              if (teachers.isNotEmpty) ...[
                const SizedBox(height: 12),
                Semantics(
                  button: true,
                  hint: s.tapToCopyHint,
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    tileColor: cs.surfaceContainerLow,
                    leading: const ExcludeSemantics(
                      child: Icon(Icons.person_outline_rounded),
                    ),
                    trailing: ExcludeSemantics(
                      child: Icon(Icons.copy_rounded,
                          size: 18, color: cs.onSurfaceVariant),
                    ),
                    title: Text(s.professorLabel),
                    subtitle: Text(teachers),
                    onTap: () => _copyWithFeedback(
                        context, teachers, s.copiedToast(teachers)),
                  ),
                ),
              ],
              if (rooms.isNotEmpty) ...[
                const SizedBox(height: 8),
                Semantics(
                  button: true,
                  hint: s.tapToCopyHint,
                  child: ListTile(
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    tileColor: cs.surfaceContainerLow,
                    leading: const ExcludeSemantics(
                      child: Icon(Icons.meeting_room_outlined),
                    ),
                    trailing: ExcludeSemantics(
                      child: Icon(Icons.copy_rounded,
                          size: 18, color: cs.onSurfaceVariant),
                    ),
                    title: Text(s.classroomLabel),
                    subtitle: Text(rooms),
                    onTap: () =>
                        _copyWithFeedback(context, rooms, s.copiedToast(rooms)),
                  ),
                ),
              ],
              if (groups.isNotEmpty) ...[
                const SizedBox(height: 8),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: cs.surfaceContainerLow,
                  leading: const ExcludeSemantics(
                    child: Icon(Icons.groups_outlined),
                  ),
                  title: Text(s.groupsLabel),
                  subtitle: Text(groups),
                ),
              ],
              if (entry.note.trim().isNotEmpty) ...[
                const SizedBox(height: 8),
                ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: cs.surfaceContainerLow,
                  leading: const ExcludeSemantics(
                    child: Icon(Icons.sticky_note_2_outlined),
                  ),
                  title: Text(s.noteLabel),
                  subtitle: Text(entry.note.trim()),
                ),
              ],
            ],
          ),
        ),
      ),
    ),
  );
}

Future<void> showTranscriptInfoSheet(
  BuildContext context,
  InsCourseGrade course,
) async {
  final s = context.read<AppState>().s;
  final cs = Theme.of(context).colorScheme;
  final tt = Theme.of(context).textTheme;

  await showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    shape: _sheetShape,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.transcriptDetailsTitle,
                        style: tt.labelSmall?.copyWith(
                          color: cs.primary,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.7,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Semantics(
                        header: true,
                        child: Text(
                          course.title.isNotEmpty
                              ? course.title
                              : course.courseNumber,
                          style: tt.titleLarge
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                ExpressivePill(
                  label: course.grade,
                  backgroundColor: cs.primaryFixed,
                  foregroundColor: cs.onPrimaryFixed,
                  fontSize: 15,
                  fontWeight: FontWeight.w800,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                ),
              ],
            ),
            const SizedBox(height: 14),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (course.courseNumber.isNotEmpty)
                  ExpressivePill(
                    label: course.courseNumber,
                    backgroundColor: cs.surfaceContainerHigh,
                    foregroundColor: cs.onSurface,
                  ),
                if (course.credit.isNotEmpty)
                  ExpressivePill(
                    label:
                        '${formatCredits(course.credit)} ${s.creditsFullLabel}',
                    backgroundColor: cs.secondaryFixed,
                    foregroundColor: cs.onSecondaryFixed,
                  ),
                if (course.courseType.isNotEmpty)
                  ExpressivePill(
                    label: course.courseType,
                    backgroundColor: cs.surfaceContainerLow,
                    foregroundColor: cs.onSurfaceVariant,
                  ),
                if (course.semester.isNotEmpty)
                  ExpressivePill(
                    label: course.semester,
                    backgroundColor: cs.surfaceContainerLow,
                    foregroundColor: cs.onSurfaceVariant,
                  ),
              ],
            ),
            if (course.professor.isNotEmpty) ...[
              const SizedBox(height: 12),
              Semantics(
                button: true,
                hint: s.tapToCopyHint,
                child: ListTile(
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  tileColor: cs.surfaceContainerLow,
                  leading: const ExcludeSemantics(
                    child: Icon(Icons.person_outline_rounded),
                  ),
                  trailing: ExcludeSemantics(
                    child: Icon(Icons.copy_rounded,
                        size: 18, color: cs.onSurfaceVariant),
                  ),
                  title: Text(s.professorLabel),
                  subtitle: Text(course.professor),
                  onTap: () => _copyWithFeedback(
                    context,
                    course.professor,
                    s.copiedToast(course.professor),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    ),
  );
}

Future<void> showInsPasswordDialog(
  BuildContext context,
  AppState app,
) async {
  final saved = await showDialog<String>(
    context: context,
    builder: (_) => _InsPasswordDialog(
      initialPassword: app.credentials?.insPassword ?? '',
      strings: app.s,
    ),
  );
  if (saved != null) {
    await app.saveInsPassword(saved);
  }
}

class _InsPasswordDialog extends StatefulWidget {
  final String initialPassword;
  final S strings;

  const _InsPasswordDialog({
    required this.initialPassword,
    required this.strings,
  });

  @override
  State<_InsPasswordDialog> createState() => _InsPasswordDialogState();
}

class _InsPasswordDialogState extends State<_InsPasswordDialog> {
  late final TextEditingController _ctrl =
      TextEditingController(text: widget.initialPassword);
  bool _obscure = true;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.strings;
    return AlertDialog(
      title: Text(s.changeInsPassword),
      content: TextField(
        controller: _ctrl,
        obscureText: _obscure,
        autofocus: true,
        autofillHints: const [AutofillHints.password],
        textInputAction: TextInputAction.done,
        onSubmitted: (value) => Navigator.pop(context, value),
        decoration: InputDecoration(
          labelText: s.insPasswordOptional,
          helperText: s.insPasswordHintOverride,
          helperMaxLines: 2,
          suffixIcon: IconButton(
            tooltip: _obscure ? s.showPassword : s.hidePassword,
            icon: Icon(
              _obscure
                  ? Icons.visibility_outlined
                  : Icons.visibility_off_outlined,
            ),
            onPressed: () => setState(() => _obscure = !_obscure),
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(s.cancel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, _ctrl.text),
          child: Text(s.save),
        ),
      ],
    );
  }
}
