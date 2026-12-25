import 'package:flutter/material.dart';

import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_motion.dart';
import '../../../core/theme/clay_theme.dart';

/// Zero-blur sunken pill toggle with bounded <=100ms ease-out knob slide.
class ClayToggle extends StatelessWidget {
  static const double _width = 52;
  static const double _height = 30;
  static const double _knob = 22;
  static const double _pad = 4;

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String label;
  final String? subtitle;
  final String? badge;

  const ClayToggle({
    super.key,
    required this.value,
    required this.label,
    this.subtitle,
    this.badge,
    this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final enabled = onChanged != null;
    final duration = ClayMotion.of(context).toggle;

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : MouseCursor.defer,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onChanged!(!value) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            label,
                            style: const TextStyle(
                              color: ClayColors.textPrimary,
                              fontSize: ClayDimensions.fontMd,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (badge != null) ...[
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: ClayColors.oliveSoft,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              badge!,
                              style: const TextStyle(
                                color: ClayColors.olive,
                                fontSize: ClayDimensions.fontXs,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    if (subtitle != null)
                      Padding(
                        padding: const EdgeInsets.only(top: 2),
                        child: Text(
                          subtitle!,
                          style: const TextStyle(
                            color: ClayColors.textMuted,
                            fontSize: ClayDimensions.fontSm,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 12),
              AnimatedContainer(
                duration: duration,
                curve: Curves.easeOut,
                width: _width,
                height: _height,
                padding: const EdgeInsets.all(_pad),
                decoration: ClayDecoration.well(
                  color: value ? ClayColors.primary : ClayColors.clayDeep,
                  radius: _height / 2,
                  shadeOpacity: value ? 0.34 : 0.14,
                  highlightOpacity: value ? 0.35 : 0.85,
                ),
                child: AnimatedAlign(
                  duration: duration,
                  curve: Curves.easeOut,
                  alignment: value ? Alignment.centerRight : Alignment.centerLeft,
                  child: const SizedBox(
                    width: _knob,
                    height: _knob,
                    child: DecoratedBox(
                      decoration: ClayDecoration(
                        color: ClayColors.clay,
                        radius: _knob / 2,
                        shadowOpacity: 0.18,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
