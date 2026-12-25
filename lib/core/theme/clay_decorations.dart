import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'clay_theme.dart';

/// Zero-blur lightweight Claymorphism surface decoration (ADR-0004).
///
/// Preserves Privacly's Warm Ivory / Ice Blue / Slate Blue soft-3D identity
/// without expensive multi-pass `MaskFilter.blur` inner strokes:
/// 1. Optional single subtle outer shadow strictly on top-level cards/panels
///    when [elevate] is `true` (never on dense repeating controls).
/// 2. Base clay fill with crisp darken-on-press feedback.
/// 3. Single GPU-cheap linear-gradient bevel border (top-left highlight to
///    bottom-right shade, inverted when [sunken] or pressed) — zero clipping
///    and zero inner blur passes.
class ClayDecoration extends Decoration {
  final Color color;
  final double radius;
  final double bevelWidth;
  final double lift;
  final bool pressed;
  final bool sunken;
  final bool elevate;
  final double shadowOpacity;
  final double highlightOpacity;
  final double shadeOpacity;
  final Color highlightColor;
  final Color shadeColor;
  final Color shadowColor;
  final Color? borderColor;

  const ClayDecoration({
    this.color = ClayColors.clay,
    this.radius = ClayDimensions.radiusClay,
    this.bevelWidth = 1.6,
    this.lift = 10,
    this.pressed = false,
    this.sunken = false,
    this.elevate = false,
    this.shadowOpacity = 0.12,
    this.highlightOpacity = 0.90,
    this.shadeOpacity = 0.16,
    this.highlightColor = ClayColors.clayLight,
    this.shadeColor = ClayColors.clayShade,
    this.shadowColor = ClayColors.clayShadow,
    this.borderColor,
  });

  /// Elevated top-level card / panel surface (single light outer shadow).
  const ClayDecoration.surface({
    this.color = ClayColors.clay,
    this.radius = ClayDimensions.radiusClayLg,
    this.bevelWidth = 1.6,
    this.lift = 10,
    this.shadowOpacity = 0.11,
  })  : pressed = false,
        sunken = false,
        elevate = true,
        highlightOpacity = 0.92,
        shadeOpacity = 0.14,
        highlightColor = ClayColors.clayLight,
        shadeColor = ClayColors.clayShade,
        shadowColor = ClayColors.clayShadow,
        borderColor = null;

  /// Raised Slate Steel Blue (#4D688C) primary action clay (zero blur).
  const ClayDecoration.primary({
    this.radius = ClayDimensions.radiusClay,
    this.bevelWidth = 1.6,
    this.pressed = false,
    this.elevate = false,
  })  : color = ClayColors.primary,
        lift = 6,
        sunken = false,
        shadowOpacity = 0.16,
        highlightOpacity = 0.55,
        shadeOpacity = 0.50,
        highlightColor = ClayColors.primaryLight,
        shadeColor = ClayColors.primaryDeep,
        shadowColor = ClayColors.primaryDeep,
        borderColor = null;

  /// Raised Warm Olive Charcoal (#59584A) secondary accent clay (zero blur).
  const ClayDecoration.olive({
    this.radius = ClayDimensions.radiusClay,
    this.bevelWidth = 1.6,
    this.pressed = false,
    this.elevate = false,
  })  : color = ClayColors.olive,
        lift = 6,
        sunken = false,
        shadowOpacity = 0.15,
        highlightOpacity = 0.48,
        shadeOpacity = 0.50,
        highlightColor = ClayColors.oliveLight,
        shadeColor = ClayColors.oliveDeep,
        shadowColor = ClayColors.oliveDeep,
        borderColor = null;

  /// Raised sage success clay (zero blur).
  const ClayDecoration.success({
    this.radius = ClayDimensions.radiusClay,
    this.bevelWidth = 1.6,
    this.pressed = false,
    this.elevate = false,
  })  : color = ClayColors.sage,
        lift = 6,
        sunken = false,
        shadowOpacity = 0.15,
        highlightOpacity = 0.55,
        shadeOpacity = 0.42,
        highlightColor = ClayColors.sageLight,
        shadeColor = ClayColors.sageDeep,
        shadowColor = ClayColors.sageDeep,
        borderColor = null;

