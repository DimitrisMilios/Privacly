import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/clay_theme.dart';
import '../../../models/policy_config.dart';
import '../../../viewmodels/policy_editor_viewmodel.dart';
import '../../shared/clay/clay.dart';

/// Distribution platforms and monetization model selector card.
class PlatformsMonetizationSection extends StatelessWidget {
  const PlatformsMonetizationSection({super.key});

  @override
  Widget build(BuildContext context) {
    final editor = context.read<PolicyEditorViewModel>();

    return Selector<
        PolicyEditorViewModel,
        ({Set<AppPlatform> platforms, MonetizationModel monetization})>(
      selector: (_, vm) => (
        platforms: vm.config.platforms,
        monetization: vm.config.monetization,
      ),
      shouldRebuild: (prev, next) =>
          prev.monetization != next.monetization || !setEquals(prev.platforms, next.platforms),
      builder: (context, slice, _) {
        return ClayCard(
          title: 'Platforms & Monetization',
          subtitle: 'Tailors Apple App Store, Google Play & subscription disclosures',
          icon: Icons.devices_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ClayLabel('Distribution Platforms'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final platform in AppPlatform.values)
                    ClayChip(
                      label: platform.label,
                      selected: slice.platforms.contains(platform),
                      onTap: () => editor.togglePlatform(platform),
                    ),
                ],
              ),
              const SizedBox(height: ClayDimensions.spacingLg),
              const ClayLabel('Pricing & Billing Model'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final model in MonetizationModel.values)
                    ClayChip(
                      label: model.label,
                      selected: slice.monetization == model,
                      useOliveAccent: true,
                      onTap: () => editor.setMonetization(model),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
