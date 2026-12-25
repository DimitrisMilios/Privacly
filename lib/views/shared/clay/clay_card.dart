import 'package:flutter/material.dart';

import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_motion.dart';
import '../../../core/theme/clay_theme.dart';

/// Raised warm-ivory clay card with optional header and RepaintBoundary isolation.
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
                    shadowOpacity: 0.08,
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
          decoration: ClayDecoration.surface(
            color: color,
            radius: radius,
          ),
          child: content,
        ),
      );
    }

    return RepaintBoundary(
      child: ClayTapSurface(
        onTap: onTap,
        child: content,
        builder: (context, hovered, pressed, child) {
          return Container(
            padding: padding,
            decoration: ClayDecoration.surface(
              color: hovered ? ClayColors.claySoft : color,
              radius: radius,
              shadowOpacity: hovered ? 0.14 : 0.11,
            ).copyWith(pressed: pressed),
            child: child,
          );
        },
      ),
    );
  }
}
