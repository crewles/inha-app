import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../models/models.dart';
import '../../services/eclass_service.dart';
import '../../state/app_state.dart';
import '../widgets/app_haptics.dart';
import '../widgets/expressive_widgets.dart';

class SyllabusScreen extends StatefulWidget {
  final Course course;

  const SyllabusScreen({super.key, required this.course});

  @override
  State<SyllabusScreen> createState() => _SyllabusScreenState();
}

class _SyllabusScreenState extends State<SyllabusScreen> {
  bool _loading = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _load(forceRefresh: false);
    });
  }

  Future<void> _load({bool forceRefresh = false}) async {
    final app = context.read<AppState>();
    if (_loading) return;
    setState(() => _loading = true);
    try {
      await app.loadSyllabus(widget.course.id, forceRefresh: forceRefresh);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _openInBrowser() async {
    AppHaptics.light();
    final uri = Uri.parse(EclassService.syllabusUrl(widget.course.id));
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _openAttachment(String url) async {
    AppHaptics.light();
    await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
  }

  Future<void> _copyField(String value, dynamic s) async {
    if (value.trim().isEmpty) return;
    AppHaptics.medium();
    await Clipboard.setData(ClipboardData(text: value));
    if (!mounted) return;
    showQuickToast(context, s.copiedToast(value));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    final s = app.s;
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final syllabus = app.syllabusByCourse[widget.course.id];
    final hasContent = syllabus != null && !syllabus.isEmpty;

    return Scaffold(
      appBar: ExpressiveAppBar(
        title: s.syllabus,
        overline: widget.course.name,
        showBack: true,
        actions: [
          CircleActionButton(
            key: const ValueKey('syllabus_refresh_btn'),
            icon: Icons.refresh_rounded,
            tooltip: s.refresh,
            loadingLabel: s.loadingLabel,
            loading: _loading,
            onPressed: () => _load(forceRefresh: true),
          ),
          const SizedBox(width: 8),
          CircleActionButton(
            key: const ValueKey('syllabus_browser_btn'),
            icon: Icons.open_in_new_rounded,
            tooltip: s.syllabusOpenInBrowser,
            onPressed: _openInBrowser,
          ),
        ],
      ),
      body: RefreshIndicator(
        onRefresh: () => _load(forceRefresh: true),
        child: _loading && !hasContent
            ? ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(
                    height: MediaQuery.sizeOf(context).height * 0.55,
                    child: Center(
                      child: CircularProgressIndicator(
                        semanticsLabel: s.loadingLabel,
                      ),
                    ),
                  ),
                ],
              )
            : !hasContent
                ? ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 28, 16, 32),
                    children: [
                      ExpressiveCard(
                        borderRadius: 24,
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            ExcludeSemantics(
                              child: SquircleIcon(
                                size: 56,
                                radius: 18,
                                iconSize: 28,
                                icon: Icons.description_outlined,
                                backgroundColor: cs.primaryFixed,
                                iconColor: cs.onPrimaryFixed,
                              ),
                            ),
                            const SizedBox(height: 16),
                            Semantics(
                              header: true,
                              child: Text(
                                s.syllabusEmptyTitle,
                                textAlign: TextAlign.center,
                                style: tt.titleMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            const SizedBox(height: 6),
                            Text(
                              s.syllabusEmptyDesc,
                              textAlign: TextAlign.center,
                              style: tt.bodyMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            const SizedBox(height: 18),
                            Wrap(
                              spacing: 10,
                              runSpacing: 10,
                              alignment: WrapAlignment.center,
                              children: [
                                FilledButton.icon(
                                  key: const ValueKey('syllabus_empty_retry'),
                                  onPressed: () => _load(forceRefresh: true),
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    shape: const StadiumBorder(),
                                  ),
                                  icon: const ExcludeSemantics(
                                    child: Icon(Icons.refresh_rounded, size: 18),
                                  ),
                                  label: Text(s.retryLabel),
                                ),
                                FilledButton.tonalIcon(
                                  key: const ValueKey('syllabus_empty_browser'),
                                  onPressed: _openInBrowser,
                                  style: FilledButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    shape: const StadiumBorder(),
                                  ),
                                  icon: const ExcludeSemantics(
                                    child: Icon(
                                      Icons.open_in_new_rounded,
                                      size: 18,
                                    ),
                                  ),
                                  label: Text(s.syllabusOpenInBrowser),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : SelectionArea(
                    child: ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: const EdgeInsets.fromLTRB(16, 14, 16, 32),
                      children: [
                        _buildHeaderCard(syllabus, cs, tt),
                        if (syllabus.infoFields.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _buildInfoCard(
                              syllabus.infoFields, s, cs, tt, textScale),
                        ],
                        if (syllabus.weights.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _buildWeightsCard(syllabus.weights, s, cs, tt),
                        ],
                        for (final sec in syllabus.sections) ...[
                          const SizedBox(height: 14),
                          _buildSectionCard(sec, cs, tt),
                        ],
                        if (syllabus.weeklyPlan.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _buildWeeklyPlanCard(
                              syllabus.weeklyPlan, s, cs, tt, textScale),
                        ],
                        if (syllabus.attachments.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          _buildAttachmentsCard(
                              syllabus.attachments, s, cs, tt),
                        ],
                        if (syllabus.fallbackText.trim().isNotEmpty) ...[
                          const SizedBox(height: 14),
                          ExpressiveCard(
                            borderRadius: 22,
                            padding: const EdgeInsets.all(18),
                            child: Text(
                              syllabus.fallbackText,
                              style: tt.bodyMedium?.copyWith(height: 1.5),
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
      ),
    );
  }

  Widget _buildHeaderCard(
    SyllabusData syllabus,
    ColorScheme cs,
    TextTheme tt,
  ) {
    final displayTitle =
        syllabus.title.isNotEmpty ? syllabus.title : widget.course.name;
    return ExpressiveCard(
      borderRadius: 24,
      padding: const EdgeInsets.all(18),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: SquircleIcon(
              size: 44,
              radius: 14,
              iconSize: 22,
              icon: Icons.description_outlined,
              backgroundColor: cs.primaryFixed,
              iconColor: cs.onPrimaryFixed,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Semantics(
                  header: true,
                  child: Text(
                    displayTitle,
                    style: tt.titleMedium?.copyWith(
                      fontWeight: FontWeight.w800,
                      height: 1.25,
                    ),
                  ),
                ),
                if (widget.course.professor.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    widget.course.professor,
                    style: tt.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard(
    List<SyllabusField> fields,
    dynamic s,
    ColorScheme cs,
    TextTheme tt,
    double textScale,
  ) {
    return ExpressiveCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              s.syllabusCourseInfo,
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < fields.length; i++) ...[
            if (i > 0)
              Divider(
                height: 16,
                thickness: 1,
                color: cs.outlineVariant.withValues(alpha: 0.45),
              ),
            InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () => _copyField(fields[i].value, s),
              child: ConstrainedBox(
                constraints: const BoxConstraints(minHeight: 48),
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: textScale > 1.3
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              fields[i].label,
                              style: tt.labelMedium?.copyWith(
                                color: cs.onSurfaceVariant,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 2),
                            Text(
                              fields[i].value,
                              style: tt.bodyMedium?.copyWith(
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        )
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                fields[i].label,
                                style: tt.labelMedium?.copyWith(
                                  color: cs.onSurfaceVariant,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              flex: 3,
                              child: Text(
                                fields[i].value,
                                style: tt.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWeightsCard(
    List<SyllabusWeight> weights,
    dynamic s,
    ColorScheme cs,
    TextTheme tt,
  ) {
    final palette = [
      cs.primary,
      cs.secondary,
      cs.tertiary,
      cs.primaryFixedDim,
      cs.secondaryFixedDim,
    ];
    return ExpressiveCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              s.syllabusWeightsTitle,
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < weights.length; i++) ...[
            if (i > 0) const SizedBox(height: 10),
            MergeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          weights[i].label,
                          style: tt.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Text(
                        '${weights[i].percentage.toStringAsFixed(weights[i].percentage % 1 == 0 ? 0 : 1)}%',
                        style: tt.labelLarge?.copyWith(
                          color: cs.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ExcludeSemantics(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(99),
                      child: LinearProgressIndicator(
                        value: (weights[i].percentage / 100.0).clamp(0.0, 1.0),
                        minHeight: 7,
                        backgroundColor: cs.surfaceContainerHigh,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          palette[i % palette.length],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSectionCard(
    SyllabusSection sec,
    ColorScheme cs,
    TextTheme tt,
  ) {
    return ExpressiveCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              sec.title,
              style: tt.titleSmall?.copyWith(
                color: cs.primary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            sec.body,
            style: tt.bodyMedium?.copyWith(height: 1.5),
          ),
        ],
      ),
    );
  }

  Widget _buildWeeklyPlanCard(
    List<SyllabusWeek> weeks,
    dynamic s,
    ColorScheme cs,
    TextTheme tt,
    double textScale,
  ) {
    return ExpressiveCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              s.syllabusWeeklyPlan,
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 12),
          for (int i = 0; i < weeks.length; i++) ...[
            if (i > 0)
              Divider(
                height: 18,
                thickness: 1,
                color: cs.outlineVariant.withValues(alpha: 0.45),
              ),
            MergeSemantics(
              child: textScale > 1.3
                  ? Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExpressivePill(
                          label: s.syllabusWeekBadge(weeks[i].week),
                          backgroundColor: cs.primaryFixed,
                          foregroundColor: cs.onPrimaryFixed,
                          fontWeight: FontWeight.w700,
                        ),
                        const SizedBox(height: 6),
                        Text(
                          weeks[i].topic,
                          style: tt.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        if (weeks[i].details.isNotEmpty) ...[
                          const SizedBox(height: 4),
                          Text(
                            weeks[i].details,
                            style: tt.bodySmall?.copyWith(
                              color: cs.onSurfaceVariant,
                              height: 1.45,
                            ),
                          ),
                        ],
                        if (weeks[i].tests.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          ExpressivePill(
                            icon: Icons.quiz_outlined,
                            label: weeks[i].tests,
                            backgroundColor: cs.secondaryFixed,
                            foregroundColor: cs.onSecondaryFixed,
                            fontWeight: FontWeight.w700,
                          ),
                        ],
                      ],
                    )
                  : Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ExpressivePill(
                          label: s.syllabusWeekBadge(weeks[i].week),
                          backgroundColor: cs.primaryFixed,
                          foregroundColor: cs.onPrimaryFixed,
                          fontWeight: FontWeight.w700,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                weeks[i].topic,
                                style: tt.bodyMedium?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              if (weeks[i].details.isNotEmpty) ...[
                                const SizedBox(height: 4),
                                Text(
                                  weeks[i].details,
                                  style: tt.bodySmall?.copyWith(
                                    color: cs.onSurfaceVariant,
                                    height: 1.45,
                                  ),
                                ),
                              ],
                              if (weeks[i].tests.isNotEmpty) ...[
                                const SizedBox(height: 6),
                                ExpressivePill(
                                  icon: Icons.quiz_outlined,
                                  label: weeks[i].tests,
                                  backgroundColor: cs.secondaryFixed,
                                  foregroundColor: cs.onSecondaryFixed,
                                  fontWeight: FontWeight.w700,
                                ),
                              ],
                            ],
                          ),
                        ),
                      ],
                    ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAttachmentsCard(
    List<SyllabusLink> attachments,
    dynamic s,
    ColorScheme cs,
    TextTheme tt,
  ) {
    return ExpressiveCard(
      borderRadius: 22,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            header: true,
            child: Text(
              s.syllabusAttachments,
              style: tt.titleSmall?.copyWith(fontWeight: FontWeight.w800),
            ),
          ),
          const SizedBox(height: 8),
          for (final link in attachments)
            Semantics(
              button: true,
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(12),
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _openAttachment(link.url),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 48),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 8,
                      ),
                      child: Row(
                        children: [
                          ExcludeSemantics(
                            child: Icon(
                              Icons.attach_file_rounded,
                              size: 18,
                              color: cs.primary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              link.label,
                              style: tt.bodyMedium?.copyWith(
                                color: cs.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          ExcludeSemantics(
                            child: Icon(
                              Icons.open_in_new_rounded,
                              size: 16,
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
      ),
    );
  }
}
