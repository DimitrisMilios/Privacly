import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/constants/legal_clauses.dart';
import '../../models/policy_config.dart';
import '../../models/policy_template_style.dart';
import '../../viewmodels/generator_viewmodel.dart';
import '../../viewmodels/viewer_viewmodel.dart';

/// Pure, natural HTML-like public reader screen (`/p/<slugId>` and `/view?d=...`).
///
/// Designed for end-users, Apple App Store Review, and Google Play Console:
/// - Uses ZERO Claymorphism (completely separate from the Privacly app studio UI).
/// - Contains ZERO Privacly branding, edit buttons, or toolbars (looks 100% like a plain,
///   clean static HTML legal document hosted directly by the app developer).
/// - Respects the developer's customized [PolicyTemplateStyle] (Light/Dark/Auto theme,
///   brand accent color, Sans/Serif/Mono typography, framed vs flat layout, optional logo,
///   header tagline, and custom footer copyright).
class PolicyViewerScreen extends StatefulWidget {
  const PolicyViewerScreen({super.key});

  @override
  State<PolicyViewerScreen> createState() => _PolicyViewerScreenState();
}

class _PolicyViewerScreenState extends State<PolicyViewerScreen> {
  final Map<String, GlobalKey> _sectionKeys = {};

  GlobalKey _keyFor(String sectionId) => _sectionKeys.putIfAbsent(sectionId, GlobalKey.new);

  void _scrollToSection(String sectionId) {
    final targetContext = _sectionKeys[sectionId]?.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 280),
      curve: Curves.easeOutCubic,
      alignment: 0.05,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ViewerViewModel>();

