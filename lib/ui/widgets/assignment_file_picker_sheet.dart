import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/document_scanner_service.dart';
import '../../services/pin_lock_service.dart';
import '../../state/app_state.dart';
import 'app_haptics.dart';
import 'expressive_widgets.dart';

/// Opens a bottom sheet letting the user pick a file from locally saved scans
/// or drafts (local staged drafts and eClass private files).
Future<PlatformFile?> showScansAndDraftsPickerSheet(
  BuildContext context, {
  required Assignment assignment,
  DocumentScannerService? scannerService,
}) {
  final cs = Theme.of(context).colorScheme;
  return showModalBottomSheet<PlatformFile>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    backgroundColor: cs.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (_) => _ScansAndDraftsPickerSheet(
      assignment: assignment,
      scannerService: scannerService,
    ),
  );
}

/// Prompts the user to choose an attachment source (device storage, saved
/// scans/drafts, or scanning a new PDF) and returns the selected [PlatformFile].
Future<PlatformFile?> pickFileForAssignment(
  BuildContext context, {
  required Assignment assignment,
  DocumentScannerService? scannerService,
}) async {
  final app = context.read<AppState>();
  final s = app.s;
  final cs = Theme.of(context).colorScheme;
  final tt = Theme.of(context).textTheme;

  AppHaptics.selection();
  final source = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    backgroundColor: cs.surfaceContainerLow,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder: (sheetCtx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Text(
                s.attachSourceSheetTitle,
                style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
            const SizedBox(height: 12),
            ListTile(
              key: const ValueKey('attach_source_device'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              tileColor: cs.surfaceContainerHigh,
              leading: SquircleIcon(
                size: 40,
                radius: 12,
                iconSize: 20,
                icon: Icons.upload_file_rounded,
                backgroundColor: cs.primaryFixed,
                iconColor: cs.onPrimaryFixed,
              ),
              title: Text(
                s.attachSourceDeviceTitle,
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                s.attachSourceDeviceSub,
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              onTap: () => Navigator.of(sheetCtx).pop('device'),
            ),
            const SizedBox(height: 8),
            ListTile(
              key: const ValueKey('attach_source_scans_drafts'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              tileColor: cs.surfaceContainerHigh,
              leading: SquircleIcon(
                size: 40,
                radius: 12,
                iconSize: 20,
                icon: Icons.folder_copy_outlined,
                backgroundColor: cs.secondaryFixed,
                iconColor: cs.onSecondaryFixed,
              ),
              title: Text(
                s.attachFromScansOrDraftsBtn,
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                s.attachSourceScansDraftsSub,
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              onTap: () => Navigator.of(sheetCtx).pop('scans_drafts'),
            ),
            const SizedBox(height: 8),
            ListTile(
              key: const ValueKey('attach_source_scan'),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              tileColor: cs.surfaceContainerHigh,
              leading: SquircleIcon(
                size: 40,
                radius: 12,
                iconSize: 20,
                icon: Icons.document_scanner_rounded,
                backgroundColor: cs.tertiaryFixed,
                iconColor: cs.onTertiaryFixed,
              ),
              title: Text(
                s.docScannerScanBtn,
                style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w700),
              ),
              subtitle: Text(
                s.attachSourceScanNowSub,
                style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
              ),
              onTap: () => Navigator.of(sheetCtx).pop('scan'),
            ),
          ],
        ),
      ),
    ),
  );

  if (source == null || !context.mounted) return null;

  switch (source) {
    case 'device':
      final res = await PinLockService.runWithoutAutoLock(
        () => FilePicker.platform.pickFiles(),
      );
      if (res == null || res.files.single.path == null) return null;
      return res.files.single;
    case 'scans_drafts':
      return showScansAndDraftsPickerSheet(
        context,
        assignment: assignment,
        scannerService: scannerService,
      );
    case 'scan':
      final studentId =
          app.credentials?.studentId ?? app.insData?.studentInfo['id'];
      final stem = DocumentScannerService.buildAssignmentScanStem(
        courseName: assignment.courseName,
        assignmentName: assignment.name,
        studentId: studentId,
      );
      try {
        final doc =
            await (scannerService ?? DocumentScannerService.instance)
                .scanDocument(
          suggestedName: stem.isNotEmpty ? stem : assignment.name,
          appendTimestamp: stem.isEmpty,
        );
        if (doc == null) return null;
        return PlatformFile(
          name: doc.name,
          path: doc.path,
          size: doc.sizeBytes,
        );
      } on DocumentScannerException catch (e) {
        if (context.mounted) showQuickToast(context, e.message);
        return null;
      } catch (e) {
        if (context.mounted) showQuickToast(context, e.toString());
        return null;
      }
    default:
      return null;
  }
}

class _ScansAndDraftsPickerSheet extends StatefulWidget {
  final Assignment assignment;
  final DocumentScannerService? scannerService;

  const _ScansAndDraftsPickerSheet({
    required this.assignment,
    this.scannerService,
  });

  @override
  State<_ScansAndDraftsPickerSheet> createState() =>
      _ScansAndDraftsPickerSheetState();
}

