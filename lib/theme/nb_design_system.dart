// ─────────────────────────────────────────────────────────────────────────────
// GREYOUT — ELECTRIC NEO-BRUTALIST UNDERGROUND DESIGN SYSTEM
// NEO-BRUTALISM × ELECTRIC UNDERGROUND CLUB CULTURE
// ─────────────────────────────────────────────────────────────────────────────

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'app_colors.dart';

/// Central design token system for the GreyOut Electric Neo-Brutalist Underground theme.
class NB {
  NB._();

  // ── High-Voltage Underground Palette ─────────────────────────────────────
  static const electricPurple = Color(0xFF7C3AED);
  static const purpleLight = Color(0xFFD2BBFF);
  static const purpleDark = Color(0xFF5A00C6);
  static const hotPink = Color(0xFFFF2E93);
  static const hotPinkContainer = Color(0xFFC8006E);
  static const hotPinkTint = Color(0xFFFFB0C9);
  static const acidYellow = Color(0xFFE0FE10);
  static const acidLime = Color(0xFFD3F000);
  static const cobaltBlue = Color(0xFF2563EB);
  static const mintGreen = Color(0xFF10B981);
  static const deepBlack = Color(0xFF000000);
  static const canvasBlack = Color(0xFF0F0F14);
  static const offWhite = Color(0xFFFFFDF5);
  static const warmOffWhite = Color(0xFFFFFDF5);
  static const warmCream = Color(0xFFF5F0EA);
  static const atriumPink = Color(0xFFB9798C);
  static const atriumCream = Color(0xFFF8F4F2);
  static const atriumBorder = Color(0xFFE9DFE1);
  static const atriumDeep = Color(0xFF563C46);

  // ── Theme-Aware Underground / Light Surfaces ─────────────────────────────
  static Color get surfaceLowest =>
      AppColors.isDarkMode ? const Color(0xFF0E0E13) : Colors.white;
  static Color get surfaceBase =>
      AppColors.isDarkMode ? const Color(0xFF131318) : offWhite;
  static Color get surfaceCard =>
      AppColors.isDarkMode ? const Color(0xFF181820) : Colors.white;
  static Color get surfaceLow =>
      AppColors.isDarkMode ? const Color(0xFF1B1B22) : const Color(0xFFF7F4EC);
  static Color get surfaceContainer =>
      AppColors.isDarkMode ? const Color(0xFF23222C) : const Color(0xFFEDE8DC);
  static Color get surfaceHigh =>
      AppColors.isDarkMode ? const Color(0xFF2F2E3B) : const Color(0xFFE0DACB);
  static Color get surfaceHighest =>
      AppColors.isDarkMode ? const Color(0xFF3C3B4A) : const Color(0xFFD2CBB8);
  static Color get outlineVariant =>
      AppColors.isDarkMode ? const Color(0xFF6B627A) : const Color(0xFF6F687A);

  // ── Backgrounds ──────────────────────────────────────────────────────────
  static Color get bg => surfaceBase;
  static Color get bgDark => const Color(0xFF131318);
  static Color get bgLight => offWhite;

  // ── Cards ─────────────────────────────────────────────────────────────────
  static Color get card => surfaceCard;
  static Color get cardSecondary => surfaceContainer;

  // ── Adaptive High-Contrast Accents (Light & Dark Safe) ───────────────────
  static Color get accentLimeInk =>
      AppColors.isDarkMode ? acidLime : electricPurple;
  static Color get accentPurpleInk =>
      AppColors.isDarkMode ? purpleLight : electricPurple;
  static Color get accentPinkInk =>
      AppColors.isDarkMode ? hotPink : hotPinkContainer;

  // ── Text ──────────────────────────────────────────────────────────────────
  static Color get textPrimary =>
      AppColors.isDarkMode ? const Color(0xFFFFFFFF) : const Color(0xFF0F0F14);
  static Color get textSecondary =>
      AppColors.isDarkMode ? const Color(0xFFDCD5E8) : const Color(0xFF3E384A);
  static Color get textHint =>
      AppColors.isDarkMode ? const Color(0xFFA79EB8) : const Color(0xFF6A6278);

  // ── Borders (brutalist — pure solid ink black + subtle dark variant) ──────
  static const borderBlack = Color(0xFF000000);
  static const borderWidth = 2.5;
  static const borderWidthThick = 3.0;
  static Color get borderSubtle =>
      AppColors.isDarkMode ? outlineVariant : const Color(0xFFD6D0C4);

