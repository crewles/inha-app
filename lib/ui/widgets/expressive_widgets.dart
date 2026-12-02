import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/strings.dart';
import 'app_haptics.dart';

class ExpressiveCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final Color? color;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final BorderSide? borderSide;

  const ExpressiveCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.borderRadius = 24,
    this.color,
    this.onTap,
    this.onLongPress,
    this.borderSide,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final radius = BorderRadius.circular(borderRadius);
    final bg = color ?? cs.surfaceContainerLowest;
    final side = borderSide ??
        (isDark
            ? BorderSide(
                color: cs.outlineVariant.withValues(alpha: 0.24),
                width: 1,
              )
            : BorderSide.none);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: radius,
        border: side == BorderSide.none ? null : Border.fromBorderSide(side),
        boxShadow: isDark
            ? null
            : const [
                BoxShadow(
                  color: Color(0x0D131B2E),
                  blurRadius: 14,
                  offset: Offset(0, 4),
                ),
                BoxShadow(
                  color: Color(0x05131B2E),
                  blurRadius: 3,
                  offset: Offset(0, 1),
                ),
              ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: (onTap != null || onLongPress != null)
            ? InkWell(
                onTap: onTap,
                onLongPress: onLongPress,
                borderRadius: radius,
                child: Padding(padding: padding, child: child),
              )
            : Padding(padding: padding, child: child),
      ),
    );
  }
}

class SquircleIcon extends StatelessWidget {
  final IconData icon;
  final Color backgroundColor;
  final Color iconColor;
  final double size;
  final double radius;
  final double iconSize;

  const SquircleIcon({
    super.key,
    required this.icon,
    required this.backgroundColor,
    required this.iconColor,
    this.size = 48,
    this.radius = 16,
    this.iconSize = 24,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Icon(icon, size: iconSize, color: iconColor),
    );
  }
}

class ExpressivePill extends StatelessWidget {
  final String label;
  final IconData? icon;
  final Color backgroundColor;
  final Color foregroundColor;
  final FontWeight fontWeight;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;
  final double fontSize;
  final String? semanticLabel;
  final String? semanticHint;
  final int? maxLines;
  final FocusNode? focusNode;

  const ExpressivePill({
    super.key,
    required this.label,
    required this.backgroundColor,
    required this.foregroundColor,
    this.icon,
    this.fontWeight = FontWeight.w600,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    this.onTap,
    this.onLongPress,
    this.fontSize = 11.5,
    this.semanticLabel,
    this.semanticHint,
    this.maxLines,
    this.focusNode,
  });

