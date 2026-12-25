import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/clay_theme.dart';
import '../../../viewmodels/policy_editor_viewmodel.dart';
import '../../shared/clay/clay.dart';

/// Regional compliance blocks (GDPR, CCPA, COPPA, Account Deletion) & custom clauses.
class ComplianceSection extends StatefulWidget {
  const ComplianceSection({super.key});

  @override
  State<ComplianceSection> createState() => _ComplianceSectionState();
}

class _ComplianceSectionState extends State<ComplianceSection> with AutomaticKeepAliveClientMixin {
  late final PolicyEditorViewModel _editor;
  late final TextEditingController _customClauseCtrl;
  int _lastSyncedRevision = -1;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _editor = context.read<PolicyEditorViewModel>();
    _customClauseCtrl = TextEditingController(text: _editor.config.customClause);
    _lastSyncedRevision = _editor.formRevision;
    _editor.addListener(_onEditorRevisionChanged);
  }

  void _onEditorRevisionChanged() {
    if (_lastSyncedRevision == _editor.formRevision) return;
    _lastSyncedRevision = _editor.formRevision;
    _customClauseCtrl.text = _editor.config.customClause;
  }

  @override
  void dispose() {
    _editor.removeListener(_onEditorRevisionChanged);
    _customClauseCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final editor = _editor;

    return Selector<
        PolicyEditorViewModel,
        ({bool gdpr, bool ccpa, bool coppa, bool accountDeletion})>(
      selector: (_, vm) => (
        gdpr: vm.config.gdpr,
        ccpa: vm.config.ccpa,
        coppa: vm.config.coppa,
        accountDeletion: vm.config.accountDeletion,
      ),
      builder: (context, slice, _) {

        return ClayCard(
          title: 'Compliance & Custom Clauses',
          subtitle: 'Regional legal blocks and App Store / Google Play mandates',
          icon: Icons.gavel_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClayToggle(
                value: slice.gdpr,
                label: 'GDPR Compliance',
                badge: 'EU / UK',
                subtitle: 'Includes EEA/UK data subject rights, lawful basis & supervisory authority notice',
                onChanged: editor.setGdpr,
              ),
              const SizedBox(height: 6),
              ClayToggle(
                value: slice.ccpa,
                label: 'CCPA / CPRA Compliance',
                badge: 'California',
                subtitle: 'Includes California right to know, delete, no-sale notice & non-discrimination',
                onChanged: editor.setCcpa,
              ),
              const SizedBox(height: 6),
              ClayToggle(
                value: slice.coppa,
                label: 'Children\'s Privacy (COPPA)',
                badge: 'Under 13',
                subtitle: 'Declares the app is not directed to children under 13 and provides parental contact',
                onChanged: editor.setCoppa,
              ),
              const SizedBox(height: 6),
              ClayToggle(
                value: slice.accountDeletion,
                label: 'Account & Data Deletion',
                badge: 'Apple & Play',
                subtitle: 'Required by Apple Guideline 5.1.1(v) & Google Play Data Safety if accounts exist',
                onChanged: editor.setAccountDeletion,
              ),
              const SizedBox(height: ClayDimensions.spacingLg),
              ClayField(
                controller: _customClauseCtrl,
                label: 'Custom Additional Clauses (Optional)',
                hint: 'Add extra disclosures, refund notes, open-source licenses, or jurisdiction terms...',
                minLines: 3,
                maxLines: 6,
                onChanged: editor.setCustomClause,
              ),
            ],
          ),
        );
      },
    );
  }
}
