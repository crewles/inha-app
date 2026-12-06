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
  AppReleaseInfo release, {
  UpdateService? updateService,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: _sheetShape,
    builder: (ctx) => _UpdateAvailableSheetBody(
      release: release,
      updateService: updateService,
    ),
  );
}

class _UpdateAvailableSheetBody extends StatefulWidget {
  final AppReleaseInfo release;
  final UpdateService? updateService;
  const _UpdateAvailableSheetBody({
    required this.release,
    this.updateService,
  });

  @override
  State<_UpdateAvailableSheetBody> createState() =>
      _UpdateAvailableSheetBodyState();
}

class _UpdateAvailableSheetBodyState extends State<_UpdateAvailableSheetBody>
    with WidgetsBindingObserver {
  late final UpdateService _updater = widget.updateService ?? UpdateService();
  bool _downloading = false;
  bool _installing = false;
  double _progress = 0;
  String? _error;
  String? _hint;
  String? _pendingApkPath;
  bool _waitingForPermission = false;
  CancelToken? _cancelToken;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _cancelToken?.cancel('sheet_disposed');
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed &&
        _waitingForPermission &&
        _pendingApkPath != null) {
      _resumeInstallAfterPermission();
    }
  }

  Future<void> _resumeInstallAfterPermission() async {
    if (_installing) return;
    final path = _pendingApkPath;
    if (path == null) return;
    final allowed = await UpdateService.canRequestPackageInstalls();
    if (!mounted || !allowed || _installing) return;
    if (!await File(path).exists()) {
      setState(() {
        _waitingForPermission = false;
        _pendingApkPath = null;
        _hint = null;
      });
      return;
    }
    setState(() {
      _waitingForPermission = false;
      _hint = null;
    });
    await _launchInstaller(path);
  }

  Future<void> _launchInstaller(String path) async {
    final s = context.read<AppState>().s;
    setState(() {
      _installing = true;
      _error = null;
    });
    final res = await UpdateService.installApk(path);
    if (!mounted) return;
    setState(() {
      _installing = false;
    });
    switch (res) {
      case ApkInstallResult.started:
        Navigator.pop(context);
        break;
      case ApkInstallResult.permissionRequired:
        setState(() {
          _pendingApkPath = path;
          _waitingForPermission = true;
          _hint = s.installPermissionPrompt;
        });
        showQuickToast(context, s.installPermissionPrompt);
        break;
      case ApkInstallResult.failed:
        setState(() {
          _error = s.installFailedFallback;
        });
        break;
    }
  }

  void _cancelDownload() {
    AppHaptics.selection();
    _cancelToken?.cancel('user_cancelled');
    if (mounted) {
      setState(() {
        _downloading = false;
        _progress = 0;
      });
    }
  }

  Future<void> _downloadAndInstall() async {
    final s = context.read<AppState>().s;
    AppHaptics.medium();

    if (kIsWeb || !Platform.isAndroid || widget.release.apkUrl == null) {
      final url = widget.release.apkUrl ?? widget.release.htmlUrl;
      try {
        await launchUrl(
          Uri.parse(url),
          mode: LaunchMode.externalApplication,
        );
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) setState(() => _error = e.toString());
      }
      return;
    }

    if (_pendingApkPath != null && await File(_pendingApkPath!).exists()) {
      await _launchInstaller(_pendingApkPath!);
      return;
    }

    final token = CancelToken();
    setState(() {
      _cancelToken = token;
      _downloading = true;
      _progress = 0;
      _error = null;
      _hint = null;
    });

    try {
      final path = await _updater.downloadApk(
        widget.release,
        cancelToken: token,
        onProgress: (received, total) {
          final effectiveTotal = total > 0 ? total : widget.release.apkSize;
          if (mounted && effectiveTotal > 0) {
            setState(
              () => _progress = (received / effectiveTotal).clamp(0.0, 1.0),
            );
          }
        },
      );
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _pendingApkPath = path;
      });
      await _launchInstaller(path);
    } on DioException catch (e) {
      if (CancelToken.isCancel(e)) return;
      if (mounted) {
        setState(() {
          _downloading = false;
          _error = s.installFailedFallback;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _downloading = false;
          _error = e.toString();
        });
      }
    } finally {
      if (identical(_cancelToken, token)) {
        _cancelToken = null;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = context.watch<AppState>().s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final rel = widget.release;
    final pct = (_progress * 100).round();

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
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    s.downloadingUpdatePct(pct),
                    style: tt.labelMedium?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        '$pct%',
                        style: tt.labelSmall?.copyWith(color: cs.onSurfaceVariant),
                      ),
                      const SizedBox(width: 8),
                      TextButton(
                        onPressed: _cancelDownload,
                        style: TextButton.styleFrom(
                          minimumSize: const Size(48, 36),
                          padding: const EdgeInsets.symmetric(horizontal: 10),
                          tapTargetSize: MaterialTapTargetSize.padded,
                        ),
                        child: Text(s.cancel),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: _progress > 0 ? _progress : null,
                  minHeight: 8,
                  backgroundColor: cs.surfaceContainerHighest,
                  color: cs.primary,
                ),
              ),
            ] else if (_installing) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: cs.primary,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      s.installingUpdateLabel,
                      style: tt.labelMedium?.copyWith(
                        color: cs.primary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (_hint != null) ...[
              const SizedBox(height: 10),
              Text(
                _hint!,
                style: tt.bodySmall?.copyWith(color: cs.primary),
              ),
            ],
            if (_error != null) ...[
              const SizedBox(height: 10),
              Text(
                _error!,
                style: tt.bodySmall?.copyWith(color: cs.error),
              ),
            ],
            const SizedBox(height: 18),
            if (rel.apkUrl != null) ...[
              ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: FilledButton.icon(
                  onPressed: (_downloading || _installing)
                      ? null
                      : _downloadAndInstall,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size(48, 48),
                    tapTargetSize: MaterialTapTargetSize.padded,
                    backgroundColor: cs.primary,
                    foregroundColor: cs.onPrimary,
                    shape: const StadiumBorder(),
                  ),
                  icon: const ExcludeSemantics(
                    child: Icon(Icons.download_rounded, size: 20),
                  ),
                  label: Text(
                    s.downloadAndInstallBtn,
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
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: FilledButton.tonalIcon(
                onPressed: () {
                  AppHaptics.selection();
                  final fallbackUrl =
                      _error != null ? (rel.apkUrl ?? rel.htmlUrl) : rel.htmlUrl;
                  launchUrl(
                    Uri.parse(fallbackUrl),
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
                  _error != null ? s.fallbackBrowserBtn : s.openOnGithubBtn,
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
    extends State<_NotificationDiagnosticsSheetBody> {
  bool? _granted;
  List<PendingNotificationRequest> _pending = const [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  Future<void> _reload() async {
    try {
      final ok = await NotificationService.instance.areNotificationsEnabled();
      final pending =
          await NotificationService.instance.getPendingNotifications();
      if (mounted) {
        setState(() {
          _granted = ok;
          _pending = pending;
          _loading = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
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
                              await NotificationService.instance
                                  .requestPermission();
                              await _reload();
                            }
                          : null,
                    ),
                ],
              ),
              const SizedBox(height: 14),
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