  @override
  Widget build(BuildContext context) {
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final effectiveMaxLines = maxLines ?? (textScale > 1.3 ? 2 : 1);

    final content = Padding(
      padding: padding,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            ExcludeSemantics(
              child: Icon(icon, size: 14, color: foregroundColor),
            ),
            const SizedBox(width: 5),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: effectiveMaxLines,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: foregroundColor,
                    fontWeight: fontWeight,
                    fontSize: fontSize,
                  ),
            ),
          ),
        ],
      ),
    );

    if (onTap != null || onLongPress != null) {
      return Semantics(
        button: true,
        label: semanticLabel,
        hint: semanticHint,
        excludeSemantics: semanticLabel != null,
        child: Material(
          color: Colors.transparent,
          borderRadius: BorderRadius.circular(999),
          child: InkWell(
            focusNode: focusNode,
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: BorderRadius.circular(999),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
              child: Center(
                widthFactor: 1.0,
                heightFactor: 1.0,
                child: Material(
                  color: backgroundColor,
                  shape: const StadiumBorder(),
                  clipBehavior: Clip.antiAlias,
                  child: content,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Material(
      color: backgroundColor,
      shape: const StadiumBorder(),
      clipBehavior: Clip.antiAlias,
      child: content,
    );
  }
}

class ExpressiveSegment<T> {
  final T value;
  final String label;
  final IconData? icon;
  final String? semanticLabel;

  const ExpressiveSegment({
    required this.value,
    required this.label,
    this.icon,
    this.semanticLabel,
  });
}

class ExpressiveSegmentedControl<T> extends StatelessWidget {
  final List<ExpressiveSegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final bool expand;
  final bool scrollable;
  final Color? activeColor;
  final Color? activeForeground;
  final EdgeInsetsGeometry itemPadding;
  final String? semanticsLabel;

  const ExpressiveSegmentedControl({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.expand = true,
    this.scrollable = false,
    this.activeColor,
    this.activeForeground,
    this.itemPadding = const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
    this.semanticsLabel,
  });

  void _stepSelection(int delta) {
    if (segments.length < 2) return;
    final idx = segments.indexWhere((s) => s.value == selected);
    if (idx < 0) return;
    final nextIdx = (idx + delta + segments.length) % segments.length;
    AppHaptics.selection();
    onChanged(segments[nextIdx].value);
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final activeBg = activeColor ?? cs.primary;
    final activeFg = activeForeground ?? cs.onPrimary;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final highContrast = MediaQuery.highContrastOf(context);
    final useExpand = expand && !scrollable;

    final row = Row(
      mainAxisSize: useExpand ? MainAxisSize.max : MainAxisSize.min,
      children: segments.map((seg) {
        final isSelected = seg.value == selected;
        final pill = Semantics(
          button: true,
          selected: isSelected,
          inMutuallyExclusiveGroup: true,
          label: seg.semanticLabel,
          child: ExcludeSemantics(
            excluding: seg.semanticLabel != null,
            child: Material(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: () {
                  if (!isSelected) {
                    AppHaptics.selection();
                    onChanged(seg.value);
                  }
                },
                borderRadius: BorderRadius.circular(999),
                overlayColor: WidgetStateProperty.resolveWith((states) {
                  if (states.contains(WidgetState.focused)) {
                    return (isSelected ? activeFg : cs.onSurface)
                        .withValues(alpha: 0.18);
                  }
                  return null;
                }),
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(minWidth: 48, minHeight: 48),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Center(
                      widthFactor: useExpand ? null : 1.0,
                      heightFactor: 1.0,
                      child: AnimatedContainer(
                        width: useExpand ? double.infinity : null,
                        duration: const Duration(milliseconds: 180),
                        curve: Curves.easeOutCubic,
                        padding: itemPadding,
                        decoration: BoxDecoration(
                          color: isSelected ? activeBg : Colors.transparent,
                          borderRadius: BorderRadius.circular(999),
                          border: isSelected && highContrast
                              ? Border.all(
                                  color: activeFg.withValues(alpha: 0.45))
                              : null,
                          boxShadow: isSelected
                              ? [
                                  BoxShadow(
                                    color: activeBg.withValues(alpha: 0.2),
                                    blurRadius: 6,
                                    offset: const Offset(0, 2),
                                  ),
                                ]
                              : null,
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            if (seg.icon != null) ...[
                              ExcludeSemantics(
                                child: Icon(
                                  seg.icon,
                                  size: 16,
                                  color: isSelected
                                      ? activeFg
                                      : cs.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(width: 5),
                            ],
                            Flexible(
                              child: Text(
                                seg.label,
                                maxLines: textScale > 1.3 ? 2 : 1,
                                textAlign: TextAlign.center,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(context)
                                    .textTheme
                                    .labelMedium
                                    ?.copyWith(
                                      color: isSelected
                                          ? activeFg
                                          : cs.onSurfaceVariant,
                                      fontWeight: isSelected
                                          ? FontWeight.w700
                                          : FontWeight.w600,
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
          ),
        );
        return useExpand ? Expanded(child: pill) : pill;
      }).toList(),
    );

    return Semantics(
      container: true,
      label: semanticsLabel,
      child: FocusTraversalGroup(
        child: CallbackShortcuts(
          bindings: {
            const SingleActivator(LogicalKeyboardKey.arrowLeft): () =>
                _stepSelection(-1),
            const SingleActivator(LogicalKeyboardKey.arrowRight): () =>
                _stepSelection(1),
          },
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned.fill(
                top: 5,
                bottom: 5,
                child: IgnorePointer(
                  child: DecoratedBox(
                    decoration: BoxDecoration(
                      color: cs.surfaceContainer,
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: cs.outlineVariant),
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: scrollable
                    ? SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: row,
                      )
                    : row,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class InhaEmblem extends StatelessWidget {
  final double size;
  final double radius;
  final bool showVerifiedBadge;

  const InhaEmblem({
    super.key,
    this.size = 40,
    this.radius = 12,
    this.showVerifiedBadge = false,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final emblem = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: cs.primaryFixed,
        borderRadius: BorderRadius.circular(radius),
      ),
      child: Center(
        child: Container(
          width: size * 0.72,
          height: size * 0.72,
          decoration: BoxDecoration(
            color: cs.surfaceContainerLowest,
            borderRadius: BorderRadius.circular(radius * 0.65),
            border: Border.all(
              color: cs.primary.withValues(alpha: 0.18),
              width: 1.5,
            ),
          ),
          child: Icon(
            Icons.school_rounded,
            size: size * 0.44,
            color: cs.primary,
          ),
        ),
      ),
    );

    if (!showVerifiedBadge) return ExcludeSemantics(child: emblem);

    return ExcludeSemantics(
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          emblem,
          Positioned(
            right: -3,
            bottom: -3,
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: cs.primary,
                shape: BoxShape.circle,
                border: Border.all(color: cs.surface, width: 2.5),
              ),
              child: Icon(Icons.check_rounded, size: 12, color: cs.onPrimary),
            ),
          ),
        ],
      ),
    );
  }
}

class ExpressiveAppBar extends StatelessWidget implements PreferredSizeWidget {
  final String title;
  final String overline;
  final bool showBack;
  final List<Widget>? actions;

  const ExpressiveAppBar({
    super.key,
    required this.title,
    this.overline = 'IUT PORTAL',
    this.showBack = false,
    this.actions,
  });

  @override
  Size get preferredSize => const Size.fromHeight(64);

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0);
    final showOverline = textScale <= 1.35;

    return AppBar(
      toolbarHeight: 63,
      automaticallyImplyLeading: false,
      titleSpacing: showBack ? 4 : 16,
      leading: showBack
          ? IconButton(
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              icon: const Icon(Icons.arrow_back_rounded),
              onPressed: () => Navigator.of(context).maybePop(),
            )
          : null,
      title: Row(
        children: [
          const ExcludeSemantics(child: InhaEmblem(size: 36, radius: 11)),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                if (showOverline)
                  Text(
                    overline,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.labelSmall?.copyWith(
                          color: cs.primary,
                          letterSpacing: 0.9,
                          fontWeight: FontWeight.w700,
                        ),
                  ),
                Semantics(
                  header: true,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      maxLines: 1,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w700,
                          ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        if (actions != null) ...actions!,
        const SizedBox(width: 8),
      ],
      bottom: PreferredSize(
        preferredSize: const Size.fromHeight(1),
        child: Container(
          height: 1,
          color: cs.outlineVariant.withValues(alpha: 0.35),
        ),
      ),
    );
  }
}

class CircleActionButton extends StatelessWidget {
  final IconData icon;
  final String? tooltip;
  final VoidCallback? onPressed;
  final bool loading;
  final Color? backgroundColor;
  final Color? iconColor;
  final FocusNode? focusNode;
  final String? loadingLabel;

  const CircleActionButton({
    super.key,
    required this.icon,
    this.tooltip,
    this.onPressed,
    this.loading = false,
    this.backgroundColor,
    this.iconColor,
    this.focusNode,
    this.loadingLabel,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = backgroundColor ?? cs.surfaceContainerHigh;
    final fg = iconColor ?? cs.onSurfaceVariant;
    final enabled = !loading && onPressed != null;

    final visualCircle = Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(color: bg, shape: BoxShape.circle),
      child: Center(
        child: loading
            ? SizedBox(
                width: 18,
                height: 18,
                child: ExcludeSemantics(
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: cs.primary,
                  ),
                ),
              )
            : ExcludeSemantics(child: Icon(icon, size: 20, color: fg)),
      ),
    );

    final btn = Semantics(
      button: true,
      enabled: enabled,
      label: tooltip,
      value: loading ? (loadingLabel ?? 'Loading') : null,
      child: Material(
        color: Colors.transparent,
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          focusNode: focusNode,
          customBorder: const CircleBorder(),
          onTap: onPressed == null
              ? null
              : () {
                  if (!loading) onPressed!();
                },
          child: ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            child: Center(child: visualCircle),
          ),
        ),
      ),
    );

    if (tooltip != null && tooltip!.isNotEmpty) {
      return Tooltip(
        message: tooltip!,
        excludeFromSemantics: true,
        child: btn,
      );
    }
    return btn;
  }
}

class HeroGradientCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double borderRadius;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const HeroGradientCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = 28,
    this.onTap,
    this.onLongPress,
  });

  static Color _ensureDarkStop(Color candidate, Color fallbackDeep) {
    if (candidate.computeLuminance() <= 0.14) {
      return candidate;
    }
    return Color.lerp(candidate, fallbackDeep, 0.78)!;
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final c1 = isDark
        ? Color.lerp(cs.primaryContainer, const Color(0xFF002475), 0.45)!
        : _ensureDarkStop(cs.primary, const Color(0xFF0037B0));
    final c2 = isDark
        ? Color.lerp(cs.primaryContainer, const Color(0xFF1741B5), 0.35)!
        : _ensureDarkStop(cs.primaryContainer, const Color(0xFF1D4ED8));
    final c3 = isDark
        ? Color.lerp(cs.secondaryContainer, const Color(0xFF004C7A), 0.55)!
        : _ensureDarkStop(cs.secondary, const Color(0xFF006398));

    final inner = Stack(
      children: [
        Positioned(
          right: -28,
          top: -28,
          child: Container(
            width: 140,
            height: 140,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.1),
            ),
          ),
        ),
        Positioned(
          left: -24,
          bottom: -36,
          child: Container(
            width: 116,
            height: 116,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.08),
            ),
          ),
        ),
        Padding(padding: padding, child: child),
      ],
    );

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(borderRadius),
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c1, c2, c3],
        ),
        boxShadow: [
          BoxShadow(
            color: c2.withValues(alpha: isDark ? 0.32 : 0.24),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(borderRadius),
        child: (onTap != null || onLongPress != null)
            ? Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: onTap,
                  onLongPress: onLongPress,
                  borderRadius: BorderRadius.circular(borderRadius),
                  splashColor: Colors.white.withValues(alpha: 0.16),
                  highlightColor: Colors.white.withValues(alpha: 0.08),
                  focusColor: Colors.white.withValues(alpha: 0.24),
                  child: inner,
                ),
              )
            : inner,
      ),
    );
  }
}

class InitialsAvatar extends StatelessWidget {
  final String name;
  final String? imagePath;
  final double size;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final bool showVerifiedBadge;
  final IconData? badgeIcon;

  const InitialsAvatar({
    super.key,
    required this.name,
    this.imagePath,
    this.size = 44,
    this.backgroundColor,
    this.foregroundColor,
    this.showVerifiedBadge = false,
    this.badgeIcon,
  });

  String get _initials {
    final cleaned = name.trim();
    if (cleaned.isEmpty) return '';
    final parts =
        cleaned.split(RegExp(r'\s+')).where((p) => p.isNotEmpty).toList();
    if (parts.length >= 2) {
      return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    }
    return parts.first[0].toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final bg = backgroundColor ?? cs.primaryFixed;
    final fg = foregroundColor ?? cs.onPrimaryFixed;
    final initials = _initials;

    final fallback = ExcludeSemantics(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(4),
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: initials.isEmpty
                ? Icon(Icons.person_rounded, size: size * 0.55, color: fg)
                : Text(
                    initials,
                    style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w800,
                          fontSize: size * 0.36,
                        ),
                  ),
          ),
        ),
      ),
    );

    final hasFile = imagePath != null && imagePath!.isNotEmpty;

    final circle = Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: bg,
        shape: BoxShape.circle,
      ),
      child: hasFile
          ? ClipOval(
              child: Image.file(
                File(imagePath!),
                key: ValueKey(imagePath),
                width: size,
                height: size,
                fit: BoxFit.cover,
                excludeFromSemantics: true,
                errorBuilder: (_, __, ___) => fallback,
              ),
            )
          : fallback,
    );

    if (!showVerifiedBadge && badgeIcon == null) return circle;

    final badgeSize = badgeIcon != null ? 18.0 : 16.0;
    final iconSize = badgeIcon != null ? 11.0 : 10.0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        circle,
        Positioned(
          right: -1,
          bottom: -1,
          child: Container(
            width: badgeSize,
            height: badgeSize,
            decoration: BoxDecoration(
              color: cs.primary,
              shape: BoxShape.circle,
              border: Border.all(color: cs.surfaceContainerLowest, width: 2),
            ),
            child: Icon(
              badgeIcon ?? Icons.check_rounded,
              size: iconSize,
              color: cs.onPrimary,
            ),
          ),
        ),
      ],
    );
  }
}