    if (vm.isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        body: Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF2563EB)),
          ),
        ),
      );
    }

    if (vm.hasError) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.description_outlined, color: Color(0xFF64748B), size: 36),
                      const SizedBox(height: 16),
                      const Text(
                        'Document Not Found',
                        style: TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        vm.errorMessage ?? 'The requested legal document is unavailable.',
                        style: const TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 14,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final config = vm.config!;
    final doc = vm.activeDocument!;
    final style = config.templateStyle;
    final palette = NaturalDocumentPalette.resolve(context, style);
    final sectionKeyMap = {for (final s in doc.sections) s.id: _keyFor(s.id)};

    return Scaffold(
      backgroundColor: palette.pageBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: style.layoutStyle == PolicyLayoutStyle.minimalFlat ? 24 : 40,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Minimal natural tab switcher ONLY if the developer published Both (Privacy + Terms)
                  if (vm.canSwitchTabs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: palette.surfaceBackground,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: palette.borderColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _NaturalTabButton(
                                label: 'Privacy Policy',
                                selected: vm.activeTab == ActiveDocTab.privacy,
                                palette: palette,
                                fontFamily: style.fontFamily,
                                onTap: () => vm.setActiveTab(ActiveDocTab.privacy),
                              ),
                              const SizedBox(width: 4),
                              _NaturalTabButton(
                                label: 'Terms & Conditions',
                                selected: vm.activeTab == ActiveDocTab.terms,
                                palette: palette,
                                fontFamily: style.fontFamily,
                                onTap: () => vm.setActiveTab(ActiveDocTab.terms),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                  // Natural HTML-style document container
                  NaturalLegalDocumentSurface(
                    config: config,
                    document: doc,
                    palette: palette,
                    sectionKeys: sectionKeyMap,
                    onJumpToSection: _scrollToSection,
                    onOpenLink: vm.openExternalUrl,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NaturalTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final NaturalDocumentPalette palette;
  final PolicyFontFamily fontFamily;
  final VoidCallback onTap;

  const _NaturalTabButton({
    required this.label,
    required this.selected,
    required this.palette,
    required this.fontFamily,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? palette.accentColor : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            style: NaturalDocumentPalette.textStyle(
              fontFamily,
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? Colors.white : palette.mutedTextColor,
            ),
          ),
        ),
      ),
    );
  }
}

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

/// Natural, clean HTML-style legal document widget used both on the public `/p/<slugId>`
/// route and inside the Studio live preview so the developer sees the exact final output.
class NaturalLegalDocumentSurface extends StatelessWidget {
  final PolicyConfig config;
  final LegalDocument document;
  final NaturalDocumentPalette palette;
  final Map<String, GlobalKey>? sectionKeys;
  final ValueChanged<String>? onJumpToSection;
  final ValueChanged<String> onOpenLink;

  const NaturalLegalDocumentSurface({
    super.key,
    required this.config,
    required this.document,
    required this.palette,
    required this.onOpenLink,
    this.sectionKeys,
    this.onJumpToSection,
  });

  @override
  Widget build(BuildContext context) {
    final style = config.templateStyle;
    final isFlat = style.layoutStyle == PolicyLayoutStyle.minimalFlat;
    final isMobile = MediaQuery.sizeOf(context).width < 600;
    final dev = config.devName.trim().isEmpty ? 'Developer' : config.devName.trim();
    final footerText = style.footerNote.trim().isNotEmpty
        ? style.footerNote.trim()
        : '© ${DateTime.now().year} $dev. All rights reserved.';

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Container(
          padding: isFlat
              ? EdgeInsets.symmetric(horizontal: isMobile ? 4 : 12, vertical: 12)
              : EdgeInsets.symmetric(horizontal: isMobile ? 22 : 48, vertical: isMobile ? 28 : 44),
          decoration: isFlat
              ? BoxDecoration(color: palette.surfaceBackground)
              : BoxDecoration(
                  color: palette.surfaceBackground,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: palette.borderColor),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: palette.isDark ? 0.25 : 0.03),
                      blurRadius: 10,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
          child: SelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Optional Developer Header Branding (App Icon/Logo + Subtitle/Website)
                if (style.logoUrl.trim().isNotEmpty ||
                    style.headerTagline.trim().isNotEmpty ||
                    config.supportUrl.trim().isNotEmpty) ...[
                  Wrap(
                    spacing: 14,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (style.logoUrl.trim().isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            style.logoUrl.trim(),
                            width: 44,
                            height: 44,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => Container(
                              width: 44,
                              height: 44,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color: palette.subtleFillColor,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: palette.borderColor),
                              ),
                              child: Text(
                                config.appName.trim().isNotEmpty
                                    ? config.appName.trim().substring(0, 1).toUpperCase()
                                    : 'A',
                                style: NaturalDocumentPalette.textStyle(
                                  style.fontFamily,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w700,
                                  color: palette.accentColor,
                                ),
                              ),
                            ),
                          ),
                        ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (style.headerTagline.trim().isNotEmpty)
                            Text(
                              style.headerTagline.trim(),
                              style: NaturalDocumentPalette.textStyle(
                                style.fontFamily,
                                fontSize: 13.5,
                                fontWeight: FontWeight.w600,
                                color: palette.mutedTextColor,
                              ),
                            ),
                          if (config.supportUrl.trim().isNotEmpty)
                            MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                onTap: () => onOpenLink(config.supportUrl.trim()),
                                child: Text(
                                  config.supportUrl.trim(),
                                  style: NaturalDocumentPalette.textStyle(
                                    style.fontFamily,
                                    fontSize: 13,
                                    fontWeight: FontWeight.w500,
                                    color: palette.accentColor,
                                    decoration: TextDecoration.underline,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                ],

                // Document Title & Effective Date Header
                Text(
                  document.title,
                  style: NaturalDocumentPalette.textStyle(
                    style.fontFamily,
                    fontSize: isMobile ? 24 : 30,
                    fontWeight: FontWeight.w700,
                    color: palette.primaryTextColor,
                    height: 1.25,
                    letterSpacing: -0.4,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      document.subtitle,
                      style: NaturalDocumentPalette.textStyle(
                        style.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: palette.accentColor,
                      ),
                    ),
                    Text(
                      '·',
                      style: TextStyle(color: palette.mutedTextColor, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Effective Date: ${document.effectiveDate}',
                      style: NaturalDocumentPalette.textStyle(
                        style.fontFamily,
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: palette.mutedTextColor,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Divider(height: 1, thickness: 1, color: palette.borderColor),
                const SizedBox(height: 24),

                // Optional Clean Table of Contents
                if (style.showTableOfContents && document.sections.length > 3 && onJumpToSection != null) ...[
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: palette.subtleFillColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: palette.borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'CONTENTS',
                          style: NaturalDocumentPalette.textStyle(
                            style.fontFamily,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: palette.mutedTextColor,
                            letterSpacing: 0.8,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Wrap(
                          spacing: 14,
                          runSpacing: 8,
                          children: [
                            for (var i = 0; i < document.sections.length; i++)
                              MouseRegion(
                                cursor: SystemMouseCursors.click,
                                child: GestureDetector(
                                  onTap: () => onJumpToSection!(document.sections[i].id),
                                  child: Text(
                                    '${i + 1}. ${document.sections[i].title}',
                                    style: NaturalDocumentPalette.textStyle(
                                      style.fontFamily,
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w500,
                                      color: palette.accentColor,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                ],

                // Sections
                for (var i = 0; i < document.sections.length; i++) ...[
                  _NaturalSectionBlock(
                    key: sectionKeys?[document.sections[i].id],
                    index: i + 1,
                    section: document.sections[i],
                    palette: palette,
                    fontFamily: style.fontFamily,
                    onOpenLink: onOpenLink,
                  ),
                  if (i < document.sections.length - 1) const SizedBox(height: 28),
                ],
              ],
            ),
          ),
        ),

        // Developer-owned plain footer (Zero Privacly branding)
        Padding(
          padding: const EdgeInsets.only(top: 24, bottom: 16),
          child: Text(
            footerText,
            textAlign: TextAlign.center,
            style: NaturalDocumentPalette.textStyle(
              style.fontFamily,
              fontSize: 13,
              color: palette.mutedTextColor,
            ),
          ),
        ),
      ],
    );
  }
}

class _NaturalSectionBlock extends StatelessWidget {
  final int index;
  final LegalSection section;
  final NaturalDocumentPalette palette;
  final PolicyFontFamily fontFamily;
  final ValueChanged<String> onOpenLink;

  const _NaturalSectionBlock({
    super.key,
    required this.index,
    required this.section,
    required this.palette,
    required this.fontFamily,
    required this.onOpenLink,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$index. ${section.title}',
          style: NaturalDocumentPalette.textStyle(
            fontFamily,
            fontSize: 18,
            fontWeight: FontWeight.w700,
            color: palette.primaryTextColor,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 10),
        for (final paragraph in section.paragraphs)
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Text(
              paragraph,
              style: NaturalDocumentPalette.textStyle(
                fontFamily,
                fontSize: 15,
                color: palette.secondaryTextColor,
                height: 1.68,
              ),
            ),
          ),
        for (final bullet in section.bullets)
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 10, right: 10),
                  child: Container(
                    width: 5,
                    height: 5,
                    decoration: BoxDecoration(
                      color: palette.accentColor,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    bullet,
                    style: NaturalDocumentPalette.textStyle(
                      fontFamily,
                      fontSize: 14.5,
                      color: palette.secondaryTextColor,
                      height: 1.62,
                    ),
                  ),
                ),
              ],
            ),
          ),
        for (final link in section.links)
          Padding(
            padding: const EdgeInsets.only(top: 4, bottom: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              decoration: BoxDecoration(
                color: palette.subtleFillColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: palette.borderColor),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  MouseRegion(
                    cursor: SystemMouseCursors.click,
                    child: GestureDetector(
                      onTap: () => onOpenLink(link.url),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              link.label,
                              style: NaturalDocumentPalette.textStyle(
                                fontFamily,
                                fontSize: 14.5,
                                fontWeight: FontWeight.w600,
                                color: palette.accentColor,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                          const SizedBox(width: 5),
                          Icon(Icons.open_in_new_rounded, size: 14, color: palette.accentColor),
                        ],
                      ),
                    ),
                  ),
                  if (link.description != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      link.description!,
                      style: NaturalDocumentPalette.textStyle(
                        fontFamily,
                        fontSize: 13.5,
                        color: palette.mutedTextColor,
                        height: 1.5,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}