  // ── Shadows (strictly 0-blur hard offset shadows + localized neon halos) ───
  static const shadowOffset = Offset(4, 4);
  static const shadowOffsetSm = Offset(2, 2);
  static const shadowOffsetLg = Offset(6, 6);

  static List<BoxShadow> get shadow => [
        const BoxShadow(
          color: borderBlack,
          offset: shadowOffset,
          blurRadius: 0,
          spreadRadius: 0,
        ),
      ];
  static List<BoxShadow> get shadowSm => [
        const BoxShadow(
          color: borderBlack,
          offset: shadowOffsetSm,
          blurRadius: 0,
          spreadRadius: 0,
        ),
      ];
  static List<BoxShadow> get shadowLg => [
        const BoxShadow(
          color: borderBlack,
          offset: shadowOffsetLg,
          blurRadius: 0,
          spreadRadius: 0,
        ),
      ];
  static List<BoxShadow> get shadowColored => const [
        BoxShadow(color: electricPurple, offset: shadowOffset, blurRadius: 0),
      ];
  static List<BoxShadow> get shadowPink => const [
        BoxShadow(color: hotPinkContainer, offset: shadowOffset, blurRadius: 0),
      ];
  static List<BoxShadow> get shadowYellow => const [
        BoxShadow(color: acidLime, offset: shadowOffset, blurRadius: 0),
      ];
  static List<BoxShadow> get purpleGlow => const [
        BoxShadow(
          color: Color(0xBF7C3AED),
          blurRadius: 16,
          spreadRadius: 0,
        ),
      ];

  // ── Border Radius ─────────────────────────────────────────────────────────
  static final radiusXs = BorderRadius.circular(4);
  static final radiusSm = BorderRadius.circular(8);
  static final radiusMd = BorderRadius.circular(12);
  static final radiusLg = BorderRadius.circular(16);
  static final radiusXl = BorderRadius.circular(24);
  static final radiusPill = BorderRadius.circular(9999);

  // ── Typography (Space Grotesk + Plus Jakarta Sans + Space Mono) ──────────
  static TextStyle display({
    double size = 40,
    double? fontSize,
    Color? color,
    FontWeight weight = FontWeight.w700,
    FontWeight? fontWeight,
    double? letterSpacing,
  }) =>
      GoogleFonts.spaceGrotesk(
        fontSize: fontSize ?? size,
        fontWeight: fontWeight ?? weight,
        color: color ?? textPrimary,
        height: 1.08,
        letterSpacing: letterSpacing ?? (-0.03 * (fontSize ?? size)),
      );

  static TextStyle heading({
    double size = 22,
    double? fontSize,
    Color? color,
    FontWeight weight = FontWeight.w700,
    FontWeight? fontWeight,
    double? letterSpacing,
  }) =>
      GoogleFonts.spaceGrotesk(
        fontSize: fontSize ?? size,
        fontWeight: fontWeight ?? weight,
        color: color ?? textPrimary,
        height: 1.18,
        letterSpacing: letterSpacing ?? (-0.02 * (fontSize ?? size)),
      );

  static TextStyle title({
    double size = 16,
    double? fontSize,
    Color? color,
    FontWeight weight = FontWeight.w700,
    FontWeight? fontWeight,
    double? letterSpacing,
  }) =>
      GoogleFonts.spaceGrotesk(
        fontSize: fontSize ?? size,
        fontWeight: fontWeight ?? weight,
        color: color ?? textPrimary,
        height: 1.3,
        letterSpacing: letterSpacing ?? (0.02 * (fontSize ?? size)),
      );

  static TextStyle label({
    double size = 14,
    double? fontSize,
    Color? color,
    FontWeight weight = FontWeight.w700,
    FontWeight? fontWeight,
    double? letterSpacing,
  }) =>
      GoogleFonts.spaceGrotesk(
        fontSize: fontSize ?? size,
        fontWeight: fontWeight ?? weight,
        color: color ?? textPrimary,
        letterSpacing: letterSpacing ?? (0.02 * (fontSize ?? size)),
      );

  static TextStyle body({
    double size = 15,
    double? fontSize,
    Color? color,
    FontWeight weight = FontWeight.w500,
    FontWeight? fontWeight,
    double? letterSpacing,
  }) =>
      GoogleFonts.plusJakartaSans(
        fontSize: fontSize ?? size,
        fontWeight: fontWeight ?? weight,
        color: color ?? textSecondary,
        height: 1.48,
        letterSpacing: letterSpacing,
      );

