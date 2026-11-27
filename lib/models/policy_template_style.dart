import 'package:flutter/foundation.dart';

/// Natural, non-claymorphism typography choices for public hosted policy pages (`/p/<slug-id>`).
enum PolicyFontFamily {
  sans('Clean Sans', 'sans', '-apple-system, BlinkMacSystemFont, "Inter", "Segoe UI", Roboto, Helvetica, Arial, sans-serif'),
  serif('Editorial Serif', 'serif', 'Georgia, "Iowan Old Style", "Apple Garamond", "Times New Roman", serif'),
  mono('Technical Mono', 'mono', '"JetBrains Mono", "SFMono-Regular", Consolas, "Liberation Mono", Menlo, monospace');

  final String label;
  final String code;
  final String cssStack;

  const PolicyFontFamily(this.label, this.code, this.cssStack);

  static PolicyFontFamily fromCode(String? code) {
    return PolicyFontFamily.values.firstWhere(
      (e) => e.code == code,
      orElse: () => PolicyFontFamily.sans,
    );
  }
}

/// Theme appearance mode for public hosted policy pages (`/p/<slug-id>`).
enum PolicyThemeMode {
  light('Light Paper', 'light'),
  dark('Dark Slate', 'dark'),
  system('Auto System', 'system');

  final String label;
  final String code;
  const PolicyThemeMode(this.label, this.code);

  static PolicyThemeMode fromCode(String? code) {
    return PolicyThemeMode.values.firstWhere(
      (e) => e.code == code,
      orElse: () => PolicyThemeMode.light,
    );
  }
}

/// Layout density / container style for public hosted policy pages (`/p/<slug-id>`).
enum PolicyLayoutStyle {
  documentCard('Framed Document', 'card'),
  minimalFlat('Pure Flat HTML', 'flat');

  final String label;
  final String code;
  const PolicyLayoutStyle(this.label, this.code);

  static PolicyLayoutStyle fromCode(String? code) {
    return PolicyLayoutStyle.values.firstWhere(
      (e) => e.code == code,
      orElse: () => PolicyLayoutStyle.documentCard,
    );
  }
}

/// Curated brand accent presets for the public policy template.
class PolicyAccentPreset {
  final String label;
  final String hex;

  const PolicyAccentPreset({required this.label, required this.hex});
}

/// Customizable visual template configuration for a hosted Privacy Policy & Terms page.
///
/// Intentionally distinct from Privacly's Claymorphism studio UI so public `/p/<slug-id>`
/// pages look like clean, authentic, developer-owned HTML legal documents.
@immutable
class PolicyTemplateStyle {
  final PolicyThemeMode themeMode;
  final PolicyFontFamily fontFamily;
  final PolicyLayoutStyle layoutStyle;
  final String accentHex;
  final String logoUrl;
  final String headerTagline;
  final String footerNote;
  final bool showTableOfContents;

  const PolicyTemplateStyle({
    this.themeMode = PolicyThemeMode.light,
    this.fontFamily = PolicyFontFamily.sans,
    this.layoutStyle = PolicyLayoutStyle.documentCard,
    this.accentHex = '#2563EB',
    this.logoUrl = '',
    this.headerTagline = '',
    this.footerNote = '',
    this.showTableOfContents = true,
  });

  static const List<PolicyAccentPreset> accentPresets = [
    PolicyAccentPreset(label: 'Royal Blue', hex: '#2563EB'),
    PolicyAccentPreset(label: 'Emerald', hex: '#059669'),
    PolicyAccentPreset(label: 'Indigo', hex: '#4F46E5'),
    PolicyAccentPreset(label: 'Slate Ink', hex: '#0F172A'),
    PolicyAccentPreset(label: 'Crimson', hex: '#DC2626'),
    PolicyAccentPreset(label: 'Amber', hex: '#D97706'),
  ];

  PolicyTemplateStyle copyWith({
    PolicyThemeMode? themeMode,
    PolicyFontFamily? fontFamily,
    PolicyLayoutStyle? layoutStyle,
    String? accentHex,
    String? logoUrl,
    String? headerTagline,
    String? footerNote,
    bool? showTableOfContents,
  }) {
    return PolicyTemplateStyle(
      themeMode: themeMode ?? this.themeMode,
      fontFamily: fontFamily ?? this.fontFamily,
      layoutStyle: layoutStyle ?? this.layoutStyle,
      accentHex: accentHex ?? this.accentHex,
      logoUrl: logoUrl ?? this.logoUrl,
      headerTagline: headerTagline ?? this.headerTagline,
      footerNote: footerNote ?? this.footerNote,
      showTableOfContents: showTableOfContents ?? this.showTableOfContents,
    );
  }

  Map<String, dynamic> toCompactJson() {
    return <String, dynamic>{
      if (themeMode != PolicyThemeMode.light) 'tm': themeMode.code,
      if (fontFamily != PolicyFontFamily.sans) 'ff': fontFamily.code,
      if (layoutStyle != PolicyLayoutStyle.documentCard) 'ls': layoutStyle.code,
      if (accentHex.trim().isNotEmpty && accentHex.trim().toUpperCase() != '#2563EB')
        'ac': normalizeHex(accentHex),
      if (logoUrl.trim().isNotEmpty) 'lg': logoUrl.trim(),
      if (headerTagline.trim().isNotEmpty) 'ht': headerTagline.trim(),
      if (footerNote.trim().isNotEmpty) 'fn': footerNote.trim(),
      if (!showTableOfContents) 'toc': false,
    };
  }

  factory PolicyTemplateStyle.fromCompactJson(Map<String, dynamic>? json) {
    if (json == null) return const PolicyTemplateStyle();
    return PolicyTemplateStyle(
      themeMode: PolicyThemeMode.fromCode(json['tm'] as String?),
      fontFamily: PolicyFontFamily.fromCode(json['ff'] as String?),
      layoutStyle: PolicyLayoutStyle.fromCode(json['ls'] as String?),
      accentHex: normalizeHex(json['ac'] as String? ?? '#2563EB'),
      logoUrl: (json['lg'] as String? ?? '').trim(),
      headerTagline: (json['ht'] as String? ?? '').trim(),
      footerNote: (json['fn'] as String? ?? '').trim(),
      showTableOfContents: (json['toc'] as bool?) ?? true,
    );
  }

  static String normalizeHex(String raw) {
    final cleaned = raw.trim().replaceAll('#', '').toUpperCase();
    if (RegExp(r'^[0-9A-F]{6}$').hasMatch(cleaned)) {
      return '#$cleaned';
    }
    return '#2563EB';
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PolicyTemplateStyle &&
        other.themeMode == themeMode &&
        other.fontFamily == fontFamily &&
        other.layoutStyle == layoutStyle &&
        other.accentHex == accentHex &&
        other.logoUrl == logoUrl &&
        other.headerTagline == headerTagline &&
        other.footerNote == footerNote &&
        other.showTableOfContents == showTableOfContents;
  }

  @override
  int get hashCode => Object.hash(
        themeMode,
        fontFamily,
        layoutStyle,
        accentHex,
        logoUrl,
        headerTagline,
        footerNote,
        showTableOfContents,
      );
}
