import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_theme.dart';
import '../../../viewmodels/generator_viewmodel.dart';
import '../../shared/clay/clay.dart';
import '../../shared/document/natural_document_palette.dart';
import '../../shared/document/natural_document_surface.dart';

/// Right-hand live preview pane supporting Rendered, Markdown, and Raw HTML modes.
class PreviewPane extends StatelessWidget {
  const PreviewPane({super.key});

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GeneratorViewModel>();

    return Container(
      decoration: const ClayDecoration.surface(
        color: ClayColors.clay,
        radius: ClayDimensions.radiusClayLg,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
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
