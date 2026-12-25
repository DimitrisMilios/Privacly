import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_motion.dart';
import '../../../core/theme/clay_theme.dart';

/// Tactile vector brand mark for Privacly (raised slate-blue clay squircle + ivory shield).
class PrivaclyLogoMark extends StatelessWidget {
  final double size;

  const PrivaclyLogoMark({super.key, this.size = 42});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: ClayDecoration.primary(
        radius: size * 0.32,
        depth: 3.5,
        lift: 6,
        edgeOpacity: 0.2,
      ),
      child: Icon(
        Icons.verified_user_rounded,
        size: size * 0.54,
        color: ClayColors.clay,
      ),
    );
  }
}

/// Floating Claymorphism panel used for the top navbar and bottom export dock.
class ClayPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;
  final double? height;
  final Color color;

  const ClayPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
    this.radius = ClayDimensions.radiusClayXl,
    this.height,
    this.color = ClayColors.clay,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      padding: padding,
      decoration: ClayDecoration(
        color: color,
        radius: radius,
        depth: 5.5,
        lift: 14,
        shadowOpacity: 0.14,
        edgeOpacity: 0.06,
      ),
      child: child,
    );
  }
}

/// Raised warm-ivory clay card with optional header and hover lift.
class ClayCard extends StatelessWidget {
  final Widget child;
  final String? title;
  final String? subtitle;
  final IconData? icon;
  final Widget? trailing;
  final VoidCallback? onTap;
  final EdgeInsetsGeometry padding;
  final double radius;
  final Color color;

  const ClayCard({
    super.key,
    required this.child,
    this.title,
    this.subtitle,
    this.icon,
    this.trailing,
    this.onTap,
    this.padding = const EdgeInsets.all(ClayDimensions.spacingXl),
    this.radius = ClayDimensions.radiusClayLg,
    this.color = ClayColors.clay,
  });

