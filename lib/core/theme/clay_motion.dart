import 'dart:math' as math;

import 'package:flutter/gestures.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/widgets.dart';

/// Spring presets matching the Mockuply & KursorQR clay motion language.
class ClaySprings {
  const ClaySprings._();

  static const snappy = SpringDescription(mass: 1, stiffness: 520, damping: 32);
  static const bouncy = SpringDescription(mass: 1, stiffness: 300, damping: 18);
  static const liquid = SpringDescription(mass: 1, stiffness: 180, damping: 14);
  static const gentle = SpringDescription(mass: 1, stiffness: 160, damping: 24);
  static const still = SpringDescription(mass: 1, stiffness: 520, damping: 60);
}

class ClayDurations {
  const ClayDurations._();

  static const press = Duration(milliseconds: 90);
  static const hover = Duration(milliseconds: 140);
  static const crossfade = Duration(milliseconds: 180);
  static const toast = Duration(seconds: 3);
}

extension SpringTo on AnimationController {
  TickerFuture springTo(
    double target, {
    SpringDescription spring = ClaySprings.snappy,
    double? velocity,
  }) {
    final sim = SpringSimulation(spring, value, target, velocity ?? this.velocity);
    return animateWith(sim);
  }
}

/// Reduced-motion aware spring settings.
class ClayMotion {
  final bool enabled;

  const ClayMotion({required this.enabled});

  SpringDescription get snappy => enabled ? ClaySprings.snappy : ClaySprings.still;
  SpringDescription get bouncy => enabled ? ClaySprings.bouncy : ClaySprings.still;
  SpringDescription get liquid => enabled ? ClaySprings.liquid : ClaySprings.still;
  SpringDescription get gentle => enabled ? ClaySprings.gentle : ClaySprings.still;

  double get squash => enabled ? 0.10 : 0.02;
  bool get skew => enabled;
  bool get ripple => enabled;

  static ClayMotion of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ClayMotionScope>();
    if (scope != null) return scope.motion;
    final disabled = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return ClayMotion(enabled: !disabled);
  }
}

class ClayMotionScope extends InheritedWidget {
  final ClayMotion motion;

  const ClayMotionScope({super.key, required this.motion, required super.child});

  static Widget fromMediaQuery({required Widget child}) {
    return Builder(
      builder: (context) {
        final disabled = MediaQuery.maybeOf(context)?.disableAnimations ?? false;
        return ClayMotionScope(motion: ClayMotion(enabled: !disabled), child: child);
      },
    );
  }

  @override
  bool updateShouldNotify(ClayMotionScope oldWidget) => oldWidget.motion.enabled != motion.enabled;
}

double skewForVelocity(double velocityPxPerSecond) {
  return (velocityPxPerSecond * 0.0006).clamp(-0.18, 0.18);
}

double rippleAt(double t, {double amp = 3.0}) {
  if (t <= 0) return 0;
  return amp * math.sin(t * 2 * math.pi * 2.2) * math.exp(-4 * t);
}

/// Handle for a [JellyTransform] soft-body wobble.
class JellyController {
  _JellyTransformState? _state;

  void poke({double? squash}) => _state?._poke(squash);
  void release() => _state?._release();
  void tap({double? squash}) => _state?._tap(squash);
}

class JellyRipple extends InheritedWidget {
  final double time;

  const JellyRipple({super.key, required this.time, required super.child});

  static double of(BuildContext context) {
    return context.dependOnInheritedWidgetOfExactType<JellyRipple>()?.time ?? -1;
  }

  @override
  bool updateShouldNotify(JellyRipple oldWidget) => oldWidget.time != time;
}

class JellyTransform extends StatefulWidget {
  final Widget child;
  final JellyController? controller;
  final double? squash;
  final bool surfaceRipple;
  final Alignment alignment;

  const JellyTransform({
    super.key,
    required this.child,
    this.controller,
    this.squash,
    this.surfaceRipple = false,
    this.alignment = Alignment.center,
  });

  @override
  State<JellyTransform> createState() => _JellyTransformState();
}

class _JellyTransformState extends State<JellyTransform> with TickerProviderStateMixin {
  final _Tick _tick = _Tick();
  AnimationController? _x;
  AnimationController? _y;
  AnimationController? _rippleController;
  bool _pressed = false;

  AnimationController _spring(double value) =>
      AnimationController.unbounded(vsync: this, value: value)..addListener(_tick.ping);

  AnimationController get _scaleX => _x ??= _spring(1.0);
  AnimationController get _scaleY => _y ??= _spring(1.0);
  AnimationController get _ripple =>
      _rippleController ??= AnimationController(vsync: this, duration: const Duration(milliseconds: 650))
        ..addListener(() {
          if (widget.surfaceRipple && mounted) setState(() {});
        });

  @override
  void initState() {
    super.initState();
    widget.controller?._state = this;
  }

