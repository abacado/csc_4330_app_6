import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/hobby.dart';
import '../theme/app_theme.dart';

/// Shared building blocks for the "Seed packet" look: flat surfaces with a
/// hairline edge, rectangular controls, and community packets with a
/// crimped top.

/// A soft wash of a hobby's tint, for badge and banner backgrounds.
Color pastel(Color tint, [double strength = 0.3]) => Color.alphaBlend(
  tint.withValues(alpha: AppColors.isDark ? strength * 1.1 : strength),
  AppColors.surface,
);

/// A version of a hobby's tint that stays readable on its own wash.
Color deepen(Color tint) => AppColors.isDark
    ? Color.lerp(tint, const Color(0xFFFFFFFF), 0.55)!
    : Color.lerp(tint, const Color(0xFF000000), 0.42)!;

/// Ink for text printed directly on a solid hobby tint.
Color onTint(Color tint) {
  const dark = Color(0xFF15120E);
  const light = Color(0xFFFFFFFF);
  double ratio(Color a, Color b) {
    final la = a.computeLuminance(), lb = b.computeLuminance();
    return (math.max(la, lb) + 0.05) / (math.min(la, lb) + 0.05);
  }

  return ratio(tint, light) >= ratio(tint, dark) ? light : dark;
}

/// Small section label. Sentence case, never tracked-out capitals.
TextStyle get eyebrowStyle => TextStyle(
  fontSize: 13,
  fontWeight: FontWeight.w700,
  fontVariations: fontAxes(weight: 700, width: 90),
  color: AppColors.inkMuted,
);

/// Compact button style, for buttons that sit in a row.
ButtonStyle pillStyle({
  Color? background,
  Color? foreground,
  double height = 44,
}) => FilledButton.styleFrom(
  minimumSize: Size(0, height),
  padding: const EdgeInsets.symmetric(horizontal: 16),
  backgroundColor: background ?? AppColors.moss,
  foregroundColor: foreground ?? AppColors.onMoss,
  elevation: 0,
  shape: RoundedRectangleBorder(
    borderRadius: BorderRadius.circular(AppRadius.md),
  ),
);

/// The crimped edge along the top of a seed packet.
class CrimpClipper extends CustomClipper<Path> {
  const CrimpClipper({this.tooth = 10, this.depth = 5, this.radius = 6});
  final double tooth, depth, radius;

  @override
  Path getClip(Size size) {
    final teeth = math.max(1, (size.width / tooth).round());
    final step = size.width / teeth;
    final path = Path()..moveTo(0, depth);
    for (var i = 0; i < teeth; i++) {
      path
        ..lineTo(step * i + step / 2, 0)
        ..lineTo(step * (i + 1), depth);
    }
    path
      ..lineTo(size.width, size.height - radius)
      ..quadraticBezierTo(
        size.width,
        size.height,
        size.width - radius,
        size.height,
      )
      ..lineTo(radius, size.height)
      ..quadraticBezierTo(0, size.height, 0, size.height - radius)
      ..close();
    return path;
  }

  @override
  bool shouldReclip(CrimpClipper oldClipper) =>
      oldClipper.tooth != tooth ||
      oldClipper.depth != depth ||
      oldClipper.radius != radius;
}

/// A solid block of colour with a crimped top, like a seed packet.
class SeedPacket extends StatelessWidget {
  const SeedPacket({
    super.key,
    required this.color,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 22, 18, 18),
    this.onTap,
    this.depth = 6,
  });

  final Color color;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final double depth;

  @override
  Widget build(BuildContext context) => ClipPath(
    clipper: CrimpClipper(depth: depth, tooth: depth * 2),
    child: Material(
      color: color,
      child: InkWell(
        onTap: onTap,
        splashColor: onTint(color).withValues(alpha: 0.12),
        highlightColor: onTint(color).withValues(alpha: 0.06),
        child: Padding(padding: padding, child: child),
      ),
    ),
  );
}

/// The sprout mark plus the wordmark.
class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.serif = false});

  /// Kept for older call sites; the wordmark is always the packet cut.
  final bool serif;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      SizedBox(
        width: 30,
        height: 34,
        child: ClipPath(
          clipper: const CrimpClipper(tooth: 6, depth: 4, radius: 4),
          child: ColoredBox(
            color: AppColors.moss,
            child: Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Icon(Icons.eco_rounded, size: 18, color: AppColors.onMoss),
            ),
          ),
        ),
      ),
      const SizedBox(width: 10),
      Flexible(
        child: Text(
          'skill sprout',
          maxLines: 1,
          overflow: TextOverflow.fade,
          softWrap: false,
          style: packetType(serif ? 26 : 22),
        ),
      ),
    ],
  );
}

/// A flat card with a hairline edge. Tappable when [onTap] is given.
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.color,
    this.radius = AppRadius.lg,
    this.padding = EdgeInsets.zero,
    this.onTap,
    this.outlined = true,
  });

  final Widget child;
  final Color? color;
  final double radius;
  final EdgeInsetsGeometry padding;
  final VoidCallback? onTap;
  final bool outlined;

  @override
  Widget build(BuildContext context) {
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(math.min(radius, AppRadius.lg)),
      side: outlined && color == null
          ? BorderSide(color: AppColors.line)
          : BorderSide.none,
    );
    return Material(
      color: color ?? AppColors.surface,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

/// Square icon button with a hairline edge (back, refresh, ...).
class SoftIconButton extends StatelessWidget {
  const SoftIconButton({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.onPressed,
    this.size = 44,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onPressed;
  final double size;

  @override
  Widget build(BuildContext context) => Tooltip(
    message: tooltip,
    child: Semantics(
      button: true,
      enabled: onPressed != null,
      child: Material(
        color: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          side: BorderSide(color: AppColors.line),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onPressed,
          child: SizedBox.square(
            dimension: size,
            child: Icon(
              icon,
              size: size * 0.46,
              color: onPressed == null ? AppColors.inkMuted : AppColors.ink,
            ),
          ),
        ),
      ),
    ),
  );
}

/// Small label ("Project", "Joined", "Local demo").
class PillTag extends StatelessWidget {
  const PillTag(
    this.label, {
    super.key,
    this.color,
    this.textColor,
    this.icon,
    this.height = 24,
  });

  final String label;
  final Color? color;
  final Color? textColor;
  final IconData? icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final fg = textColor ?? AppColors.mossDeep;
    return Container(
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      decoration: BoxDecoration(
        color: color ?? AppColors.sage,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 13, color: fg),
            const SizedBox(width: 4),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              fontVariations: fontAxes(weight: 700, width: 88),
              color: fg,
            ),
          ),
        ],
      ),
    );
  }
}