String formatFileSize(int bytes) {
  if (bytes <= 0) return '0 B';
  if (bytes < 1024) return '$bytes B';
  if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(0)} KB';
  return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
}

IconData iconForFileName(String name) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.pdf')) return Icons.picture_as_pdf_rounded;
  if (lower.endsWith('.zip') ||
      lower.endsWith('.rar') ||
      lower.endsWith('.7z')) {
    return Icons.folder_zip_rounded;
  }
  if (lower.endsWith('.ppt') || lower.endsWith('.pptx')) {
    return Icons.slideshow_rounded;
  }
  if (lower.endsWith('.doc') || lower.endsWith('.docx')) {
    return Icons.description_rounded;
  }
  if (lower.endsWith('.xls') ||
      lower.endsWith('.xlsx') ||
      lower.endsWith('.csv')) {
    return Icons.table_chart_rounded;
  }
  if (lower.endsWith('.cpp') ||
      lower.endsWith('.c') ||
      lower.endsWith('.py') ||
      lower.endsWith('.dart') ||
      lower.endsWith('.java') ||
      lower.endsWith('.js') ||
      lower.endsWith('.json')) {
    return Icons.code_rounded;
  }
  if (lower.endsWith('.png') ||
      lower.endsWith('.jpg') ||
      lower.endsWith('.jpeg') ||
      lower.endsWith('.webp')) {
    return Icons.image_rounded;
  }
  return Icons.insert_drive_file_rounded;
}

