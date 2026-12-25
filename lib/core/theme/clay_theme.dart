import 'package:flutter/material.dart';

import 'clay_decorations.dart';

/// Centralized "Clean & Fresh" claymorphism colour tokens for Privacly.
///
/// Exact palette anchors:
/// - `#FFFBF7` Warm Ivory (raised clay cards & document surface)
/// - `#E9F0FA` Soft Ice Blue (page canvas)
/// - `#4D688C` Slate Steel Blue (primary brand clay)
/// - `#59584A` Warm Olive Charcoal (secondary clay accent & ink)
class ClayColors {
  const ClayColors._();

  // Base surfaces
  static const Color canvas = Color(0xFFE9F0FA); // Soft Ice Blue page canvas
  static const Color canvasDeep = Color(0xFFDCE6F5); // Subtle deeper ice backdrop
  static const Color clay = Color(0xFFFFFBF7); // Warm Ivory raised clay surface
  static const Color clayDeep = Color(0xFFDCE6F5); // Sunken wells, inputs, tracks
  static const Color claySoft = Color(0xFFF6F8FC); // Secondary soft card tint

  // Clay lighting (used by ClayDecoration)
  static const Color clayLight = Color(0xFFFFFFFF); // Top-left inner highlight
  static const Color clayShade = Color(0xFF334866); // Cool slate inner shade
  static const Color clayShadow = Color(0xFF334866); // Outer floating shadow

  // Primary brand clay (Slate Steel Blue)
  static const Color primary = Color(0xFF4D688C);
  static const Color primaryDeep = Color(0xFF334866);
  static const Color primaryLight = Color(0xFF7491B8);
  static const Color primarySoft = Color(0xFFDCE7F6);

  // Secondary brand clay (Warm Olive Charcoal)
  static const Color olive = Color(0xFF59584A);
  static const Color oliveDeep = Color(0xFF3C3B31);
  static const Color oliveLight = Color(0xFF7C7B69);
  static const Color oliveSoft = Color(0xFFECEAE2);

  // Semantic clay
  static const Color sage = Color(0xFF5C8D6B);
  static const Color sageDeep = Color(0xFF3F6A4D);
  static const Color sageLight = Color(0xFF83B593);
  static const Color sageSoft = Color(0xFFDFF0E4);

  static const Color coral = Color(0xFFD9675B);
  static const Color coralDeep = Color(0xFFB54C40);
  static const Color coralLight = Color(0xFFF29A90);
  static const Color coralSoft = Color(0xFFFBE4E1);

  static const Color amber = Color(0xFFC99A3B);
  static const Color amberSoft = Color(0xFFF9EED7);

  // Typography
  static const Color textPrimary = Color(0xFF282B2B);
  static const Color textSecondary = Color(0xFF59584A);
  static const Color textMuted = Color(0xFF757B84);
  static const Color textOnPrimary = Color(0xFFFFFBF7);
}

/// Centralized spacing, sizing, and clay geometry tokens (matching Mockuply & KursorQR).
class ClayDimensions {
  const ClayDimensions._();

  // Layout
  static const double navbarHeight = 72.0;
  static const double maxContentWidth = 1480.0;
  static const double viewerMaxWidth = 860.0;
  static const double desktopBreakpoint = 1040.0;
  static const double tabletBreakpoint = 720.0;

  // Spacing
  static const double spacingXs = 4.0;
  static const double spacingSm = 8.0;
  static const double spacingMd = 12.0;
  static const double spacingLg = 16.0;
  static const double spacingXl = 20.0;
  static const double spacingXxl = 24.0;

  // Clay radii & depth
  static const double radiusSm = 12.0;
  static const double radiusClaySm = 16.0; // inputs, chips, compact controls
  static const double radiusClay = 24.0; // buttons, small cards, toasts
  static const double radiusClayLg = 32.0; // major cards, preview paper, dialogs
  static const double radiusClayXl = 36.0; // floating navbar, export dock
  static const double clayDepth = 6.0;
  static const double clayLift = 16.0;

  // Font sizes
  static const double fontXs = 10.5;
  static const double fontSm = 12.0;
  static const double fontBody = 13.5;
  static const double fontMd = 14.5;
  static const double fontLg = 16.0;
  static const double fontXl = 20.0;
  static const double fontHero = 26.0;
}

/// Light-only Claymorphism ThemeData factory for Privacly.
class ClayTheme {
  const ClayTheme._();

