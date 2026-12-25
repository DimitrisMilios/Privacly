import 'package:flutter/gestures.dart';
import 'package:flutter/widgets.dart';

/// Bounded, low-cost motion durations (ADR-0004).
///
/// All spring physics, soft-body squash/stretch, and wobble ripples are
/// intentionally absent so Studio interactions stay 60 FPS on lightweight PCs.
class ClayDurations {
  const ClayDurations._();

  static const press = Duration(milliseconds: 70);
  static const hover = Duration(milliseconds: 80);
  static const toggle = Duration(milliseconds: 100);
  static const dialog = Duration(milliseconds: 90);
  static const toastTransition = Duration(milliseconds: 100);
  static const toast = Duration(seconds: 3);
}

/// Reduced-motion aware duration helper.
///
/// When OS `prefers-reduced-motion` is enabled, every transition collapses to
/// [Duration.zero].
class ClayMotion {
  final bool enabled;

  const ClayMotion({required this.enabled});

  Duration get press => enabled ? ClayDurations.press : Duration.zero;
  Duration get hover => enabled ? ClayDurations.hover : Duration.zero;
  Duration get toggle => enabled ? ClayDurations.toggle : Duration.zero;
  Duration get dialog => enabled ? ClayDurations.dialog : Duration.zero;
  Duration get toastTransition => enabled ? ClayDurations.toastTransition : Duration.zero;

  static ClayMotion of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<ClayMotionScope>();
    if (scope != null) return scope.motion;
    final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    return ClayMotion(enabled: !disabled);
  }
}

/// Inherited motion configuration seeded once at the app root.
class ClayMotionScope extends InheritedWidget {
  final ClayMotion motion;

  const ClayMotionScope({super.key, required this.motion, required super.child});

  static Widget fromMediaQuery({required Widget child}) {
    return Builder(
      builder: (context) {
        final disabled = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        return ClayMotionScope(motion: ClayMotion(enabled: !disabled), child: child);
      },
    );
  }

  @override
  bool updateShouldNotify(ClayMotionScope oldWidget) => oldWidget.motion.enabled != motion.enabled;
}

/// Lightweight pointer interaction surface with zero AnimationControllers or
/// TickerProviders. Tracks only hover and press booleans for crisp feedback.
class ClayTapSurface extends StatefulWidget {
  final Widget Function(BuildContext context, bool hovered, bool pressed, Widget? child) builder;
  final Widget? child;
  final VoidCallback? onTap;
  final bool enabled;
  final MouseCursor cursor;

  const ClayTapSurface({
    super.key,
    required this.builder,
    this.child,
    this.onTap,
    this.enabled = true,
    this.cursor = SystemMouseCursors.click,
  });

  @override
  State<ClayTapSurface> createState() => _ClayTapSurfaceState();
}

class _ClayTapSurfaceState extends State<ClayTapSurface> {
  bool _hovered = false;
  bool _pressed = false;

  bool get _interactive => widget.enabled && widget.onTap != null;

  void _setHovered(bool value) {
    if (_hovered == value) return;
    setState(() => _hovered = value);
  }

  void _setPressed(bool value) {
    if (_pressed == value) return;
    setState(() => _pressed = value);
  }

  void _onEnter(PointerEnterEvent _) {
    if (_interactive) _setHovered(true);
  }

  void _onExit(PointerExitEvent _) {
    _setHovered(false);
    if (_pressed) _setPressed(false);
  }

  @override
  void didUpdateWidget(ClayTapSurface oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!_interactive && (_hovered || _pressed)) {
      _hovered = false;
      _pressed = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: _interactive ? widget.cursor : MouseCursor.defer,
      onEnter: _onEnter,
      onExit: _onExit,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: _interactive ? (_) => _setPressed(true) : null,
        onTapUp: _interactive ? (_) => _setPressed(false) : null,
        onTapCancel: _interactive ? () => _setPressed(false) : null,
        onTap: _interactive ? widget.onTap : null,
        child: widget.builder(context, _hovered, _pressed, widget.child),
      ),
    );
  }
}
