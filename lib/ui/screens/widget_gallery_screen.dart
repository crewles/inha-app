import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../services/timetable_service.dart';
import '../../services/update_service.dart';
import '../../state/app_state.dart';
import '../widgets/app_haptics.dart';
import '../widgets/expressive_widgets.dart';

/// Exact 1:1 mirror of `android/app/src/main/res/values/colors.xml`
/// and `android/app/src/main/res/values-night/colors.xml` (Material 3 / Material You).
class _WidgetPalette {
  final Color bg;
  final Color rowBg;
  final Color rowActiveBg;
  final Color text;
  final Color muted;
  final Color primary;
  final Color primaryAccent;
  final Color barInactive;
  final Color iconBg;
  final Color iconFg;
  final Color pillPrimaryBg;
  final Color pillPrimaryFg;
  final Color pillRoomBg;
  final Color pillRoomFg;
  final Color pillErrorBg;
  final Color pillErrorFg;
  final Color pillOkBg;
  final Color pillOkFg;
  final Color barUrgent;
  final Color dueUrgentBg;
  final Color dueUrgentFg;
  final Color barSoon;
  final Color dueSoonBg;
  final Color dueSoonFg;
  final Color barNormal;
  final Color dueNormalBg;
  final Color dueNormalFg;
  final Color progressTrack;
  final Color progressFill;
  final Color heroBg;
  final Color heroFg;
  final Color heroFgMuted;
  final Color heroChipBg;
  final Color heroChipFg;
  final List<Color> wallpaperFrame;
  final Color wallpaperBorder;

  const _WidgetPalette({
    required this.bg,
    required this.rowBg,
    required this.rowActiveBg,
    required this.text,
    required this.muted,
    required this.primary,
    required this.primaryAccent,
    required this.barInactive,
    required this.iconBg,
    required this.iconFg,
    required this.pillPrimaryBg,
    required this.pillPrimaryFg,
    required this.pillRoomBg,
    required this.pillRoomFg,
    required this.pillErrorBg,
    required this.pillErrorFg,
    required this.pillOkBg,
    required this.pillOkFg,
    required this.barUrgent,
    required this.dueUrgentBg,
    required this.dueUrgentFg,
    required this.barSoon,
    required this.dueSoonBg,
    required this.dueSoonFg,
    required this.barNormal,
    required this.dueNormalBg,
    required this.dueNormalFg,
    required this.progressTrack,
    required this.progressFill,
    required this.heroBg,
    required this.heroFg,
    required this.heroFgMuted,
    required this.heroChipBg,
    required this.heroChipFg,
    required this.wallpaperFrame,
    required this.wallpaperBorder,
  });

  static const light = _WidgetPalette(
    bg: Color(0xFFE7ECF8),
    rowBg: Color(0xFFFFFFFF),
    rowActiveBg: Color(0xFFDCE2FF),
    text: Color(0xFF141B2C),
    muted: Color(0xFF545D73),
    primary: Color(0xFF1D4ED8),
    primaryAccent: Color(0xFF1D4ED8),
    barInactive: Color(0xFFB8C4E6),
    iconBg: Color(0xFFDCE2FF),
    iconFg: Color(0xFF00164F),
    pillPrimaryBg: Color(0xFFDCE2FF),
    pillPrimaryFg: Color(0xFF00164F),
    pillRoomBg: Color(0xFFE0E7FA),
    pillRoomFg: Color(0xFF1E2E52),
    pillErrorBg: Color(0xFFFFDAD6),
    pillErrorFg: Color(0xFF93000A),
    pillOkBg: Color(0xFFD1F5DC),
    pillOkFg: Color(0xFF0F5132),
    barUrgent: Color(0xFFBA1A1A),
    dueUrgentBg: Color(0xFFFFDAD6),
    dueUrgentFg: Color(0xFF93000A),
    barSoon: Color(0xFFB45309),
    dueSoonBg: Color(0xFFFFE8C2),
    dueSoonFg: Color(0xFF6E3600),
    barNormal: Color(0xFF15803D),
    dueNormalBg: Color(0xFFD1F5DC),
    dueNormalFg: Color(0xFF0F5132),
    progressTrack: Color(0xFFD5DDF2),
    progressFill: Color(0xFF1D4ED8),
    heroBg: Color(0xFFCFD9FF),
    heroFg: Color(0xFF0B1B4A),
    heroFgMuted: Color(0xFF334982),
    heroChipBg: Color(0xFFB7C6FF),
    heroChipFg: Color(0xFF0B1B4A),
    wallpaperFrame: [Color(0xFFFAFBFD), Color(0xFFF0F4FC)],
    wallpaperBorder: Color(0xFFD8E0F2),
  );

