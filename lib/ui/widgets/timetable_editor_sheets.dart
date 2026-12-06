import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/strings.dart';
import '../../models/models.dart';
import '../../services/timetable_service.dart';
import '../../state/app_state.dart';
import 'app_haptics.dart';
import 'expressive_widgets.dart';

const _editorSheetShape = RoundedRectangleBorder(
  borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
);

Future<void> showAddTimetableChoiceSheet(
  BuildContext context,
  AppState app, {
  required String initialDayCode,
}) async {
  final s = app.s;
  final cs = Theme.of(context).colorScheme;
  final tt = Theme.of(context).textTheme;

  final choice = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    shape: _editorSheetShape,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                s.addClassSheetTitle,
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 14),
            ExpressiveCard(
              key: const ValueKey('add_choice_edupage'),
              borderRadius: 20,
              color: cs.surfaceContainerLow,
              padding: const EdgeInsets.all(14),
              onTap: () {
                AppHaptics.light();
                Navigator.pop(ctx, 'edupage');
              },
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: SquircleIcon(
                      size: 44,
                      radius: 14,
                      iconSize: 22,
                      icon: Icons.school_outlined,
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
                          s.addFromEduPageTitle,
                          style: tt.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.addFromEduPageSub,
                          style: tt.bodySmall
                              ?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  ExcludeSemantics(
                    child: Icon(Icons.chevron_right_rounded,
                        color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            ExpressiveCard(
              key: const ValueKey('add_choice_custom'),
              borderRadius: 20,
              color: cs.surfaceContainerLow,
              padding: const EdgeInsets.all(14),
              onTap: () {
                AppHaptics.light();
                Navigator.pop(ctx, 'custom');
              },
              child: Row(
                children: [
                  ExcludeSemantics(
                    child: SquircleIcon(
                      size: 44,
                      radius: 14,
                      iconSize: 22,
                      icon: Icons.edit_calendar_rounded,
                      backgroundColor: cs.secondaryFixed,
                      iconColor: cs.onSecondaryFixed,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.addCustomClassTitle,
                          style: tt.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          s.addCustomClassSub,
                          style: tt.bodySmall
                              ?.copyWith(color: cs.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                  ExcludeSemantics(
                    child: Icon(Icons.chevron_right_rounded,
                        color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    ),
  );

  if (!context.mounted || choice == null) return;
  if (choice == 'edupage') {
    await showEduPageClassPickerSheet(context, app);
  } else if (choice == 'custom') {
    await showTimetableEntryEditorSheet(
      context,
      app,
      initialDayCode: initialDayCode,
    );
  }
}

Future<void> showTimetableEntryActionsSheet(
  BuildContext context,
  AppState app,
  ScheduleEntry entry,
) async {
  final s = app.s;
  final cs = Theme.of(context).colorScheme;
  final tt = Theme.of(context).textTheme;
  final isRemovable = app.isRemovableTimetableEntry(entry);
  final canRevert = entry.source == ScheduleEntrySource.edited;

  final action = await showModalBottomSheet<String>(
    context: context,
    showDragHandle: true,
    shape: _editorSheetShape,
    builder: (ctx) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Semantics(
              header: true,
              child: Text(
                entry.subject,
                style: tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              '${entry.days.join(', ')} • ${entry.periodStart}–${entry.periodEnd}',
              style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            ListTile(
              key: const ValueKey('entry_action_edit'),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              tileColor: cs.surfaceContainerLow,
              leading: const ExcludeSemantics(child: Icon(Icons.edit_outlined)),
              title: Text(s.editClassAction),
              onTap: () => Navigator.pop(ctx, 'edit'),
            ),
            if (canRevert) ...[
              const SizedBox(height: 8),
              ListTile(
                key: const ValueKey('entry_action_revert'),
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14)),
                tileColor: cs.surfaceContainerLow,
                leading:
                    const ExcludeSemantics(child: Icon(Icons.restore_rounded)),
                title: Text(s.revertClassAction),
                onTap: () => Navigator.pop(ctx, 'revert'),
              ),
            ],
            const SizedBox(height: 8),
            ListTile(
              key: const ValueKey('entry_action_remove'),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
              tileColor: cs.errorContainer.withValues(alpha: 0.4),
              leading: ExcludeSemantics(
                child: Icon(
                  isRemovable
                      ? Icons.delete_outline_rounded
                      : Icons.visibility_off_outlined,
                  color: cs.error,
                ),
              ),
              title: Text(
                isRemovable ? s.deleteClassAction : s.hideClassAction,
                style: TextStyle(
                  color: cs.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
              onTap: () => Navigator.pop(ctx, 'remove'),
            ),
          ],
        ),
      ),
    ),
  );

  if (!context.mounted || action == null) return;
  if (action == 'edit') {
    await showTimetableEntryEditorSheet(context, app, entry: entry);
  } else if (action == 'revert') {
    final reverted = await app.revertTimetableEntry(entry);
    if (context.mounted) {
      showQuickToast(
        context,
        reverted ? s.classRevertedToast : s.classRevertUnavailableToast,
      );
    }
  } else if (action == 'remove') {
    await app.hideTimetableEntry(entry);
    if (context.mounted) {
      showQuickToast(
        context,
        isRemovable ? s.classDeletedToast : s.classHiddenToast,
      );
    }
  }
}

Future<void> showTimetableEntryEditorSheet(
  BuildContext context,
  AppState app, {
  ScheduleEntry? entry,
  String? initialDayCode,
}) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: _editorSheetShape,
    builder: (ctx) => _TimetableEntryEditorSheetBody(
      entry: entry,
      initialDayCode: initialDayCode,
    ),
  );
}

class _TimetableEntryEditorSheetBody extends StatefulWidget {
  final ScheduleEntry? entry;
  final String? initialDayCode;

  const _TimetableEntryEditorSheetBody({
    this.entry,
    this.initialDayCode,
  });

  @override
  State<_TimetableEntryEditorSheetBody> createState() =>
      _TimetableEntryEditorSheetBodyState();
}

class _TimetableEntryEditorSheetBodyState
    extends State<_TimetableEntryEditorSheetBody> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _subjectCtrl;
  late final TextEditingController _roomsCtrl;
  late final TextEditingController _teachersCtrl;
  late final TextEditingController _noteCtrl;
  late Set<String> _selectedDays;
  late String _startTime;
  late String _endTime;
  String? _validationError;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.entry;
    _subjectCtrl = TextEditingController(text: e?.subject ?? '');
    _roomsCtrl = TextEditingController(
      text: e == null
          ? ''
          : e.classrooms
              .map(TimetableService.cleanClassroomName)
              .where((r) => r.isNotEmpty)
              .join(', '),
    );
    _teachersCtrl = TextEditingController(
      text: e == null ? '' : e.teachers.join(', '),
    );
    _noteCtrl = TextEditingController(text: e?.note ?? '');

    if (e != null) {
      _selectedDays = TimetableService.sanitizeDays(e.days).toSet();
      _startTime = e.periodStart.isNotEmpty ? e.periodStart : '09:00';
      _endTime = e.periodEnd.isNotEmpty ? e.periodEnd : '10:20';
    } else {
      final day = (widget.initialDayCode != null &&
              TimetableService.dayOrder.containsKey(widget.initialDayCode))
          ? widget.initialDayCode!
          : TimetableService.dayNames.first;
      _selectedDays = {day};
      _startTime = '09:00';
      _endTime = '10:20';
    }
  }

  @override
  void dispose() {
    _subjectCtrl.dispose();
    _roomsCtrl.dispose();
    _teachersCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  TimeOfDay _toTimeOfDay(String hhmm) {
    final mins = TimetableService.parseTimeMinutes(hhmm) ?? 9 * 60;
    return TimeOfDay(hour: mins ~/ 60, minute: mins % 60);
  }

  String _formatTimeOfDay(TimeOfDay t) =>
      '${t.hour.toString().padLeft(2, '0')}:${t.minute.toString().padLeft(2, '0')}';

  Future<void> _pickTime({required bool isStart}) async {
    final initial = _toTimeOfDay(isStart ? _startTime : _endTime);
    final picked = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (ctx, child) => MediaQuery(
        data: MediaQuery.of(ctx).copyWith(alwaysUse24HourFormat: true),
        child: child ?? const SizedBox.shrink(),
      ),
    );
    if (picked == null || !mounted) return;
    setState(() {
      _validationError = null;
      final formatted = _formatTimeOfDay(picked);
      if (isStart) {
        _startTime = formatted;
        final sMin = TimetableService.parseTimeMinutes(_startTime);
        final eMin = TimetableService.parseTimeMinutes(_endTime);
        if (sMin != null && (eMin == null || eMin <= sMin)) {
          final nextEnd = (sMin + 80).clamp(0, 23 * 60 + 59);
          _endTime =
              '${(nextEnd ~/ 60).toString().padLeft(2, '0')}:${(nextEnd % 60).toString().padLeft(2, '0')}';
        }
      } else {
        _endTime = formatted;
      }
    });
  }

  List<String> _splitComma(String raw) => raw
      .split(',')
      .map((e) => e.trim())
      .where((e) => e.isNotEmpty)
      .toList();

  Future<void> _save(AppState app) async {
    final s = app.s;
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final cleanDays = TimetableService.sanitizeDays(_selectedDays.toList());
    if (cleanDays.isEmpty) {
      setState(() => _validationError = s.selectAtLeastOneDay);
      return;
    }
    final sMin = TimetableService.parseTimeMinutes(_startTime);
    final eMin = TimetableService.parseTimeMinutes(_endTime);
    if (sMin == null || eMin == null || eMin <= sMin) {
      setState(() => _validationError = s.endTimeAfterStartError);
      return;
    }

    setState(() {
      _saving = true;
      _validationError = null;
    });
    AppHaptics.medium();

    final rooms = _splitComma(_roomsCtrl.text);
    final teachers = _splitComma(_teachersCtrl.text);
    final note = _noteCtrl.text.trim();

    try {
      if (widget.entry != null) {
        await app.saveEditedTimetableEntry(
          original: widget.entry!,
          subject: _subjectCtrl.text,
          days: cleanDays,
          periodStart: _startTime,
          periodEnd: _endTime,
          classrooms: rooms,
          teachers: teachers,
          note: note,
        );
        if (!mounted) return;
        Navigator.pop(context);
        showQuickToast(context, s.classSavedToast);
      } else {
        await app.addCustomTimetableEntry(
          subject: _subjectCtrl.text,
          days: cleanDays,
          periodStart: _startTime,
          periodEnd: _endTime,
          classrooms: rooms,
          teachers: teachers,
          note: note,
        );
        if (!mounted) return;
        Navigator.pop(context);
        showQuickToast(context, s.classAddedToast);
      }
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final isEditing = widget.entry != null;
    final canRevert = widget.entry?.source == ScheduleEntrySource.edited;
    final presets = TimetableService.extractPeriodPresets(app.timetableEntries);
    final overlaps = TimetableService.findOverlappingEntries(
      existing: app.effectiveTimetableEntries,
      days: _selectedDays.toList(),
      periodStart: _startTime,
      periodEnd: _endTime,
      excludeCardId: widget.entry?.cardId,
      excludeCustomizationId: widget.entry?.customizationId,
    );

    return SafeArea(
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * 0.88,
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
            child: Form(
              key: _formKey,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Semantics(
                          header: true,
                          child: Text(
                            isEditing ? s.editClassTitle : s.newClassTitle,
                            style: tt.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      if (canRevert)
                        TextButton.icon(
                          key: const ValueKey('editor_revert_btn'),
                          onPressed: _saving
                              ? null
                              : () async {
                                  setState(() => _saving = true);
                                  AppHaptics.selection();
                                  try {
                                    final reverted = await app
                                        .revertTimetableEntry(widget.entry!);
                                    if (!context.mounted) return;
                                    if (reverted) {
                                      Navigator.pop(context);
                                      showQuickToast(
                                          context, s.classRevertedToast);
                                    } else {
                                      showQuickToast(context,
                                          s.classRevertUnavailableToast);
                                    }
                                  } finally {
                                    if (mounted) {
                                      setState(() => _saving = false);
                                    }
                                  }
                                },
                          icon: const Icon(Icons.restore_rounded, size: 18),
                          label: Text(s.revertToOfficialBtn),
                        ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const ValueKey('editor_subject_field'),
                    controller: _subjectCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: s.subjectLabel,
                      hintText: s.subjectHint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    validator: (v) => (v == null || v.trim().isEmpty)
                        ? s.fieldRequired
                        : null,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    s.daysLabel,
                    style: tt.labelLarge?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: List.generate(5, (i) {
                      final code = TimetableService.dayNames[i];
                      final selected = _selectedDays.contains(code);
                      return FilterChip(
                        key: ValueKey('editor_day_$code'),
                        label: Text(s.dayLabels[i]),
                        selected: selected,
                        materialTapTargetSize: MaterialTapTargetSize.padded,
                        onSelected: (val) {
                          AppHaptics.selection();
                          setState(() {
                            _validationError = null;
                            if (val) {
                              _selectedDays.add(code);
                            } else {
                              _selectedDays.remove(code);
                            }
                          });
                        },
                      );
                    }),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    s.timePresetsLabel,
                    style: tt.labelMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        for (final p in presets) ...[
                          ChoiceChip(
                            label: Text('${p.start}–${p.end}'),
                            selected:
                                _startTime == p.start && _endTime == p.end,
                            materialTapTargetSize:
                                MaterialTapTargetSize.padded,
                            onSelected: (_) {
                              AppHaptics.selection();
                              setState(() {
                                _validationError = null;
                                _startTime = p.start;
                                _endTime = p.end;
                              });
                            },
                          ),
                          const SizedBox(width: 8),
                        ],
                      ],
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: _TimePickerTile(
                          key: const ValueKey('editor_start_time_btn'),
                          label: s.startTimeLabel,
                          value: _startTime,
                          onTap: () => _pickTime(isStart: true),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: _TimePickerTile(
                          key: const ValueKey('editor_end_time_btn'),
                          label: s.endTimeLabel,
                          value: _endTime,
                          onTap: () => _pickTime(isStart: false),
                        ),
                      ),
                    ],
                  ),
                  if (overlaps.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    Container(
                      key: const ValueKey('editor_overlap_warning'),
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: cs.tertiaryFixed,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(
                            child: Icon(Icons.warning_amber_rounded,
                                size: 20, color: cs.onTertiaryFixed),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              s.timeOverlapDetails(
                                overlaps.map((o) => o.subject).toSet().join(', '),
                              ),
                              style: tt.bodySmall?.copyWith(
                                color: cs.onTertiaryFixed,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (_validationError != null) ...[
                    const SizedBox(height: 10),
                    Text(
                      _validationError!,
                      style: tt.bodySmall?.copyWith(
                        color: cs.error,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  TextFormField(
                    key: const ValueKey('editor_rooms_field'),
                    controller: _roomsCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: s.classroomLabel,
                      hintText: s.classroomHint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('editor_teachers_field'),
                    controller: _teachersCtrl,
                    textInputAction: TextInputAction.next,
                    decoration: InputDecoration(
                      labelText: s.professorLabel,
                      hintText: s.teacherHint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    key: const ValueKey('editor_note_field'),
                    controller: _noteCtrl,
                    maxLines: 2,
                    textInputAction: TextInputAction.done,
                    decoration: InputDecoration(
                      labelText: s.noteLabel,
                      hintText: s.noteHint,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                  ),
                  const SizedBox(height: 18),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: FilledButton(
                      key: const ValueKey('editor_save_btn'),
                      onPressed: _saving ? null : () => _save(app),
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        shape: const StadiumBorder(),
                      ),
                      child: Text(s.save),
                    ),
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

class _TimePickerTile extends StatelessWidget {
  final String label;
  final String value;
  final VoidCallback onTap;

  const _TimePickerTile({
    super.key,
    required this.label,
    required this.value,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Semantics(
      button: true,
      label: '$label: $value',
      excludeSemantics: true,
      child: Material(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Icon(Icons.schedule_rounded, size: 18, color: cs.primary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          label,
                          style: tt.labelSmall
                              ?.copyWith(color: cs.onSurfaceVariant),
                        ),
                        Text(
                          value,
                          style: tt.titleSmall
                              ?.copyWith(fontWeight: FontWeight.w700),
                        ),
                      ],
                    ),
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

Future<void> showEduPageClassPickerSheet(
  BuildContext context,
  AppState app,
) async {
  if (app.timetableEntries.isEmpty) {
    await app.syncTimetable();
  }
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: _editorSheetShape,
    builder: (_) => const _EduPageClassPickerSheetBody(),
  );
}

class _EduPageClassPickerSheetBody extends StatefulWidget {
  const _EduPageClassPickerSheetBody();

  @override
  State<_EduPageClassPickerSheetBody> createState() =>
      _EduPageClassPickerSheetBodyState();
}

class _EduPageClassPickerSheetBodyState
    extends State<_EduPageClassPickerSheetBody> {
  String _query = '';
  String? _groupFilter;
  String? _dayFilter;
  final Set<String> _selectedCardIds = {};
  bool _submitting = false;

  Future<void> _pickGroupFilter(S s, List<String> groups) async {
    String q = '';
    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      shape: _editorSheetShape,
      builder: (ctx) {
        final cs = Theme.of(ctx).colorScheme;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final filtered = groups
                .where((g) => g.toLowerCase().contains(q.toLowerCase()))
                .toList();
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.65,
              maxChildSize: 0.9,
              builder: (_, scrollCtrl) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: TextField(
                      autofocus: true,
                      decoration: InputDecoration(
                        hintText: s.searchGroup,
                        prefixIcon: const Icon(Icons.search_rounded),
                        filled: true,
                        fillColor: cs.surfaceContainerLow,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(999),
                          borderSide: BorderSide.none,
                        ),
                      ),
                      onChanged: (v) => setSheetState(() => q = v),
                    ),
                  ),
                  Expanded(
                    child: ListView.builder(
                      controller: scrollCtrl,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: filtered.length + 1,
                      itemBuilder: (_, i) {
                        if (i == 0) {
                          return ListTile(
                            selected: _groupFilter == null,
                            title: Text(s.allGroupsFilter),
                            trailing: _groupFilter == null
                                ? Icon(Icons.check_circle_rounded,
                                    color: cs.primary)
                                : null,
                            onTap: () => Navigator.pop(ctx, ''),
                          );
                        }
                        final g = filtered[i - 1];
                        final isSel = _groupFilter == g;
                        return ListTile(
                          selected: isSel,
                          title: Text(g),
                          trailing: isSel
                              ? Icon(Icons.check_circle_rounded,
                                  color: cs.primary)
                              : null,
                          onTap: () => Navigator.pop(ctx, g),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          },
        );
      },
    );
    if (chosen != null && mounted) {
      setState(() => _groupFilter = chosen.isEmpty ? null : chosen);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;

    final allEntries = app.timetableEntries;
    final groups = TimetableService.getClasses(allEntries);
    final effective = app.effectiveTimetableEntries;
    final activeCardIds = effective.map((e) => e.cardId).toSet();
    final activeSignatures =
        effective.map(TimetableService.entrySignature).toSet();

    final q = _query.trim().toLowerCase();
    final filtered = allEntries.where((e) {
      if (_groupFilter != null &&
          !e.classes
              .any((c) => c.toLowerCase() == _groupFilter!.toLowerCase())) {
        return false;
      }
      if (_dayFilter != null && !e.days.contains(_dayFilter)) {
        return false;
      }
      if (q.isNotEmpty) {
        final hay = [
          e.subject,
          ...e.teachers,
          ...e.classrooms,
          ...e.classes,
        ].join(' ').toLowerCase();
        if (!hay.contains(q)) return false;
      }
      return true;
    }).toList();

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.85,
      maxChildSize: 0.95,
      builder: (_, scrollCtrl) => SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      s.pickFromEduPageTitle,
                      style:
                          tt.titleMedium?.copyWith(fontWeight: FontWeight.w700),
                    ),
                  ),
                  const SizedBox(height: 10),
                  TextField(
                    key: const ValueKey('edupage_picker_search'),
                    decoration: InputDecoration(
                      hintText: s.searchClassesHint,
                      prefixIcon: const Icon(Icons.search_rounded),
                      filled: true,
                      fillColor: cs.surfaceContainerLow,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 12),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(999),
                        borderSide: BorderSide.none,
                      ),
                    ),
                    onChanged: (v) => setState(() => _query = v),
                  ),
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        ActionChip(
                          key: const ValueKey('edupage_picker_group_chip'),
                          avatar: const Icon(Icons.groups_rounded, size: 16),
                          label: Text(_groupFilter ?? s.allGroupsFilter),
                          onPressed: () => _pickGroupFilter(s, groups),
                        ),
                        const SizedBox(width: 8),
                        ChoiceChip(
                          label: Text(s.allDaysFilter),
                          selected: _dayFilter == null,
                          onSelected: (_) => setState(() => _dayFilter = null),
                        ),
                        const SizedBox(width: 6),
                        for (int i = 0; i < 5; i++) ...[
                          ChoiceChip(
                            label: Text(s.dayLabels[i]),
                            selected:
                                _dayFilter == TimetableService.dayNames[i],
                            onSelected: (sel) => setState(() {
                              _dayFilter =
                                  sel ? TimetableService.dayNames[i] : null;
                            }),
                          ),
                          const SizedBox(width: 6),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: app.isTimetableLoading
                  ? const Center(child: CircularProgressIndicator())
                  : filtered.isEmpty
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              s.noMatchingClasses,
                              textAlign: TextAlign.center,
                              style: tt.bodyMedium
                                  ?.copyWith(color: cs.onSurfaceVariant),
                            ),
                          ),
                        )
                      : ListView.builder(
                          controller: scrollCtrl,
                          padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                          itemCount: filtered.length,
                          itemBuilder: (_, i) {
                            final e = filtered[i];
                            final sig = TimetableService.entrySignature(e);
                            final alreadyIn = activeCardIds.contains(e.cardId) ||
                                activeSignatures.contains(sig);
                            final checked =
                                alreadyIn || _selectedCardIds.contains(e.cardId);
                            final rooms = e.classrooms
                                .map(TimetableService.cleanClassroomName)
                                .where((r) => r.isNotEmpty)
                                .join(', ');
                            final subParts = [
                              '${e.days.join(', ')} • ${e.periodStart}–${e.periodEnd}',
                              if (rooms.isNotEmpty) rooms,
                              if (e.teachers.isNotEmpty) e.teachers.join(', '),
                              if (e.classes.isNotEmpty) e.classes.join(', '),
                            ];
                            return CheckboxListTile(
                              key: ValueKey('picker_item_${e.cardId}'),
                              value: checked,
                              enabled: !alreadyIn,
                              controlAffinity: ListTileControlAffinity.leading,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                              title: Text(
                                e.subject,
                                style: tt.titleSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    subParts.join(' • '),
                                    style: tt.bodySmall?.copyWith(
                                        color: cs.onSurfaceVariant),
                                  ),
                                  if (alreadyIn) ...[
                                    const SizedBox(height: 4),
                                    ExpressivePill(
                                      label: s.alreadyInScheduleBadge,
                                      backgroundColor:
                                          cs.surfaceContainerHighest,
                                      foregroundColor: cs.onSurfaceVariant,
                                    ),
                                  ],
                                ],
                              ),
                              onChanged: alreadyIn
                                  ? null
                                  : (val) {
                                      AppHaptics.selection();
                                      setState(() {
                                        if (val == true) {
                                          _selectedCardIds.add(e.cardId);
                                        } else {
                                          _selectedCardIds.remove(e.cardId);
                                        }
                                      });
                                    },
                            );
                          },
                        ),
            ),
            if (_selectedCardIds.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: SizedBox(
                  width: double.infinity,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: FilledButton(
                      key: const ValueKey('edupage_picker_add_btn'),
                      onPressed: _submitting
                          ? null
                          : () async {
                              setState(() => _submitting = true);
                              try {
                                final chosen = allEntries
                                    .where((e) =>
                                        _selectedCardIds.contains(e.cardId))
                                    .toList();
                                final addedCount =
                                    await app.importTimetableEntries(chosen);
                                if (!context.mounted) return;
                                Navigator.pop(context);
                                showQuickToast(
                                    context, s.classesAddedToast(addedCount));
                              } finally {
                                if (mounted) {
                                  setState(() => _submitting = false);
                                }
                              }
                            },
                      style: FilledButton.styleFrom(
                        minimumSize: const Size(48, 48),
                        shape: const StadiumBorder(),
                      ),
                      child:
                          Text(s.addSelectedClassesBtn(_selectedCardIds.length)),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

Future<void> showHiddenClassesSheet(
  BuildContext context,
  AppState app,
) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    shape: _editorSheetShape,
    builder: (ctx) => const _HiddenClassesSheetBody(),
  );
}

class _HiddenClassesSheetBody extends StatefulWidget {
  const _HiddenClassesSheetBody();

  @override
  State<_HiddenClassesSheetBody> createState() =>
      _HiddenClassesSheetBodyState();
}

class _HiddenClassesSheetBodyState extends State<_HiddenClassesSheetBody> {
  bool _restoringAll = false;

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final hidden = app.hiddenBaseTimetableEntries;

    return SafeArea(
      child: ConstrainedBox(
        constraints: BoxConstraints(
          maxHeight: MediaQuery.sizeOf(context).height * 0.78,
        ),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 0, 18, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Semantics(
                      header: true,
                      child: Text(
                        s.hiddenClassesTitle,
                        style: tt.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ),
                  if (hidden.isNotEmpty)
                    TextButton(
                      key: const ValueKey('hidden_restore_all_btn'),
                      onPressed: _restoringAll
                          ? null
                          : () async {
                              setState(() => _restoringAll = true);
                              AppHaptics.medium();
                              try {
                                await app.restoreAllHiddenTimetableEntries();
                                if (!context.mounted) return;
                                Navigator.pop(context);
                                showQuickToast(context, s.classRestoredToast);
                              } finally {
                                if (mounted) {
                                  setState(() => _restoringAll = false);
                                }
                              }
                            },
                      child: Text(s.restoreAllBtn),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              if (hidden.isEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 28),
                  child: Center(
                    child: Text(
                      s.noHiddenClasses,
                      style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ),
                )
              else
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    itemCount: hidden.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 8),
                    itemBuilder: (_, i) {
                      final e = hidden[i];
                      final cid = e.customizationId ?? 'hide::${e.cardId}';
                      final rooms = e.classrooms
                          .map(TimetableService.cleanClassroomName)
                          .where((r) => r.isNotEmpty)
                          .join(', ');
                      return ExpressiveCard(
                        borderRadius: 16,
                        color: cs.surfaceContainerLow,
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    e.subject,
                                    style: tt.titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${e.days.join(', ')} • ${e.periodStart}–${e.periodEnd}'
                                    '${rooms.isNotEmpty ? ' • $rooms' : ''}',
                                    style: tt.bodySmall
                                        ?.copyWith(color: cs.onSurfaceVariant),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            FilledButton.tonal(
                              key: ValueKey('restore_hidden_${e.cardId}'),
                              onPressed: () async {
                                AppHaptics.selection();
                                await app.unhideTimetableEntry(cid);
                                if (context.mounted) {
                                  showQuickToast(
                                      context, s.classRestoredToast);
                                }
                              },
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(48, 48),
                                shape: const StadiumBorder(),
                              ),
                              child: Text(s.restoreClassBtn),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> showResetTimetableDialog(
  BuildContext context,
  AppState app,
) async {
  final s = app.s;
  final cs = Theme.of(context).colorScheme;
  final hasCustom = app.timetableCustomizations
      .any((c) => c.type == TimetableCustomizationType.custom);
  final hasEduPage = app.hasEduPageCustomizations;

  final choice = await showDialog<String>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.resetTimetableTitle),
      content: Text(s.resetTimetableBody),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(s.cancel),
        ),
        if (hasCustom && hasEduPage)
          TextButton(
            onPressed: () => Navigator.pop(ctx, 'edupage_only'),
            child: Text(s.resetEduPageOnlyBtn),
          ),
        FilledButton(
          key: const ValueKey('reset_all_confirm_btn'),
          onPressed: () => Navigator.pop(ctx, 'all'),
          style: FilledButton.styleFrom(
            backgroundColor: cs.error,
            foregroundColor: cs.onError,
          ),
          child: Text(s.resetAllEditsBtn),
        ),
      ],
    ),
  );

  if (!context.mounted || choice == null) return;
  await app.resetTimetableCustomizations(keepCustom: choice == 'edupage_only');
  if (context.mounted) {
    showQuickToast(context, s.timetableResetToast);
  }
}

Future<bool?> showGroupSwitchEditsDialog(
  BuildContext context,
  AppState app,
  String targetGroup,
) {
  final s = app.s;
  return showDialog<bool>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(s.groupChangeEditsTitle),
      content: Text(s.groupChangeEditsBody(targetGroup)),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(ctx),
          child: Text(s.cancel),
        ),
        TextButton(
          key: const ValueKey('group_switch_reset_btn'),
          onPressed: () => Navigator.pop(ctx, true),
          child: Text(s.resetEditsBtn),
        ),
        FilledButton(
          key: const ValueKey('group_switch_keep_btn'),
          onPressed: () => Navigator.pop(ctx, false),
          child: Text(s.keepEditsBtn),
        ),
      ],
    ),
  );
}
