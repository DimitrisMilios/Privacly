import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/clay_theme.dart';
import '../../../models/studio_types.dart';
import '../../../viewmodels/policy_editor_viewmodel.dart';
import '../../shared/clay/clay.dart';

/// Quick-start Preset selector card (zero ViewModel watch subscriptions).
class PresetsSection extends StatelessWidget {
  const PresetsSection({super.key});

  @override
  Widget build(BuildContext context) {
    return ClayCard(
      title: 'Quick-Start Presets',
      subtitle: 'Pick a common indie stack, then fine-tune below',
      icon: Icons.auto_awesome_rounded,
      padding: const EdgeInsets.all(ClayDimensions.spacingLg),
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: [
          for (final preset in PolicyPreset.values)
            ClayChip(
              label: preset.label,
              icon: switch (preset) {
                PolicyPreset.zeroData => Icons.shield_outlined,
                PolicyPreset.firebaseAdMob => Icons.campaign_rounded,
                PolicyPreset.saasSubscription => Icons.workspace_premium_rounded,
              },
              onTap: () {
                context.read<PolicyEditorViewModel>().applyPreset(preset);
                ClayToast.show(context, 'Applied "${preset.label}" preset.');
              },
            ),
        ],
      ),
    );
  }
}
