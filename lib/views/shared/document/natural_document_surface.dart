import 'package:flutter/material.dart';

import '../../../core/constants/legal_clauses.dart';
import '../../../models/policy_config.dart';
import '../../../models/policy_template_style.dart';
import 'natural_document_palette.dart';

/// Natural, clean HTML-style legal document widget shared by both the public
/// `/p/<slugId>` & `/view?d=...` reader and the Studio live preview.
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

    final safeLogoUrl = LegalClauses.sanitizeHttpsUrl(style.logoUrl);
    final safeSupportUrl = LegalClauses.sanitizeWebUrl(config.supportUrl);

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
                ),
          child: SelectionArea(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (safeLogoUrl.isNotEmpty ||
                    style.headerTagline.trim().isNotEmpty ||
                    safeSupportUrl.isNotEmpty) ...[
                  Wrap(
                    spacing: 14,
                    runSpacing: 10,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (safeLogoUrl.isNotEmpty)
                        ClipRRect(
                          borderRadius: BorderRadius.circular(10),
                          child: Image.network(
                            safeLogoUrl,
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
                          if (safeSupportUrl.isNotEmpty)
                            MouseRegion(
                              cursor: SystemMouseCursors.click,
                              child: GestureDetector(
                                onTap: () => onOpenLink(safeSupportUrl),
                                child: Text(
                                  safeSupportUrl,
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
                for (var i = 0; i < document.sections.length; i++) ...[
                  RepaintBoundary(
                    child: _NaturalSectionBlock(
                      key: sectionKeys?[document.sections[i].id],
                      index: i + 1,
                      section: document.sections[i],
                      palette: palette,
                      fontFamily: style.fontFamily,
                      onOpenLink: onOpenLink,
                    ),
                  ),
                  if (i < document.sections.length - 1) const SizedBox(height: 28),
                ],
              ],
            ),
          ),
        ),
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
            child: Builder(
              builder: (context) {
                final safeUrl = LegalClauses.sanitizeWebUrl(link.url);
                return Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  decoration: BoxDecoration(
                    color: palette.subtleFillColor,
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: palette.borderColor),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (safeUrl.isNotEmpty)
                        MouseRegion(
                          cursor: SystemMouseCursors.click,
                          child: GestureDetector(
                            onTap: () => onOpenLink(safeUrl),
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
                        )
                      else
                        Text(
                          link.label,
                          style: NaturalDocumentPalette.textStyle(
                            fontFamily,
                            fontSize: 14.5,
                            fontWeight: FontWeight.w600,
                            color: palette.primaryTextColor,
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
                );
              },
            ),
          ),
      ],
    );
  }
}
