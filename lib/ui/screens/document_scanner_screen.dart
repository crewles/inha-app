import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:google_mlkit_document_scanner/google_mlkit_document_scanner.dart';
import 'package:open_filex/open_filex.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/document_scanner_service.dart';
import '../../state/app_state.dart';
import '../widgets/app_haptics.dart';
import '../widgets/expressive_widgets.dart';
import 'assignment_detail_screen.dart';

class DocumentScannerScreen extends StatefulWidget {
  final DocumentScannerService? scannerService;
  final bool pickMode;
  final String? suggestedName;

  const DocumentScannerScreen({
    super.key,
    this.scannerService,
    this.pickMode = false,
    this.suggestedName,
  });

  @override
  State<DocumentScannerScreen> createState() => _DocumentScannerScreenState();
}

class _DocumentScannerScreenState extends State<DocumentScannerScreen> {
  late final DocumentScannerService _service;
  List<ScannedDocument> _scans = const [];
  bool _loading = true;
  bool _scanning = false;
  ScannerMode _mode = ScannerMode.full;

  @override
  void initState() {
    super.initState();
    _service = widget.scannerService ?? DocumentScannerService.instance;
    _loadScans();
  }

  Future<void> _loadScans() async {
    try {
      final list = await _service.listScans();
      if (mounted) {
        setState(() {
          _scans = list;
          _loading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loading = false);
        showQuickToast(context, e.toString());
      }
    }
  }

  Future<void> _startScan() async {
    if (_scanning) return;
    final s = context.read<AppState>().s;
    AppHaptics.medium();
    setState(() => _scanning = true);
    try {
      final doc = await _service.scanDocument(
        mode: _mode,
        allowGalleryImport: true,
        suggestedName: widget.suggestedName,
      );
      if (!mounted) return;
      if (doc == null) return; // User cancelled

      AppHaptics.heavy();
      await _loadScans();
      if (!mounted) return;

      if (widget.pickMode) {
        Navigator.of(context).pop(doc);
        return;
      }

      final pages = doc.pageCount;
      showQuickToast(
        context,
        pages != null && pages > 0
            ? s.docScannerSavedPagesToast(pages)
            : s.docScannerSavedToast,
      );
      await _showPostScanSheet(doc, s);
    } on DocumentScannerException catch (e) {
      if (mounted) {
        showQuickToast(context, e.message);
      }
    } catch (e) {
      if (mounted) {
        showQuickToast(context, e.toString());
      }
    } finally {
      if (mounted) setState(() => _scanning = false);
    }
  }

  Future<void> _openDocument(ScannedDocument doc) async {
    AppHaptics.selection();
    if (widget.pickMode) {
      Navigator.of(context).pop(doc);
      return;
    }
    try {
      await OpenFilex.open(doc.path);
    } catch (e) {
      if (mounted) showQuickToast(context, e.toString());
    }
  }

  Future<void> _renameDocument(ScannedDocument doc, S s) async {
    final newName = await showDialog<String>(
      context: context,
      builder: (_) => _RenameScanDialog(
        initialName: doc.displayName,
        s: s,
      ),
    );

    if (newName == null || newName.trim().isEmpty || !mounted) return;
    try {
      await _service.renameScan(doc, newName);
      await _loadScans();
      if (mounted) {
        AppHaptics.light();
        showQuickToast(context, s.docScannerRenamedToast);
      }
    } catch (e) {
      if (mounted) showQuickToast(context, e.toString());
    }
  }

  Future<void> _deleteDocument(ScannedDocument doc, S s) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) {
        return AlertDialog(
          title: Text(s.docScannerDeleteTitle),
          content: Text('${doc.name}\n\n${s.docScannerDeleteSub}'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogCtx).pop(false),
              child: Text(s.docScannerCancelBtn),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(dialogCtx).colorScheme.error,
                foregroundColor: Theme.of(dialogCtx).colorScheme.onError,
              ),
              onPressed: () => Navigator.of(dialogCtx).pop(true),
              child: Text(s.docScannerDeleteBtn),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;
    try {
      await _service.deleteScan(doc);
      await _loadScans();
      if (mounted) {
        AppHaptics.medium();
        showQuickToast(context, s.docScannerDeletedToast);
      }
    } catch (e) {
      if (mounted) showQuickToast(context, e.toString());
    }
  }

  Future<void> _showPostScanSheet(ScannedDocument doc, S s) async {
    if (!mounted) return;
    final cs = Theme.of(context).colorScheme;

    final result = await showModalBottomSheet<({String action, String name})>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: cs.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (_) => _PostScanSheet(doc: doc, s: s),
    );

    if (!mounted || result == null) return;