  /// Raised coral danger clay (zero blur).
  const ClayDecoration.danger({
    this.radius = ClayDimensions.radiusClay,
    this.bevelWidth = 1.6,
    this.pressed = false,
    this.elevate = false,
  })  : color = ClayColors.coral,
        lift = 6,
        sunken = false,
        shadowOpacity = 0.16,
        highlightOpacity = 0.56,
        shadeOpacity = 0.48,
        highlightColor = ClayColors.coralLight,
        shadeColor = ClayColors.coralDeep,
        shadowColor = ClayColors.coralDeep,
        borderColor = null;

  /// Sunken well for inputs, segmented tracks, and recessed pills (zero blur).
  const ClayDecoration.well({
    this.color = ClayColors.clayDeep,
    this.radius = ClayDimensions.radiusClaySm,
    this.bevelWidth = 1.5,
    this.shadeOpacity = 0.16,
    this.highlightOpacity = 0.85,
    this.borderColor,
  })  : lift = 0,
        pressed = false,
        sunken = true,
        elevate = false,
        shadowOpacity = 0,
        highlightColor = ClayColors.clayLight,
        shadeColor = ClayColors.clayShade,
        shadowColor = ClayColors.clayShadow;

  /// True only when this decoration will issue a single outer `MaskFilter.blur`
  /// draw call (reserved exclusively for elevated top-level surfaces).
  bool get usesBlurShader => elevate && !sunken && !pressed && shadowOpacity > 0.001;

  ClayDecoration copyWith({
    Color? color,
    double? radius,
    double? bevelWidth,
    double? lift,
    bool? pressed,
    bool? sunken,
    bool? elevate,
    double? shadowOpacity,
    double? highlightOpacity,
    double? shadeOpacity,
    Color? highlightColor,
    Color? shadeColor,
    Color? shadowColor,
    Color? borderColor,
  }) {
    return ClayDecoration(
      color: color ?? this.color,
      radius: radius ?? this.radius,
      bevelWidth: bevelWidth ?? this.bevelWidth,
      lift: lift ?? this.lift,
      pressed: pressed ?? this.pressed,
      sunken: sunken ?? this.sunken,
      elevate: elevate ?? this.elevate,
      shadowOpacity: shadowOpacity ?? this.shadowOpacity,
      highlightOpacity: highlightOpacity ?? this.highlightOpacity,
      shadeOpacity: shadeOpacity ?? this.shadeOpacity,
      highlightColor: highlightColor ?? this.highlightColor,
      shadeColor: shadeColor ?? this.shadeColor,
      shadowColor: shadowColor ?? this.shadowColor,
      borderColor: borderColor ?? this.borderColor,
    );
  }

  static ClayDecoration? lerp(ClayDecoration? a, ClayDecoration? b, double t) {
    if (a == null && b == null) return null;
    if (a == null) return b;
    if (b == null) return a;
    return ClayDecoration(
      color: Color.lerp(a.color, b.color, t)!,
      radius: ui.lerpDouble(a.radius, b.radius, t)!,
      bevelWidth: ui.lerpDouble(a.bevelWidth, b.bevelWidth, t)!,
      lift: ui.lerpDouble(a.lift, b.lift, t)!,
      pressed: t < 0.5 ? a.pressed : b.pressed,
      sunken: t < 0.5 ? a.sunken : b.sunken,
      elevate: t < 0.5 ? a.elevate : b.elevate,
      shadowOpacity: ui.lerpDouble(a.shadowOpacity, b.shadowOpacity, t)!,
      highlightOpacity: ui.lerpDouble(a.highlightOpacity, b.highlightOpacity, t)!,
      shadeOpacity: ui.lerpDouble(a.shadeOpacity, b.shadeOpacity, t)!,
      highlightColor: Color.lerp(a.highlightColor, b.highlightColor, t)!,
      shadeColor: Color.lerp(a.shadeColor, b.shadeColor, t)!,
      shadowColor: Color.lerp(a.shadowColor, b.shadowColor, t)!,
      borderColor: Color.lerp(a.borderColor, b.borderColor, t),
    );
  }

  @override
  ClayDecoration? lerpFrom(Decoration? a, double t) {
    if (a is ClayDecoration?) return ClayDecoration.lerp(a, this, t);
    return super.lerpFrom(a, t) as ClayDecoration?;
  }

  @override
  ClayDecoration? lerpTo(Decoration? b, double t) {
    if (b is ClayDecoration?) return ClayDecoration.lerp(this, b, t);
    return super.lerpTo(b, t) as ClayDecoration?;
  }

  @override
  EdgeInsetsGeometry get padding => EdgeInsets.zero;

  @override
  bool get isComplex => usesBlurShader;

  @override
  Path getClipPath(Rect rect, TextDirection textDirection) => Path()..addRRect(_rrect(rect));

