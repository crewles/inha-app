import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/timetable_service.dart';
import '../../state/app_state.dart';
import '../widgets/app_haptics.dart';
import '../widgets/expressive_sheets.dart';
import '../widgets/expressive_widgets.dart';
import 'course_detail_screen.dart';
import 'document_scanner_screen.dart';
import 'syllabus_screen.dart';

class CoursesScreen extends StatelessWidget {
  final DateTime? nowOverride;

  const CoursesScreen({super.key, this.nowOverride});

  String _courseBadgeCode(Course course) {
    final codeMatch =
        RegExp(r'\b([A-Z]{2,4}\s?\d{3,4}[A-Z]?)\b').firstMatch(course.name);
    if (codeMatch != null) {
      return codeMatch.group(1)!.replaceAll(' ', '');
    }
    const stopWords = {'and', 'of', 'the', 'in', 'to', 'for', 'with'};
    final tokens = course.name
        .replaceAll(RegExp(r'[^\w\s]'), ' ')
        .split(RegExp(r'\s+'))
        .where((w) => w.isNotEmpty && !stopWords.contains(w.toLowerCase()))
        .toList();
    if (tokens.isEmpty) return 'IUT';
    final letters = StringBuffer();
    String trailingNum = '';
    for (final t in tokens) {
      if (RegExp(r'^\d+$').hasMatch(t)) {
        trailingNum = t;
      } else if (letters.length < 4) {
        letters.write(t[0].toUpperCase());
      }
    }
    final base = letters.isEmpty ? 'IUT' : letters.toString();
    return trailingNum.isEmpty ? base : '$base $trailingNum';
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final visible = app.visibleCourses;
    final hasPastCourses = app.courses.any((c) => !c.isCurrent);

    final studentName = (app.insData?.studentInfo['name'] ?? '').trim();
    final firstName = studentName.isEmpty
        ? ''
        : formatPersonName(studentName.split(RegExp(r'\s+')).first);
    final gradeYear = (app.insData?.studentInfo['grade_year'] ?? '').trim();
    final activeAssigns = app.activeAssignments;
    final nextLesson = TimetableService.findNextLesson(
      app.effectiveTimetableEntries,
      nowOverride: nowOverride,
    );
    final breakPeriod = TimetableService.activeBreakPeriod(
      nowOverride: nowOverride,
    );

    return Scaffold(
      appBar: ExpressiveAppBar(
        title: s.navCourses,
        overline: s.portalHeader,
        actions: [
          CircleActionButton(
            key: const ValueKey('courses_doc_scanner_btn'),
            icon: Icons.photo_camera_outlined,
            tooltip: s.docScannerTitle,
            backgroundColor: cs.primaryFixed,
            iconColor: cs.onPrimaryFixed,
            onPressed: () {
              AppHaptics.selection();
              Navigator.of(context).push(
                MaterialPageRoute(
                  builder: (_) => const DocumentScannerScreen(),
                ),
              );
            },
          ),
          const SizedBox(width: 8),
          CircleActionButton(
            icon: Icons.refresh_rounded,
            tooltip: s.refresh,
            loadingLabel: s.loadingLabel,
            loading: app.isSyncing,
            onPressed: () => app.syncCourses(),
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => app.syncCourses(),
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 28),
          children: [
            if (firstName.isNotEmpty) ...[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          s.welcomeBack,
                          style: tt.labelMedium?.copyWith(
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Semantics(
                          header: true,
                          child: Text(
                            s.helloUser(firstName),
                            maxLines: textScale > 1.3 ? 2 : 1,
                            overflow: TextOverflow.ellipsis,
                            style: tt.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (gradeYear.isNotEmpty) ...[
                    const SizedBox(width: 8),
                    ExpressivePill(
                      icon: Icons.school_outlined,
                      label: s.yearLabel(gradeYear),
                      backgroundColor: cs.primaryFixed,
                      foregroundColor: cs.onPrimaryFixed,
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 16),
            ],
            if (app.availableUpdate != null && !app.updateBannerDismissed) ...[
              ExpressiveCard(
                borderRadius: 20,
                color: cs.primaryFixed,
                padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                onTap: () {
                  AppHaptics.light();
                  showUpdateAvailableSheet(context, app.availableUpdate!);
                },
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(Icons.system_update_rounded,
                          color: cs.onPrimaryFixed, size: 22),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.updateAvailableBadge(
                                app.availableUpdate!.version),
                            style: tt.labelLarge?.copyWith(
                              color: cs.onPrimaryFixed,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            s.updateAvailableTitle,
                            style: tt.labelSmall?.copyWith(
                              color: cs.onPrimaryFixedVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      icon: Icon(Icons.close_rounded,
                          size: 18, color: cs.onPrimaryFixed),
                      onPressed: () {
                        AppHaptics.selection();
                        app.dismissUpdateBanner();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ] else if (app.isOtaPatchReady && !app.otaBannerDismissed) ...[
              ExpressiveCard(
                key: const ValueKey('ota_patch_banner'),
                borderRadius: 20,
                color: cs.tertiaryContainer,
                padding: const EdgeInsets.fromLTRB(14, 10, 6, 10),
                onTap: () {
                  AppHaptics.medium();
                  app.restartToApplyPatch();
                },
                child: Row(
                  children: [
                    ExcludeSemantics(
                      child: Icon(
                        Icons.restart_alt_rounded,
                        color: cs.onTertiaryContainer,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            s.otaPatchReadyTitle,
                            style: tt.labelLarge?.copyWith(
                              color: cs.onTertiaryContainer,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          Text(
                            s.otaPatchReadyBody,
                            style: tt.labelSmall?.copyWith(
                              color: cs.onTertiaryContainer,
                            ),
                          ),
                        ],
                      ),
                    ),
                    TextButton(
                      key: const ValueKey('ota_restart_btn'),
                      onPressed: () {
                        AppHaptics.medium();
                        app.restartToApplyPatch();
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: cs.onTertiaryContainer,
                        minimumSize: const Size(48, 48),
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                      ),
                      child: Text(
                        s.restartNowBtn,
                        style: tt.labelLarge?.copyWith(
                          color: cs.onTertiaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    IconButton(
                      key: const ValueKey('ota_dismiss_btn'),
                      tooltip: MaterialLocalizations.of(context)
                          .closeButtonTooltip,
                      constraints:
                          const BoxConstraints(minWidth: 48, minHeight: 48),
                      icon: Icon(
                        Icons.close_rounded,
                        size: 18,
                        color: cs.onTertiaryContainer,
                      ),
                      onPressed: () {
                        AppHaptics.selection();
                        app.dismissOtaBanner();
                      },
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
            ],
            if (hasPastCourses) ...[
              ExpressiveSegmentedControl<bool>(
                semanticsLabel: s.navCourses,
                activeColor: cs.primary,
                activeForeground: cs.onPrimary,
                segments: [
                  ExpressiveSegment(value: false, label: s.currentSemester),
                  ExpressiveSegment(value: true, label: s.allCourses),
                ],
                selected: app.settings.showAllCourses,
                onChanged: (val) => app.updateSettings(
                  app.settings.copyWith(showAllCourses: val),
                ),
              ),
              const SizedBox(height: 16),
            ],
            if (nextLesson != null || visible.isNotEmpty) ...[
              _buildNextClassCard(
                context: context,
                app: app,
                cs: cs,
                tt: tt,
                s: s,
                nextLesson: nextLesson,
                breakPeriod: breakPeriod,
              ),
              const SizedBox(height: 16),
            ],
            if (visible.isEmpty)
              Padding(
                padding: EdgeInsets.only(
                  top: MediaQuery.of(context).size.height * 0.14,
                  left: 16,
                  right: 16,
                ),
                child: Column(
                  children: [
                    SquircleIcon(
                      size: 68,
                      radius: 22,
                      iconSize: 34,
                      icon: Icons.menu_book_outlined,
                      backgroundColor: cs.surfaceContainerHigh,
                      iconColor: cs.onSurfaceVariant,
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.coursesEmpty,
                      textAlign: TextAlign.center,
                      style: tt.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                    ),
                  ],
                ),
              )
            else ...[
              for (int i = 0; i < visible.length; i++) ...[
                _buildCourseCard(
                  context: context,
                  app: app,
                  course: visible[i],
                  schedule: app.courseScheduleFor(visible[i]),
                  pendingCount: activeAssigns
                      .where(
                          (a) => a.courseId == visible[i].id && !a.isSubmitted)
                      .length,
                  cs: cs,
                  tt: tt,
                  s: s,
                ),
                if (i != visible.length - 1) const SizedBox(height: 12),
              ],
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  ExcludeSemantics(
                    child: Icon(
                      Icons.touch_app_outlined,
                      size: 14,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      s.tapCourseHint,
                      textAlign: TextAlign.center,
                      style: tt.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildNextClassCard({
    required BuildContext context,
    required AppState app,
    required ColorScheme cs,
    required TextTheme tt,
    required dynamic s,
    required (ScheduleEntry, String, int?)? nextLesson,
    required TimetableBreakPeriod? breakPeriod,
  }) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final String overline;
    final String title;
    final String timeText;
    final String roomText;
    final String? badge;
    final int? targetDayIdx;
    final IconData cardIcon;
    final bool isBreakCard;

    if (nextLesson != null) {
      final (entry, dayCode, minsUntil) = nextLesson;
      overline = (s.nextLesson as String).toUpperCase();
      title = entry.subject;
      roomText = entry.classrooms
          .map(TimetableService.cleanClassroomName)
          .where((r) => r.isNotEmpty)
          .join(', ');
      timeText = entry.periodStart;

      final dayIdx = TimetableService.dayNames.indexOf(dayCode);
      targetDayIdx = dayIdx >= 0 ? dayIdx : null;
      cardIcon = Icons.schedule_rounded;
      isBreakCard = false;

      if (minsUntil != null) {
        final raw = s.formatCountdown(minsUntil < 1 ? 1 : minsUntil) as String;
        badge = raw.isEmpty ? raw : raw[0].toUpperCase() + raw.substring(1);
      } else {
        badge = dayIdx >= 0 ? s.dayLabels[dayIdx] as String : dayCode;
      }
    } else {
      final hasSchedule = app.settings.timetableGroup.trim().isNotEmpty ||
          app.hasTimetableCustomizations;
      if (breakPeriod != null && hasSchedule) {
        final isExams = breakPeriod == TimetableBreakPeriod.exams;
        overline = isExams ? s.examWeekBadge as String : s.winterBreakBadge as String;
        title = isExams ? s.examWeekTitle as String : s.winterBreakTitle as String;
        timeText = isExams ? s.examWeekWish as String : s.winterBreakWish as String;
        cardIcon = isExams ? Icons.school_rounded : Icons.auto_awesome_rounded;
        isBreakCard = true;
      } else {
        overline = (s.nextLesson as String).toUpperCase();
        title = hasSchedule ? s.widgetNoUpcoming as String : s.selectGroup as String;
        timeText = '';
        cardIcon = Icons.schedule_rounded;
        isBreakCard = false;
      }
      roomText = '';
      badge = null;
      targetDayIdx = null;
    }

    final pill = badge == null
        ? null
        : ExpressivePill(
            label: badge,
            backgroundColor: cs.primaryFixed,
            foregroundColor: cs.onPrimaryFixedVariant,
            fontWeight: FontWeight.w700,
          );

    final infoColumn = MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            overline,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: tt.labelSmall?.copyWith(
              color: cs.onSurfaceVariant,
              letterSpacing: 0.6,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            title,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: tt.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          if (timeText.isNotEmpty || roomText.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text.rich(
              TextSpan(
                children: [
                  if (timeText.isNotEmpty)
                    TextSpan(
                      text: roomText.isNotEmpty ? '$timeText · ' : timeText,
                    ),
                  if (roomText.isNotEmpty) ...[
                    WidgetSpan(
                      alignment: PlaceholderAlignment.middle,
                      child: ExcludeSemantics(
                        child: Padding(
                          padding: const EdgeInsets.only(right: 4),
                          child: Icon(
                            Icons.meeting_room_outlined,
                            size: 14,
                            color: cs.onSurfaceVariant,
                          ),
                        ),
                      ),
                    ),
                    TextSpan(text: roomText),
                  ],
                ],
              ),
              maxLines: isBreakCard ? 3 : (textScale > 1.3 ? 2 : 1),
              overflow: TextOverflow.ellipsis,
              style: tt.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
          ],
        ],
      ),
    );

    final iconBox = ExcludeSemantics(
      child: SquircleIcon(
        size: 44,
        radius: 14,
        iconSize: 22,
        icon: cardIcon,
        backgroundColor: cs.primaryFixed,
        iconColor: cs.onPrimaryFixedVariant,
      ),
    );

    final chevron = ExcludeSemantics(
      child: Icon(
        Icons.chevron_right_rounded,
        size: 18,
        color: cs.onSurfaceVariant,
      ),
    );

    return Semantics(
      container: true,
      button: true,
      label: timeText.isNotEmpty ? '$overline, $title, $timeText' : '$overline, $title',
      hint: s.openTimetableHint,
      child: ExpressiveCard(
        key: const ValueKey('courses_glance_card'),
        borderRadius: 24,
        padding: const EdgeInsets.all(16),
        onTap: () {
          AppHaptics.light();
          app.openTab(2, timetableDay: targetDayIdx);
        },
        child: textScale > 1.3
            ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      iconBox,
                      const SizedBox(width: 14),
                      Expanded(child: infoColumn),
                      chevron,
                    ],
                  ),
                  if (pill != null) ...[
                    const SizedBox(height: 10),
                    pill,
                  ],
                ],
              )
            : Row(
                children: [
                  iconBox,
                  const SizedBox(width: 14),
                  Expanded(child: infoColumn),
                  if (pill != null) ...[
                    const SizedBox(width: 8),
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 120),
                      child: pill,
                    ),
                  ],
                  const SizedBox(width: 4),
                  chevron,
                ],
              ),
      ),
    );
  }

  Widget _buildCourseCard({
    required BuildContext context,
    required AppState app,
    required Course course,
    required CourseScheduleInfo? schedule,
    required int pendingCount,
    required ColorScheme cs,
    required TextTheme tt,
    required dynamic s,
  }) {
    final badgeCode = _courseBadgeCode(course);
    final professor = (schedule?.teacher.isNotEmpty == true)
        ? schedule!.teacher
        : course.professor.trim();
    final classroom = schedule?.classroomSummary ?? '';
    final slots = schedule?.scheduleSummary ?? '';
    final firstSlot =
        slots.isNotEmpty ? slots.split(',').first.trim() : '';
    final hasGrade =
        course.overviewGrade != null && course.overviewGrade!.trim().isNotEmpty;

    final statusIcon = pendingCount > 0
        ? Icons.assignment_outlined
        : Icons.check_circle_outline_rounded;
    final statusBase =
        pendingCount > 0 ? s.tasksDueCount(pendingCount) : s.allCaughtUp;
    final statusText =
        firstSlot.isNotEmpty ? '$statusBase • $firstSlot' : statusBase;

    void openCourse({int tab = 0}) {
      AppHaptics.light();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => CourseDetailScreen(course: course, initialTab: tab),
        ),
      );
    }

    void openSyllabusUrl() {
      AppHaptics.light();
      Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => SyllabusScreen(course: course),
        ),
      );
    }

    final textScale = MediaQuery.textScalerOf(context).scale(1.0);

    return FocusTraversalGroup(
      child: Semantics(
        container: true,
        child: ExpressiveCard(
          borderRadius: 24,
          padding: EdgeInsets.zero,
          onTap: () => openCourse(tab: 0),
          child: Stack(
            children: [
              Positioned(
                left: 0,
                top: 14,
                bottom: 14,
                child: Container(
                  width: 5,
                  decoration: BoxDecoration(
                    color: course.isCurrent ? cs.primary : cs.outlineVariant,
                    borderRadius: const BorderRadius.horizontal(
                      right: Radius.circular(6),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // 1. Top Metadata Row
                    Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            spacing: 6,
                            runSpacing: 6,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              ExpressivePill(
                                label: badgeCode,
                                backgroundColor: course.isCurrent
                                    ? cs.primaryFixed
                                    : cs.surfaceContainerHigh,
                                foregroundColor: course.isCurrent
                                    ? cs.onPrimaryFixed
                                    : cs.onSurfaceVariant,
                                fontWeight: FontWeight.w700,
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 11, vertical: 4),
                              ),
                              if (hasGrade)
                                ExpressivePill(
                                  label: course.overviewGrade!,
                                  semanticLabel:
                                      '${s.tabGrades}: ${course.overviewGrade!}',
                                  backgroundColor: cs.surfaceContainerLow,
                                  foregroundColor: cs.primary,
                                  fontWeight: FontWeight.w700,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                  onTap: () => openCourse(tab: 1),
                                )
                              else
                                ExpressivePill(
                                  label: course.isCurrent
                                      ? s.currentCourseTag
                                      : s.archiveTag,
                                  backgroundColor: cs.surfaceContainerLow,
                                  foregroundColor: cs.onSurfaceVariant,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 10, vertical: 4),
                                ),
                              if (hasGrade && !course.isCurrent)
                                ExpressivePill(
                                  label: s.archiveTag,
                                  backgroundColor: cs.surfaceContainerLow,
                                  foregroundColor: cs.onSurfaceVariant,
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 9, vertical: 4),
                                ),
                            ],
                          ),
                        ),
                        PopupMenuButton<int>(
                          tooltip:
                              '${course.name}: ${MaterialLocalizations.of(context).showMenuTooltip}',
                          style: IconButton.styleFrom(
                            minimumSize: const Size(48, 48),
                            tapTargetSize: MaterialTapTargetSize.padded,
                          ),
                          iconSize: 20,
                          icon: Icon(
                            Icons.more_vert_rounded,
                            size: 20,
                            color: cs.onSurfaceVariant,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          onSelected: (val) async {
                            if (val == 4) {
                              openSyllabusUrl();
                            } else if (val == 5 && professor.isNotEmpty) {
                              AppHaptics.medium();
                              await Clipboard.setData(
                                  ClipboardData(text: professor));
                              if (context.mounted) {
                                showQuickToast(
                                    context, s.copiedToast(professor));
                              }
                            } else {
                              openCourse(tab: val);
                            }
                          },
                          itemBuilder: (ctx) => [
                            PopupMenuItem<int>(
                              value: 0,
                              child: Row(
                                children: [
                                  Icon(Icons.assignment_outlined,
                                      size: 18, color: cs.onSurface),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(s.tabAssignments)),
                                ],
                              ),
                            ),
                            PopupMenuItem<int>(
                              value: 1,
                              child: Row(
                                children: [
                                  Icon(Icons.grade_outlined,
                                      size: 18, color: cs.onSurface),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(s.tabGrades)),
                                ],
                              ),
                            ),
                            PopupMenuItem<int>(
                              value: 2,
                              child: Row(
                                children: [
                                  Icon(Icons.fact_check_outlined,
                                      size: 18, color: cs.onSurface),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(s.tabAttendance)),
                                ],
                              ),
                            ),
                            PopupMenuItem<int>(
                              value: 3,
                              child: Row(
                                children: [
                                  Icon(Icons.folder_outlined,
                                      size: 18, color: cs.onSurface),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(s.tabFiles)),
                                ],
                              ),
                            ),
                            PopupMenuItem<int>(
                              value: 4,
                              child: Row(
                                children: [
                                  Icon(Icons.description_outlined,
                                      size: 18, color: cs.primary),
                                  const SizedBox(width: 10),
                                  Expanded(child: Text(s.syllabus)),
                                ],
                              ),
                            ),
                            if (professor.isNotEmpty)
                              PopupMenuItem<int>(
                                value: 5,
                                child: Row(
                                  children: [
                                    Icon(Icons.copy_rounded,
                                        size: 18, color: cs.onSurface),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        '${s.copyProfessorName}: $professor',
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),

                    // 2. Course Title
                    Semantics(
                      header: true,
                      child: Text(
                        course.name,
                        maxLines: textScale > 1.3 ? 4 : 2,
                        overflow: TextOverflow.ellipsis,
                        style: tt.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                          height: 1.25,
                        ),
                      ),
                    ),

                    // 3. Schedule & Instructor Row
                    if (professor.isNotEmpty ||
                        classroom.isNotEmpty ||
                        slots.isNotEmpty) ...[
                      const SizedBox(height: 6),
                      Wrap(
                        spacing: 12,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (professor.isNotEmpty)
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                ExcludeSemantics(
                                  child: Icon(
                                    Icons.person_outline_rounded,
                                    size: 15,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(width: 4),
                                Flexible(
                                  child: Text(
                                    professor,
                                    maxLines: textScale > 1.3 ? 2 : 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: tt.bodySmall?.copyWith(
                                      color: cs.onSurfaceVariant,
                                      fontWeight: FontWeight.w500,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          if (classroom.isNotEmpty || slots.isNotEmpty)
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 1),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  ExcludeSemantics(
                                    child: Icon(
                                      Icons.meeting_room_outlined,
                                      size: 15,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Flexible(
                                    child: Text(
                                      [
                                        if (classroom.isNotEmpty) classroom,
                                        if (slots.isNotEmpty) slots,
                                      ].join(' • '),
                                      maxLines: textScale > 1.3 ? 3 : 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: tt.bodySmall?.copyWith(
                                        color: cs.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 10),

                    // 4. Status Info Pill (non-interactive; card tap opens tab 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: cs.surfaceContainerLow,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              statusIcon,
                              size: 15,
                              color: cs.primary,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              statusText,
                              maxLines: textScale > 1.3 ? 2 : 1,
                              overflow: TextOverflow.ellipsis,
                              style: tt.labelMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),

                    // 5. Bottom Action Row
                    Container(
                      height: 1,
                      color: cs.outlineVariant.withValues(alpha: 0.25),
                    ),
                    const SizedBox(height: 6),
                    SizedBox(
                      width: double.infinity,
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          Semantics(
                            button: true,
                            label: '${course.name}: ${s.syllabus}',
                            excludeSemantics: true,
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(999),
                                onTap: openSyllabusUrl,
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  child: Center(
                                    widthFactor: 1.0,
                                    heightFactor: 1.0,
                                    child: Padding(
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 10, vertical: 8),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(
                                            Icons.description_outlined,
                                            size: 16,
                                            color: cs.onSurfaceVariant,
                                          ),
                                          const SizedBox(width: 5),
                                          Flexible(
                                            child: Text(
                                              s.syllabus,
                                              style: tt.labelMedium?.copyWith(
                                                color: cs.onSurfaceVariant,
                                                fontWeight: FontWeight.w600,
                                              ),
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
                          Semantics(
                            button: true,
                            label: '${course.name}: ${s.openCourseBtn}',
                            excludeSemantics: true,
                            child: Material(
                              color: Colors.transparent,
                              borderRadius: BorderRadius.circular(999),
                              child: InkWell(
                                onTap: () => openCourse(tab: 0),
                                borderRadius: BorderRadius.circular(999),
                                child: ConstrainedBox(
                                  constraints: const BoxConstraints(
                                    minWidth: 48,
                                    minHeight: 48,
                                  ),
                                  child: Center(
                                    widthFactor: 1.0,
                                    heightFactor: 1.0,
                                    child: Container(
                                      decoration: BoxDecoration(
                                        color: cs.primary,
                                        borderRadius:
                                            BorderRadius.circular(999),
                                      ),
                                      padding: const EdgeInsets.symmetric(
                                          horizontal: 14, vertical: 8),
                                      child: Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Flexible(
                                            child: Text(
                                              s.openCourseBtn,
                                              style: tt.labelMedium?.copyWith(
                                                color: cs.onPrimary,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                          const SizedBox(width: 6),
                                          Icon(
                                            Icons.arrow_forward_rounded,
                                            size: 15,
                                            color: cs.onPrimary,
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
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
