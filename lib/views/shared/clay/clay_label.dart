import 'package:flutter/material.dart';

import '../../../core/theme/clay_theme.dart';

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