  static TextStyle mono({
    double size = 12,
    double? fontSize,
    Color? color,
    FontWeight weight = FontWeight.w700,
    FontWeight? fontWeight,
    double letterSpacingFactor = 0.06,
    double? letterSpacing,
  }) =>
      GoogleFonts.spaceMono(
        fontSize: fontSize ?? size,
        fontWeight: fontWeight ?? weight,
        color: color ?? textSecondary,
        height: 1.35,
        letterSpacing: letterSpacing ?? (letterSpacingFactor * (fontSize ?? size)),
      );

  static TextStyle caption({
    double size = 12,
    double? fontSize,
    Color? color,
    FontWeight weight = FontWeight.w700,
    FontWeight? fontWeight,
    double? letterSpacing,
  }) =>
      GoogleFonts.spaceMono(
        fontSize: fontSize ?? size,
        fontWeight: fontWeight ?? weight,
        color: color ?? textHint,
        height: 1.3,
        letterSpacing: letterSpacing ?? (0.05 * (fontSize ?? size)),
      );

  // ── Decoration Helpers ────────────────────────────────────────────────────

  /// Standard Neo-Brutalist card box decoration
  static BoxDecoration cardDecoration({
    Color? bg,
    Color? borderColor,
    double borderWidth = NB.borderWidthThick,
    BorderRadius? radius,
    List<BoxShadow>? boxShadow,
  }) =>
      BoxDecoration(
        color: bg ?? card,
        borderRadius: radius ?? radiusSm,
        border: Border.all(
          color: borderColor ?? borderBlack,
          width: borderWidth,
        ),
        boxShadow: boxShadow ?? shadow,
      );

  /// Pill / sticker chip decoration
  static BoxDecoration pillDecoration({
    required Color bg,
    Color? borderColor,
    double borderWidth = 2.0,
  }) =>
      BoxDecoration(
        color: bg,
        borderRadius: radiusPill,
        border: Border.all(
          color: borderColor ?? borderBlack,
          width: borderWidth,
        ),
      );

  // ── Button Styles ─────────────────────────────────────────────────────────

  static ButtonStyle primaryButton({Color? bg, Color? fg}) =>
      ElevatedButton.styleFrom(
        backgroundColor: bg ?? electricPurple,
        foregroundColor: fg ?? Colors.white,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radiusSm,
          side: const BorderSide(color: borderBlack, width: borderWidthThick),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      );

  static ButtonStyle secondaryButton({Color? bg, Color? fg}) =>
      ElevatedButton.styleFrom(
        backgroundColor: bg ?? acidLime,
        foregroundColor: fg ?? deepBlack,
        elevation: 0,
        shadowColor: Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radiusSm,
          side: const BorderSide(color: borderBlack, width: borderWidthThick),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      );
}

/// Reusable Neo-Brutalist card widget
class NBCard extends StatelessWidget {
  final Widget child;
  final Color? bg;
  final Color? borderColor;
  final double borderWidth;
  final EdgeInsets? padding;
  final BorderRadius? radius;
  final List<BoxShadow>? shadow;
  final VoidCallback? onTap;

  const NBCard({
    super.key,
    required this.child,
    this.bg,
    this.borderColor,
    this.borderWidth = NB.borderWidthThick,
    this.padding,
    this.radius,
    this.shadow,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final decoration = NB.cardDecoration(
      bg: bg ?? NB.card,
      borderColor: borderColor,
      borderWidth: borderWidth,
      radius: radius,
      boxShadow: shadow,
    );
    final inner = Container(
      decoration: decoration,
      padding: padding ?? const EdgeInsets.all(16),
      child: child,
    );
    if (onTap == null) return inner;
    return NBPressable(onTap: onTap, child: inner);
  }
}

/// Chunky Neo-Brutalist button with tactile mechanical shift
class NBButton extends StatelessWidget {
  final String label;
  final VoidCallback? onTap;
  final Color? bg;
  final Color? textColor;
  final Color? borderColor;
  final IconData? icon;
  final bool isLoading;
  final double? width;
  final double height;
  final EdgeInsetsGeometry? padding;
  final List<BoxShadow>? shadow;

  const NBButton({
    super.key,
    required this.label,
    this.onTap,
    this.bg,
    this.textColor,
    this.borderColor,
    this.icon,
    this.isLoading = false,
    this.width,
    this.height = 54,
    this.padding,
    this.shadow,
  });

