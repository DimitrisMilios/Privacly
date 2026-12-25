import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/cloud_hosting_service.dart';
import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_theme.dart';
import '../../../viewmodels/policy_editor_viewmodel.dart';
import '../../../viewmodels/publisher_hosting_viewmodel.dart';
import '../../shared/clay/clay.dart';

/// Google / GitHub OAuth sign-in modal with mandatory Liability Shield consent.
class SignInDialog extends StatefulWidget {
  const SignInDialog({super.key});

  @override
  State<SignInDialog> createState() => _SignInDialogState();
}

class _SignInDialogState extends State<SignInDialog> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  bool _acceptedLegalShield = true;

  @override
  void initState() {
    super.initState();
    final config = context.read<PolicyEditorViewModel>().config;
    if (config.email.trim().isNotEmpty && config.email != 'support@example.com') {
      _emailCtrl.text = config.email.trim();
    }
    if (config.devName.trim().isNotEmpty && config.devName != 'Indie Studio') {
      _nameCtrl.text = config.devName.trim();
    }
  }

  @override
  void dispose() {
    _emailCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleSignIn(AuthProviderType provider) async {
    if (!_acceptedLegalShield) {
      ClayToast.show(
        context,
        'Please accept the Mandatory Non-Liability & Hosting Terms before signing in.',
        error: true,
      );
      return;
    }

    final hosting = context.read<PublisherHostingViewModel>();
    final res = await hosting.signIn(
      provider: provider,
      email: _emailCtrl.text,
      displayName: _nameCtrl.text,
      acceptLegalConsent: true,
    );
    if (!mounted) return;
    Navigator.of(context).pop();
    ClayToast.show(context, res.message, error: !res.success);
  }

  @override
  Widget build(BuildContext context) {
    return Selector<PublisherHostingViewModel, ({bool isLive, bool busy})>(
      selector: (_, vm) => (isLive: vm.isLiveCloudMode, busy: vm.isAuthBusy),
      builder: (context, slice, _) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: ClayCard(
              title: 'Developer Sign In — Free Policy Host',
              subtitle: 'Host up to 5 permanent /p/<app-slug> links · Zero tracking',
              icon: Icons.lock_outline_rounded,
              trailing: IconButton(
                icon: const Icon(Icons.close_rounded, color: ClayColors.textMuted),
                onPressed: slice.busy ? null : () => Navigator.of(context).pop(),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!slice.isLive) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        margin: const EdgeInsets.only(bottom: 14),
                        decoration: BoxDecoration(
                          color: ClayColors.amberSoft,
                          borderRadius: BorderRadius.circular(ClayDimensions.radiusClaySm),
                        ),
                        child: const Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(Icons.info_outline_rounded, size: 18, color: ClayColors.olive),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'Local Preview Mode — Firebase Web credentials are not configured in this build. Accounts and /p/ links are saved locally in this browser until deployed with Firebase.',
                                style: TextStyle(
                                  color: ClayColors.textPrimary,
                                  fontSize: ClayDimensions.fontXs + 0.5,
                                  fontWeight: FontWeight.w700,
                                  height: 1.45,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      ClayField(
                        controller: _emailCtrl,
                        label: 'Local Test Email (Optional)',
                        hint: 'developer@studio.com',
                        keyboardType: TextInputType.emailAddress,
                      ),
                      const SizedBox(height: 12),
                      ClayField(
                        controller: _nameCtrl,
                        label: 'Local Display Name (Optional)',
                        hint: 'Indie Studio',
                      ),
                      const SizedBox(height: 16),
                    ],
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const ClayDecoration.well(
                        color: ClayColors.claySoft,
                        radius: ClayDimensions.radiusClaySm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Checkbox(
                                value: _acceptedLegalShield,
                                activeColor: ClayColors.primary,
                                onChanged: (v) => setState(() => _acceptedLegalShield = v ?? false),
                              ),
                              Expanded(
                                child: GestureDetector(
                                  onTap: () => setState(() => _acceptedLegalShield = !_acceptedLegalShield),
                                  child: const Padding(
                                    padding: EdgeInsets.only(top: 4),
                                    child: Text(
                                      'I understand and agree that Privacly is an open-source software utility and passive hosting service—NOT a law firm and NOT legal advice. I am solely responsible for my hosted policies and indemnify Privacly from all legal liability.',
                                      style: TextStyle(
                                        color: ClayColors.textPrimary,
                                        fontSize: ClayDimensions.fontSm,
                                        fontWeight: FontWeight.w700,
                                        height: 1.45,
                                      ),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Align(
                            alignment: Alignment.centerRight,
                            child: TextButton.icon(
                              onPressed: () {
                                Navigator.of(context).pop();
                                Navigator.of(context).pushNamed('/legal');
                              },
                              icon: const Icon(Icons.gavel_rounded, size: 15, color: ClayColors.primary),
                              label: const Text(
                                'Read Full Legal Shield & Terms (/legal)',
                                style: TextStyle(
                                  color: ClayColors.primary,
                                  fontSize: ClayDimensions.fontXs,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 18),
                    ClayButton.primary(
                      label: slice.busy ? 'Signing in…' : 'Continue with Google',
                      icon: Icons.account_circle_rounded,
                      expand: true,
                      onPressed: slice.busy ? null : () => _handleSignIn(AuthProviderType.google),
                    ),
                    const SizedBox(height: 12),
                    ClayButton.olive(
                      label: slice.busy ? 'Signing in…' : 'Continue with GitHub',
                      icon: Icons.code_rounded,
                      expand: true,
                      onPressed: slice.busy ? null : () => _handleSignIn(AuthProviderType.github),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