  static const dark = _WidgetPalette(
    bg: Color(0xFF1A1F2E),
    rowBg: Color(0xFF252B3D),
    rowActiveBg: Color(0xFF1F356E),
    text: Color(0xFFEDF0FA),
    muted: Color(0xFFA9B2C9),
    primary: Color(0xFFB4C5FF),
    primaryAccent: Color(0xFFB4C5FF),
    barInactive: Color(0xFF444F6B),
    iconBg: Color(0xFF1F356E),
    iconFg: Color(0xFFDCE2FF),
    pillPrimaryBg: Color(0xFF1F356E),
    pillPrimaryFg: Color(0xFFDCE2FF),
    pillRoomBg: Color(0xFF2D364E),
    pillRoomFg: Color(0xFFD5DDF5),
    pillErrorBg: Color(0xFF5C1921),
    pillErrorFg: Color(0xFFFFDAD6),
    pillOkBg: Color(0xFF143E27),
    pillOkFg: Color(0xFFA6F0BE),
    barUrgent: Color(0xFFFFB4AB),
    dueUrgentBg: Color(0xFF5C1921),
    dueUrgentFg: Color(0xFFFFDAD6),
    barSoon: Color(0xFFFBBF24),
    dueSoonBg: Color(0xFF4A2F0B),
    dueSoonFg: Color(0xFFFFE0B2),
    barNormal: Color(0xFF6EE79A),
    dueNormalBg: Color(0xFF143E27),
    dueNormalFg: Color(0xFFA6F0BE),
    progressTrack: Color(0xFF31394F),
    progressFill: Color(0xFFB4C5FF),
    heroBg: Color(0xFF1F356E),
    heroFg: Color(0xFFEDF0FF),
    heroFgMuted: Color(0xFFB8C7F0),
    heroChipBg: Color(0xFF314988),
    heroChipFg: Color(0xFFEDF0FF),
    wallpaperFrame: [Color(0xFF0A0F1C), Color(0xFF121A30)],
    wallpaperBorder: Color(0xFF232C44),
  );
}

class WidgetGalleryScreen extends StatefulWidget {
  const WidgetGalleryScreen({super.key});

  @override
  State<WidgetGalleryScreen> createState() => _WidgetGalleryScreenState();
}

