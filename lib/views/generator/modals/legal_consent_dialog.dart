import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/clay_theme.dart';
import '../../../viewmodels/publisher_hosting_viewmodel.dart';
import '../../shared/clay/clay.dart';

/// Mandatory Liability Shield modal required before publishing any Hosted Policy.
class LegalConsentDialog extends StatelessWidget {
  const LegalConsentDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final hosting = context.read<PublisherHostingViewModel>();

    return Selector<PublisherHostingViewModel, bool>(
      selector: (_, vm) => vm.isAuthBusy,
      builder: (context, busy, _) {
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
                        onPressed: busy ? null : () => Navigator.of(context).pop(),
                      ),
                      const SizedBox(width: 10),
                      ClayButton.primary(
                        label: 'I Agree & Indemnify',
                        icon: Icons.verified_user_rounded,
                        size: ClayButtonSize.compact,
                        busy: busy,
                        onPressed: busy
                            ? null
                            : () async {
                                final res = await hosting.acceptLegalDisclaimer();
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
      },
    );
  }
}