  @override
  Widget build(BuildContext context) {
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (title != null) ...[
          Row(
            children: [
              if (icon != null) ...[
                Container(
                  width: 36,
                  height: 36,
                  alignment: Alignment.center,
                  decoration: const ClayDecoration(
                    color: ClayColors.primarySoft,
                    radius: 12,
                    depth: 3,
                    lift: 4,
                    shadowOpacity: 0.12,
                    highlightOpacity: 0.9,
                    shadeOpacity: 0.12,
                  ),
                  child: Icon(icon, size: 18, color: ClayColors.primary),
                ),
                const SizedBox(width: 12),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title!,
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                            color: ClayColors.textPrimary,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.2,
                          ),
                    ),
                    if (subtitle != null)
                      Text(
                        subtitle!,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(
                              color: ClayColors.textMuted,
                            ),
                      ),
                  ],
                ),
              ),
              ?trailing,
            ],
          ),
          const SizedBox(height: ClayDimensions.spacingLg),
        ],
        child,
      ],
    );

    if (onTap == null) {
      return RepaintBoundary(
        child: Container(
          padding: padding,
          decoration: ClayDecoration(
            color: color,
            radius: radius,
            depth: ClayDimensions.clayDepth,
            lift: ClayDimensions.clayLift,
            shadowOpacity: 0.14,
          ),
          child: content,
        ),
      );
    }

    return RepaintBoundary(
      child: ClayPressable(
        onTap: onTap,
        squash: 0.03,
        child: content,
        builder: (context, hover, press, child) {
          final h = hover.clamp(0.0, 1.0);
          final p = press.clamp(0.0, 1.0);
          return Transform.scale(
            scale: 1 + 0.012 * h - 0.025 * p,
            child: Container(
              padding: padding,
              decoration: ClayDecoration(
                color: color,
                radius: radius,
                depth: ClayDimensions.clayDepth,
                lift: ui.lerpDouble(ClayDimensions.clayLift, ClayDimensions.clayLift + 6, h)!,
                pressed: p * 0.4,
                shadowOpacity: ui.lerpDouble(0.14, 0.20, h)!,
              ),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

enum ClayButtonVariant { primary, olive, neutral, danger, success }

enum ClayButtonSize { compact, regular, large }

/// Tactile pill clay button with jelly press squash and optional surface ripple.
class ClayButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final ClayButtonVariant variant;
  final ClayButtonSize size;
  final bool expand;
  final bool ripple;
  final bool busy;

  const ClayButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.variant = ClayButtonVariant.primary,
    this.size = ClayButtonSize.regular,
    this.expand = false,
    this.ripple = false,
    this.busy = false,
  });

  const ClayButton.primary({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.size = ClayButtonSize.regular,
    this.expand = false,
    this.ripple = false,
    this.busy = false,
  }) : variant = ClayButtonVariant.primary;

  const ClayButton.olive({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.size = ClayButtonSize.regular,
    this.expand = false,
    this.ripple = false,
    this.busy = false,
  }) : variant = ClayButtonVariant.olive;

  const ClayButton.neutral({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.size = ClayButtonSize.regular,
    this.expand = false,
    this.ripple = false,
    this.busy = false,
  }) : variant = ClayButtonVariant.neutral;

  const ClayButton.danger({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.size = ClayButtonSize.regular,
    this.expand = false,
    this.ripple = false,
    this.busy = false,
  }) : variant = ClayButtonVariant.danger;

  double get _height => switch (size) {
        ClayButtonSize.compact => 36,
        ClayButtonSize.regular => 44,
        ClayButtonSize.large => 52,
      };

  double get _fontSize => switch (size) {
        ClayButtonSize.compact => ClayDimensions.fontSm,
        ClayButtonSize.regular => ClayDimensions.fontBody,
        ClayButtonSize.large => ClayDimensions.fontLg,
      };

  EdgeInsets get _padding => switch (size) {
        ClayButtonSize.compact => const EdgeInsets.symmetric(horizontal: 14),
        ClayButtonSize.regular => const EdgeInsets.symmetric(horizontal: 18),
        ClayButtonSize.large => const EdgeInsets.symmetric(horizontal: 24),
      };

  ClayDecoration _decoration(double hover, double press, double rippleTime) {
    final lift = ui.lerpDouble(10.0, 16.0, hover.clamp(0, 1))!;
    final r = _height / 2;
    return switch (variant) {
      ClayButtonVariant.primary =>
        ClayDecoration.primary(radius: r, lift: lift, pressed: press, rippleTime: rippleTime),
      ClayButtonVariant.olive =>
        ClayDecoration.olive(radius: r, lift: lift, pressed: press, rippleTime: rippleTime),
      ClayButtonVariant.danger =>
        ClayDecoration.danger(radius: r, lift: lift, pressed: press, rippleTime: rippleTime),
      ClayButtonVariant.success =>
        ClayDecoration.success(radius: r, lift: lift, pressed: press, rippleTime: rippleTime),
      ClayButtonVariant.neutral => ClayDecoration(
          color: ClayColors.clay,
          radius: r,
          depth: 4.5,
          lift: lift,
          pressed: press,
          shadowOpacity: 0.14,
          edgeOpacity: 0.10,
          rippleTime: rippleTime,
        ),
    };
  }

  Color get _foreground => switch (variant) {
        ClayButtonVariant.primary => ClayColors.textOnPrimary,
        ClayButtonVariant.olive => ClayColors.textOnPrimary,
        ClayButtonVariant.danger => Colors.white,
        ClayButtonVariant.success => Colors.white,
        ClayButtonVariant.neutral => ClayColors.textPrimary,
      };

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null && !busy;
    final fg = _foreground;
    final iconSize = size == ClayButtonSize.compact ? 15.0 : 17.0;

    final row = Row(
      mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (busy) ...[
          SizedBox(
            width: iconSize,
            height: iconSize,
            child: CircularProgressIndicator(strokeWidth: 2.2, color: fg),
          ),
          const SizedBox(width: 8),
        ] else if (icon != null) ...[
          Icon(icon, size: iconSize, color: fg),
          const SizedBox(width: 7),
        ],
        Flexible(
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: fg,
              fontSize: _fontSize,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.15,
              height: 1.1,
            ),
          ),
        ),
      ],
    );

    return Opacity(
      opacity: enabled ? 1 : 0.55,
      child: ClayPressable(
        onTap: enabled ? onPressed : null,
        enabled: enabled,
        surfaceRipple: ripple,
        child: row,
        builder: (context, hover, press, child) {
          final rippleTime = ripple ? JellyRipple.of(context) : -1.0;
          return Transform.scale(
            scale: 1 + 0.018 * hover.clamp(0, 1) - 0.035 * press.clamp(0, 1),
            child: Container(
              height: _height,
              padding: _padding,
              decoration: _decoration(hover, press.clamp(0, 1), rippleTime),
              child: child,
            ),
          );
        },
      ),
    );
  }
}

