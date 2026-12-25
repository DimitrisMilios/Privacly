import 'package:flutter/material.dart';

import '../../../models/policy_template_style.dart';

/// Resolved color and typography tokens for the natural, non-claymorphism policy template.
class NaturalDocumentPalette {
  final bool isDark;
  final Color pageBackground;
  final Color surfaceBackground;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color mutedTextColor;
  final Color borderColor;
  final Color subtleFillColor;
  final Color accentColor;

  const NaturalDocumentPalette({
    required this.isDark,
    required this.pageBackground,
    required this.surfaceBackground,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.mutedTextColor,
    required this.borderColor,
    required this.subtleFillColor,
    required this.accentColor,
  });

  factory NaturalDocumentPalette.resolve(BuildContext context, PolicyTemplateStyle style) {
    final platformDark = MediaQuery.platformBrightnessOf(context) == Brightness.dark;
    final isDark = switch (style.themeMode) {
      PolicyThemeMode.light => false,
      PolicyThemeMode.dark => true,
      PolicyThemeMode.system => platformDark,
    };
    final isFlat = style.layoutStyle == PolicyLayoutStyle.minimalFlat;
    final accent = parseHexColor(style.accentHex);

    if (isDark) {
      return NaturalDocumentPalette(
        isDark: true,
        pageBackground: isFlat ? const Color(0xFF0B0F19) : const Color(0xFF090D16),
        surfaceBackground: isFlat ? const Color(0xFF0B0F19) : const Color(0xFF111827),
        primaryTextColor: const Color(0xFFF8FAFC),
        secondaryTextColor: const Color(0xFFE2E8F0),
        mutedTextColor: const Color(0xFF94A3B8),
        borderColor: const Color(0xFF1E293B),
        subtleFillColor: const Color(0xFF1E293B).withValues(alpha: 0.55),
        accentColor: accent,
      );
    }

    return NaturalDocumentPalette(
      isDark: false,
      pageBackground: isFlat ? Colors.white : const Color(0xFFF8FAFC),
      surfaceBackground: Colors.white,
      primaryTextColor: const Color(0xFF0F172A),
      secondaryTextColor: const Color(0xFF334155),
      mutedTextColor: const Color(0xFF64748B),
      borderColor: const Color(0xFFE2E8F0),
      subtleFillColor: const Color(0xFFF1F5F9),
      accentColor: accent,
    );
  }

  static Color parseHexColor(String rawHex) {
    final normalized = PolicyTemplateStyle.normalizeHex(rawHex).replaceFirst('#', '');
    final value = int.tryParse('FF$normalized', radix: 16) ?? 0xFF2563EB;
    return Color(value);
  }

  static TextStyle textStyle(
    PolicyFontFamily family, {
    required double fontSize,
    required Color color,
    FontWeight fontWeight = FontWeight.w400,
    double height = 1.6,
    double? letterSpacing,
    TextDecoration? decoration,
  }) {
    final fontName = switch (family) {
      PolicyFontFamily.sans => null,
      PolicyFontFamily.serif => 'Georgia',
      PolicyFontFamily.mono => 'monospace',
    };
    return TextStyle(
      fontFamily: fontName,
      fontSize: fontSize,
      color: color,
      fontWeight: fontWeight,
      height: height,
      letterSpacing: letterSpacing,
      decoration: decoration,
    );
  }
}
