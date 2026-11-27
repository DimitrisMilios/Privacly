import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_motion.dart';
import '../../../core/theme/clay_theme.dart';

/// Tactile selectable Claymorphism chip used for platforms, SDKs, permissions, and presets.
class ClayChip extends StatelessWidget {
  final String label;
  final String? tag;
  final IconData? icon;
  final Color? leadingDotColor;
  final bool selected;
  final bool useOliveAccent;
  final VoidCallback? onTap;
  final VoidCallback? onDelete;

  const ClayChip({
    super.key,
    required this.label,
    this.tag,
    this.icon,
    this.leadingDotColor,
    this.selected = false,
    this.useOliveAccent = false,
    this.onTap,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final activeBg = useOliveAccent ? ClayColors.olive : ClayColors.primary;
    final activeHighlight = useOliveAccent ? ClayColors.oliveLight : ClayColors.primaryLight;
    final activeShade = useOliveAccent ? ClayColors.oliveDeep : ClayColors.primaryDeep;

    return ClayPressable(
      onTap: onTap,
      squash: 0.06,
      builder: (context, hover, press, _) {
        final h = hover.clamp(0.0, 1.0);
        final p = press.clamp(0.0, 1.0);

        final decoration = selected
            ? ClayDecoration(
                color: activeBg,
                radius: 99,
                depth: 4,
                lift: ui.lerpDouble(8, 12, h)!,
                pressed: p,
                shadowOpacity: 0.24,
                edgeOpacity: 0.16,
                highlightColor: activeHighlight,
                shadeColor: activeShade,
                shadowColor: activeShade,
                highlightOpacity: 0.52,
                shadeOpacity: 0.48,
              )
            : ClayDecoration(
                color: Color.lerp(ClayColors.claySoft, ClayColors.clay, h)!,
                radius: 99,
                depth: 3.5,
                lift: ui.lerpDouble(4, 8, h)!,
                pressed: p,
                shadowOpacity: ui.lerpDouble(0.10, 0.15, h)!,
                highlightOpacity: 0.92,
                shadeOpacity: 0.11,
              );

        final fg = selected ? ClayColors.textOnPrimary : ClayColors.textPrimary;
        final mutedFg = selected ? ClayColors.textOnPrimary.withValues(alpha: 0.80) : ClayColors.textMuted;

        return Transform.scale(
          scale: 1 + 0.016 * h - 0.03 * p,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: decoration,
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (leadingDotColor != null) ...[
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: leadingDotColor,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                  ),
                  const SizedBox(width: 7),
                ] else if (selected) ...[
                  Icon(Icons.check_rounded, size: 15, color: fg),
                  const SizedBox(width: 6),
                ] else if (icon != null) ...[
                  Icon(icon, size: 15, color: ClayColors.primary),
                  const SizedBox(width: 6),
                ],
                Flexible(
                  child: Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: fg,
                      fontSize: ClayDimensions.fontSm + 0.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.1,
                    ),
                  ),
                ),
                if (tag != null) ...[
                  const SizedBox(width: 6),
                  Text(
                    tag!,
                    style: TextStyle(
                      color: mutedFg,
                      fontSize: ClayDimensions.fontXs,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                if (onDelete != null) ...[
                  const SizedBox(width: 6),
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: onDelete,
                      child: Icon(Icons.close_rounded, size: 15, color: fg),
                    ),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}