  /// System-first humanist/geometric UI font stack (zero runtime font fetches,
  /// zero layout shifts, fast shaping on low-end CPUs).
  static const List<String> systemFontFallback = [
    'Inter',
    'Segoe UI',
    '-apple-system',
    'BlinkMacSystemFont',
    'Roboto',
    'Helvetica Neue',
    'Arial',
    'sans-serif',
  ];

  static TextTheme textTheme() {
    final base = ThemeData.light().textTheme.apply(
      bodyColor: ClayColors.textPrimary,
      displayColor: ClayColors.textPrimary,
      fontFamilyFallback: systemFontFallback,
    );
    return base.copyWith(
      displayLarge: base.displayLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -1.4),
      displayMedium: base.displayMedium?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -1.0),
      displaySmall: base.displaySmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.8),
      headlineLarge: base.headlineLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.7),
      headlineMedium: base.headlineMedium?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.5),
      headlineSmall: base.headlineSmall?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.4),
      titleLarge: base.titleLarge?.copyWith(fontWeight: FontWeight.w800, letterSpacing: -0.3),
      titleMedium: base.titleMedium?.copyWith(fontWeight: FontWeight.w700),
      titleSmall: base.titleSmall?.copyWith(fontWeight: FontWeight.w700),
      bodyLarge: base.bodyLarge?.copyWith(fontWeight: FontWeight.w500, height: 1.55),
      bodyMedium: base.bodyMedium?.copyWith(fontWeight: FontWeight.w500, height: 1.5),
      bodySmall: base.bodySmall?.copyWith(fontWeight: FontWeight.w500, height: 1.45),
      labelLarge: base.labelLarge?.copyWith(fontWeight: FontWeight.w700),
      labelMedium: base.labelMedium?.copyWith(fontWeight: FontWeight.w700),
      labelSmall: base.labelSmall?.copyWith(fontWeight: FontWeight.w700),
    );
  }

  static ThemeData light() {
    final text = textTheme();
    return ThemeData(
      useMaterial3: true,
      brightness: Brightness.light,
      scaffoldBackgroundColor: ClayColors.canvas,
      canvasColor: ClayColors.canvas,
      splashFactory: NoSplash.splashFactory,
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      hoverColor: Colors.transparent,
      focusColor: Colors.transparent,
      colorScheme: const ColorScheme.light(
        primary: ClayColors.primary,
        secondary: ClayColors.olive,
        surface: ClayColors.clay,
        error: ClayColors.coralDeep,
        onPrimary: ClayColors.textOnPrimary,
        onSecondary: ClayColors.textOnPrimary,
        onSurface: ClayColors.textPrimary,
        onError: Colors.white,
      ),
      textTheme: text,
      inputDecorationTheme: const InputDecorationTheme(
        filled: false,
        isDense: true,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        labelStyle: TextStyle(color: ClayColors.textMuted, fontSize: ClayDimensions.fontBody),
        hintStyle: TextStyle(color: ClayColors.textMuted, fontSize: ClayDimensions.fontBody),
        border: InputBorder.none,
        enabledBorder: InputBorder.none,
        focusedBorder: InputBorder.none,
        errorBorder: InputBorder.none,
        disabledBorder: InputBorder.none,
      ),
      textSelectionTheme: TextSelectionThemeData(
        cursorColor: ClayColors.primary,
        selectionColor: ClayColors.primary.withValues(alpha: 0.22),
        selectionHandleColor: ClayColors.primary,
      ),
      dialogTheme: const DialogThemeData(
        backgroundColor: Colors.transparent,
        elevation: 0,
        shadowColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
      ),
      tooltipTheme: TooltipThemeData(
        decoration: const ClayDecoration(
          color: ClayColors.clay,
          radius: ClayDimensions.radiusClaySm,
          shadowOpacity: 0.14,
          borderColor: ClayColors.canvasDeep,
        ),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        margin: const EdgeInsets.all(8),
        waitDuration: const Duration(milliseconds: 420),
        textStyle: text.labelMedium?.copyWith(color: ClayColors.textPrimary, fontSize: ClayDimensions.fontSm),
      ),
      dividerTheme: const DividerThemeData(color: Colors.transparent, space: 16, thickness: 0),
      iconTheme: const IconThemeData(color: ClayColors.textPrimary),
      scrollbarTheme: ScrollbarThemeData(
        radius: const Radius.circular(99),
        thickness: WidgetStateProperty.all(6),
        thumbColor: WidgetStateProperty.all(ClayColors.primary.withValues(alpha: 0.22)),
      ),
      materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
      visualDensity: VisualDensity.standard,
    );
  }
}