Color colorForFileName(String name, ColorScheme cs) {
  final lower = name.toLowerCase();
  if (lower.endsWith('.pdf')) return cs.error;
  if (lower.endsWith('.zip') ||
      lower.endsWith('.rar') ||
      lower.endsWith('.7z')) {
    return cs.primary;
  }
  if (lower.endsWith('.ppt') || lower.endsWith('.pptx')) return cs.tertiary;
  return cs.secondary;
}

String formatRelativeTime(int epochMs, S s) {
  if (epochMs <= 0) return '';
  final diff =
      DateTime.now().difference(DateTime.fromMillisecondsSinceEpoch(epochMs));
  if (diff.inMinutes < 1) return s.justNow;
  if (diff.inHours < 1) return s.minutesAgo(diff.inMinutes);
  if (diff.inDays < 1) return s.hoursAgo(diff.inHours);
  return s.daysAgo(diff.inDays);
}

String formatGpa(String raw) {
  final clean = raw.trim();
  if (clean.isEmpty) return '';
  final parsed = double.tryParse(clean.replaceAll(',', '.'));
  if (parsed == null) return clean;
  return parsed.toStringAsFixed(2);
}

String formatCredits(String raw) {
  final clean = raw.trim();
  if (clean.isEmpty) return '';
  final parsed = double.tryParse(clean.replaceAll(',', '.'));
  if (parsed == null) return clean;
  if (parsed == parsed.roundToDouble()) return parsed.round().toString();
  return parsed
      .toStringAsFixed(2)
      .replaceAll(RegExp(r'0+$'), '')
      .replaceAll(RegExp(r'\.$'), '');
}

