import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'clay_motion.dart';
import 'clay_theme.dart';

/// Analytic Claymorphism surface decoration matching Mockuply & KursorQR.
///
/// Paints inside a rounded rect using fast GPU analytic primitives:
/// 1. Outer floating shadow (omitted when [sunken]);
/// 2. Base clay fill (slightly darkens on [pressed]);
/// 3. Clipped top-left inner highlight + bottom-right inner shade (swapped on
///    [sunken] or [pressed]).
class ClayDecoration extends Decoration {
  final Color color;
  final double radius;
  final double depth;
  final double lift;
  final double pressed;
  final bool sunken;
  final double shadowOpacity;
  final double highlightOpacity;
  final double shadeOpacity;
  final double edgeOpacity;
  final Color highlightColor;
  final Color shadeColor;
  final Color shadowColor;
  final double rippleTime;
  final double rippleAmp;

  const ClayDecoration({
    this.color = ClayColors.clay,
    this.radius = ClayDimensions.radiusClay,
    this.depth = ClayDimensions.clayDepth,
    this.lift = ClayDimensions.clayLift,
    this.pressed = 0.0,
    this.sunken = false,
    this.shadowOpacity = 0.16,
    this.highlightOpacity = 0.92,
    this.shadeOpacity = 0.14,
    this.edgeOpacity = 0.0,
    this.highlightColor = ClayColors.clayLight,
    this.shadeColor = ClayColors.clayShade,
    this.shadowColor = ClayColors.clayShadow,
    this.rippleTime = -1,
    this.rippleAmp = 2.6,
  });

  /// Raised Slate Steel Blue (#4D688C) primary action clay.
  const ClayDecoration.primary({
    this.radius = ClayDimensions.radiusClay,
    this.depth = 5,
    this.lift = 14,
    this.pressed = 0.0,
    this.rippleTime = -1,
    this.rippleAmp = 2.6,
    this.edgeOpacity = 0.24,
  })  : color = ClayColors.primary,
        sunken = false,
        shadowOpacity = 0.26,
        highlightOpacity = 0.55,
        shadeOpacity = 0.52,
        highlightColor = ClayColors.primaryLight,
        shadeColor = ClayColors.primaryDeep,
        shadowColor = ClayColors.primaryDeep;

  /// Raised Warm Olive Charcoal (#59584A) secondary accent clay.
  const ClayDecoration.olive({
    this.radius = ClayDimensions.radiusClay,
    this.depth = 5,
    this.lift = 14,
    this.pressed = 0.0,
    this.rippleTime = -1,
    this.rippleAmp = 2.6,
    this.edgeOpacity = 0.22,
  })  : color = ClayColors.olive,
        sunken = false,
        shadowOpacity = 0.25,
        highlightOpacity = 0.48,
        shadeOpacity = 0.52,
        highlightColor = ClayColors.oliveLight,
        shadeColor = ClayColors.oliveDeep,
        shadowColor = ClayColors.oliveDeep;

  /// Raised sage success clay.
  const ClayDecoration.success({
    this.radius = ClayDimensions.radiusClay,
    this.depth = 5,
    this.lift = 12,
    this.pressed = 0.0,
    this.rippleTime = -1,
    this.rippleAmp = 2.6,
    this.edgeOpacity = 0.20,
  })  : color = ClayColors.sage,
        sunken = false,
        shadowOpacity = 0.24,
        highlightOpacity = 0.55,
        shadeOpacity = 0.45,
        highlightColor = ClayColors.sageLight,
        shadeColor = ClayColors.sageDeep,
        shadowColor = ClayColors.sageDeep;

  /// Raised coral danger clay.
  const ClayDecoration.danger({
    this.radius = ClayDimensions.radiusClay,
    this.depth = 5,
    this.lift = 12,
    this.pressed = 0.0,
    this.rippleTime = -1,
    this.rippleAmp = 2.6,
    this.edgeOpacity = 0.22,
  })  : color = ClayColors.coral,
        sunken = false,
        shadowOpacity = 0.26,
        highlightOpacity = 0.58,
        shadeOpacity = 0.52,
        highlightColor = ClayColors.coralLight,
        shadeColor = ClayColors.coralDeep,
        shadowColor = ClayColors.coralDeep;