  @override
  Widget build(BuildContext context) {
    return NBPressable(
      onTap: isLoading ? null : onTap,
      child: Container(
        width: width,
        height: height,
        padding: padding,
        decoration: BoxDecoration(
          color: onTap == null && !isLoading
              ? NB.surfaceHigh
              : (bg ?? NB.electricPurple),
          borderRadius: NB.radiusSm,
          border: Border.all(
            color: borderColor ?? NB.borderBlack,
            width: NB.borderWidthThick,
          ),
          boxShadow: shadow ?? NB.shadow,
        ),
        alignment: Alignment.center,
        child: isLoading
            ? SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  color: textColor ?? Colors.white,
                  strokeWidth: 2.5,
                ),
              )
            : FittedBox(
                fit: BoxFit.scaleDown,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 4),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      if (icon != null) ...[
                        Icon(icon, color: textColor ?? Colors.white, size: 20),
                        const SizedBox(width: 8),
                      ],
                      Text(
                        label,
                        style: NB.label(
                          color: textColor ?? Colors.white,
                          size: 15,
                          weight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }
}


/// Slanted club-flyer sticker banner widget
class NBStickerBanner extends StatelessWidget {
  final String text;
  final String? stampText;
  final Color bg;
  final Color textColor;
  final IconData? icon;
  final double angleRadians;

  const NBStickerBanner({
    super.key,
    required this.text,
    this.stampText,
    this.bg = NB.acidLime,
    this.textColor = NB.deepBlack,
    this.icon,
    this.angleRadians = -0.015,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angleRadians,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: bg,
          border: Border.all(color: NB.borderBlack, width: 2.5),
          boxShadow: NB.shadow,
        ),
        child: Row(
          children: [
            if (icon != null) ...[
              Icon(icon, size: 16, color: textColor),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: Text(
                text,
                style: NB.mono(
                  size: 11,
                  color: textColor,
                  weight: FontWeight.w900,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (stampText != null) ...[
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: NB.deepBlack,
                  borderRadius: NB.radiusXs,
                ),
                child: Text(
                  stampText!,
                  style: NB.mono(
                    size: 10,
                    color: Colors.white,
                    weight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Tilted badge pill widget
class NBTiltPill extends StatelessWidget {
  final String label;
  final Color bg;
  final Color textColor;
  final double angleRadians;
  final IconData? icon;

  const NBTiltPill({
    super.key,
    required this.label,
    this.bg = NB.acidLime,
    this.textColor = NB.deepBlack,
    this.angleRadians = -0.03,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return Transform.rotate(
      angle: angleRadians,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: NB.radiusXs,
          border: Border.all(color: NB.borderBlack, width: 2),
          boxShadow: NB.shadowSm,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12, color: textColor),
              const SizedBox(width: 4),
            ],
            Text(
              label,
              style:
                  NB.mono(size: 10, color: textColor, weight: FontWeight.w900),
            ),
          ],
        ),
      ),
    );
  }
}

/// Chip/tag pill widget
class NBChip extends StatelessWidget {
  final String label;
  final Color bg;
  final Color? textColor;
  final Color? borderColor;
  final bool selected;
  final VoidCallback? onTap;
  final IconData? icon;

  const NBChip({
    super.key,
    required this.label,
    required this.bg,
    this.textColor,
    this.borderColor,
    this.selected = false,
    this.onTap,
    this.icon,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 5),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: NB.radiusPill,
          border: Border.all(
            color: borderColor ?? (selected ? NB.borderBlack : NB.borderSubtle),
            width: selected ? 2.5 : 1.5,
          ),
          boxShadow: selected ? NB.shadowSm : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (icon != null) ...[
              Icon(icon, size: 12, color: textColor ?? NB.textPrimary),
              const SizedBox(width: 5),
            ],
            Text(
              label,
              style: NB.mono(
                size: 11,
                color: textColor ?? NB.textPrimary,
                weight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Animated press wrapper for tactile feedback
class NBPressable extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const NBPressable({
    super.key,
    required this.child,
    this.onTap,
    this.onLongPress,
  });

  @override
  State<NBPressable> createState() => _NBPressableState();
}

class _NBPressableState extends State<NBPressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 90),
    );
    _scale = Tween<double>(begin: 1.0, end: 0.95).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => _ctrl.forward(),
      onTapUp: (_) {
        _ctrl.reverse();
        widget.onTap?.call();
      },
      onTapCancel: () => _ctrl.reverse(),
      onLongPress: widget.onLongPress,
      child: ScaleTransition(scale: _scale, child: widget.child),
    );
  }
}

/// Shimmer skeleton loader
class NBSkeleton extends StatefulWidget {
  final double width;
  final double height;
  final BorderRadius? radius;

  const NBSkeleton({
    super.key,
    required this.width,
    required this.height,
    this.radius,
  });

  @override
  State<NBSkeleton> createState() => _NBSkeletonState();
}

class _NBSkeletonState extends State<NBSkeleton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;
  late final Animation<double> _anim;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    _anim = Tween<double>(begin: 0.3, end: 0.7).animate(
      CurvedAnimation(parent: _ctrl, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _anim,
      builder: (_, __) => Container(
        width: widget.width,
        height: widget.height,
        decoration: BoxDecoration(
          color: NB.borderSubtle.withValues(alpha: _anim.value),
          borderRadius: widget.radius ?? NB.radiusSm,
        ),
      ),
    );
  }
}

/// NBGlanceAvatar — Electric Neo-Brutalist 1-letter avatar with a live holographic glance / sheen sweep effect.
class NBGlanceAvatar extends StatefulWidget {
  final String initial;
  final double size;
  final Color? bg;
  final Gradient? gradient;
  final Color textColor;
  final Color borderColor;
  final double borderWidth;
  final BorderRadius? borderRadius;
  final List<BoxShadow>? boxShadow;
  final double? fontSize;
  final bool enableGlance;
  final VoidCallback? onTap;

  const NBGlanceAvatar({
    super.key,
    required this.initial,
    this.size = 80.0,
    this.bg,
    this.gradient,
    this.textColor = Colors.white,
    this.borderColor = NB.borderBlack,
    this.borderWidth = 2.5,
    this.borderRadius,
    this.boxShadow,
    this.fontSize,
    this.enableGlance = true,
    this.onTap,
  });

  @override
  State<NBGlanceAvatar> createState() => _NBGlanceAvatarState();
}

class _NBGlanceAvatarState extends State<NBGlanceAvatar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _glanceCtrl;

  @override
  void initState() {
    super.initState();
    _glanceCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );
    if (widget.enableGlance) {
      _glanceCtrl.repeat();
    }
  }

  @override
  void didUpdateWidget(NBGlanceAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.enableGlance != oldWidget.enableGlance) {
      if (widget.enableGlance) {
        _glanceCtrl.repeat();
      } else {
        _glanceCtrl.stop();
      }
    }
  }

  @override
  void dispose() {
    _glanceCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final effectiveRadius =
        widget.borderRadius ?? BorderRadius.circular(widget.size * 0.22);
    final displayChar = widget.initial.trim().isNotEmpty
        ? widget.initial.trim()[0].toUpperCase()
        : '?';

    Widget avatarContent = Container(
      width: widget.size,
      height: widget.size,
      decoration: BoxDecoration(
        color: widget.gradient == null
            ? (widget.bg ?? NB.electricPurple)
            : null,
        gradient: widget.gradient ??
            (widget.bg == null
                ? const LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF8B5CF6), Color(0xFF6D28D9)],
                  )
                : null),
        borderRadius: effectiveRadius,
        border: Border.all(
          color: widget.borderColor,
          width: widget.borderWidth,
        ),
        boxShadow: widget.boxShadow ?? NB.shadow,
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Bold 1st Letter
          Center(
            child: Text(
              displayChar,
              style: NB.display(
                size: widget.fontSize ?? (widget.size * 0.46),
                color: widget.textColor,
                weight: FontWeight.w900,
              ),
            ),
          ),
          // Live Glance Sweep Effect
          if (widget.enableGlance)
            Positioned.fill(
              child: ClipRRect(
                borderRadius: effectiveRadius,
                child: AnimatedBuilder(
                  animation: _glanceCtrl,
                  builder: (context, _) {
                    final progress = _glanceCtrl.value;
                    // Sweep across from top-left to bottom-right (-1.2 to 2.2)
                    final glancePos = -1.2 + (progress * 2.8);
                    return Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment(glancePos - 0.4, -1.0),
                          end: Alignment(glancePos + 0.4, 1.0),
                          colors: [
                            Colors.white.withValues(alpha: 0.0),
                            Colors.white.withValues(alpha: 0.12),
                            Colors.white.withValues(alpha: 0.45),
                            Colors.white.withValues(alpha: 0.85),
                            Colors.white.withValues(alpha: 0.45),
                            Colors.white.withValues(alpha: 0.12),
                            Colors.white.withValues(alpha: 0.0),
                          ],
                          stops: const [0.0, 0.25, 0.45, 0.5, 0.55, 0.75, 1.0],
                        ),
                      ),
                    );
                  },
                ),
              ),
            ),
          // Subtle inner highlight border for extra neo-brutalist pop
          Positioned.fill(
            child: IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  borderRadius: effectiveRadius,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.22),
                    width: 1.0,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );

    if (widget.onTap != null) {
      return NBPressable(
        onTap: widget.onTap,
        child: avatarContent,
      );
    }
    return avatarContent;
  }
}