  @override
  void didUpdateWidget(JellyTransform oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      if (oldWidget.controller?._state == this) oldWidget.controller?._state = null;
      widget.controller?._state = this;
    }
  }

  @override
  void dispose() {
    if (widget.controller?._state == this) widget.controller?._state = null;
    _x?.dispose();
    _y?.dispose();
    _rippleController?.dispose();
    _tick.dispose();
    super.dispose();
  }

  ClayMotion get _motion => ClayMotion.of(context);
  double get _squash => widget.squash ?? _motion.squash;

  void _poke(double? squash) {
    _pressed = true;
    final s = squash ?? _squash;
    _scaleX.springTo(1 + s, spring: _motion.snappy);
    _scaleY.springTo(1 - s, spring: _motion.snappy);
  }

  void _release() {
    if (!_pressed && (_x?.value ?? 1) == 1 && (_y?.value ?? 1) == 1) return;
    _pressed = false;
    _scaleX.springTo(1.0, spring: _motion.liquid);
    Future<void>.delayed(const Duration(milliseconds: 16), () {
      if (mounted) _scaleY.springTo(1.0, spring: _motion.liquid);
    });
    if (_motion.ripple && widget.surfaceRipple) {
      _ripple.forward(from: 0);
    }
  }

  void _tap(double? squash) {
    _poke(squash);
    Future<void>.delayed(const Duration(milliseconds: 60), () {
      if (mounted) _release();
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget child = widget.child;
    if (widget.surfaceRipple) {
      final r = _rippleController;
      child = JellyRipple(time: r != null && r.isAnimating ? r.value * 0.65 : -1, child: child);
    }
    return AnimatedBuilder(
      animation: _tick,
      child: child,
      builder: (context, child) {
        final sx = _x?.value ?? 1.0;
        final sy = _y?.value ?? 1.0;
        if (sx == 1.0 && sy == 1.0) return child!;
        return Transform(
          transform: Matrix4.diagonal3Values(sx, sy, 1),
          alignment: widget.alignment,
          child: child,
        );
      },
    );
  }
}

/// Shared pointer interaction layer for tactile clay controls.
class ClayPressable extends StatefulWidget {
  final Widget Function(BuildContext context, double hover, double press, Widget? child) builder;
  final Widget? child;
  final VoidCallback? onTap;
  final bool enabled;
  final double? squash;
  final bool surfaceRipple;
  final MouseCursor cursor;

  const ClayPressable({
    super.key,
    required this.builder,
    this.child,
    this.onTap,
    this.enabled = true,
    this.squash,
    this.surfaceRipple = false,
    this.cursor = SystemMouseCursors.click,
  });

  @override
  State<ClayPressable> createState() => _ClayPressableState();
}

class _ClayPressableState extends State<ClayPressable> with TickerProviderStateMixin {
  final _Tick _tick = _Tick();
  AnimationController? _hoverController;
  AnimationController? _pressController;
  final JellyController _jelly = JellyController();

  AnimationController get _hover =>
      _hoverController ??= AnimationController.unbounded(vsync: this, value: 0)..addListener(_tick.ping);
  AnimationController get _press =>
      _pressController ??= AnimationController.unbounded(vsync: this, value: 0)..addListener(_tick.ping);

  bool get _interactive => widget.enabled && widget.onTap != null;
  ClayMotion get _motion => ClayMotion.of(context);

  @override
  void dispose() {
    _hoverController?.dispose();
    _pressController?.dispose();
    _tick.dispose();
    super.dispose();
  }

  void _onEnter(PointerEnterEvent _) {
    if (!_interactive) return;
    _hover.springTo(1, spring: _motion.snappy);
  }

  void _onExit(PointerExitEvent _) {
    if (_hoverController == null) return;
    _hover.springTo(0, spring: _motion.snappy);
  }

  void _onTapDown(TapDownDetails _) {
    if (!_interactive) return;
    _press.springTo(1, spring: _motion.snappy);
    if (widget.squash != 0) _jelly.poke(squash: widget.squash);
  }

  void _onTapEnd() {
    if (!_interactive || _pressController == null) return;
    _press.springTo(0, spring: _motion.bouncy);
    if (widget.squash != 0) _jelly.release();
  }

  @override
  Widget build(BuildContext context) {
    Widget content = AnimatedBuilder(
      animation: _tick,
      child: widget.child,
      builder: (context, child) =>
          widget.builder(context, _hoverController?.value ?? 0, _pressController?.value ?? 0, child),
    );

    if (widget.squash != 0) {
      content = JellyTransform(
        controller: _jelly,
        squash: widget.squash,
        surfaceRipple: widget.surfaceRipple,
        child: content,
      );
    }

    return MouseRegion(
      cursor: _interactive ? widget.cursor : MouseCursor.defer,
      onEnter: _onEnter,
      onExit: _onExit,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _onTapDown,
        onTapUp: (_) => _onTapEnd(),
        onTapCancel: _onTapEnd,
        onTap: _interactive ? widget.onTap : null,
        child: content,
      ),
    );
  }
}

class _Tick extends ChangeNotifier {
  void ping() => notifyListeners();
}