class _WidgetGalleryScreenState extends State<WidgetGalleryScreen> {
  static const List<String> _monthsEn = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];

  bool? _previewDark;

  Future<void> _pinWidget(
    BuildContext context,
    String key,
    dynamic s,
  ) async {
    AppHaptics.medium();
    final sent = await UpdateService.requestPinWidget(key);
    if (!context.mounted) return;
    showQuickToast(
      context,
      sent ? s.widgetPinSentToast : s.widgetPinFallbackToast,
    );
  }

  String _formatShortDue(int dueTs, String fallback, dynamic s) {
    if (dueTs <= 0) return fallback;
    final nowTashkent = TimetableService.nowTashkent();
    final today = DateTime.utc(
      nowTashkent.year,
      nowTashkent.month,
      nowTashkent.day,
    );
    final dueUtc = DateTime.fromMillisecondsSinceEpoch(
      dueTs * 1000,
      isUtc: true,
    ).add(const Duration(hours: 5));
    final dueDay = DateTime.utc(dueUtc.year, dueUtc.month, dueUtc.day);
    final diffDays = dueDay.difference(today).inDays;
    if (diffDays == 0) return s.widgetToday;
    if (diffDays == 1) return s.widgetTomorrow;
    if (diffDays >= 2 && diffDays <= 6) {
      return '$diffDays${s.isRu ? 'д' : 'd'}';
    }
    if (s.isRu) {
      final d = dueUtc.day.toString().padLeft(2, '0');
      final m = dueUtc.month.toString().padLeft(2, '0');
      return '$d.$m';
    }
    return '${_monthsEn[dueUtc.month - 1]} ${dueUtc.day}';
  }

  Widget _wallpaperFrame({
    required _WidgetPalette palette,
    required Widget child,
  }) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: palette.wallpaperFrame,
        ),
        borderRadius: BorderRadius.circular(34),
        border: Border.all(color: palette.wallpaperBorder, width: 1),
      ),
      child: child,
    );
  }

  Widget _widgetCardShell({
    required _WidgetPalette palette,
    required Widget child,
    double minHeight = 0,
  }) {
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.bg,
          borderRadius: BorderRadius.circular(28),
        ),
        child: child,
      ),
    );
  }

  Widget _squircleBadge({
    required Color bg,
    required Color fg,
    required IconData icon,
    double size = 36,
    double iconSize = 18,
  }) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: iconSize, color: fg),
    );
  }

  Widget _pill({
    required String label,
    required Color bg,
    required Color fg,
    double fontSize = 11,
    double radius = 999,
    EdgeInsetsGeometry padding =
        const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
  }) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: fg,
          fontSize: fontSize,
          height: 1.0,
          fontWeight: FontWeight.w700,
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

    final systemIsDark =
        MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final isDarkPreview = _previewDark ?? systemIsDark;
    final palette = isDarkPreview ? _WidgetPalette.dark : _WidgetPalette.light;

    final group = app.settings.timetableGroup.trim();
    final groupEntries = group.isEmpty
        ? <ScheduleEntry>[]
        : TimetableService.filterByClass(app.timetableEntries, group);
    final next = TimetableService.findNextLesson(groupEntries);

    final now = TimetableService.nowTashkent();
    final todayIdx = now.weekday - 1;
    final todayCode =
        todayIdx < 5 ? TimetableService.dayNames[todayIdx] : '';
    final todayLessons = todayCode.isEmpty
        ? <ScheduleEntry>[]
        : TimetableService.filterByDay(groupEntries, todayCode);

    final gpa = formatGpa(app.insData?.gpaInfo['gpa'] ?? '');
    final gpaNumeric = double.tryParse(gpa.replaceAll(',', '.')) ?? 0.0;
    final gpaRatio = (gpaNumeric.clamp(0.0, 4.5)) / 4.5;
    final acq = formatCredits(app.insData?.gpaInfo['credits_acquired'] ?? '');
    final att = formatCredits(app.insData?.gpaInfo['credits_attempted'] ?? '');
    final creditsValue = acq.isNotEmpty
        ? (att.isNotEmpty ? '$acq/$att' : acq)
        : '—';

    final pending = Assignment.sortForDisplay(
      app.activeAssignments.where((a) => !a.isSubmitted).toList(),
      pendingMode: true,
    );
    final nowSec = DateTime.now().millisecondsSinceEpoch ~/ 1000;

    return Scaffold(
      appBar: ExpressiveAppBar(
        title: s.widgetGalleryTitle,
        overline: s.portalHeader,
        showBack: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              s.widgetGallerySubtitle,
              style: tt.bodyMedium?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 14),
            Text(
              s.widgetPreviewToggleLabel,
              style: tt.labelMedium?.copyWith(
                color: cs.onSurfaceVariant,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 8),
            ExpressiveSegmentedControl<bool>(
              key: const ValueKey('widget_theme_toggle'),
              selected: isDarkPreview,
              onChanged: (v) {
                AppHaptics.selection();
                setState(() => _previewDark = v);
              },
              segments: [
                ExpressiveSegment(
                  value: false,
                  label: s.widgetPreviewLight,
                  icon: Icons.light_mode_rounded,
                ),
                ExpressiveSegment(
                  value: true,
                  label: s.widgetPreviewDark,
                  icon: Icons.dark_mode_rounded,
                ),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              key: const ValueKey('widget_system_theme_notice'),
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(
                  Icons.info_outline_rounded,
                  size: 15,
                  color: cs.onSurfaceVariant,
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    s.widgetSystemThemeNotice,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),

            // 1. Next Lecture Glance (4x2) — matches widget_next_lecture.xml
            _widgetSection(
              context: context,
              title: s.widgetNextLectureTitle,
              subtitle: s.widgetNextLectureDesc,
              sizeLabel: '4×2',
              widgetKey: 'next_lecture',
              preview: _wallpaperFrame(
                palette: palette,
                child: _buildNextLecturePreview(
                  palette: palette,
                  s: s,
                  group: group,
                  next: next,
                ),
              ),
              s: s,
              cs: cs,
              tt: tt,
            ),
            const SizedBox(height: 20),

            // 2. Today's Schedule (4x3) — matches widget_today_schedule.xml
            _widgetSection(
              context: context,
              title: s.widgetTodayScheduleTitle,
              subtitle: s.widgetTodayScheduleDesc,
              sizeLabel: '4×3',
              widgetKey: 'today_schedule',
              preview: _wallpaperFrame(
                palette: palette,
                child: _buildTodaySchedulePreview(
                  palette: palette,
                  s: s,
                  group: group,
                  todayIdx: todayIdx,
                  todayCode: todayCode,
                  todayLessons: todayLessons,
                  next: next,
                ),
              ),
              s: s,
              cs: cs,
              tt: tt,
            ),
            const SizedBox(height: 20),

            // 3. INS Academic (2x2) — matches widget_ins_academic.xml
            _widgetSection(
              context: context,
              title: s.widgetInsAcademicTitle,
              subtitle: s.widgetInsAcademicDesc,
              sizeLabel: '2×2',
              widgetKey: 'ins_academic',
              preview: _wallpaperFrame(
                palette: palette,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: SizedBox(
                    width: 184,
                    height: 176,
                    child: _buildInsAcademicPreview(
                      palette: palette,
                      s: s,
                      gpa: gpa,
                      gpaRatio: gpaRatio,
                      creditsValue: creditsValue,
                      courseCount: app.visibleCourses.length,
                    ),
                  ),
                ),
              ),
              s: s,
              cs: cs,
              tt: tt,
            ),
            const SizedBox(height: 20),

            // 4. Deadlines (4x3) — matches widget_deadlines.xml
            _widgetSection(
              context: context,
              title: s.widgetDeadlinesTitle,
              subtitle: s.widgetDeadlinesDesc,
              sizeLabel: '4×3',
              widgetKey: 'deadlines',
              preview: _wallpaperFrame(
                palette: palette,
                child: _buildDeadlinesPreview(
                  palette: palette,
                  s: s,
                  pending: pending,
                  nowSec: nowSec,
                ),
              ),
              s: s,
              cs: cs,
              tt: tt,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNextLecturePreview({
    required _WidgetPalette palette,
    required dynamic s,
    required String group,
    required (ScheduleEntry, String, int?)? next,
  }) {
    final badgeText = next == null
        ? s.widgetTimetableOverline
        : (next.$3 != null
            ? s.formatCountdown(next.$3!)
            : next.$2);
    final subjectText = next == null
        ? (group.isEmpty ? s.widgetSelectGroupApp : s.widgetNoUpcoming)
        : next.$1.subject;
    final roomText = next == null
        ? ''
        : next.$1.classrooms
            .map(TimetableService.cleanClassroomName)
            .where((e) => e.isNotEmpty)
            .join(', ');
    final teacherText = next == null
        ? s.widgetTapToOpen
        : (next.$1.teachers.isNotEmpty ? next.$1.teachers.first : '');

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 156),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.heroBg,
          borderRadius: BorderRadius.circular(28),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.fromLTRB(10, 5, 12, 5),
                  decoration: BoxDecoration(
                    color: palette.heroChipBg,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.access_time_rounded,
                        size: 14,
                        color: palette.heroChipFg,
                      ),
                      const SizedBox(width: 6),
                      Text(
                        badgeText,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.heroChipFg,
                          fontSize: 11.5,
                          height: 1.0,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                if (next != null)
                  Text(
                    '${next.$1.periodStart} – ${next.$1.periodEnd}',
                    style: TextStyle(
                      color: palette.heroFg,
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              s.widgetNextLectureOverline,
              maxLines: 1,
              style: TextStyle(
                color: palette.heroFgMuted,
                fontSize: 10.5,
                letterSpacing: 0.8,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              subjectText,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: palette.heroFg,
                fontSize: 19,
                height: 1.15,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (roomText.isNotEmpty) ...[
                  Container(
                    padding: const EdgeInsets.fromLTRB(9, 5, 10, 5),
                    decoration: BoxDecoration(
                      color: palette.heroChipBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: palette.heroChipFg,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          roomText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: palette.heroChipFg,
                            fontSize: 11.5,
                            height: 1.0,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Text(
                    teacherText,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: palette.heroFgMuted,
                      fontSize: 12,
                    ),
                  ),
                ),
                if (group.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: palette.heroChipBg,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      group,
                      maxLines: 1,
                      style: TextStyle(
                        color: palette.heroChipFg,
                        fontSize: 11,
                        height: 1.0,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTodaySchedulePreview({
    required _WidgetPalette palette,
    required dynamic s,
    required String group,
    required int todayIdx,
    required String todayCode,
    required List<ScheduleEntry> todayLessons,
    required (ScheduleEntry, String, int?)? next,
  }) {
    return _widgetCardShell(
      palette: palette,
      minHeight: todayLessons.isEmpty ? 164 : 210,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _squircleBadge(
                bg: palette.iconBg,
                fg: palette.iconFg,
                icon: Icons.calendar_today_rounded,
                size: 32,
                iconSize: 16,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      s.widgetDayName(todayIdx),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: palette.text,
                        fontSize: 14.5,
                        height: 1.1,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (group.isNotEmpty) ...[
                      const SizedBox(height: 2),
                      Text(
                        group,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: palette.muted,
                          fontSize: 11,
                          height: 1.0,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 8),
              _pill(
                label: s.widgetClassesPlural(todayLessons.length),
                bg: palette.pillPrimaryBg,
                fg: palette.pillPrimaryFg,
              ),
            ],
          ),
          if (todayLessons.isEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: palette.rowBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _squircleBadge(
                    bg: palette.iconBg,
                    fg: palette.iconFg,
                    icon: Icons.calendar_today_rounded,
                    size: 38,
                    iconSize: 18,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    group.isEmpty ? s.noGroupSelected : s.noLessonsToday,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    group.isEmpty
                        ? (s.isRu ? 'Нажмите, чтобы открыть приложение' : 'Tap to open app')
                        : (s.isRu ? 'Отдыхайте — день свободен' : 'Enjoy your free day'),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            const SizedBox(height: 4),
            for (final lesson in todayLessons.take(4)) ...[
              Builder(
                builder: (_) {
                  final isNextToday = next != null &&
                      next.$2 == todayCode &&
                      lesson.periodStart == next.$1.periodStart &&
                      lesson.subject == next.$1.subject;
                  return Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isNextToday ? palette.rowActiveBg : palette.rowBg,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 30,
                          decoration: BoxDecoration(
                            color: isNextToday
                                ? palette.primaryAccent
                                : palette.barInactive,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(width: 10),
                        SizedBox(
                          width: 44,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lesson.periodStart,
                                maxLines: 1,
                                style: TextStyle(
                                  color: palette.primary,
                                  fontSize: 12.5,
                                  height: 1.0,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                lesson.periodEnd,
                                maxLines: 1,
                                style: TextStyle(
                                  color: palette.muted,
                                  fontSize: 10.5,
                                  height: 1.0,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                lesson.subject,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: palette.text,
                                  fontSize: 13.5,
                                  height: 1.1,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (lesson.teachers.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  lesson.teachers.first,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.muted,
                                    fontSize: 11,
                                    height: 1.0,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (lesson.classrooms.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          _pill(
                            label: TimetableService.cleanClassroomName(
                                lesson.classrooms.first),
                            bg: palette.pillRoomBg,
                            fg: palette.pillRoomFg,
                            fontSize: 11,
                            radius: 999,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildInsAcademicPreview({
    required _WidgetPalette palette,
    required dynamic s,
    required String gpa,
    required double gpaRatio,
    required String creditsValue,
    required int courseCount,
  }) {
    return _widgetCardShell(
      palette: palette,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _squircleBadge(
                bg: palette.iconBg,
                fg: palette.iconFg,
                icon: Icons.school_rounded,
                size: 32,
                iconSize: 16,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'INS GPA',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 88),
                child: _pill(
                  label: s.widgetCoursesPlural(courseCount),
                  bg: palette.pillPrimaryBg,
                  fg: palette.pillPrimaryFg,
                  fontSize: 10.5,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                ),
              ),
            ],
          ),
          const Spacer(),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.baseline,
              textBaseline: TextBaseline.alphabetic,
              children: [
                Text(
                  gpa.isEmpty ? '—' : gpa,
                  style: TextStyle(
                    color: palette.primary,
                    fontSize: 36,
                    height: 1.0,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 5),
                Text(
                  '/ 4.5',
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const Spacer(),
          Row(
            children: [
              Expanded(
                child: Text(
                  s.creditsLabel,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 11.5,
                  ),
                ),
              ),
              Text(
                creditsValue,
                style: TextStyle(
                  color: palette.text,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 7),
          ClipRRect(
            borderRadius: BorderRadius.circular(99),
            child: LinearProgressIndicator(
              value: gpaRatio,
              minHeight: 8,
              backgroundColor: palette.progressTrack,
              valueColor: AlwaysStoppedAnimation<Color>(palette.progressFill),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDeadlinesPreview({
    required _WidgetPalette palette,
    required dynamic s,
    required List<Assignment> pending,
    required int nowSec,
  }) {
    final hasDue = pending.isNotEmpty;
    return _widgetCardShell(
      palette: palette,
      minHeight: hasDue ? 190 : 152,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _squircleBadge(
                bg: palette.iconBg,
                fg: palette.iconFg,
                icon: Icons.assignment_outlined,
                size: 30,
                iconSize: 15,
              ),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  s.widgetDeadlinesShortTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              _pill(
                label: s.widgetDuePlural(pending.length),
                bg: hasDue ? palette.pillErrorBg : palette.pillOkBg,
                fg: hasDue ? palette.pillErrorFg : palette.pillOkFg,
              ),
            ],
          ),
          if (!hasDue)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 12),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              decoration: BoxDecoration(
                color: palette.rowBg,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _squircleBadge(
                    bg: palette.pillOkBg,
                    fg: palette.pillOkFg,
                    icon: Icons.check_circle_rounded,
                    size: 38,
                    iconSize: 20,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    s.allCaughtUp,
                    style: TextStyle(
                      color: palette.text,
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    s.isRu ? 'Активных дедлайнов нет' : 'No pending assignments',
                    style: TextStyle(
                      color: palette.muted,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            )
          else ...[
            const SizedBox(height: 4),
            for (final a in pending.take(3)) ...[
              Builder(
                builder: (_) {
                  final diff = a.dueTimestamp - nowSec;
                  final isUrgent = a.dueTimestamp > 0 && diff <= 48 * 3600;
                  final isSoon =
                      !isUrgent && a.dueTimestamp > 0 && diff <= 7 * 86400;
                  final barColor = isUrgent
                      ? palette.barUrgent
                      : (isSoon ? palette.barSoon : palette.barNormal);
                  final dueBg = isUrgent
                      ? palette.dueUrgentBg
                      : (isSoon ? palette.dueSoonBg : palette.dueNormalBg);
                  final dueFg = isUrgent
                      ? palette.dueUrgentFg
                      : (isSoon ? palette.dueSoonFg : palette.dueNormalFg);
                  final dueLabel =
                      _formatShortDue(a.dueTimestamp, a.due, s);

                  return Container(
                    margin: const EdgeInsets.only(top: 8),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: palette.rowBg,
                      borderRadius: BorderRadius.circular(18),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 4,
                          height: 28,
                          decoration: BoxDecoration(
                            color: barColor,
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                a.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: palette.text,
                                  fontSize: 13.5,
                                  height: 1.1,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              if (a.courseName.isNotEmpty) ...[
                                const SizedBox(height: 2),
                                Text(
                                  a.courseName,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: palette.muted,
                                    fontSize: 11,
                                    height: 1.0,
                                  ),
                                ),
                              ],
                            ],
                          ),
                        ),
                        if (dueLabel.isNotEmpty) ...[
                          const SizedBox(width: 10),
                          _pill(
                            label: dueLabel,
                            bg: dueBg,
                            fg: dueFg,
                            fontSize: 11,
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                          ),
                        ],
                      ],
                    ),
                  );
                },
              ),
            ],
            if (pending.length > 3) ...[
              const SizedBox(height: 8),
              Center(
                child: Text(
                  s.isRu
                      ? '+${pending.length - 3} ещё'
                      : '+${pending.length - 3} more',
                  style: TextStyle(
                    color: palette.muted,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _widgetSection({
    required BuildContext context,
    required String title,
    required String subtitle,
    required String sizeLabel,
    required String widgetKey,
    required Widget preview,
    required dynamic s,
    required ColorScheme cs,
    required TextTheme tt,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Flexible(
                        child: Text(
                          title,
                          style: tt.titleSmall?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      ExpressivePill(
                        label: sizeLabel,
                        backgroundColor: cs.surfaceContainerHigh,
                        foregroundColor: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w700,
                      ),
                    ],
                  ),
                  Text(
                    subtitle,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            FilledButton.tonalIcon(
              key: ValueKey('pin_widget_$widgetKey'),
              onPressed: () => _pinWidget(context, widgetKey, s),
              style: FilledButton.styleFrom(
                backgroundColor: cs.primaryFixed,
                foregroundColor: cs.onPrimaryFixed,
                shape: const StadiumBorder(),
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              ),
              icon: const Icon(Icons.add_to_home_screen_rounded, size: 16),
              label: Text(
                s.addToHomeBtn,
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        preview,
      ],
    );
  }
}