  /// Sunken well for inputs, segmented tracks, and recessed pills.
  const ClayDecoration.well({
    this.color = ClayColors.clayDeep,
    this.radius = ClayDimensions.radiusClaySm,
    this.depth = 5,
    this.shadeOpacity = 0.14,
    this.highlightOpacity = 0.88,
  })  : lift = 0,
        pressed = 0,
        sunken = true,
        shadowOpacity = 0,
        edgeOpacity = 0,
        highlightColor = ClayColors.clayLight,
        shadeColor = ClayColors.clayShade,
        shadowColor = ClayColors.clayShadow,
        rippleTime = -1,
        rippleAmp = 0;

  ClayDecoration get hidden => copyWith(
        color: color.withValues(alpha: 0),
        lift: 0,
        shadowOpacity: 0,
        highlightOpacity: 0,
        shadeOpacity: 0,
        edgeOpacity: 0,
      );

  ClayDecoration copyWith({
    Color? color,
    double? radius,
    double? depth,
    double? lift,
    double? pressed,
    bool? sunken,
    double? shadowOpacity,
    double? highlightOpacity,
    double? shadeOpacity,
    double? edgeOpacity,
    Color? highlightColor,
    Color? shadeColor,
    Color? shadowColor,
    double? rippleTime,
    double? rippleAmp,
  }) {
    return ClayDecoration(
      color: color ?? this.color,
      radius: radius ?? this.radius,
      depth: depth ?? this.depth,
      lift: lift ?? this.lift,
      pressed: pressed ?? this.pressed,
      sunken: sunken ?? this.sunken,
      shadowOpacity: shadowOpacity ?? this.shadowOpacity,
      highlightOpacity: highlightOpacity ?? this.highlightOpacity,
      shadeOpacity: shadeOpacity ?? this.shadeOpacity,
      edgeOpacity: edgeOpacity ?? this.edgeOpacity,
      highlightColor: highlightColor ?? this.highlightColor,
      shadeColor: shadeColor ?? this.shadeColor,
      shadowColor: shadowColor ?? this.shadowColor,
      rippleTime: rippleTime ?? this.rippleTime,
      rippleAmp: rippleAmp ?? this.rippleAmp,
    );
  }

  static ClayDecoration? lerp(ClayDecoration? a, ClayDecoration? b, double t) {
    if (a == null && b == null) return null;
    if (a == null) return b!.hidden._lerpTo(b, t);
    if (b == null) return a._lerpTo(a.hidden, t);
    return a._lerpTo(b, t);
  }

  ClayDecoration _lerpTo(ClayDecoration b, double t) {
    return ClayDecoration(
      color: Color.lerp(color, b.color, t)!,
      radius: ui.lerpDouble(radius, b.radius, t)!,
      depth: ui.lerpDouble(depth, b.depth, t)!,
      lift: ui.lerpDouble(lift, b.lift, t)!,
      pressed: ui.lerpDouble(pressed, b.pressed, t)!,
      sunken: t < 0.5 ? sunken : b.sunken,
      shadowOpacity: ui.lerpDouble(shadowOpacity, b.shadowOpacity, t)!,
      highlightOpacity: ui.lerpDouble(highlightOpacity, b.highlightOpacity, t)!,
      shadeOpacity: ui.lerpDouble(shadeOpacity, b.shadeOpacity, t)!,
      edgeOpacity: ui.lerpDouble(edgeOpacity, b.edgeOpacity, t)!,
      highlightColor: Color.lerp(highlightColor, b.highlightColor, t)!,
      shadeColor: Color.lerp(shadeColor, b.shadeColor, t)!,
      shadowColor: Color.lerp(shadowColor, b.shadowColor, t)!,
      rippleTime: t < 0.5 ? rippleTime : b.rippleTime,
      rippleAmp: ui.lerpDouble(rippleAmp, b.rippleAmp, t)!,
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
  bool get isComplex => true;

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
        other.depth == depth &&
        other.lift == lift &&
        other.pressed == pressed &&
        other.sunken == sunken &&
        other.shadowOpacity == shadowOpacity &&
        other.highlightOpacity == highlightOpacity &&
        other.shadeOpacity == shadeOpacity &&
        other.edgeOpacity == edgeOpacity &&
        other.highlightColor == highlightColor &&
        other.shadeColor == shadeColor &&
        other.shadowColor == shadowColor &&
        other.rippleTime == rippleTime &&
        other.rippleAmp == rippleAmp;
  }

  @override
  int get hashCode => Object.hash(
        color,
        radius,
        depth,
        lift,
        pressed,
        sunken,
        shadowOpacity,
        highlightOpacity,
        shadeOpacity,
        edgeOpacity,
        highlightColor,
        shadeColor,
        shadowColor,
        rippleTime,
        rippleAmp,
      );
}

class _ClayBoxPainter extends BoxPainter {
  final ClayDecoration d;

