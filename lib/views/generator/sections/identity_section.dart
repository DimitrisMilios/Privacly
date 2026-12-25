import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/clay_theme.dart';
import '../../../models/policy_config.dart';
import '../../../viewmodels/policy_editor_viewmodel.dart';
import '../../shared/clay/clay.dart';

/// App identity, document scope, and required store contact fields.
///
/// Kept alive across Configurator scrolling to preserve active text cursors.
class IdentitySection extends StatefulWidget {
  const IdentitySection({super.key});

  @override
  State<IdentitySection> createState() => _IdentitySectionState();
}

class _IdentitySectionState extends State<IdentitySection> with AutomaticKeepAliveClientMixin {
  late final TextEditingController _appNameCtrl;
  late final TextEditingController _devNameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _supportUrlCtrl;
  late final TextEditingController _effectiveDateCtrl;
  int _lastSyncedRevision = -1;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final vm = context.read<PolicyEditorViewModel>();
    _appNameCtrl = TextEditingController(text: vm.config.appName);
    _devNameCtrl = TextEditingController(text: vm.config.devName);
    _emailCtrl = TextEditingController(text: vm.config.email);
    _supportUrlCtrl = TextEditingController(text: vm.config.supportUrl);
    _effectiveDateCtrl = TextEditingController(text: vm.config.effectiveDate);
    _lastSyncedRevision = vm.formRevision;
  }

  void _syncIfRevisionChanged(PolicyEditorViewModel vm) {
    if (_lastSyncedRevision == vm.formRevision) return;
    _lastSyncedRevision = vm.formRevision;
    _appNameCtrl.text = vm.config.appName;
    _devNameCtrl.text = vm.config.devName;
    _emailCtrl.text = vm.config.email;
    _supportUrlCtrl.text = vm.config.supportUrl;
    _effectiveDateCtrl.text = vm.config.effectiveDate;
  }

  @override
  void dispose() {
    _appNameCtrl.dispose();
    _devNameCtrl.dispose();
    _emailCtrl.dispose();
    _supportUrlCtrl.dispose();
    _effectiveDateCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final editor = context.read<PolicyEditorViewModel>();

    return Selector<
        PolicyEditorViewModel,
        ({
          int rev,
          PolicyDocType docType,
          String? appNameError,
          String? devNameError,
          String? emailError,
          String? supportUrlError,
        })>(
      selector: (_, vm) => (
        rev: vm.formRevision,
        docType: vm.config.docType,
        appNameError: vm.appNameError,
        devNameError: vm.devNameError,
        emailError: vm.emailError,
        supportUrlError: vm.supportUrlError,
      ),
      builder: (context, slice, _) {
        _syncIfRevisionChanged(editor);

        return ClayCard(
          title: 'App Identity & Document Scope',
          subtitle: 'Required details for App Store Connect & Google Play Console',
          icon: Icons.badge_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ClayLabel('Documents to Generate & Host'),
              ClaySegmented<PolicyDocType>(
                expand: true,
                puckColor: ClayColors.primary,
                selected: slice.docType,
                onChanged: editor.setDocType,
                segments: const [
                  ClaySegment(value: PolicyDocType.privacyPolicy, label: 'Privacy'),
                  ClaySegment(value: PolicyDocType.termsAndConditions, label: 'Terms'),
                  ClaySegment(value: PolicyDocType.both, label: 'Both (Tabbed)'),
                ],
              ),
              const SizedBox(height: ClayDimensions.spacingLg),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 460;
                  final appField = ClayField(
                    controller: _appNameCtrl,
                    label: 'App Name *',
                    hint: 'e.g. Mockuply',
                    errorText: slice.appNameError,
                    onChanged: editor.setAppName,
                  );
                  final devField = ClayField(
                    controller: _devNameCtrl,
                    label: 'Developer / Studio *',
                    hint: 'e.g. Dimitris Milios',
                    errorText: slice.devNameError,
                    onChanged: editor.setDevName,
                  );
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: appField),
                        const SizedBox(width: 14),
                        Expanded(child: devField),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      appField,
                      const SizedBox(height: 14),
                      devField,
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 460;
                  final emailField = ClayField(
                    controller: _emailCtrl,
                    label: 'Contact / Support Email *',
                    hint: 'support@myapp.com',
                    keyboardType: TextInputType.emailAddress,
                    errorText: slice.emailError,
                    onChanged: editor.setEmail,
                  );
                  final dateField = ClayField(
                    controller: _effectiveDateCtrl,
                    label: 'Effective Date',
                    hint: 'YYYY-MM-DD',
                    onChanged: editor.setEffectiveDate,
                  );
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: emailField),
                        const SizedBox(width: 14),
                        Expanded(flex: 2, child: dateField),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      emailField,
                      const SizedBox(height: 14),
                      dateField,
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              ClayField(
                controller: _supportUrlCtrl,
                label: 'Support Website URL (Optional)',
                hint: 'https://myapp.com/support',
                keyboardType: TextInputType.url,
                errorText: slice.supportUrlError,
                onChanged: editor.setSupportUrl,
              ),
            ],
          ),
        );
      },
    );
  }
}
