import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/legal_clauses.dart';
import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_theme.dart';
import '../../../viewmodels/generator_viewmodel.dart';
import '../../viewer/policy_viewer_screen.dart';
import 'clay_card.dart';

/// Right-hand live preview pane supporting Rendered, Markdown, and Raw HTML modes.
class PreviewPane extends StatelessWidget {
  const PreviewPane({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GeneratorViewModel>();

    return Container(
      decoration: const ClayDecoration(
        color: ClayColors.clay,
        radius: ClayDimensions.radiusClayLg,
        depth: ClayDimensions.clayDepth,
        lift: ClayDimensions.clayLift,
        shadowOpacity: 0.14,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header controls
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 14),
            child: Wrap(
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              runSpacing: 12,
              children: [
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: vm.isValid ? ClayColors.sageSoft : ClayColors.coralSoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            vm.isValid ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                            size: 15,
                            color: vm.isValid ? ClayColors.sageDeep : ClayColors.coralDeep,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            vm.isValid ? 'Store Ready' : 'Needs Required Info',
                            style: TextStyle(
                              color: vm.isValid ? ClayColors.sageDeep : ClayColors.coralDeep,
                              fontSize: ClayDimensions.fontSm,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: ClayColors.primarySoft,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Text(
                        vm.config.collectsNoData
                            ? 'Zero-Data'
                            : '${vm.config.selectedSdkIds.length + vm.config.customSdks.length} SDKs',
                        style: const TextStyle(
                          color: ClayColors.primaryDeep,
                          fontSize: ClayDimensions.fontSm,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
                ClaySegmented<PreviewFormat>(
                  height: 38,
                  puckColor: ClayColors.primary,
                  selected: vm.previewFormat,
                  onChanged: vm.setPreviewFormat,
                  segments: const [
                    ClaySegment(value: PreviewFormat.rendered, label: 'Rendered'),
                    ClaySegment(value: PreviewFormat.markdown, label: 'Markdown'),
                    ClaySegment(value: PreviewFormat.html, label: 'HTML'),
                  ],
                ),
              ],
            ),
          ),

          if (vm.showDocTabToggle && vm.previewFormat == PreviewFormat.rendered)
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: ClaySegmented<ActiveDocTab>(
                  height: 36,
                  puckColor: ClayColors.clay,
                  selected: vm.previewDocTab,
                  onChanged: vm.setPreviewDocTab,
                  segments: const [
                    ClaySegment(value: ActiveDocTab.privacy, label: 'Privacy Policy'),
                    ClaySegment(value: ActiveDocTab.terms, label: 'Terms & Conditions'),
                  ],
                ),
              ),
            ),

          Container(height: 1.5, color: ClayColors.canvasDeep.withValues(alpha: 0.7)),

          // Live preview content area: renders the exact natural non-claymorphism template
          Expanded(
            child: switch (vm.previewFormat) {
              PreviewFormat.rendered => Builder(
                  builder: (context) {
                    final palette = NaturalDocumentPalette.resolve(context, vm.templateStyle);
                    return Container(
                      color: palette.pageBackground,
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(20, 24, 20, 130),
                        child: NaturalLegalDocumentSurface(
                          config: vm.config,
                          document: vm.activeRenderedDoc,
                          palette: palette,
                          onOpenLink: vm.openExternalUrl,
                        ),
                      ),
                    );
                  },
                ),
              PreviewFormat.markdown => _SourceCodePreview(code: vm.markdownOutput),
              PreviewFormat.html => _SourceCodePreview(code: vm.htmlOutput),
            },
          ),
        ],
      ),
    );
  }
}

class _SourceCodePreview extends StatelessWidget {
  final String code;

  const _SourceCodePreview({required this.code});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 118),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: const ClayDecoration.well(
          color: ClayColors.claySoft,
          radius: ClayDimensions.radiusClay,
          depth: 4.5,
        ),
        child: SingleChildScrollView(
          child: SelectableText(
            code,
            style: const TextStyle(
              fontFamily: 'monospace',
              fontSize: 12.5,
              height: 1.55,
              color: ClayColors.textPrimary,
            ),
          ),
        ),
      ),
    );
  }
}