/// Muted uppercase field label.
class ClayLabel extends StatelessWidget {
  final String text;
  final Color color;
  final EdgeInsetsGeometry padding;

  const ClayLabel(
    this.text, {
    super.key,
    this.color = ClayColors.textMuted,
    this.padding = const EdgeInsets.only(left: 4, bottom: 6),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: padding,
      child: Text(
        text.toUpperCase(),
        style: TextStyle(
          color: color,
          fontSize: ClayDimensions.fontXs,
          fontWeight: FontWeight.w800,
          letterSpacing: 1.05,
        ),
      ),
    );
  }
}

/// Sunken clay well text input with spring focus response and inline error text.
class ClayField extends StatefulWidget {
  final TextEditingController? controller;
  final String? label;
  final String? hint;
  final String? errorText;
  final int? maxLines;
  final int? minLines;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final Widget? prefix;
  final Widget? suffix;

  const ClayField({
    super.key,
    this.controller,
    this.label,
    this.hint,
    this.errorText,
    this.maxLines = 1,
    this.minLines,
    this.onChanged,
    this.keyboardType,
    this.prefix,
    this.suffix,
  });

  @override
  State<ClayField> createState() => _ClayFieldState();
}

class _ClayFieldState extends State<ClayField> with SingleTickerProviderStateMixin {
  late final FocusNode _focusNode;
  late final AnimationController _focusAnim;

  @override
  void initState() {
    super.initState();
    _focusNode = FocusNode()..addListener(_onFocus);
    _focusAnim = AnimationController.unbounded(vsync: this, value: 0);
  }

  void _onFocus() {
    _focusAnim.springTo(_focusNode.hasFocus ? 1 : 0, spring: ClayMotion.of(context).snappy);
  }

  @override
  void dispose() {
    _focusNode
      ..removeListener(_onFocus)
      ..dispose();
    _focusAnim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasError = widget.errorText != null && widget.errorText!.isNotEmpty;
    final style = const TextStyle(
      color: ClayColors.textPrimary,
      fontSize: ClayDimensions.fontMd,
      fontWeight: FontWeight.w600,
      height: 1.38,
    );

    final textField = TextField(
      controller: widget.controller,
      focusNode: _focusNode,
      maxLines: widget.maxLines,
      minLines: widget.minLines,
      onChanged: widget.onChanged,
      keyboardType: widget.keyboardType,
      cursorColor: ClayColors.primary,
      style: style,
      decoration: InputDecoration(
        hintText: widget.hint,
        hintStyle: style.copyWith(color: ClayColors.textMuted, fontWeight: FontWeight.w500),
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        prefixIcon: widget.prefix,
        suffixIcon: widget.suffix,
        prefixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 38),
        suffixIconConstraints: const BoxConstraints(minWidth: 38, minHeight: 38),
      ),
    );

