import 'package:flutter/material.dart';

import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_theme.dart';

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
    return RepaintBoundary(
      child: Container(
        height: height,
        padding: padding,
        decoration: ClayDecoration.surface(
          color: color,
          radius: radius,
          lift: 10,
          shadowOpacity: 0.11,
        ),
        child: child,
      ),
    );
  }
}
