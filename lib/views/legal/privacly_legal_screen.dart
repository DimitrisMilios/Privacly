import 'package:flutter/material.dart';

import '../../core/theme/clay_theme.dart';
import '../generator/widgets/clay_card.dart';

/// Privacly's own Legal Shield, Terms of Service, Zero-Tracking Privacy Policy,
/// and DMCA / Abuse Takedown Notice (`/legal`).
///
/// Explicitly establishes that:
/// 1. Privacly is a free, open-source software utility and passive technical hosting conduit.
/// 2. Privacly is NOT a law firm, does NOT provide legal advice, and is NOT a party to any
///    developer's hosted Privacy Policy or Terms & Conditions.
/// 3. Developers assume 100% sole legal responsibility and indemnify the open-source authors.
/// 4. Privacly performs zero analytics tracking, zero ad profiling, and provides one-click
///    account and hosted-policy erasure.
class PrivaclyLegalScreen extends StatelessWidget {
  const PrivaclyLegalScreen({super.key});

  static const List<({String title, String body})> legalClauses = [
    (
      title: '1. No Legal Advice & No Attorney-Client Relationship',
      body:
          'Privacly is an open-source software template generator and technical document host provided strictly for informational and developer convenience purposes. Privacly, its creators, maintainers, and contributors are NOT attorneys or a law firm, do NOT provide legal advice or legal representation, and no attorney-client relationship is created by using Privacly. Laws and app marketplace rules (including GDPR, CCPA/CPRA, COPPA, Apple App Store Review Guidelines, and Google Play Developer Program Policies) vary by jurisdiction and business model. You should consult a qualified attorney in your jurisdiction to review your legal documents before publishing.',
    ),
    (
      title: '2. Neutral Technical Conduit & Publisher Responsibility',
      body:
          'When you sign in with Google or GitHub and publish a hosted document at a `/p/<slug-id>` URL, you—the application developer or publisher—are the sole author, controller, and publisher of that document. Privacly acts solely as a passive, neutral technical hosting conduit (within the meaning of EU Digital Services Act Article 4/6 and 47 U.S.C. § 230). Privacly is NEVER a party to any relationship between you and your end-users, and Privacly does not verify, endorse, or guarantee the accuracy or legal sufficiency of any user-generated policy.',
    ),
    (
      title: '3. "AS-IS" Disclaimer of Warranties & Limitation of Liability',
      body:
          'THE SOFTWARE, TEMPLATES, AND HOSTED URL SERVICE ARE PROVIDED "AS IS" AND "AS AVAILABLE", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE, LEGAL COMPLIANCE, AND NON-INFRINGEMENT. IN NO EVENT SHALL THE AUTHORS, COPYRIGHT HOLDERS, OR HOSTING MAINTAINERS BE LIABLE FOR ANY CLAIM, DAMAGES, FINES, REGULATORY PENALTIES, APP STORE REJECTIONS, OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT, OR OTHERWISE, ARISING FROM, OUT OF, OR IN CONNECTION WITH THE SOFTWARE OR ANY HOSTED POLICY.',
    ),
    (
      title: '4. Developer Indemnification',
      body:
          'By creating an account or publishing a hosted link on Privacly, you agree to defend, indemnify, and hold harmless Privacly and its open-source maintainers from and against any and all third-party claims, regulatory inquiries, damages, obligations, losses, liabilities, costs, or expenses (including attorney\'s fees) arising from: (a) your application or business practices; (b) the content of your hosted Privacy Policy or Terms & Conditions; or (c) your violation of any applicable law or third-party rights.',
    ),
    (
      title: '5. Free Tier Fair-Use Limits (Max 5 Projects) & Abuse Takedown',
      body:
          'To keep Privacly 100% free for the indie developer community, each authenticated developer account is limited to a maximum of five (5) hosted policy slots (`slot_1` through `slot_5`). Hosting unlawful, defamatory, phishing, or malicious content is strictly prohibited. We reserve the right to remove any hosted link that violates these terms or abuses infrastructure quotas.',
    ),
    (
      title: '6. Zero-Tracking Privacy Policy & One-Click GDPR Erasure',
      body:
          'Privacly collects ZERO analytics, ZERO advertising identifiers, and ZERO tracking cookies. When you sign in via Google or GitHub solely to publish hosted policies, we store only your authentication identifier, your timestamped acceptance of these terms, and the up to 5 policy configurations you choose to publish. You may permanently delete individual hosted policies or click "Delete My Account & All Hosted Policies" in the dashboard at any time for immediate, irreversible erasure.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: ClayColors.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 20, 16, 48),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 860),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      const PrivaclyLogoMark(size: 38),
                      const SizedBox(width: 12),
                      const Expanded(
                        child: Text(
                          'Privacly — Platform Terms, Liability Disclaimer & Zero-Tracking Notice',
                          style: TextStyle(
                            color: ClayColors.textPrimary,
                            fontSize: ClayDimensions.fontLg,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                      ClayButton.neutral(
                        label: 'Back to Studio',
                        icon: Icons.arrow_back_rounded,
                        size: ClayButtonSize.compact,
                        onPressed: () {
                          if (Navigator.of(context).canPop()) {
                            Navigator.of(context).pop();
                          } else {
                            Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
                          }
                        },
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  ClayCard(
                    title: 'Open-Source Liability Shield & Terms of Service',
                    subtitle: 'Mandatory terms governing all use of the Privacly generator and free hosting service',
                    icon: Icons.gavel_rounded,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: ClayColors.amberSoft,
                            borderRadius: BorderRadius.circular(ClayDimensions.radiusClaySm),
                          ),
                          child: const Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.shield_outlined, color: ClayColors.olive, size: 22),
                              SizedBox(width: 12),
                              Expanded(
                                child: Text(
                                  'IMPORTANT: Privacly is a free, open-source developer tool and passive document host. We are not a law firm, do not provide legal advice, and are never a party to any policy you generate or host.',
                                  style: TextStyle(
                                    color: ClayColors.textPrimary,
                                    fontWeight: FontWeight.w800,
                                    fontSize: ClayDimensions.fontSm,
                                    height: 1.5,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 22),
                        for (final item in legalClauses) ...[
                          Text(
                            item.title,
                            style: const TextStyle(
                              color: ClayColors.textPrimary,
                              fontWeight: FontWeight.w900,
                              fontSize: ClayDimensions.fontMd,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            item.body,
                            style: const TextStyle(
                              color: ClayColors.textSecondary,
                              fontSize: ClayDimensions.fontBody,
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 18),
                        ],
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