    return AnimatedBuilder(
      animation: _focusAnim,
      child: textField,
      builder: (context, child) {
        final f = _focusAnim.value.clamp(0.0, 1.0);
        final labelColor = hasError
            ? ClayColors.coralDeep
            : Color.lerp(ClayColors.textMuted, ClayColors.primary, f)!;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.label != null)
              Transform.translate(
                offset: Offset(0, -1.5 * f),
                child: ClayLabel(widget.label!, color: labelColor),
              ),
            Container(
              decoration: ClayDecoration.well(
                color: hasError ? ClayColors.coralSoft : ClayColors.clayDeep,
                radius: ClayDimensions.radiusClaySm,
                depth: 4.5 + 2.5 * f,
                shadeOpacity: (hasError ? 0.22 : 0.13) + 0.04 * f,
              ),
              child: child,
            ),
            if (hasError)
              Padding(
                padding: const EdgeInsets.only(left: 6, top: 5),
                child: Text(
                  widget.errorText!,
                  style: const TextStyle(
                    color: ClayColors.coralDeep,
                    fontSize: ClayDimensions.fontSm,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Sunken pill track with raised clay knob that stretches with liquid spring physics.
class ClayToggle extends StatefulWidget {
  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;
  final String? subtitle;
  final String? badge;

  const ClayToggle({
    super.key,
    required this.value,
    required this.label,
    this.subtitle,
    this.badge,
    this.onChanged,
  });

  @override
  State<ClayToggle> createState() => _ClayToggleState();
}

class _ClayToggleState extends State<ClayToggle> with TickerProviderStateMixin {
  static const double _w = 52;
  static const double _h = 30;
  static const double _knob = 22;
  static const double _pad = 4;

  late final AnimationController _lead;
  late final AnimationController _trail;

  @override
  void initState() {
    super.initState();
    final v = widget.value ? 1.0 : 0.0;
    _lead = AnimationController.unbounded(vsync: this, value: v);
    _trail = AnimationController.unbounded(vsync: this, value: v);
  }

  @override
  void didUpdateWidget(ClayToggle oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.value != widget.value) {
      final motion = ClayMotion.of(context);
      final target = widget.value ? 1.0 : 0.0;
      _lead.springTo(target, spring: motion.liquid);
      _trail.springTo(target, spring: motion.snappy);
    }
  }

  @override
  void dispose() {
    _lead.dispose();
    _trail.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onChanged != null;

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => widget.onChanged!(!widget.value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            widget.label,
                            style: const TextStyle(
                              color: ClayColors.textPrimary,
                              fontSize: ClayDimensions.fontMd,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (widget.badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: ClayColors.oliveSoft,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              widget.badge!,
                              style: const TextStyle(
                                color: ClayColors.olive,
                                fontSize: ClayDimensions.fontXs,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (widget.subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          widget.subtitle!,
                          style: const TextStyle(
                            color: ClayColors.textMuted,
                            fontSize: ClayDimensions.fontSm,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AnimatedBuilder(
                animation: Listenable.merge([_lead, _trail]),
                builder: (context, _) {
                  final a = _lead.value;
                  final b = _trail.value;
                  final lo = (a < b ? a : b).clamp(-0.08, 1.08);
                  final hi = (a > b ? a : b).clamp(-0.08, 1.08);
                  final travel = _w - _pad * 2 - _knob;
                  final left = _pad + lo * travel;
                  final width = _knob + (hi - lo) * travel;
                  final t = ((a + b) / 2).clamp(0.0, 1.0);
                  final trackColor = Color.lerp(ClayColors.clayDeep, ClayColors.primary, t)!;

                  return Container(
                    width: _w,
                    height: _h,
                    decoration: ClayDecoration.well(
                      color: trackColor,
                      radius: _h / 2,
                      depth: 4,
                      shadeOpacity: 0.14 + 0.28 * t,
                      highlightOpacity: 0.85 - 0.50 * t,
                    ),
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        Positioned(
                          left: left,
                          top: _pad,
                          width: width,
                          height: _knob,
                          child: const DecoratedBox(
                            decoration: ClayDecoration(
                              color: ClayColors.clay,
                              radius: _knob / 2,
                              depth: 3,
                              lift: 4,
                              shadowOpacity: 0.20,
                              edgeOpacity: 0.10,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ClaySegment<T> {
  final T value;
  final String label;
  final IconData? icon;

  const ClaySegment({required this.value, required this.label, this.icon});
}

/// Sunken pill track with a raised clay puck sliding smoothly to the active option.
class ClaySegmented<T> extends StatefulWidget {
  final List<ClaySegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;
  final bool expand;
  final Color puckColor;

  const ClaySegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.height = 42,
    this.expand = false,
    this.puckColor = ClayColors.clay,
  });

  @override
  State<ClaySegmented<T>> createState() => _ClaySegmentedState<T>();
}

class _ClaySegmentedState<T> extends State<ClaySegmented<T>> with TickerProviderStateMixin {
  late final AnimationController _left;
  late final AnimationController _right;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    _index = _indexOf(widget.selected);
    _left = AnimationController.unbounded(vsync: this, value: _index.toDouble());
    _right = AnimationController.unbounded(vsync: this, value: _index + 1.0);
  }

  int _indexOf(T value) {
    final i = widget.segments.indexWhere((s) => s.value == value);
    return i < 0 ? 0 : i;
  }

  @override
  void didUpdateWidget(ClaySegmented<T> oldWidget) {
    super.didUpdateWidget(oldWidget);
    final newIndex = _indexOf(widget.selected);
    if (newIndex != _index) {
      _moveTo(newIndex);
    }
  }

  void _moveTo(int newIndex) {
    final motion = ClayMotion.of(context);
    final forward = newIndex > _index;
    _index = newIndex;
    if (forward) {
      _right.springTo(newIndex + 1.0, spring: motion.liquid);
      _left.springTo(newIndex.toDouble(), spring: motion.snappy);
    } else {
      _left.springTo(newIndex.toDouble(), spring: motion.liquid);
      _right.springTo(newIndex + 1.0, spring: motion.snappy);
    }
  }

  @override
  void dispose() {
    _left.dispose();
    _right.dispose();
    super.dispose();
  }

  double _intrinsicWidth() {
    var maxW = 0.0;
    for (final s in widget.segments) {
      var w = 28.0;
      if (s.icon != null) w += 20;
      final tp = TextPainter(
        text: TextSpan(
          text: s.label,
          style: const TextStyle(fontSize: ClayDimensions.fontSm, fontWeight: FontWeight.w800),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      w += tp.width;
      if (w > maxW) maxW = w;
    }
    return maxW;
  }

  static double _coverage(int i, double l, double r) {
    final overlap = (r.clamp(i.toDouble(), i + 1.0)) - (l.clamp(i.toDouble(), i + 1.0));
    return ((overlap.clamp(0.0, 1.0) - 0.55) / 0.45).clamp(0.0, 1.0);
  }

  @override
  Widget build(BuildContext context) {
    final n = widget.segments.length;
    const pad = 4.0;
    final isPrimaryPuck = widget.puckColor == ClayColors.primary;
    final selectedFg = isPrimaryPuck ? ClayColors.textOnPrimary : ClayColors.primaryDeep;

    return LayoutBuilder(
      builder: (context, constraints) {
        final segW = widget.expand && constraints.hasBoundedWidth
            ? (constraints.maxWidth - pad * 2) / n
            : _intrinsicWidth();
        final trackW = segW * n + pad * 2;
        final puckH = widget.height - pad * 2;

        return Container(
          width: trackW,
          height: widget.height,
          decoration: ClayDecoration.well(radius: widget.height / 2, depth: 4),
          child: AnimatedBuilder(
            animation: Listenable.merge([_left, _right]),
            builder: (context, _) {
              final l = pad + _left.value * segW;
              final r = pad + _right.value * segW;
              final puckDeco = ClayDecoration(
                color: widget.puckColor,
                radius: puckH / 2,
                depth: 4,
                lift: 6,
                shadowOpacity: 0.16,
                edgeOpacity: 0.10,
                highlightColor: isPrimaryPuck ? ClayColors.primaryLight : ClayColors.clayLight,
                shadeColor: isPrimaryPuck ? ClayColors.primaryDeep : ClayColors.clayShade,
                highlightOpacity: isPrimaryPuck ? 0.50 : 0.92,
                shadeOpacity: isPrimaryPuck ? 0.48 : 0.14,
              );

              return Stack(
                children: [
                  Positioned(
                    left: l,
                    top: pad,
                    width: (r - l).clamp(8.0, trackW),
                    height: puckH,
                    child: DecoratedBox(decoration: puckDeco),
                  ),
                  Row(
                    children: [
                      const SizedBox(width: pad),
                      for (var i = 0; i < n; i++)
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () => widget.onChanged(widget.segments[i].value),
                            child: SizedBox(
                              width: segW,
                              height: puckH,
                              child: Builder(
                                builder: (context) {
                                  final t = _coverage(i, _left.value, _right.value);
                                  final fg = Color.lerp(ClayColors.textMuted, selectedFg, t)!;
                                  final seg = widget.segments[i];
                                  return Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      if (seg.icon != null) ...[
                                        Icon(seg.icon, size: 15, color: fg),
                                        const SizedBox(width: 5),
                                      ],
                                      Flexible(
                                        child: Text(
                                          seg.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            color: fg,
                                            fontSize: ClayDimensions.fontSm,
                                            fontWeight: FontWeight.w800,
                                          ),
                                        ),
                                      ),
                                    ],
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }
}

/// Floating clay toast notification sliding up from the bottom.
class ClayToast {
  const ClayToast._();

  static OverlayEntry? _current;

  static void show(
    BuildContext context,
    String message, {
    bool error = false,
    Duration duration = ClayDurations.toast,
  }) {
    final overlay = Overlay.maybeOf(context, rootOverlay: true);
    if (overlay == null) return;
    dismiss();

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _ClayToastOverlay(
        message: message,
        error: error,
        duration: duration,
        onDone: () {
          if (_current == entry) _current = null;
          if (entry.mounted) entry.remove();
        },
      ),
    );
    _current = entry;
    overlay.insert(entry);
  }

  static void dismiss() {
    final e = _current;
    _current = null;
    if (e != null && e.mounted) e.remove();
  }
}

class _ClayToastOverlay extends StatefulWidget {
  final String message;
  final bool error;
  final Duration duration;
  final VoidCallback onDone;

  const _ClayToastOverlay({
    required this.message,
    required this.error,
    required this.duration,
    required this.onDone,
  });

  @override
  State<_ClayToastOverlay> createState() => _ClayToastOverlayState();
}

class _ClayToastOverlayState extends State<_ClayToastOverlay> with SingleTickerProviderStateMixin {
  late final AnimationController _slide;
  Timer? _dismissTimer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _slide = AnimationController.unbounded(vsync: this, value: 0);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _slide.springTo(1, spring: ClayMotion.of(context).bouncy);
      _dismissTimer = Timer(widget.duration, _close);
    });
  }

  void _close() {
    if (_closing || !mounted) return;
    _dismissTimer?.cancel();
    _closing = true;
    _slide.springTo(0, spring: ClayMotion.of(context).snappy).then((_) => widget.onDone());
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final badgeColor = widget.error ? ClayColors.coral : ClayColors.sage;
    final badgeShade = widget.error ? ClayColors.coralDeep : ClayColors.sageDeep;

    return Positioned(
      left: 16,
      right: 16,
      bottom: MediaQuery.paddingOf(context).bottom + 24,
      child: IgnorePointer(
        ignoring: _closing,
        child: Center(
          child: AnimatedBuilder(
            animation: _slide,
            builder: (context, child) {
              final t = _slide.value;
              return Transform.translate(
                offset: Offset(0, (1 - t) * 90),
                child: Opacity(opacity: t.clamp(0.0, 1.0), child: child),
              );
            },
            child: GestureDetector(
              onTap: _close,
              child: Material(
                type: MaterialType.transparency,
                child: Container(
                  constraints: const BoxConstraints(maxWidth: 460),
                  padding: const EdgeInsets.fromLTRB(10, 10, 18, 10),
                  decoration: const ClayDecoration(
                    color: ClayColors.clay,
                    radius: ClayDimensions.radiusClay,
                    depth: 5,
                    lift: 14,
                    shadowOpacity: 0.22,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 34,
                        height: 34,
                        alignment: Alignment.center,
                        decoration: ClayDecoration(
                          color: badgeColor,
                          radius: 12,
                          depth: 3,
                          lift: 4,
                          shadowOpacity: 0.20,
                          highlightOpacity: 0.55,
                          shadeOpacity: 0.35,
                          shadeColor: badgeShade,
                        ),
                        child: Icon(
                          widget.error ? Icons.priority_high_rounded : Icons.check_rounded,
                          size: 18,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          widget.message,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: ClayColors.textPrimary,
                            fontSize: ClayDimensions.fontBody,
                            fontWeight: FontWeight.w700,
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
    );
  }
}
