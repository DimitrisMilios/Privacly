import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/legal_clauses.dart';
import '../../../viewmodels/policy_editor_viewmodel.dart';
import '../../shared/clay/clay.dart';

/// Device OS permission disclosure toggles.
class PermissionsSection extends StatelessWidget {
  const PermissionsSection({super.key});

  @override
  Widget build(BuildContext context) {
    final editor = context.read<PolicyEditorViewModel>();

    return Selector<PolicyEditorViewModel, Set<String>>(
      selector: (_, vm) => vm.config.permissions,
      builder: (context, selectedPermissions, _) {
        return ClayCard(
          title: 'Device Permissions',
          subtitle: 'Only toggle OS permissions your app actually prompts for',
          icon: Icons.perm_device_information_rounded,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final perm in LegalClauses.builtInPermissions)
                ClayChip(
                  label: perm.label,
                  selected: selectedPermissions.contains(perm.id),
                  onTap: () => editor.togglePermission(perm.id),
                ),
            ],
          ),
        );
      },
    );
  }
}