    final enteredName = result.name.trim();
    final userRenamed =
        enteredName.isNotEmpty && enteredName != doc.displayName;
    var finalDoc = doc;
    if (userRenamed) {
      try {
        finalDoc = await _service.renameScan(doc, enteredName);
        await _loadScans();
      } catch (e) {
        if (mounted) showQuickToast(context, e.toString());
      }
    }

    if (!mounted || result.action == 'keep') return;
    if (result.action == 'attach') {
      await _pickAssignmentAndAct(
        finalDoc,
        asDraft: false,
        userCustomizedName: userRenamed,
      );
    } else if (result.action == 'draft') {
      await _pickAssignmentAndAct(
        finalDoc,
        asDraft: true,
        userCustomizedName: userRenamed,
      );
    }
  }

  Future<void> _pickAssignmentAndAct(
    ScannedDocument doc, {
    required bool asDraft,
    bool userCustomizedName = false,
  }) async {
    final app = context.read<AppState>();
    final s = app.s;

    if (app.activeAssignments.isEmpty) {
      try {
        await app.syncAllAssignments();
      } catch (_) {}
      if (!mounted) return;
    }

    final uploadable = app.activeAssignments
        .where((a) => a.assignId != null && !a.isGradedOnly)
        .toList()
      ..sort((a, b) {
        if (a.isSubmitted != b.isSubmitted) {
          return a.isSubmitted ? 1 : -1;
        }
        if (a.dueTimestamp > 0 && b.dueTimestamp > 0) {
          return a.dueTimestamp.compareTo(b.dueTimestamp);
        }
        return b.dueTimestamp.compareTo(a.dueTimestamp);
      });

    if (uploadable.isEmpty) {
      showQuickToast(context, s.docScannerNoUploadableAssignments);
      return;
    }

    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final chosen = await showModalBottomSheet<Assignment>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: cs.surfaceContainerLow,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (sheetCtx) {
        final maxHeight = MediaQuery.of(sheetCtx).size.height * 0.65;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxHeight),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.docScannerPickAssignmentTitle,
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        asDraft
                            ? s.docScannerSaveAsDraftSub
                            : s.docScannerAttachToAssignmentSub,
                        style: tt.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                    itemCount: uploadable.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, idx) {
                      final a = uploadable[idx];
                      return Material(
                        color: cs.surfaceContainerHigh,
                        borderRadius: BorderRadius.circular(18),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () {
                            AppHaptics.selection();
                            Navigator.of(sheetCtx).pop(a);
                          },
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 12,
                            ),
                            child: Row(
                              children: [
                                SquircleIcon(
                                  size: 40,
                                  radius: 13,
                                  iconSize: 20,
                                  icon: a.isSubmitted
                                      ? Icons.task_alt_rounded
                                      : Icons.assignment_outlined,
                                  backgroundColor: a.isSubmitted
                                      ? cs.secondaryFixed
                                      : cs.primaryFixed,
                                  iconColor: a.isSubmitted
                                      ? cs.onSecondaryFixed
                                      : cs.onPrimaryFixed,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        a.name,
                                        maxLines: 2,
                                        overflow: TextOverflow.ellipsis,
                                        style: tt.titleSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                      if (a.courseName.isNotEmpty ||
                                          a.due.isNotEmpty) ...[
                                        const SizedBox(height: 2),
                                        Text(
                                          [
                                            if (a.courseName.isNotEmpty)
                                              a.courseName,
                                            if (a.due.isNotEmpty) a.due,
                                          ].join(' • '),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: tt.bodySmall?.copyWith(
                                            color: cs.onSurfaceVariant,
                                          ),
                                        ),
                                      ],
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
                      );
                    },
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (chosen == null || !mounted) return;

    final studentId =
        app.credentials?.studentId ?? app.insData?.studentInfo['id'];
    final formattedStem = DocumentScannerService.buildAssignmentScanStem(
      courseName: chosen.courseName,
      assignmentName: chosen.name,
      studentId: studentId,
    );

    var targetDoc = doc;
    var fileName = doc.name;
    if (!userCustomizedName && formattedStem.isNotEmpty) {
      if (DocumentScannerService.isDefaultScanName(doc.name)) {
        try {
          targetDoc = await _service.renameScan(doc, formattedStem);
          await _loadScans();
          fileName = targetDoc.name;
        } catch (_) {
          fileName = '$formattedStem.pdf';
        }
      } else {
        fileName = '$formattedStem.pdf';
      }
    }

    if (!mounted) return;

    if (asDraft) {
      try {
        await app.stageLocalDraft(
          assignment: chosen,
          sourcePath: targetDoc.path,
          fileName: fileName,
        );
        if (mounted) {
          AppHaptics.heavy();
          showQuickToast(context, s.docScannerDraftSavedToast);
        }
      } catch (e) {
        if (mounted) showQuickToast(context, e.toString());
      }
      return;
    }

    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => AssignmentDetailScreen(
          assignment: chosen,
          scannerService: widget.scannerService,
          initialPickedFile: PlatformFile(
            name: fileName,
            path: targetDoc.path,
            size: targetDoc.sizeBytes,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    return Scaffold(
      appBar: ExpressiveAppBar(
        title: s.docScannerTitle,
        overline: s.portalHeader,
        showBack: true,
      ),
      floatingActionButton: FloatingActionButton.extended(
        key: const ValueKey('doc_scanner_fab'),
        onPressed: _scanning ? null : _startScan,
        icon: _scanning
            ? SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: cs.onPrimaryContainer,
                ),
              )
            : const Icon(Icons.document_scanner_rounded),
        label: Text(
          _scanning ? s.docScannerScanning : s.docScannerScanBtn,
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: RefreshIndicator(
        onRefresh: _loadScans,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
          children: [
            // Mode selector card
            ExpressiveCard(
              borderRadius: 22,
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.tune_rounded,
                        size: 18,
                        color: cs.primary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        s.docScannerModeLabel,
                        style: tt.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  ExpressiveSegmentedControl<ScannerMode>(
                    selected: _mode,
                    onChanged: (next) {
                      AppHaptics.selection();
                      setState(() => _mode = next);
                    },
                    segments: [
                      ExpressiveSegment(
                        value: ScannerMode.full,
                        label: s.docScannerModeFull,
                      ),
                      ExpressiveSegment(
                        value: ScannerMode.filter,
                        label: s.docScannerModeFilter,
                      ),
                      ExpressiveSegment(
                        value: ScannerMode.base,
                        label: s.docScannerModeBase,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            if (_loading)
              const Padding(
                padding: EdgeInsets.symmetric(vertical: 48),
                child: Center(child: CircularProgressIndicator()),
              )
            else if (_scans.isEmpty)
              ExpressiveCard(
                key: const ValueKey('doc_scanner_empty_card'),
                borderRadius: 24,
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    SquircleIcon(
                      size: 56,
                      radius: 18,
                      iconSize: 28,
                      icon: Icons.document_scanner_outlined,
                      backgroundColor: cs.primaryFixed,
                      iconColor: cs.onPrimaryFixed,
                    ),
                    const SizedBox(height: 14),
                    Text(
                      s.docScannerEmptyTitle,
                      textAlign: TextAlign.center,
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      s.docScannerEmptySub,
                      textAlign: TextAlign.center,
                      style: tt.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        height: 1.4,
                      ),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      key: const ValueKey('doc_scanner_empty_scan_btn'),
                      onPressed: _scanning ? null : _startScan,
                      style: FilledButton.styleFrom(
                        shape: const StadiumBorder(),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 20,
                          vertical: 12,
                        ),
                      ),
                      icon: const Icon(Icons.document_scanner_rounded, size: 18),
                      label: Text(
                        s.docScannerScanBtn,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              )
            else ...[
              Padding(
                padding: const EdgeInsets.only(left: 4, bottom: 8),
                child: Text(
                  '${s.docScannerRecentHeader} (${_scans.length})',
                  style: tt.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.7,
                  ),
                ),
              ),
              for (final doc in _scans) _buildScanCard(doc, cs, tt, s),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildScanCard(
    ScannedDocument doc,
    ColorScheme cs,
    TextTheme tt,
    S s,
  ) {
    final thumbPath = doc.previewImagePath;
    final hasThumb = thumbPath != null && File(thumbPath).existsSync();

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: ExpressiveCard(
        borderRadius: 20,
        padding: EdgeInsets.zero,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () => _openDocument(doc),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                if (hasThumb)
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(
                      File(thumbPath),
                      width: 48,
                      height: 62,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _pdfFallbackIcon(cs),
                    ),
                  )
                else
                  _pdfFallbackIcon(cs),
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
                      const SizedBox(height: 4),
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
                const SizedBox(width: 4),
                if (widget.pickMode)
                  FilledButton.tonal(
                    onPressed: () => _openDocument(doc),
                    style: FilledButton.styleFrom(
                      shape: const StadiumBorder(),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 6,
                      ),
                      minimumSize: const Size(0, 34),
                    ),
                    child: Text(
                      s.docScannerUseBtn,
                      style: tt.labelMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  )
                else
                  PopupMenuButton<String>(
                    icon: Icon(
                      Icons.more_vert_rounded,
                      color: cs.onSurfaceVariant,
                    ),
                    onSelected: (action) {
                      switch (action) {
                        case 'open':
                          _openDocument(doc);
                        case 'attach':
                          _pickAssignmentAndAct(doc, asDraft: false);
                        case 'draft':
                          _pickAssignmentAndAct(doc, asDraft: true);
                        case 'rename':
                          _renameDocument(doc, s);
                        case 'delete':
                          _deleteDocument(doc, s);
                      }
                    },
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: 'open',
                        child: Row(
                          children: [
                            const Icon(Icons.open_in_new_rounded, size: 18),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                s.docScannerOpenBtn,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'attach',
                        child: Row(
                          children: [
                            const Icon(Icons.attach_file_rounded, size: 18),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                s.docScannerAttachToAssignment,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'draft',
                        child: Row(
                          children: [
                            const Icon(Icons.drafts_outlined, size: 18),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                s.docScannerSaveAsDraft,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'rename',
                        child: Row(
                          children: [
                            const Icon(Icons.edit_outlined, size: 18),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                s.docScannerRenameTitle,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                          ],
                        ),
                      ),
                      PopupMenuItem(
                        value: 'delete',
                        child: Row(
                          children: [
                            Icon(
                              Icons.delete_outline_rounded,
                              size: 18,
                              color: cs.error,
                            ),
                            const SizedBox(width: 10),
                            Flexible(
                              child: Text(
                                s.docScannerDeleteBtn,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(color: cs.error),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _pdfFallbackIcon(ColorScheme cs) {
    return SquircleIcon(
      size: 48,
      radius: 14,
      iconSize: 24,
      icon: Icons.picture_as_pdf_rounded,
      backgroundColor: cs.errorContainer,
      iconColor: cs.onErrorContainer,
    );
  }
}

class _PostScanSheet extends StatefulWidget {
  final ScannedDocument doc;
  final S s;

  const _PostScanSheet({
    required this.doc,
    required this.s,
  });

  @override
  State<_PostScanSheet> createState() => _PostScanSheetState();
}

class _PostScanSheetState extends State<_PostScanSheet> {
  late final TextEditingController _nameController;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.doc.displayName);
  }

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  void _finish(String action) {
    Navigator.of(context).pop((action: action, name: _nameController.text));
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final s = widget.s;
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 4, 20, 20 + bottomInset),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.docScannerPostScanTitle,
              style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w800),
            ),
            const SizedBox(height: 4),
            Text(
              'PDF • ${formatFileSize(widget.doc.sizeBytes)}',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            TextField(
              key: const ValueKey('post_scan_name_field'),
              controller: _nameController,
              textInputAction: TextInputAction.done,
              decoration: InputDecoration(
                labelText: s.docScannerRenameTitle,
                hintText: s.docScannerRenameHint,
                suffixText: '.pdf',
                prefixIcon: const Icon(Icons.edit_outlined, size: 20),
                filled: true,
                fillColor: cs.surfaceContainerHigh,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const ValueKey('post_scan_attach_btn'),
              onPressed: () {
                AppHaptics.selection();
                _finish('attach');
              },
              style: FilledButton.styleFrom(
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.attach_file_rounded, size: 19),
              label: Text(
                s.docScannerAttachToAssignment,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              key: const ValueKey('post_scan_keep_btn'),
              onPressed: () {
                AppHaptics.selection();
                _finish('keep');
              },
              style: FilledButton.styleFrom(
                shape: const StadiumBorder(),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              icon: const Icon(Icons.folder_outlined, size: 19),
              label: Text(
                s.docScannerKeepInScans,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 6),
            TextButton.icon(
              key: const ValueKey('post_scan_draft_btn'),
              onPressed: () {
                AppHaptics.light();
                _finish('draft');
              },
              icon: const Icon(Icons.drafts_outlined, size: 18),
              label: Text(s.docScannerSaveAsDraft),
            ),
          ],
        ),
      ),
    );
  }
}

class _RenameScanDialog extends StatefulWidget {
  final String initialName;
  final S s;

  const _RenameScanDialog({
    required this.initialName,
    required this.s,
  });

  @override
  State<_RenameScanDialog> createState() => _RenameScanDialogState();
}

class _RenameScanDialogState extends State<_RenameScanDialog> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final s = widget.s;
    return AlertDialog(
      title: Text(s.docScannerRenameTitle),
      content: TextField(
        controller: _controller,
        autofocus: true,
        textInputAction: TextInputAction.done,
        decoration: InputDecoration(
          hintText: s.docScannerRenameHint,
          suffixText: '.pdf',
        ),
        onSubmitted: (v) => Navigator.of(context).pop(v),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(s.docScannerCancelBtn),
        ),
        FilledButton(
          onPressed: () => Navigator.of(context).pop(_controller.text),
          child: Text(s.docScannerRenameBtn),
        ),
      ],
    );
  }
}
