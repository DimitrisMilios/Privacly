import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/legal_clauses.dart';
import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_theme.dart';
import '../../../models/policy_config.dart';
import '../../../models/studio_types.dart';
import '../../../viewmodels/document_preview_viewmodel.dart';
import '../../../viewmodels/policy_editor_viewmodel.dart';
import '../../shared/clay/clay.dart';
import '../../shared/document/natural_document_palette.dart';
import '../../shared/document/natural_document_surface.dart';

/// Right-hand live preview pane supporting Rendered, Markdown, and Raw HTML modes.
///
/// Subscribes via surgical [Selector] slices (zero root `context.watch`) and
/// virtualizes Markdown/HTML source output into line chunks inside a single
/// [SelectionArea] so CanvasKit never stalls laying out long raw code blobs.
class PreviewPane extends StatelessWidget {
  const PreviewPane({super.key});

  @override
  Widget build(BuildContext context) {
    final preview = context.read<DocumentPreviewViewModel>();

    return RepaintBoundary(
      child: Container(
        decoration: const ClayDecoration.surface(
          color: ClayColors.clay,
          radius: ClayDimensions.radiusClayLg,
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
                      Selector<PolicyEditorViewModel, bool>(
                        selector: (_, vm) => vm.isValid,
                        builder: (context, isValid, _) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: isValid ? ClayColors.sageSoft : ClayColors.coralSoft,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                isValid ? Icons.check_circle_rounded : Icons.error_outline_rounded,
                                size: 15,
                                color: isValid ? ClayColors.sageDeep : ClayColors.coralDeep,
                              ),
                              const SizedBox(width: 6),
                              Text(
                                isValid ? 'Store Ready' : 'Needs Required Info',
                                style: TextStyle(
                                  color: isValid ? ClayColors.sageDeep : ClayColors.coralDeep,
                                  fontSize: ClayDimensions.fontSm,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Selector<PolicyEditorViewModel, ({bool collectsNoData, int sdkCount})>(
                        selector: (_, vm) => (
                          collectsNoData: vm.config.collectsNoData,
                          sdkCount: vm.config.selectedSdkIds.length + vm.config.customSdks.length,
                        ),
                        builder: (context, badge, _) => Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                          decoration: BoxDecoration(
                            color: ClayColors.primarySoft,
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            badge.collectsNoData ? 'Zero-Data' : '${badge.sdkCount} SDKs',
                            style: const TextStyle(
                              color: ClayColors.primaryDeep,
                              fontSize: ClayDimensions.fontSm,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Selector<DocumentPreviewViewModel, PreviewFormat>(
                    selector: (_, vm) => vm.previewFormat,
                    builder: (context, format, _) => ClaySegmented<PreviewFormat>(
                      height: 38,
                      puckColor: ClayColors.primary,
                      selected: format,
                      onChanged: preview.setPreviewFormat,
                      segments: const [
                        ClaySegment(value: PreviewFormat.rendered, label: 'Rendered'),
                        ClaySegment(value: PreviewFormat.markdown, label: 'Markdown'),
                        ClaySegment(value: PreviewFormat.html, label: 'HTML'),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            Selector<DocumentPreviewViewModel, ({bool visible, ActiveDocTab tab})>(
              selector: (_, vm) => (
                visible: vm.showDocTabToggle && vm.previewFormat == PreviewFormat.rendered,
                tab: vm.previewDocTab,
              ),
              builder: (context, slice, _) {
                if (!slice.visible) return const SizedBox.shrink();
                return Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: ClaySegmented<ActiveDocTab>(
                      height: 36,
                      puckColor: ClayColors.clay,
                      selected: slice.tab,
                      onChanged: preview.setPreviewDocTab,
                      segments: const [
                        ClaySegment(value: ActiveDocTab.privacy, label: 'Privacy Policy'),
                        ClaySegment(value: ActiveDocTab.terms, label: 'Terms & Conditions'),
                      ],
                    ),
                  ),
                );
              },
            ),

            Container(height: 1.5, color: ClayColors.canvasDeep.withValues(alpha: 0.7)),

            // Live preview body
            Expanded(
              child: Selector<DocumentPreviewViewModel, PreviewFormat>(
                selector: (_, vm) => vm.previewFormat,
                builder: (context, format, _) {
                  return switch (format) {
                    PreviewFormat.rendered => const _RenderedDocumentPreview(),
                    PreviewFormat.markdown => Selector<DocumentPreviewViewModel, String>(
                        selector: (_, vm) => vm.markdownOutput,
                        builder: (context, code, _) => _ChunkedSourceCodePreview(code: code),
                      ),
                    PreviewFormat.html => Selector<DocumentPreviewViewModel, String>(
                        selector: (_, vm) => vm.htmlOutput,
                        builder: (context, code, _) => _ChunkedSourceCodePreview(code: code),
                      ),
                  };
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _RenderedDocumentPreview extends StatelessWidget {
  const _RenderedDocumentPreview();

  @override
  Widget build(BuildContext context) {
    final preview = context.read<DocumentPreviewViewModel>();

    return Selector<DocumentPreviewViewModel, ({PolicyConfig config, LegalDocument doc})>(
      selector: (_, vm) => (config: vm.renderedConfig, doc: vm.activeRenderedDoc),
      builder: (context, slice, _) {
        final palette = NaturalDocumentPalette.resolve(context, slice.config.templateStyle);
        return Container(
          color: palette.pageBackground,
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 130),
            child: NaturalLegalDocumentSurface(
              config: slice.config,
              document: slice.doc,
              palette: palette,
              onOpenLink: preview.openExternalUrl,
            ),
          ),
        );
      },
    );
  }
}

/// Virtualized line-chunked source viewer inside a single [SelectionArea].
///
/// Splits long Markdown/HTML text into 25-line chunks so CanvasKit only lays out
/// visible chunks instead of blocking the UI thread on one massive paragraph.
class _ChunkedSourceCodePreview extends StatefulWidget {
  static const int linesPerChunk = 25;

  final String code;

  const _ChunkedSourceCodePreview({required this.code});

  @override
  State<_ChunkedSourceCodePreview> createState() => _ChunkedSourceCodePreviewState();
}

class _ChunkedSourceCodePreviewState extends State<_ChunkedSourceCodePreview> {
  late List<String> _chunks;

  @override
  void initState() {
    super.initState();
    _chunks = _splitIntoChunks(widget.code);
  }

  @override
  void didUpdateWidget(_ChunkedSourceCodePreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.code != widget.code) {
      _chunks = _splitIntoChunks(widget.code);
    }
  }

  static List<String> _splitIntoChunks(String raw) {
    if (raw.isEmpty) return const [''];
    final lines = raw.split('\n');
    final chunks = <String>[];
    for (var i = 0; i < lines.length; i += _ChunkedSourceCodePreview.linesPerChunk) {
      final end = (i + _ChunkedSourceCodePreview.linesPerChunk).clamp(0, lines.length);
      chunks.add(lines.sublist(i, end).join('\n'));
    }
    return chunks;
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 118),
      child: Container(
        decoration: const ClayDecoration.well(
          color: ClayColors.claySoft,
          radius: ClayDimensions.radiusClay,
        ),
        child: SelectionArea(
          child: ListView.builder(
            padding: const EdgeInsets.all(18),
            itemCount: _chunks.length,
            itemBuilder: (_, index) => Text(
              _chunks[index],
              style: const TextStyle(
                fontFamily: 'monospace',
                fontSize: 12.5,
                height: 1.55,
                color: ClayColors.textPrimary,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