  _ClayBoxPainter(this.d, VoidCallback? onChanged) : super(onChanged);

  static const MaskFilter _outerBlur = MaskFilter.blur(BlurStyle.normal, 14.0);
  static const MaskFilter _edgeBlur = MaskFilter.blur(BlurStyle.normal, 4.0);

  @override
  void paint(Canvas canvas, Offset offset, ImageConfiguration configuration) {
    final size = configuration.size;
    if (size == null || size.isEmpty) return;
    final shape = _shape(offset & size);

    final press = d.pressed.clamp(0.0, 1.0);
    final invert = d.sunken ? 1.0 : press;

    // 1. Outer floating shadow (omitted on sunken wells).
    if (!d.sunken && d.shadowOpacity > 0.001) {
      final lift = ui.lerpDouble(d.lift, 2.0, press)!;
      final opacity = d.shadowOpacity * (1 - 0.6 * press);
      canvas.drawRRect(
        shape.shift(Offset(0, lift)),
        Paint()
          ..color = d.shadowColor.withValues(alpha: opacity.clamp(0, 1))
          ..maskFilter = _outerBlur,
      );
      if (d.edgeOpacity > 0.001) {
        canvas.drawRRect(
          shape.shift(Offset(0, ui.lerpDouble(4, 1, press)!)),
          Paint()
            ..color = d.shadowColor.withValues(alpha: (d.edgeOpacity * (1 - press)).clamp(0, 1))
            ..maskFilter = _edgeBlur,
        );
      }
    }

    // 2. Base fill (darkens 5% on press).
    final fill = press > 0 ? Color.lerp(d.color, _darken(d.color, 0.05), press)! : d.color;
    canvas.drawRRect(shape, Paint()..color = fill);

    // 3. Clipped inner lighting (top-left highlight, bottom-right shade).
    final depth = d.depth;
    final highlight = d.highlightOpacity > 0.001;
    final shade = d.shadeOpacity > 0.001;
    if (depth <= 0.01 || (!highlight && !shade)) return;

    final offsetAmount = depth * (1 - 2 * invert);
    final blur = MaskFilter.blur(BlurStyle.normal, depth);
    canvas.save();
    canvas.clipRRect(shape);
    if (highlight) {
      canvas.drawRRect(
        shape.shift(Offset(-offsetAmount, -offsetAmount)),
        _stroke(depth, d.highlightColor.withValues(alpha: d.highlightOpacity.clamp(0, 1)), blur),
      );
    }
    if (shade) {
      canvas.drawRRect(
        shape.shift(Offset(offsetAmount, offsetAmount)),
        _stroke(depth, d.shadeColor.withValues(alpha: d.shadeOpacity.clamp(0, 1)), blur),
      );
    }
    canvas.restore();
  }

  static Paint _stroke(double depth, Color color, MaskFilter blur) => Paint()
    ..style = PaintingStyle.stroke
    ..strokeWidth = depth * 2
    ..color = color
    ..maskFilter = blur;

  RRect _shape(Rect rect) {
    final r = math.min(d.radius, math.min(rect.width, rect.height) / 2);
    if (d.rippleTime <= 0 || d.rippleAmp <= 0) {
      return RRect.fromRectAndRadius(rect, Radius.circular(r));
    }
    final a = rippleAt(d.rippleTime, amp: d.rippleAmp);
    final b = rippleAt(d.rippleTime + 0.08, amp: d.rippleAmp);
    final wobbled = Rect.fromLTRB(rect.left + a, rect.top - b, rect.right - a, rect.bottom + b);
    final rad = math.min(r + a, math.min(wobbled.width, wobbled.height) / 2);
    return RRect.fromRectAndRadius(wobbled, Radius.circular(rad));
  }

  static Color _darken(Color c, double amount) {
    final hsl = HSLColor.fromColor(c);
    return hsl.withLightness((hsl.lightness - amount).clamp(0.0, 1.0)).toColor();
  }
}
