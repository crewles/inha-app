import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/timetable_service.dart';
import '../../state/app_state.dart';
import '../widgets/app_haptics.dart';
import '../widgets/expressive_sheets.dart';
import '../widgets/expressive_widgets.dart';
import '../widgets/timetable_editor_sheets.dart';
import 'course_detail_screen.dart';

class TimetableScreen extends StatefulWidget {
  final DateTime? nowOverride;

  const TimetableScreen({super.key, this.nowOverride});

  @override
  State<TimetableScreen> createState() => _TimetableScreenState();
}

class _TimetableScreenState extends State<TimetableScreen> {
  late int _selectedDayIdx;
  bool _isEditMode = false;

  @override
  void initState() {
    super.initState();
    final wd = (widget.nowOverride ?? TimetableService.nowTashkent()).weekday;
    _selectedDayIdx = (wd >= 1 && wd <= 5) ? wd - 1 : 0;
  }

  Future<void> _pickGroup(BuildContext context, AppState app) async {
    final classes = TimetableService.getClasses(app.timetableEntries);
    if (classes.isEmpty) {
      await app.syncTimetable();
    }
    if (!context.mounted) return;
    final updatedClasses = TimetableService.getClasses(app.timetableEntries);
    String query = '';

    final chosen = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        final sheetCs = Theme.of(ctx).colorScheme;
        return StatefulBuilder(
          builder: (ctx, setSheetState) {
            final filtered = updatedClasses
                .where((c) => c.toLowerCase().contains(query.toLowerCase()))
                .toList();
            return DraggableScrollableSheet(
              expand: false,
              initialChildSize: 0.7,
              maxChildSize: 0.9,
              builder: (_, scrollCtrl) => Column(
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                    child: Semantics(
                      label: app.s.searchGroup,
                      child: TextField(
                        autofocus: true,
                        decoration: InputDecoration(
                          hintText: app.s.searchGroup,
                          prefixIcon: const ExcludeSemantics(
                            child: Icon(Icons.search_rounded),
                          ),
                          filled: true,
                          fillColor: sheetCs.surfaceContainerLow,
                          contentPadding: const EdgeInsets.symmetric(
                              horizontal: 16, vertical: 14),
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide: BorderSide.none,
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(999),
                            borderSide:
                                BorderSide(color: sheetCs.primary, width: 2),
                          ),
                        ),
                        onChanged: (v) => setSheetState(() => query = v),
                      ),
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? Semantics(
                            container: true,
                            liveRegion: true,
                            child: Center(
                              child: Padding(
                                padding: const EdgeInsets.all(24),
                                child: Text(
                                  app.s.noMatchingGroups,
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: scrollCtrl,
                            padding: const EdgeInsets.symmetric(horizontal: 8),
                            itemCount: filtered.length,
                            itemBuilder: (_, i) {
                              final isCurrent =
                                  filtered[i] == app.settings.timetableGroup;
                              return ListTile(
                                selected: isCurrent,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(16),
                                ),
                                title: Text(
                                  filtered[i],
                                  style: TextStyle(
                                    fontWeight: isCurrent
                                        ? FontWeight.w700
                                        : FontWeight.w500,
                                  ),
                                ),
                                trailing: isCurrent
                                    ? ExcludeSemantics(
                                        child: Icon(Icons.check_circle_rounded,
                                            color: sheetCs.primary),
                                      )
                                    : null,
                                onTap: () => Navigator.pop(ctx, filtered[i]),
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

    if (chosen != null) {
      if (chosen != app.settings.timetableGroup &&
          app.hasTimetableCustomizations) {
        if (!context.mounted) return;
        final reset = await showGroupSwitchEditsDialog(context, app, chosen);
        if (reset == null) return;
        await app.changeTimetableGroup(chosen, resetCustomizations: reset);
      } else {
        await app.changeTimetableGroup(chosen, resetCustomizations: false);
      }
    }
  }

  String _formattedSelectedDate(dynamic s) {
    final now = widget.nowOverride ?? TimetableService.nowTashkent();
    final monday = now.subtract(Duration(days: now.weekday - 1));
    final target = monday.add(Duration(days: _selectedDayIdx));
    final monName = s.monthShortNames[target.month - 1];
    return '$monName ${target.day}, ${target.year}';
  }

  void _openEntryTarget(
      BuildContext context, AppState app, ScheduleEntry entry) {
    AppHaptics.light();
    final matched = app.findCourseForSubject(entry.subject);
    if (matched != null) {
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CourseDetailScreen(course: matched),
        ),
      );
    } else {
      showClassInfoSheet(context, entry);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    if (app.activeTabIndex == 2) {
      final requestedDay = app.consumePendingTimetableDay();
      if (requestedDay != null && requestedDay != _selectedDayIdx) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) setState(() => _selectedDayIdx = requestedDay);
        });
      }
    }
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    final group = app.settings.timetableGroup;
    final effectiveEntries = app.effectiveTimetableEntries;
    final hasScheduleView = group.isNotEmpty || app.hasTimetableCustomizations;
    final now = widget.nowOverride ?? TimetableService.nowTashkent();
    final breakPeriod = TimetableService.activeBreakPeriod(nowOverride: now);
    if ((!hasScheduleView || breakPeriod != null) && _isEditMode) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && _isEditMode) {
          setState(() => _isEditMode = false);
        }
      });
    }
    final dayCode = TimetableService.dayNames[_selectedDayIdx];
    final dayEntries = TimetableService.filterByDay(effectiveEntries, dayCode);
    final next = TimetableService.findNextLesson(
      effectiveEntries,
      nowOverride: now,
    );
    final hiddenEntries = app.hiddenBaseTimetableEntries;

    return Scaffold(
      appBar: ExpressiveAppBar(
        title: s.navTimetable,
        overline: s.portalHeader,
      ),
      body: !hasScheduleView
          ? Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (breakPeriod != null) ...[
                      _buildBreakPeriodCard(context, breakPeriod, tt, s),
                      const SizedBox(height: 20),
                    ],
                    SquircleIcon(
                      size: 72,
                      radius: 24,
                      iconSize: 36,
                      icon: Icons.calendar_month_rounded,
                      backgroundColor: cs.primaryFixed,
                      iconColor: cs.onPrimaryFixed,
                    ),
                    const SizedBox(height: 18),
                    Text(
                      s.noGroupSelected,
                      textAlign: TextAlign.center,
                      style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                    ),
                    const SizedBox(height: 22),
                    FilledButton.icon(
                      onPressed: () => _pickGroup(context, app),
                      style: FilledButton.styleFrom(
                        backgroundColor: cs.primary,
                        foregroundColor: cs.onPrimary,
                        shape: const StadiumBorder(),
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 24, vertical: 14),
                      ),
                      icon: const Icon(Icons.groups_rounded),
                      label: Text(s.selectGroup),
                    ),
                    const SizedBox(height: 10),
                    OutlinedButton.icon(
                      key: const ValueKey('empty_build_custom_timetable_btn'),
                      onPressed: () => showAddTimetableChoiceSheet(
                        context,
                        app,
                        initialDayCode: dayCode,
                      ),
                      style: OutlinedButton.styleFrom(
                        shape: const StadiumBorder(),
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 20, vertical: 12),
                      ),
                      icon: const Icon(Icons.edit_calendar_rounded),
                      label: Text(s.buildCustomTimetableBtn),
                    ),
                  ],
                ),
              ),
            )
          : RefreshIndicator(
              onRefresh: () => app.syncTimetable(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Semantics(
                          button: true,
                          label:
                              '${s.groupsLabel}: ${group.isNotEmpty ? group : s.noGroupPill}',
                          excludeSemantics: true,
                          child: Material(
                            color: cs.surfaceContainerHigh,
                            shape: const StadiumBorder(),
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: () => _pickGroup(context, app),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  minWidth: 48,
                                  minHeight: 48,
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 14, vertical: 10),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(Icons.groups_rounded,
                                          size: 18, color: cs.primary),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          group.isNotEmpty
                                              ? group
                                              : s.noGroupPill,
                                          maxLines: textScale > 1.3 ? 2 : 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: tt.labelMedium?.copyWith(
                                            color: cs.primary,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 4),
                                      Icon(Icons.arrow_drop_down_rounded,
                                          size: 18, color: cs.onSurfaceVariant),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (breakPeriod == null) ...[
                            CircleActionButton(
                              key: const ValueKey('timetable_edit_mode_btn'),
                              icon: _isEditMode
                                  ? Icons.check_rounded
                                  : Icons.edit_rounded,
                              tooltip:
                                  _isEditMode ? s.doneEditing : s.editTimetable,
                              backgroundColor: _isEditMode
                                  ? cs.primary
                                  : cs.surfaceContainerHigh,
                              iconColor: _isEditMode
                                  ? cs.onPrimary
                                  : cs.onSurfaceVariant,
                              onPressed: () {
                                AppHaptics.selection();
                                setState(() => _isEditMode = !_isEditMode);
                              },
                            ),
                            const SizedBox(width: 4),
                          ],
                          CircleActionButton(
                            icon: Icons.sync_rounded,
                            tooltip: s.refresh,
                            loadingLabel: s.loadingLabel,
                            loading: app.isTimetableLoading,
                            backgroundColor: cs.surfaceContainerHigh,
                            onPressed: () => app.syncTimetable(),
                          ),
                        ],
                      ),
                    ],
                  ),
                  if (app.settings.timetableGroupAutoDetected &&
                      group.isNotEmpty) ...[
                    const SizedBox(height: 12),
                    ExpressiveCard(
                      key: const ValueKey('auto_group_confirm_banner'),
                      borderRadius: 20,
                      color: cs.secondaryContainer.withValues(alpha: 0.55),
                      padding: const EdgeInsets.all(14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              ExcludeSemantics(
                                child: SquircleIcon(
                                  size: 36,
                                  radius: 11,
                                  iconSize: 18,
                                  icon: Icons.auto_awesome_rounded,
                                  backgroundColor: cs.primaryFixed,
                                  iconColor: cs.onPrimaryFixed,
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      s.autoGroupBannerTitle(group),
                                      style: tt.titleSmall?.copyWith(
                                        fontWeight: FontWeight.w800,
                                        color: cs.onSecondaryContainer,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      s.autoGroupBannerQuestion,
                                      style: tt.bodySmall?.copyWith(
                                        color: cs.onSecondaryContainer,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 8,
                            runSpacing: 10,
                            children: [
                              FilledButton.icon(
                                key: const ValueKey('auto_group_yes_btn'),
                                onPressed: () {
                                  AppHaptics.medium();
                                  app.confirmTimetableGroup();
                                },
                                style: FilledButton.styleFrom(
                                  backgroundColor: cs.primary,
                                  foregroundColor: cs.onPrimary,
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  minimumSize: const Size(48, 48),
                                  tapTargetSize: MaterialTapTargetSize.padded,
                                ),
                                icon: const ExcludeSemantics(
                                  child: Icon(Icons.check_rounded, size: 16),
                                ),
                                label: Text(
                                  s.autoGroupYesBtn,
                                  style: tt.labelMedium?.copyWith(
                                    color: cs.onPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              OutlinedButton.icon(
                                key: const ValueKey('auto_group_no_btn'),
                                onPressed: () {
                                  AppHaptics.selection();
                                  _pickGroup(context, app);
                                },
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: cs.onSecondaryContainer,
                                  side: BorderSide(
                                    color: cs.onSecondaryContainer
                                        .withValues(alpha: 0.55),
                                  ),
                                  shape: const StadiumBorder(),
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  minimumSize: const Size(48, 48),
                                  tapTargetSize: MaterialTapTargetSize.padded,
                                ),
                                icon: const ExcludeSemantics(
                                  child:
                                      Icon(Icons.swap_horiz_rounded, size: 16),
                                ),
                                label: Text(
                                  s.autoGroupNoBtn,
                                  style: tt.labelMedium?.copyWith(
                                    color: cs.onSecondaryContainer,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ],
                  if (app.showTimetableUpdateNotice) ...[
                    const SizedBox(height: 12),
                    _buildTimetableUpdatedBanner(context, app, cs, tt, s),
                  ],
                  if (breakPeriod != null) ...[
                    const SizedBox(height: 14),
                    _buildBreakPeriodCard(context, breakPeriod, tt, s),
                  ] else ...[
                    if (_isEditMode) ...[
                      const SizedBox(height: 12),
                      _buildEditToolbar(
                        context,
                        app,
                        dayCode: dayCode,
                        hiddenCount: hiddenEntries.length,
                        cs: cs,
                        tt: tt,
                        s: s,
                      ),
                    ],
                    if (next != null) ...[
                      const SizedBox(height: 14),
                      _buildNextLessonCard(context, app, next, tt, s),
                    ],
                    const SizedBox(height: 18),
                    ExpressiveSegmentedControl<int>(
                      semanticsLabel: s.navTimetable,
                      itemPadding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 10,
                      ),
                      segments: List.generate(
                        5,
                        (i) => ExpressiveSegment(
                          value: i,
                          label: s.dayLabels[i],
                          semanticLabel: s.dayFullNames[i],
                        ),
                      ),
                      selected: _selectedDayIdx,
                      onChanged: (idx) => setState(() => _selectedDayIdx = idx),
                    ),
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Semantics(
                                header: true,
                                child: Text(
                                  s.dayFullNames[_selectedDayIdx],
                                  style: tt.titleSmall
                                      ?.copyWith(fontWeight: FontWeight.w700),
                                ),
                              ),
                              ExpressivePill(
                                label: s.classesCount(dayEntries.length),
                                backgroundColor: cs.surfaceContainerHigh,
                                foregroundColor: cs.primary,
                                fontWeight: FontWeight.w700,
                              ),
                            ],
                          ),
                          Text(
                            _formattedSelectedDate(s),
                            style: tt.labelSmall?.copyWith(
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    if (dayEntries.isEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 48),
                        child: Center(
                          child: Text(
                            s.noLessonsToday,
                            style: tt.titleMedium
                                ?.copyWith(color: cs.onSurfaceVariant),
                          ),
                        ),
                      )
                    else
                      for (int i = 0; i < dayEntries.length; i++) ...[
                        _buildLessonRow(
                          context,
                          app,
                          dayEntries[i],
                          dayEntries,
                          dayCode,
                          cs,
                          tt,
                          s,
                        ),
                        if (i != dayEntries.length - 1)
                          const SizedBox(height: 12),
                      ],
                  ],
                ],
              ),
            ),
    );
  }

  Widget _buildTimetableUpdatedBanner(
    BuildContext context,
    AppState app,
    ColorScheme cs,
    TextTheme tt,
    dynamic s,
  ) {
    return ExpressiveCard(
      key: const ValueKey('timetable_updated_notice_banner'),
      borderRadius: 20,
      color: cs.tertiaryFixed,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ExcludeSemantics(
                child: SquircleIcon(
                  size: 36,
                  radius: 11,
                  iconSize: 18,
                  icon: Icons.update_rounded,
                  backgroundColor: cs.onTertiaryFixed,
                  iconColor: cs.tertiaryFixed,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.timetableUpdatedBannerTitle,
                      style: tt.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: cs.onTertiaryFixed,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      s.timetableUpdatedBannerBody,
                      style: tt.bodySmall?.copyWith(
                        color: cs.onTertiaryFixed,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: [
              FilledButton.icon(
                key: const ValueKey('timetable_updated_keep_btn'),
                onPressed: () {
                  AppHaptics.selection();
                  app.dismissTimetableUpdateNotice();
                },
                style: FilledButton.styleFrom(
                  backgroundColor: cs.onTertiaryFixed,
                  foregroundColor: cs.tertiaryFixed,
                  shape: const StadiumBorder(),
                  minimumSize: const Size(48, 48),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                icon: const ExcludeSemantics(
                  child: Icon(Icons.check_rounded, size: 16),
                ),
                label: Text(s.keepEditsBannerBtn),
              ),
              OutlinedButton.icon(
                key: const ValueKey('timetable_updated_reset_btn'),
                onPressed: () {
                  AppHaptics.selection();
                  showResetTimetableDialog(context, app);
                },
                style: OutlinedButton.styleFrom(
                  foregroundColor: cs.onTertiaryFixed,
                  side: BorderSide(
                    color: cs.onTertiaryFixed.withValues(alpha: 0.55),
                  ),
                  shape: const StadiumBorder(),
                  minimumSize: const Size(48, 48),
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                ),
                icon: const ExcludeSemantics(
                  child: Icon(Icons.restart_alt_rounded, size: 16),
                ),
                label: Text(s.resetEditsBannerBtn),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEditToolbar(
    BuildContext context,
    AppState app, {
    required String dayCode,
    required int hiddenCount,
    required ColorScheme cs,
    required TextTheme tt,
    required dynamic s,
  }) {
    return ExpressiveCard(
      key: const ValueKey('timetable_edit_toolbar'),
      borderRadius: 20,
      color: cs.surfaceContainerHigh,
      padding: const EdgeInsets.all(12),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          FilledButton.icon(
            key: const ValueKey('timetable_add_class_btn'),
            onPressed: () {
              AppHaptics.light();
              showAddTimetableChoiceSheet(
                context,
                app,
                initialDayCode: dayCode,
              );
            },
            style: FilledButton.styleFrom(
              shape: const StadiumBorder(),
              minimumSize: const Size(48, 48),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            ),
            icon: const ExcludeSemantics(
              child: Icon(Icons.add_rounded, size: 18),
            ),
            label: Text(s.addClassBtn),
          ),
          if (hiddenCount > 0)
            FilledButton.tonalIcon(
              key: const ValueKey('timetable_hidden_classes_btn'),
              onPressed: () {
                AppHaptics.light();
                showHiddenClassesSheet(context, app);
              },
              style: FilledButton.styleFrom(
                shape: const StadiumBorder(),
                minimumSize: const Size(48, 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              icon: const ExcludeSemantics(
                child: Icon(Icons.visibility_off_outlined, size: 18),
              ),
              label: Text(s.hiddenClassesBtn(hiddenCount)),
            ),
          if (app.hasTimetableCustomizations)
            OutlinedButton.icon(
              key: const ValueKey('timetable_reset_btn'),
              onPressed: () {
                AppHaptics.selection();
                showResetTimetableDialog(context, app);
              },
              style: OutlinedButton.styleFrom(
                foregroundColor: cs.error,
                side: BorderSide(color: cs.error.withValues(alpha: 0.55)),
                shape: const StadiumBorder(),
                minimumSize: const Size(48, 48),
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              ),
              icon: const ExcludeSemantics(
                child: Icon(Icons.restart_alt_rounded, size: 18),
              ),
              label: Text(s.resetTimetableBtn),
            ),
        ],
      ),
    );
  }

  Widget _buildBreakPeriodCard(
    BuildContext context,
    TimetableBreakPeriod period,
    TextTheme tt,
    dynamic s,
  ) {
    final isExams = period == TimetableBreakPeriod.exams;
    final badge = isExams ? s.examWeekBadge as String : s.winterBreakBadge as String;
    final title = isExams ? s.examWeekTitle as String : s.winterBreakTitle as String;
    final wish = isExams ? s.examWeekWish as String : s.winterBreakWish as String;
    final subtitle =
        isExams ? s.examWeekSubtitle as String : s.winterBreakSubtitle as String;
    final icon = isExams ? Icons.school_rounded : Icons.auto_awesome_rounded;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return Semantics(
      container: true,
      child: HeroGradientCard(
        key: const ValueKey('timetable_break_card'),
        borderRadius: 28,
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.26),
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  ExcludeSemantics(
                    child: Icon(icon, size: 15, color: Colors.white),
                  ),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      badge,
                      style: tt.labelSmall?.copyWith(
                        color: Colors.white,
                        fontWeight: FontWeight.w700,
                        letterSpacing: 0.6,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 14),
            Text(
              title,
              style: tt.titleLarge?.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              wish,
              style: tt.bodyMedium?.copyWith(
                color: Colors.white,
              ),
            ),
            const SizedBox(height: 14),
            _heroBadge(
              tt,
              Icons.calendar_month_rounded,
              subtitle,
              textScale,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNextLessonCard(
    BuildContext context,
    AppState app,
    (ScheduleEntry, String, int?) next,
    TextTheme tt,
    dynamic s,
  ) {
    final (entry, dayCode, minsUntil) = next;
    String badge;
    if (minsUntil != null) {
      badge = s.formatCountdown(minsUntil);
    } else {
      final idx = TimetableService.dayNames.indexOf(dayCode);
      badge = idx >= 0 ? s.dayLabels[idx] : dayCode;
    }

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    return Semantics(
      container: true,
      button: true,
      child: MergeSemantics(
        child: HeroGradientCard(
          borderRadius: 28,
          padding: const EdgeInsets.all(18),
          onTap: () => _openEntryTarget(context, app, entry),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              SizedBox(
                width: double.infinity,
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.26),
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const ExcludeSemantics(
                            child: Icon(Icons.bolt_rounded,
                                size: 15, color: Colors.white),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            badge,
                            style: tt.labelSmall?.copyWith(
                              color: Colors.white,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      s.nextLesson.toUpperCase(),
                      style: tt.labelSmall?.copyWith(
                        color: Colors.white,
                        letterSpacing: 0.8,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              Text(
                entry.subject,
                style: tt.titleLarge?.copyWith(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _heroBadge(
                    tt,
                    Icons.schedule_rounded,
                    '${entry.periodStart} – ${entry.periodEnd}',
                    textScale,
                  ),
                  if (entry.classrooms.isNotEmpty)
                    _heroBadge(
                      tt,
                      Icons.location_on_outlined,
                      entry.classrooms.join(', '),
                      textScale,
                    ),
                ],
              ),
              if (entry.teachers.isNotEmpty) ...[
                const SizedBox(height: 12),
                Row(
                  children: [
                    ExcludeSemantics(
                      child: InitialsAvatar(
                        name: entry.teachers.first,
                        size: 26,
                        backgroundColor: Colors.white.withValues(alpha: 0.2),
                        foregroundColor: Colors.white,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        entry.teachers.join(', '),
                        maxLines: textScale > 1.3 ? 2 : 1,
                        overflow: TextOverflow.ellipsis,
                        style: tt.labelMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _heroBadge(
      TextTheme tt, IconData icon, String text, double textScale) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.24),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(child: Icon(icon, size: 14, color: Colors.white)),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: textScale > 1.3 ? 2 : 1,
              overflow: TextOverflow.ellipsis,
              style: tt.labelSmall?.copyWith(color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLessonRow(
    BuildContext context,
    AppState app,
    ScheduleEntry e,
    List<ScheduleEntry> dayEntries,
    String dayCode,
    ColorScheme cs,
    TextTheme tt,
    dynamic s,
  ) {
    final timeBg = cs.surfaceContainer;
    final startColor = cs.onSurface;
    final roomBg = cs.secondaryFixed;
    final roomFg = cs.onSecondaryFixed;
    final roomsText =
        e.classrooms.map(TimetableService.cleanClassroomName).join(', ');
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final isRemovable = app.isRemovableTimetableEntry(e);
    final hasOverlap = _isEditMode &&
        TimetableService.findOverlappingEntries(
          existing: dayEntries,
          days: [dayCode],
          periodStart: e.periodStart,
          periodEnd: e.periodEnd,
          excludeCardId: e.cardId,
          excludeCustomizationId: e.customizationId,
        ).isNotEmpty;

    String? sourceBadge;
    Color badgeBg = cs.surfaceContainerHigh;
    Color badgeFg = cs.onSurfaceVariant;
    if (_isEditMode) {
      switch (e.source) {
        case ScheduleEntrySource.custom:
          sourceBadge = s.badgeCustomClass;
          badgeBg = cs.primaryFixed;
          badgeFg = cs.onPrimaryFixed;
        case ScheduleEntrySource.edited:
          sourceBadge = s.badgeEditedClass;
          badgeBg = cs.tertiaryFixed;
          badgeFg = cs.onTertiaryFixed;
        case ScheduleEntrySource.imported:
          sourceBadge = (e.sourceGroup != null && e.sourceGroup!.isNotEmpty)
              ? e.sourceGroup!
              : s.badgeImportedClass;
          badgeBg = cs.secondaryFixed;
          badgeFg = cs.onSecondaryFixed;
        case ScheduleEntrySource.official:
          sourceBadge = null;
      }
    }

    return FocusTraversalGroup(
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 76),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
                decoration: BoxDecoration(
                  color: timeBg,
                  borderRadius: BorderRadius.circular(18),
                ),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      e.periodStart,
                      style: tt.titleSmall?.copyWith(
                        color: startColor,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Container(
                      width: 16,
                      height: 2,
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      decoration: BoxDecoration(
                        color: startColor.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    Text(
                      e.periodEnd,
                      style: tt.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ExpressiveCard(
                borderRadius: 20,
                padding: const EdgeInsets.all(16),
                onTap: () {
                  if (_isEditMode) {
                    AppHaptics.light();
                    showTimetableEntryEditorSheet(context, app, entry: e);
                  } else {
                    _openEntryTarget(context, app, e);
                  }
                },
                onLongPress: () {
                  AppHaptics.medium();
                  showTimetableEntryActionsSheet(context, app, e);
                },
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    if (_isEditMode && (sourceBadge != null || hasOverlap)) ...[
                      Wrap(
                        spacing: 6,
                        runSpacing: 6,
                        children: [
                          if (sourceBadge != null)
                            ExpressivePill(
                              label: sourceBadge,
                              backgroundColor: badgeBg,
                              foregroundColor: badgeFg,
                              fontWeight: FontWeight.w700,
                            ),
                          if (hasOverlap)
                            ExpressivePill(
                              icon: Icons.warning_amber_rounded,
                              label: s.timeOverlapWarning,
                              backgroundColor: cs.errorContainer,
                              foregroundColor: cs.onErrorContainer,
                              fontWeight: FontWeight.w700,
                            ),
                        ],
                      ),
                      const SizedBox(height: 8),
                    ],
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            e.subject,
                            style: tt.titleSmall?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (e.classrooms.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          ExpressivePill(
                            label: e.classrooms.join(', '),
                            semanticLabel:
                                '${s.classroomLabel}: ${e.classrooms.join(', ')}',
                            semanticHint: s.tapToCopyHint,
                            backgroundColor: roomBg,
                            foregroundColor: roomFg,
                            fontWeight: FontWeight.w700,
                            onTap: () async {
                              AppHaptics.medium();
                              await Clipboard.setData(
                                  ClipboardData(text: roomsText));
                              if (context.mounted) {
                                showQuickToast(
                                    context, s.copiedToast(roomsText));
                              }
                            },
                          ),
                        ],
                      ],
                    ),
                    if (e.teachers.isNotEmpty) ...[
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              Icons.person_outline_rounded,
                              size: 16,
                              color: cs.secondary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              e.teachers.join(', '),
                              maxLines: textScale > 1.3 ? 2 : 1,
                              overflow: TextOverflow.ellipsis,
                              style: tt.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (e.note.trim().isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              Icons.sticky_note_2_outlined,
                              size: 15,
                              color: cs.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              e.note.trim(),
                              maxLines: textScale > 1.3 ? 3 : 2,
                              overflow: TextOverflow.ellipsis,
                              style: tt.bodySmall?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                    if (_isEditMode) ...[
                      const SizedBox(height: 10),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            key: ValueKey('edit_row_btn_${e.cardId}'),
                            onPressed: () {
                              AppHaptics.light();
                              showTimetableEntryEditorSheet(
                                context,
                                app,
                                entry: e,
                              );
                            },
                            style: OutlinedButton.styleFrom(
                              shape: const StadiumBorder(),
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                            ),
                            icon: const ExcludeSemantics(
                              child: Icon(Icons.edit_outlined, size: 16),
                            ),
                            label: Text(s.editClassAction),
                          ),
                          if (e.source == ScheduleEntrySource.edited)
                            OutlinedButton.icon(
                              key: ValueKey('revert_row_btn_${e.cardId}'),
                              onPressed: () async {
                                AppHaptics.selection();
                                final reverted =
                                    await app.revertTimetableEntry(e);
                                if (context.mounted) {
                                  showQuickToast(
                                    context,
                                    reverted
                                        ? s.classRevertedToast
                                        : s.classRevertUnavailableToast,
                                  );
                                }
                              },
                              style: OutlinedButton.styleFrom(
                                shape: const StadiumBorder(),
                                minimumSize: const Size(48, 48),
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 8),
                              ),
                              icon: const ExcludeSemantics(
                                child: Icon(Icons.restore_rounded, size: 16),
                              ),
                              label: Text(s.revertToOfficialBtn),
                            ),
                          OutlinedButton.icon(
                            key: ValueKey('remove_row_btn_${e.cardId}'),
                            onPressed: () async {
                              AppHaptics.medium();
                              await app.hideTimetableEntry(e);
                              if (context.mounted) {
                                showQuickToast(
                                  context,
                                  isRemovable
                                      ? s.classDeletedToast
                                      : s.classHiddenToast,
                                );
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              foregroundColor: cs.error,
                              side: BorderSide(
                                  color: cs.error.withValues(alpha: 0.45)),
                              shape: const StadiumBorder(),
                              minimumSize: const Size(48, 48),
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 12, vertical: 8),
                            ),
                            icon: ExcludeSemantics(
                              child: Icon(
                                isRemovable
                                    ? Icons.delete_outline_rounded
                                    : Icons.visibility_off_outlined,
                                size: 16,
                              ),
                            ),
                            label: Text(
                              isRemovable
                                  ? s.deleteClassAction
                                  : s.hideClassAction,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
