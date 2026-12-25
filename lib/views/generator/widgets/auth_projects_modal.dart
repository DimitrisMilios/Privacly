import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/cloud_hosting_service.dart';
import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_theme.dart';
import '../../../models/hosted_project.dart';
import '../../../viewmodels/generator_viewmodel.dart';
import 'clay_card.dart';

/// Modal dialogs for Google / GitHub authentication, 5-Project Slot management,
/// Mandatory Non-Liability Legal Consent, and 1-Click Account & Policy Erasure.
class AuthProjectsDialogs {
  const AuthProjectsDialogs._();

  /// Shows the Sign-In + Mandatory Legal Disclaimer dialog, or the 5-Project Slot Manager
  /// if the developer is already signed in.
  static Future<void> showAccountOrProjectsModal(BuildContext context) async {
    final vm = context.read<GeneratorViewModel>();
    if (!vm.isSignedIn) {
      await showSignInModal(context);
    } else if (!vm.hasAcceptedLegalConsent) {
      await showLegalConsentModal(context);
    } else {
      await showProjectsDashboardModal(context);
    }
  }

  /// Google / GitHub OAuth sign-in modal with built-in Non-Liability Legal Disclaimer checkbox.
  static Future<void> showSignInModal(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => ChangeNotifierProvider<GeneratorViewModel>.value(
        value: context.read<GeneratorViewModel>(),
        child: const _SignInDialog(),
      ),
    );
  }

  /// Mandatory Legal Disclaimer modal required before publishing any policy.
  static Future<void> showLegalConsentModal(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => ChangeNotifierProvider<GeneratorViewModel>.value(
        value: context.read<GeneratorViewModel>(),
        child: const _LegalConsentDialog(),
      ),
    );
  }

  /// 5-Project Slot Manager (`slot_1` .. `slot_5`) & Account Security modal.
  static Future<void> showProjectsDashboardModal(BuildContext context) async {
    await showDialog<void>(
      context: context,
      builder: (_) => ChangeNotifierProvider<GeneratorViewModel>.value(
        value: context.read<GeneratorViewModel>(),
        child: const _ProjectsDashboardDialog(),
      ),
    );
  }
}

class _SignInDialog extends StatefulWidget {
  const _SignInDialog();

  @override
  State<_SignInDialog> createState() => _SignInDialogState();
}

class _SignInDialogState extends State<_SignInDialog> {
  final TextEditingController _emailCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  bool _acceptedLegalShield = true;

