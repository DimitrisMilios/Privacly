import 'package:flutter/material.dart';

import '../../../core/theme/clay_decorations.dart';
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
      decoration: ClayDecoration.primary(radius: size * 0.32),
      child: Icon(
        Icons.verified_user_rounded,
        size: size * 0.54,
        color: ClayColors.clay,
      ),
    );
  }
}