String formatPersonName(String raw) {
  final collapsed = raw.trim().replaceAll(RegExp(r'\s+'), ' ');
  if (collapsed.isEmpty) return '';

  String titleSegment(String seg) {
    if (seg.isEmpty) return seg;
    return seg[0].toUpperCase() + seg.substring(1).toLowerCase();
  }

  return collapsed.split(' ').map((word) {
    final isAllUpper = word == word.toUpperCase() && word != word.toLowerCase();
    final isAllLower = word == word.toLowerCase() && word != word.toUpperCase();
    if (!isAllUpper && !isAllLower) return word;
    return word.split('-').map(titleSegment).join('-');
  }).join(' ');
}

void showQuickToast(
  BuildContext context,
  String message, {
  String? actionLabel,
  VoidCallback? onAction,
  Duration duration = const Duration(milliseconds: 1800),
}) {
  final messenger = ScaffoldMessenger.maybeOf(context);
  if (messenger == null) return;
  messenger.clearSnackBars();
  final cs = Theme.of(context).colorScheme;
  final accessible = MediaQuery.maybeAccessibleNavigationOf(context) ?? false;
  final effectiveDuration = (actionLabel != null && onAction != null)
      ? Duration(milliseconds: accessible ? 6000 : 4000)
      : (accessible && duration.inMilliseconds < 4000
          ? const Duration(milliseconds: 4000)
          : duration);
  messenger.showSnackBar(
    SnackBar(
      duration: effectiveDuration,
      behavior: SnackBarBehavior.floating,
      dismissDirection: DismissDirection.horizontal,
      margin: const EdgeInsets.fromLTRB(16, 0, 16, 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      content: (actionLabel != null && onAction != null)
          ? Row(
              children: [
                Expanded(child: Text(message)),
                TextButton(
                  style: TextButton.styleFrom(
                    foregroundColor: cs.inversePrimary,
                    padding: const EdgeInsets.symmetric(horizontal: 12),
                    minimumSize: const Size(48, 48),
                    tapTargetSize: MaterialTapTargetSize.padded,
                  ),
                  onPressed: () {
                    messenger.hideCurrentSnackBar();
                    onAction();
                  },
                  child: Text(
                    actionLabel,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ],
            )
          : Text(message),
    ),
  );
}