  @override
  bool hitTest(Size size, Offset position, {TextDirection? textDirection}) =>
      _rrect(Offset.zero & size).contains(position);

  RRect _rrect(Rect rect) {
    final r = math.min(radius, math.min(rect.width, rect.height) / 2);
    return RRect.fromRectAndRadius(rect, Radius.circular(r));
  }

  @override
  BoxPainter createBoxPainter([VoidCallback? onChanged]) => _ClayBoxPainter(this, onChanged);

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ClayDecoration &&
        other.color == color &&
        other.radius == radius &&
        other.bevelWidth == bevelWidth &&
        other.lift == lift &&
        other.pressed == pressed &&
        other.sunken == sunken &&
        other.elevate == elevate &&
        other.shadowOpacity == shadowOpacity &&
        other.highlightOpacity == highlightOpacity &&
        other.shadeOpacity == shadeOpacity &&
        other.highlightColor == highlightColor &&
        other.shadeColor == shadeColor &&
        other.shadowColor == shadowColor &&
        other.borderColor == borderColor;
  }

  @override
  int get hashCode => Object.hash(
        color,
        radius,
        bevelWidth,
        lift,
        pressed,
        sunken,
        elevate,
        shadowOpacity,
        highlightOpacity,
        shadeOpacity,
        highlightColor,
        shadeColor,
        shadowColor,
        borderColor,
      );
}

class _ClayBoxPainter extends BoxPainter {
  final ClayDecoration d;

  _ClayBoxPainter(this.d, VoidCallback? onChanged) : super(onChanged);

  static const MaskFilter _surfaceBlur = MaskFilter.blur(BlurStyle.normal, 10.0);

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null || size.isEmpty) return;

    final rect = offset & size;
    final r = math.min(d.radius, math.min(rect.width, rect.height) / 2);
    final shape = RRect.fromRectAndRadius(rect, Radius.circular(r));

    // 1. Optional single lightweight outer shadow ONLY on elevated top-level surfaces.
    if (d.usesBlurShader) {
      canvas.drawRRect(
        shape.shift(Offset(0, d.lift)),
        Paint()
          ..color = d.shadowColor.withValues(alpha: d.shadowOpacity.clamp(0, 1))
          ..maskFilter = _surfaceBlur,
      );
    } else if (!d.sunken && !d.pressed && d.shadowOpacity > 0.001) {
      // Zero-blur crisp contact rim under non-elevated raised controls (chips, buttons, pucks).
      canvas.drawRRect(
        shape.shift(const Offset(0, 2.0)),
        Paint()..color = d.shadowColor.withValues(alpha: (d.shadowOpacity * 0.75).clamp(0, 1)),
      );
    }

    // 2. Base clay fill (slightly darker when pressed).
    final baseColor = d.pressed ? _darken(d.color, 0.045) : d.color;
    canvas.drawRRect(shape, Paint()..color = baseColor);

    // 3. Single-pass analytic gradient bevel border (zero MaskFilter.blur, zero save/clip).
    final invert = d.sunken || d.pressed;
    final hi = d.highlightColor.withValues(alpha: d.highlightOpacity.clamp(0, 1));
    final sh = d.shadeColor.withValues(alpha: d.shadeOpacity.clamp(0, 1));
    final topLeft = invert ? sh : hi;
    final bottomRight = invert ? hi : sh;

    final inset = d.bevelWidth / 2;
    final bevelRect = rect.deflate(inset);
    if (!bevelRect.isEmpty) {
      final bevelR = math.max(0.0, r - inset);
      final bevelShape = RRect.fromRectAndRadius(bevelRect, Radius.circular(bevelR));
      final bevelPaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = d.bevelWidth
        ..shader = ui.Gradient.linear(
          bevelRect.topLeft,
          bevelRect.bottomRight,
          [topLeft, baseColor.withValues(alpha: 0), bottomRight],
          const [0.0, 0.5, 1.0],
        );
      canvas.drawRRect(bevelShape, bevelPaint);
    }

    // 4. Optional crisp outer focus/error ring (used by ClayField focus/error state).
    if (d.borderColor != null) {
      final ringRect = rect.deflate(0.75);
      if (!ringRect.isEmpty) {
        final ringR = math.max(0.0, r - 0.75);
        canvas.drawRRect(
          RRect.fromRectAndRadius(ringRect, Radius.circular(ringR)),
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5
            ..color = d.borderColor!,
        );
      }
    }
  }

  static Color _darken(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }
}