class _ScansAndDraftsPickerSheetState
    extends State<_ScansAndDraftsPickerSheet> {
  late final DocumentScannerService _scannerService;
  String _filter = 'all'; // all | scans | drafts
  List<ScannedDocument> _scans = const [];
  bool _loadingScans = true;
  String? _downloadingPrivateId;

  @override
  void initState() {
    super.initState();
    _scannerService = widget.scannerService ?? DocumentScannerService.instance;
    _loadScans();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final app = context.read<AppState>();
      if (app.isLoggedIn &&
          app.eclassPrivateFiles.isEmpty &&
          !app.isSyncingPrivateFiles) {
        app.syncPrivateFiles(silent: true);
      }
    });
  }

  Future<void> _loadScans() async {
    try {
      final list = await _scannerService.listScans();
      if (mounted) {
        setState(() {
          _scans = list;
          _loadingScans = false;
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() => _loadingScans = false);
      }
    }
  }

  Future<void> _selectPrivateFile(AppState app, EclassPrivateFile file) async {
    if (_downloadingPrivateId != null) return;
    AppHaptics.selection();
    setState(() => _downloadingPrivateId = file.id);
    try {
      final localPath = await app.eclass.downloadPrivateFile(file);
      final size = await File(localPath).length();
      if (!mounted) return;
      Navigator.of(context).pop(
        PlatformFile(
          name: file.filename,
          path: localPath,
          size: size,
        ),
      );
    } catch (e) {
      if (mounted) {
        showQuickToast(context, e.toString());
        setState(() => _downloadingPrivateId = null);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final localDrafts = app.localDrafts
        .where((d) => d.filePath.isNotEmpty && File(d.filePath).existsSync())
        .toList()
      ..sort((a, b) {
        final aMatch = a.assignmentId == widget.assignment.id;
        final bMatch = b.assignmentId == widget.assignment.id;
        if (aMatch != bMatch) return aMatch ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    final privateFiles = app.eclassPrivateFiles;

    final wantScans = _filter == 'all' || _filter == 'scans';
    final wantDrafts = _filter == 'all' || _filter == 'drafts';
    final showScansSection = wantScans && _scans.isNotEmpty;
    final draftsCount = localDrafts.length + privateFiles.length;
    final showDraftsSection = wantDrafts && draftsCount > 0;
    final showEmpty = !_loadingScans && !showScansSection && !showDraftsSection;

    final maxHeight = MediaQuery.of(context).size.height * 0.72;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(maxHeight: maxHeight),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    s.attachPickerTitle,
                    style: tt.titleLarge?.copyWith(fontWeight: FontWeight.w800),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.assignment.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 12),
                  ExpressiveSegmentedControl<String>(
                    selected: _filter,
                    onChanged: (next) {
                      AppHaptics.selection();
                      setState(() => _filter = next);
                    },
                    segments: [
                      ExpressiveSegment(
                        value: 'all',
                        label: s.attachPickerTabAll,
                      ),
                      ExpressiveSegment(
                        value: 'scans',
                        label: s.attachPickerTabScans,
                      ),
                      ExpressiveSegment(
                        value: 'drafts',
                        label: s.attachPickerTabDrafts,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Flexible(
              child: ListView(
                shrinkWrap: true,
                padding: const EdgeInsets.fromLTRB(16, 4, 16, 20),
                children: [
                  if (_loadingScans && wantScans)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                  if (showScansSection) ...[
                    _sectionHeader(
                      '${s.docScannerRecentHeader} (${_scans.length})',
                      cs,
                      tt,
                    ),
                    const SizedBox(height: 8),
                    for (final doc in _scans)
                      _buildScanTile(context, app, doc, cs, tt, s),
                  ],
                  if (showScansSection && showDraftsSection)
                    const SizedBox(height: 12),
                  if (showDraftsSection) ...[
                    _sectionHeader(
                      '${s.attachPickerDraftsSection} ($draftsCount)',
                      cs,
                      tt,
                    ),
                    const SizedBox(height: 8),
                    for (final d in localDrafts)
                      _buildLocalDraftTile(context, d, cs, tt, s),
                    for (final f in privateFiles)
                      _buildPrivateFileTile(context, app, f, cs, tt, s),
                  ],
                  if (showEmpty)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 28,
                      ),
                      child: Column(
                        children: [
                          SquircleIcon(
                            size: 52,
                            radius: 16,
                            iconSize: 26,
                            icon: Icons.folder_open_rounded,
                            backgroundColor: cs.surfaceContainerHighest,
                            iconColor: cs.onSurfaceVariant,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            switch (_filter) {
                              'scans' => s.attachPickerEmptyScans,
                              'drafts' => s.attachPickerEmptyDrafts,
                              _ => s.attachPickerEmptyTitle,
                            },
                            textAlign: TextAlign.center,
                            style: tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          if (_filter == 'all') ...[
                            const SizedBox(height: 4),
                            Text(
                              s.attachPickerEmptySub,
                              textAlign: TextAlign.center,
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _sectionHeader(String title, ColorScheme cs, TextTheme tt) {
    return Padding(
      padding: const EdgeInsets.only(left: 4),
      child: Text(
        title,
        style: tt.labelSmall?.copyWith(
          color: cs.onSurfaceVariant,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.7,
        ),
      ),
    );
  }

  Widget _buildScanTile(
    BuildContext context,
    AppState app,
    ScannedDocument doc,
    ColorScheme cs,
    TextTheme tt,
    S s,
  ) {
    final thumbPath = doc.previewImagePath;
    final hasThumb = thumbPath != null && File(thumbPath).existsSync();
    final disabled = _downloadingPrivateId != null;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        key: ValueKey('picker_scan_${doc.name}'),
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: disabled
              ? null
              : () {
                  AppHaptics.selection();
                  final studentId = app.credentials?.studentId ??
                      app.insData?.studentInfo['id'];
                  final fileName =
                      DocumentScannerService.buildAssignmentScanFileName(
                    courseName: widget.assignment.courseName,
                    assignmentName: widget.assignment.name,
                    studentId: studentId,
                    fallback: doc.name,
                  );
                  Navigator.of(context).pop(
                    PlatformFile(
                      name: fileName,
                      path: doc.path,
                      size: doc.sizeBytes,
                    ),
                  );
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                if (hasThumb)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.file(
                      File(thumbPath),
                      width: 40,
                      height: 50,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _pdfLeadingIcon(cs),
                    ),
                  )
                else
                  _pdfLeadingIcon(cs),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        doc.displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'PDF • ${formatFileSize(doc.sizeBytes)} • ${formatRelativeTime(doc.modifiedAt.millisecondsSinceEpoch, s)}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: cs.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pdfLeadingIcon(ColorScheme cs) {
    return SquircleIcon(
      size: 40,
      radius: 12,
      iconSize: 20,
      icon: Icons.picture_as_pdf_rounded,
      backgroundColor: cs.errorContainer,
      iconColor: cs.onErrorContainer,
    );
  }

  Widget _buildLocalDraftTile(
    BuildContext context,
    LocalDraft d,
    ColorScheme cs,
    TextTheme tt,
    S s,
  ) {
    final isCurrentAssignment = d.assignmentId == widget.assignment.id;
    final disabled = _downloadingPrivateId != null;
    final subtitleParts = <String>[
      if (!isCurrentAssignment && d.assignmentName.isNotEmpty) d.assignmentName,
      if (d.fileSize > 0) formatFileSize(d.fileSize),
      s.draftsOnDeviceBadge,
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        key: ValueKey('picker_local_draft_${d.id ?? d.filePath}'),
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: disabled
              ? null
              : () {
                  AppHaptics.selection();
                  final size = d.fileSize > 0
                      ? d.fileSize
                      : File(d.filePath).lengthSync();
                  Navigator.of(context).pop(
                    PlatformFile(
                      name: d.fileName,
                      path: d.filePath,
                      size: size,
                    ),
                  );
                },
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                SquircleIcon(
                  size: 40,
                  radius: 12,
                  iconSize: 20,
                  icon: iconForFileName(d.fileName),
                  backgroundColor: cs.tertiaryFixed,
                  iconColor: cs.onTertiaryFixed,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Flexible(
                            child: Text(
                              d.fileName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: tt.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (isCurrentAssignment) ...[
                            const SizedBox(width: 6),
                            ExpressivePill(
                              label: s.attachPickerThisAssignmentBadge,
                              backgroundColor: cs.primaryFixed,
                              foregroundColor: cs.onPrimaryFixed,
                              fontWeight: FontWeight.w700,
                              fontSize: 10,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitleParts.join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 20,
                  color: cs.onSurfaceVariant,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildPrivateFileTile(
    BuildContext context,
    AppState app,
    EclassPrivateFile file,
    ColorScheme cs,
    TextTheme tt,
    S s,
  ) {
    final busy = _downloadingPrivateId == file.id;
    final disabled = _downloadingPrivateId != null;
    final folderClean =
        file.filepath.replaceAll(RegExp(r'^/+|/+$'), '').trim();
    final folderLabel =
        folderClean.isEmpty ? s.draftsRootFolderLabel : folderClean;
    final sizeLabel = file.sizeText.isNotEmpty
        ? file.sizeText
        : (file.size > 0 ? formatFileSize(file.size) : '');
    final subtitleParts = <String>[
      folderLabel,
      if (sizeLabel.isNotEmpty) sizeLabel,
      'eClass',
    ];

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        key: ValueKey('picker_private_file_${file.id}'),
        color: cs.surfaceContainerHigh,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: disabled ? null : () => _selectPrivateFile(app, file),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            child: Row(
              children: [
                SquircleIcon(
                  size: 40,
                  radius: 12,
                  iconSize: 20,
                  icon: iconForFileName(file.filename),
                  backgroundColor: cs.primaryFixed,
                  iconColor: cs.onPrimaryFixed,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        file.filename,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitleParts.join(' • '),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 6),
                busy
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: cs.primary,
                        ),
                      )
                    : Icon(
                        Icons.chevron_right_rounded,
                        size: 20,
                        color: cs.onSurfaceVariant,
                      ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
