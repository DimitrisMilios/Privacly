import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/clay_theme.dart';
import '../../../viewmodels/generator_viewmodel.dart';
import 'clay_card.dart';

/// Floating clay action dock at the bottom of the Generator Studio.
class ExportDock extends StatelessWidget {
  const ExportDock({super.key});

  Future<void> _runAsync(BuildContext context, Future<ExportActionResult> Function() action) async {
    final result = await action();
    if (!context.mounted) return;
    ClayToast.show(context, result.message, error: !result.success);
  }

  void _runSync(BuildContext context, ExportActionResult Function() action) {
    final result = action();
    ClayToast.show(context, result.message, error: !result.success);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GeneratorViewModel>();
    final compactUrl = vm.isUrlCompact;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ClayDimensions.maxContentWidth),
          child: ClayPanel(
            radius: ClayDimensions.radiusClayXl,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 760;

                final urlBadge = Tooltip(
                  message: vm.hostedUrl,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                    decoration: BoxDecoration(
                      color: compactUrl ? ClayColors.sageSoft : ClayColors.amberSoft,
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          compactUrl ? Icons.bolt_rounded : Icons.warning_amber_rounded,
                          size: 15,
                          color: compactUrl ? ClayColors.sageDeep : ClayColors.olive,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          '${vm.hostedUrlLength} chars · Zero-Backend',
                          style: TextStyle(
                            color: compactUrl ? ClayColors.sageDeep : ClayColors.olive,
                            fontSize: ClayDimensions.fontSm,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ],
                    ),
                  ),
                );

                return Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (!isCompact) urlBadge,
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ClayButton.primary(
                          label: isCompact ? 'Copy Link' : 'Copy Hosted Link',
                          icon: Icons.link_rounded,
                          ripple: true,
                          size: isCompact ? ClayButtonSize.compact : ClayButtonSize.regular,
                          onPressed: () => _runAsync(context, vm.copyHostedLink),
                        ),
                        ClayButton.olive(
                          label: isCompact ? 'Open' : 'Open /view',
                          icon: Icons.open_in_new_rounded,
                          size: isCompact ? ClayButtonSize.compact : ClayButtonSize.regular,
                          onPressed: () => _runSync(context, vm.openHostedPreview),
                        ),
                        ClayButton.neutral(
                          label: 'Copy MD',
                          icon: Icons.article_outlined,
                          size: isCompact ? ClayButtonSize.compact : ClayButtonSize.regular,
                          onPressed: () => _runAsync(context, vm.copyMarkdown),
                        ),
                        ClayButton.neutral(
                          label: 'Copy HTML',
                          icon: Icons.code_rounded,
                          size: isCompact ? ClayButtonSize.compact : ClayButtonSize.regular,
                          onPressed: () => _runAsync(context, vm.copyHtml),
                        ),
                        ClayButton.neutral(
                          label: isCompact ? '.html' : 'Download .html',
                          icon: Icons.download_rounded,
                          size: isCompact ? ClayButtonSize.compact : ClayButtonSize.regular,
                          onPressed: () => _runSync(context, vm.downloadHtml),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
