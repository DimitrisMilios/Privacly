import 'package:flutter/material.dart';

import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_motion.dart';
import '../../../core/theme/clay_theme.dart';

class ClaySegment<T> {
  final T value;
  final String label;
  final IconData? icon;

  const ClaySegment({required this.value, required this.label, this.icon});
}

/// Zero-blur sunken segmented track with a crisp <=100ms ease-out sliding puck.
///
/// Avoids `TextPainter.layout()` inside `build()` and multi-spring controllers.
class ClaySegmented<T> extends StatelessWidget {
  final List<ClaySegment<T>> segments;
  final T selected;
  final ValueChanged<T> onChanged;
  final double height;
  final bool expand;
  final Color puckColor;

  const ClaySegmented({
    super.key,
    required this.segments,
    required this.selected,
    required this.onChanged,
    this.height = 42,
    this.expand = false,
    this.puckColor = ClayColors.clay,
  });

  @override
  Widget build(BuildContext context) {
    final n = segments.length;
    if (n == 0) return const SizedBox.shrink();

    const pad = 4.0;
    final puckH = height - pad * 2;
    final rawIndex = segments.indexWhere((s) => s.value == selected);
    final index = rawIndex < 0 ? 0 : rawIndex;
    final alignX = n <= 1 ? 0.0 : -1.0 + (2.0 * index) / (n - 1);
    final isPrimaryPuck = puckColor == ClayColors.primary;
    final selectedFg = isPrimaryPuck ? ClayColors.textOnPrimary : ClayColors.primaryDeep;
    final duration = ClayMotion.of(context).toggle;

    final puckDecoration = ClayDecoration(
      color: puckColor,
      radius: puckH / 2,
      shadowOpacity: 0.14,
      highlightColor: isPrimaryPuck ? ClayColors.primaryLight : ClayColors.clayLight,
      shadeColor: isPrimaryPuck ? ClayColors.primaryDeep : ClayColors.clayShade,
      highlightOpacity: isPrimaryPuck ? 0.50 : 0.92,
      shadeOpacity: isPrimaryPuck ? 0.46 : 0.14,
    );

    final track = Container(
      height: height,
      padding: const EdgeInsets.all(pad),
      decoration: ClayDecoration.well(radius: height / 2),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: duration,
              curve: Curves.easeOut,
              alignment: Alignment(alignX, 0),
              child: FractionallySizedBox(
                widthFactor: 1 / n,
                heightFactor: 1,
                child: DecoratedBox(decoration: puckDecoration),
              ),
            ),
          ),
          Row(
            mainAxisSize: expand ? MainAxisSize.max : MainAxisSize.min,
            children: [
              for (var i = 0; i < n; i++)
                Expanded(
                  child: MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChanged(segments[i].value),
                      child: SizedBox(
                        height: puckH,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 12),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              if (segments[i].icon != null) ...[
                                Icon(
                                  segments[i].icon,
                                  size: 15,
                                  color: i == index ? selectedFg : ClayColors.textMuted,
                                ),
                                const SizedBox(width: 5),
                              ],
                              Flexible(
                                child: Text(
                                  segments[i].label,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    color: i == index ? selectedFg : ClayColors.textMuted,
                                    fontSize: ClayDimensions.fontSm,
                                    fontWeight: FontWeight.w800,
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
            ],
          ),
        ],
      ),
    );

    return expand ? track : IntrinsicWidth(child: track);
  }
}