/// Reusable, clean, mobile-friendly rendered legal document widget shared by
/// both the Generator live preview and the standalone `/view` public reader.
class LegalDocumentView extends StatelessWidget {
  final LegalDocument document;
  final ValueChanged<String> onOpenLink;
  final Map<String, GlobalKey>? sectionKeys;

  const LegalDocumentView({
    super.key,
    required this.document,
    required this.onOpenLink,
    this.sectionKeys,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return SelectionArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            document.title,
            style: textTheme.headlineSmall?.copyWith(
              color: ClayColors.primary,
              fontWeight: FontWeight.w900,
              letterSpacing: -0.5,
            ),
          ),
          const SizedBox(height: 6),
          Wrap(
            spacing: 10,
            runSpacing: 6,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Text(
                document.subtitle,
                style: textTheme.bodyMedium?.copyWith(
                  color: ClayColors.olive,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Container(
                width: 4,
                height: 4,
                decoration: const BoxDecoration(
                  color: ClayColors.textMuted,
                  shape: BoxShape.circle,
                ),
              ),
              Text(
                'Effective ${document.effectiveDate}',
                style: textTheme.bodyMedium?.copyWith(
                  color: ClayColors.textMuted,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Container(height: 1.5, color: ClayColors.canvasDeep),
          const SizedBox(height: 22),
          for (var i = 0; i < document.sections.length; i++) ...[
            _LegalSectionBlock(
              key: sectionKeys?[document.sections[i].id],
              index: i + 1,
              section: document.sections[i],
              onOpenLink: onOpenLink,
            ),
            if (i < document.sections.length - 1) const SizedBox(height: 24),
          ],
        ],
      ),
    );
  }
}

class _LegalSectionBlock extends StatelessWidget {
  final int index;
  final LegalSection section;
  final ValueChanged<String> onOpenLink;

  const _LegalSectionBlock({
    super.key,
    required this.index,
    required this.section,
    required this.onOpenLink,
  });

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(
              width: 26,
              height: 26,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: ClayColors.primarySoft,
                borderRadius: BorderRadius.circular(9),
              ),
              child: Text(
                '$index',
                style: const TextStyle(
                  color: ClayColors.primary,
                  fontSize: ClayDimensions.fontSm,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                section.title,
                style: textTheme.titleMedium?.copyWith(
                  color: ClayColors.textPrimary,
                  fontWeight: FontWeight.w800,
                  fontSize: 16.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (final paragraph in section.paragraphs)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Text(
              paragraph,
              style: textTheme.bodyMedium?.copyWith(
                color: ClayColors.textPrimary.withValues(alpha: 0.90),
                height: 1.62,
                fontSize: 14.5,
              ),
            ),
          ),
        for (final bullet in section.bullets)
          Padding(
            padding: const EdgeInsets.only(left: 6, bottom: 8),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 8, right: 10),
                  child: Container(
                    width: 6,
                    height: 6,
                    decoration: const BoxDecoration(
                      color: ClayColors.primary,
                      shape: BoxShape.circle,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    bullet,
                    style: textTheme.bodyMedium?.copyWith(
                      color: ClayColors.textPrimary.withValues(alpha: 0.88),
                      height: 1.58,
                      fontSize: 14,
                    ),
                  ),
                ),
              ],
            ),
          ),
        for (final link in section.links)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              decoration: BoxDecoration(
                color: ClayColors.claySoft,
                borderRadius: BorderRadius.circular(ClayDimensions.radiusClaySm),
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
                          Text(
                            link.label,
                            style: const TextStyle(
                              color: ClayColors.primary,
                              fontWeight: FontWeight.w800,
                              fontSize: 14,
                              decoration: TextDecoration.underline,
                              decorationColor: ClayColors.primaryLight,
                            ),
                          ),
                          const SizedBox(width: 5),
                          const Icon(Icons.open_in_new_rounded, size: 14, color: ClayColors.primary),
                        ],
                      ),
                    ),
                  ),
                  if (link.description != null) ...[
                    const SizedBox(height: 4),
                    Text(
                      link.description!,
                      style: textTheme.bodySmall?.copyWith(
                        color: ClayColors.textSecondary,
                        height: 1.48,
                        fontSize: 13,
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
