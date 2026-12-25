import 'package:flutter/material.dart';

import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_motion.dart';
import '../../../core/theme/clay_theme.dart';

enum ClayButtonVariant { primary, olive, neutral, danger, success }

enum ClayButtonSize { compact, regular, large }

/// Lightweight pill clay button with zero-blur bevels and crisp <=70ms feedback.
class ClayButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final VoidCallback? onPressed;
  final ClayButtonVariant variant;
  final ClayButtonSize size;
  final bool expand;
  final bool busy;

  const ClayButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.variant = ClayButtonVariant.primary,
    this.size = ClayButtonSize.regular,
    this.expand = false,
    this.busy = false,
  });

  const ClayButton.primary({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.size = ClayButtonSize.regular,
    this.expand = false,
    this.busy = false,
  }) : variant = ClayButtonVariant.primary;

  const ClayButton.olive({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.size = ClayButtonSize.regular,
    this.expand = false,
    this.busy = false,
  }) : variant = ClayButtonVariant.olive;

  const ClayButton.neutral({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.size = ClayButtonSize.regular,
    this.expand = false,
    this.busy = false,
  }) : variant = ClayButtonVariant.neutral;

  const ClayButton.danger({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
    this.size = ClayButtonSize.regular,
    this.expand = false,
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

  ClayDecoration _decoration({required bool hovered, required bool pressed}) {
    final r = _height / 2;
    return switch (variant) {
      ClayButtonVariant.primary => ClayDecoration.primary(radius: r, pressed: pressed).copyWith(
          color: hovered ? const Color(0xFF567399) : ClayColors.primary,
        ),
      ClayButtonVariant.olive => ClayDecoration.olive(radius: r, pressed: pressed).copyWith(
          color: hovered ? const Color(0xFF656455) : ClayColors.olive,
        ),
      ClayButtonVariant.danger => ClayDecoration.danger(radius: r, pressed: pressed).copyWith(
          color: hovered ? const Color(0xFFE07368) : ClayColors.coral,
        ),
      ClayButtonVariant.success => ClayDecoration.success(radius: r, pressed: pressed).copyWith(
          color: hovered ? const Color(0xFF669976) : ClayColors.sage,
        ),
      ClayButtonVariant.neutral => ClayDecoration(
          color: hovered ? ClayColors.claySoft : ClayColors.clay,
          radius: r,
          pressed: pressed,
          shadowOpacity: 0.14,
          borderColor: ClayColors.canvasDeep,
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
    final motion = ClayMotion.of(context);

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

    return RepaintBoundary(
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: ClayTapSurface(
          onTap: enabled ? onPressed : null,
          enabled: enabled,
          child: row,
          builder: (context, hovered, pressed, child) {
            return AnimatedContainer(
              duration: pressed ? motion.press : motion.hover,
              curve: Curves.easeOut,
              height: _height,
              padding: _padding,
              decoration: _decoration(hovered: hovered, pressed: pressed),
              child: child,
            );
          },
        ),
      ),
    );
  }
}
