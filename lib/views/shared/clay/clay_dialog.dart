import 'package:flutter/material.dart';

import '../../../core/theme/clay_motion.dart';

/// Lightweight fade-only modal launcher (ADR-0004).
///
/// Uses a crisp 90ms opacity transition (instant under `prefers-reduced-motion`)
/// and wraps the modal surface in a [RepaintBoundary] so opening or closing a
/// dialog never re-rasterizes scale transforms over the Studio background.
class ClayDialog {
  const ClayDialog._();

  static Future<T?> show<T>({
    required BuildContext context,
    required WidgetBuilder builder,
    bool barrierDismissible = true,
    String barrierLabel = 'Dismiss dialog',
  }) {
    final duration = ClayMotion.of(context).dialog;

    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: barrierDismissible,
      barrierLabel: barrierLabel,
      barrierColor: Colors.black.withValues(alpha: 0.42),
      transitionDuration: duration,
      pageBuilder: (dialogContext, _, _) => RepaintBoundary(
        child: builder(dialogContext),
      ),
      transitionBuilder: (dialogContext, animation, _, child) {
        if (duration == Duration.zero) return child;
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: child,
        );
      },
    );
  }
}
