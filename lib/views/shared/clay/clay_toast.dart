import 'dart:async';

import 'package:flutter/material.dart';

import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_motion.dart';
import '../../../core/theme/clay_theme.dart';

/// Floating clay toast notification with bounded <=100ms slide+fade transition.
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
  late final AnimationController _controller;
  late final CurvedAnimation _curved;
  Timer? _dismissTimer;
  bool _closing = false;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(vsync: this, duration: ClayDurations.toastTransition);
    _curved = CurvedAnimation(parent: _controller, curve: Curves.easeOut);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final duration = ClayMotion.of(context).toastTransition;
      _controller.duration = duration;
      if (duration == Duration.zero) {
        _controller.value = 1.0;
      } else {
        _controller.forward();
      }
      _dismissTimer = Timer(widget.duration, _close);
    });
  }

  void _close() {
    if (_closing || !mounted) return;
    _dismissTimer?.cancel();
    _closing = true;
    final duration = ClayMotion.of(context).toastTransition;
    if (duration == Duration.zero) {
      widget.onDone();
      return;
    }
    _controller.duration = duration;
    _controller.reverse().then((_) => widget.onDone());
  }

  @override
  void dispose() {
    _dismissTimer?.cancel();
    _curved.dispose();
    _controller.dispose();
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
          child: RepaintBoundary(
            child: AnimatedBuilder(
              animation: _curved,
              builder: (context, child) {
                final t = _curved.value;
                return Transform.translate(
                  offset: Offset(0, (1 - t) * 24),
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
                    decoration: const ClayDecoration.surface(
                      color: ClayColors.clay,
                      radius: ClayDimensions.radiusClay,
                      lift: 10,
                      shadowOpacity: 0.16,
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
                            shadowOpacity: 0.16,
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
      ),
    );
  }
}