  @override
  void initState() {
    super.initState();
    final vm = context.read<GeneratorViewModel>();
    if (vm.config.email.trim().isNotEmpty && vm.config.email != 'support@example.com') {
      _emailCtrl.text = vm.config.email.trim();
    }
    if (vm.config.devName.trim().isNotEmpty && vm.config.devName != 'Indie Studio') {
      _nameCtrl.text = vm.config.devName.trim();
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

    final vm = context.read<GeneratorViewModel>();
    final res = await vm.signIn(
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
    final vm = context.watch<GeneratorViewModel>();
    final isLive = vm.isLiveCloudMode;
    final busy = vm.isAuthBusy;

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
            onPressed: busy ? null : () => Navigator.of(context).pop(),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (!isLive) ...[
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

                // Mandatory Legal Liability Shield Checkbox
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const ClayDecoration.well(
                    color: ClayColors.claySoft,
                    radius: ClayDimensions.radiusClaySm,
                    depth: 4,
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
                  label: busy ? 'Signing in…' : 'Continue with Google',
                  icon: Icons.account_circle_rounded,
                  expand: true,
                  onPressed: busy ? null : () => _handleSignIn(AuthProviderType.google),
                ),
                const SizedBox(height: 12),
                ClayButton.olive(
                  label: busy ? 'Signing in…' : 'Continue with GitHub',
                  icon: Icons.code_rounded,
                  expand: true,
                  onPressed: busy ? null : () => _handleSignIn(AuthProviderType.github),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _LegalConsentDialog extends StatelessWidget {
  const _LegalConsentDialog();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GeneratorViewModel>();
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: ClayCard(
          title: 'Mandatory Non-Liability Agreement',
          subtitle: 'Required before publishing any hosted /p/<slug> URL',
          icon: Icons.gavel_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Text(
                'Privacly provides free, open-source templates and technical hosting on an "AS-IS" basis. We are NOT a party to your Privacy Policy or Terms & Conditions, do NOT provide legal advice, and assume zero liability for your app or regulatory compliance.',
                style: TextStyle(
                  color: ClayColors.textSecondary,
                  fontSize: ClayDimensions.fontBody,
                  height: 1.55,
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  ClayButton.neutral(
                    label: 'Cancel',
                    size: ClayButtonSize.compact,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                  const SizedBox(width: 10),
                  ClayButton.primary(
                    label: 'I Agree & Indemnify',
                    icon: Icons.verified_user_rounded,
                    size: ClayButtonSize.compact,
                    onPressed: () async {
                      final res = await vm.acceptLegalDisclaimer();
                      if (!context.mounted) return;
                      Navigator.of(context).pop();
                      ClayToast.show(context, res.message, error: !res.success);
                    },
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProjectsDashboardDialog extends StatelessWidget {
  const _ProjectsDashboardDialog();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GeneratorViewModel>();
    final user = vm.currentUser;
    if (user == null) return const SizedBox.shrink();

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: ClayCard(
          title: 'My Hosted Policies (${vm.hostedProjectCount}/${vm.maxProjects} Slots)',
          subtitle: 'Signed in via ${user.provider.label} as ${user.email}',
          icon: Icons.cloud_done_rounded,
          trailing: IconButton(
            icon: const Icon(Icons.close_rounded, color: ClayColors.textMuted),
            onPressed: () => Navigator.of(context).pop(),
          ),
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 5-Slot Capacity Progress Bar
                Container(
                  padding: const EdgeInsets.all(14),
                  decoration: const ClayDecoration.well(
                    color: ClayColors.claySoft,
                    radius: ClayDimensions.radiusClaySm,
                    depth: 4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 10,
                        runSpacing: 10,
                        children: [
                          Text(
                            'Free Plan Quota: ${vm.hostedProjectCount} of ${vm.maxProjects} Projects Used',
                            style: const TextStyle(
                              color: ClayColors.textPrimary,
                              fontWeight: FontWeight.w800,
                              fontSize: ClayDimensions.fontSm,
                            ),
                          ),
                          ClayButton.primary(
                            label: 'New Project Draft',
                            icon: Icons.add_rounded,
                            size: ClayButtonSize.compact,
                            onPressed: vm.hostedProjectCount >= vm.maxProjects
                                ? null
                                : () {
                                    vm.startNewProjectDraft();
                                    Navigator.of(context).pop();
                                    ClayToast.show(
                                      context,
                                      'Started a fresh project draft. Click "Publish /p/ Link" when ready.',
                                    );
                                  },
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      Row(
                        children: [
                          for (var slot = 1; slot <= HostedProject.maxProjectsPerUser; slot++)
                            Expanded(
                              child: Container(
                                height: 8,
                                margin: EdgeInsets.only(right: slot < 5 ? 6 : 0),
                                decoration: BoxDecoration(
                                  color: vm.hostedProjects.any((p) => p.slotIndex == slot)
                                      ? ClayColors.primary
                                      : ClayColors.canvasDeep,
                                  borderRadius: BorderRadius.circular(99),
                                ),
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),

                if (vm.hostedProjects.isEmpty)
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: ClayColors.claySoft,
                      borderRadius: BorderRadius.circular(ClayDimensions.radiusClaySm),
                    ),
                    child: const Text(
                      'You have not published any hosted policies yet. Configure your policy in the Studio and click "Publish /p/ Link" in the bottom dock to claim Slot 1/5.',
                      style: TextStyle(
                        color: ClayColors.textSecondary,
                        fontSize: ClayDimensions.fontSm,
                        height: 1.5,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  for (final proj in vm.hostedProjects)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: vm.activeProjectSlugId == proj.slugId
                              ? ClayColors.primarySoft
                              : ClayColors.claySoft,
                          borderRadius: BorderRadius.circular(ClayDimensions.radiusClaySm),
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                              decoration: BoxDecoration(
                                color: ClayColors.primary,
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Text(
                                'Slot ${proj.slotIndex}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: ClayDimensions.fontXs,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    proj.config.appName,
                                    style: const TextStyle(
                                      color: ClayColors.textPrimary,
                                      fontWeight: FontWeight.w800,
                                      fontSize: ClayDimensions.fontMd,
                                    ),
                                  ),
                                  Text(
                                    '/p/${proj.slugId} · ${proj.config.docType.label}',
                                    style: const TextStyle(
                                      color: ClayColors.textMuted,
                                      fontSize: ClayDimensions.fontXs,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            ClayButton.neutral(
                              label: vm.activeProjectSlugId == proj.slugId ? 'Editing' : 'Edit',
                              icon: Icons.edit_rounded,
                              size: ClayButtonSize.compact,
                              onPressed: () {
                                vm.selectHostedProject(proj);
                                Navigator.of(context).pop();
                                ClayToast.show(context, 'Loaded "${proj.config.appName}" (/p/${proj.slugId}).');
                              },
                            ),
                            const SizedBox(width: 8),
                            IconButton(
                              tooltip: 'Delete Slot ${proj.slotIndex}',
                              icon: const Icon(Icons.delete_outline_rounded, color: ClayColors.coralDeep),
                              onPressed: () async {
                                final res = await vm.deleteHostedProject(proj.slugId);
                                if (!context.mounted) return;
                                ClayToast.show(context, res.message, error: !res.success);
                              },
                            ),
                          ],
                        ),
                      ),
                    ),

                const SizedBox(height: 16),
                Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    ClayButton.danger(
                      label: vm.isAuthBusy ? 'Deleting…' : 'Delete Account & All Policies',
                      icon: Icons.delete_forever_rounded,
                      size: ClayButtonSize.compact,
                      onPressed: vm.isAuthBusy
                          ? null
                          : () async {
                              final confirmed = await showDialog<bool>(
                                context: context,
                                builder: (ctx) => AlertDialog(
                                  backgroundColor: ClayColors.clay,
                                  title: const Text(
                                    'Permanently Erase Account?',
                                    style: TextStyle(fontWeight: FontWeight.w900, color: ClayColors.textPrimary),
                                  ),
                                  content: const Text(
                                    'This immediately deletes your account and breaks all live /p/ URLs you published. This cannot be undone.',
                                  ),
                                  actions: [
                                    TextButton(
                                      onPressed: () => Navigator.of(ctx).pop(false),
                                      child: const Text('Cancel'),
                                    ),
                                    TextButton(
                                      onPressed: () => Navigator.of(ctx).pop(true),
                                      style: TextButton.styleFrom(foregroundColor: ClayColors.coralDeep),
                                      child: const Text('Erase Everything', style: TextStyle(fontWeight: FontWeight.w800)),
                                    ),
                                  ],
                                ),
                              );
                              if (confirmed != true || !context.mounted) return;
                              final res = await vm.deleteAccountAndAllHostedPolicies();
                              if (!context.mounted) return;
                              Navigator.of(context).pop();
                              ClayToast.show(context, res.message, error: !res.success);
                            },
                    ),
                    ClayButton.neutral(
                      label: 'Sign Out',
                      icon: Icons.logout_rounded,
                      size: ClayButtonSize.compact,
                      onPressed: () async {
                        final res = await vm.signOut();
                        if (!context.mounted) return;
                        Navigator.of(context).pop();
                        ClayToast.show(context, res.message);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