/// Round avatar with the person's initial.
class InitialAvatar extends StatelessWidget {
  const InitialAvatar(
    this.name, {
    super.key,
    this.size = 30,
    this.color,
    this.textColor,
  });

  final String name;
  final double size;
  final Color? color;
  final Color? textColor;

  @override
  Widget build(BuildContext context) {
    final trimmed = name.trim();
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: color ?? AppColors.blush,
        shape: BoxShape.circle,
      ),
      child: Text(
        trimmed.isEmpty ? '?' : trimmed[0].toUpperCase(),
        style: packetType(size * 0.5, color: textColor ?? AppColors.blushInk),
      ),
    );
  }
}

/// A hobby's icon on a solid chip of its tint.
class HobbyBadge extends StatelessWidget {
  const HobbyBadge(
    this.hobby, {
    super.key,
    this.size = 32,
    this.onPastel = false,
  });

  final Hobby hobby;
  final double size;

  /// Use a translucent chip when sitting on the hobby's own colour.
  final bool onPastel;

  @override
  Widget build(BuildContext context) => Container(
    width: size,
    height: size,
    decoration: BoxDecoration(
      color: onPastel
          ? onTint(hobby.tint).withValues(alpha: 0.16)
          : hobby.tint,
      borderRadius: BorderRadius.circular(size * 0.26),
    ),
    child: Icon(hobby.icon, size: size * 0.54, color: onTint(hobby.tint)),
  );
}

/// Pill-shaped segmented control.
class SegmentedPills extends StatelessWidget {
  const SegmentedPills({
    super.key,
    required this.options,
    required this.value,
    required this.onChanged,
    this.expand = false,
    this.semanticLabel,
  });

  final List<String> options;
  final String value;
  final ValueChanged<String>? onChanged;
  final bool expand;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    Widget segment(String option) {
      final selected = option == value;
      return Semantics(
        selected: selected,
        inMutuallyExclusiveGroup: true,
        button: true,
        child: Material(
          color: selected ? AppColors.moss : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onChanged == null ? null : () => onChanged!(option),
            child: Container(
              height: 40,
              alignment: Alignment.center,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                option,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  color: selected ? AppColors.onMoss : AppColors.inkMuted,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Semantics(
      label: semanticLabel,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.sunken,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
          children: [
            for (final option in options)
              if (expand)
                Expanded(child: segment(option))
              else
                segment(option),
          ],
        ),
      ),
    );
  }
}

/// A page header printed like the front of a seed packet: a crimped top,
/// a flat field of colour, a condensed headline and an optional subtitle.
/// [waves] and [sprig] are accepted for older call sites and ignored.
class WaveBanner extends StatelessWidget {
  const WaveBanner({
    super.key,
    required this.eyebrow,
    this.title,
    this.titleWidget,
    this.subtitle,
    this.background,
    this.waves = const [],
    this.eyebrowColor,
    this.subtitleColor,
    this.sprig = false,
    this.sprigSize = const Size(72, 108),
    this.leading,
    this.trailing,
    this.titleSize,
    this.minHeight = 0,
    this.radius = 8,
    this.padding = const EdgeInsets.fromLTRB(24, 30, 24, 24),
  });

  final String eyebrow;
  final String? title;
  final Widget? titleWidget;
  final String? subtitle;
  final Color? background;
  final List<Color> waves;
  final Color? eyebrowColor;
  final Color? subtitleColor;
  final bool sprig;
  final Size sprigSize;
  final Widget? leading;
  final Widget? trailing;
  final double? titleSize;
  final double minHeight;
  final double radius;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    final text = Theme.of(context).textTheme;
    final fill = background ?? AppColors.surface;
    final fg = background == null ? AppColors.ink : null;
    return ConstrainedBox(
      constraints: BoxConstraints(minHeight: minHeight),
      child: SeedPacket(
        color: fill,
        depth: 7,
        padding: padding,
        child: SizedBox(
          width: double.infinity,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              ?leading,
              if (eyebrow.isNotEmpty) ...[
                Text(
                  eyebrow,
                  style: eyebrowStyle.copyWith(
                    color: eyebrowColor ?? AppColors.inkMuted,
                  ),
                ),
                const SizedBox(height: 8),
              ],
              if (titleWidget != null)
                titleWidget!
              else if (title != null)
                Text(
                  title!,
                  style: packetType(titleSize ?? 32, color: fg ?? eyebrowColor),
                ),
              if (subtitle != null) ...[
                const SizedBox(height: 12),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Text(
                    subtitle!,
                    style: text.bodyMedium?.copyWith(
                      color: subtitleColor ?? AppColors.inkMuted,
                      fontSize: (titleSize ?? 30) > 40 ? 17 : 14.5,
                    ),
                  ),
                ),
              ],
              ?trailing,
            ],
          ),
        ),
      ),
    );
  }
}
