import '../../models/policy_config.dart';
import '../../models/policy_template_style.dart';
import '../../models/sdk_item.dart';

/// A structured clickable reference link inside a legal section.
class LegalLink {
  final String label;
  final String url;
  final String? description;

  const LegalLink({required this.label, required this.url, this.description});
}

/// One numbered/titled section inside a generated legal document.
class LegalSection {
  final String id;
  final String title;
  final List<String> paragraphs;
  final List<String> bullets;
  final List<LegalLink> links;

  const LegalSection({
    required this.id,
    required this.title,
    this.paragraphs = const [],
    this.bullets = const [],
    this.links = const [],
  });
}

/// Complete structured representation of a generated legal document.
class LegalDocument {
  final String title;
  final String subtitle;
  final String effectiveDate;
  final List<LegalSection> sections;

  const LegalDocument({
    required this.title,
    required this.subtitle,
    required this.effectiveDate,
    required this.sections,
  });

  String toMarkdown() {
    final buf = StringBuffer()
      ..writeln('# $title')
      ..writeln()
      ..writeln('**$subtitle**  ')
      ..writeln('**Effective Date:** $effectiveDate')
      ..writeln();

    for (var i = 0; i < sections.length; i++) {
      final s = sections[i];
      buf
        ..writeln('## ${i + 1}. ${s.title}')
        ..writeln();
      for (final p in s.paragraphs) {
        buf
          ..writeln(p)
          ..writeln();
      }
      if (s.bullets.isNotEmpty) {
        for (final b in s.bullets) {
          buf.writeln('- $b');
        }
        buf.writeln();
      }
      if (s.links.isNotEmpty) {
        for (final link in s.links) {
          final suffix = link.description != null ? ' — ${link.description}' : '';
          buf.writeln('- [${link.label}](${link.url})$suffix');
        }
        buf.writeln();
      }
    }
    return buf.toString().trimRight();
  }

  String toHtmlFragment() {
    final buf = StringBuffer()
      ..writeln('<article class="legal-doc">')
      ..writeln('  <header class="doc-header">')
      ..writeln('    <h1>${LegalClauses.escapeHtml(title)}</h1>')
      ..writeln('    <p class="doc-meta">${LegalClauses.escapeHtml(subtitle)} &middot; Effective ${LegalClauses.escapeHtml(effectiveDate)}</p>')
      ..writeln('  </header>');

    for (var i = 0; i < sections.length; i++) {
      final s = sections[i];
      buf.writeln('  <section id="${LegalClauses.escapeHtml(s.id)}">');
      buf.writeln('    <h2>${i + 1}. ${LegalClauses.escapeHtml(s.title)}</h2>');
      for (final p in s.paragraphs) {
        buf.writeln('    <p>${LegalClauses.escapeHtml(p)}</p>');
      }
      if (s.bullets.isNotEmpty) {
        buf.writeln('    <ul>');
        for (final b in s.bullets) {
          buf.writeln('      <li>${LegalClauses.escapeHtml(b)}</li>');
        }
        buf.writeln('    </ul>');
      }
      if (s.links.isNotEmpty) {
        buf.writeln('    <ul class="sdk-links">');
        for (final link in s.links) {
          final desc = link.description != null ? ' &mdash; ${LegalClauses.escapeHtml(link.description!)}' : '';
          final safeUrl = LegalClauses.sanitizeWebUrl(link.url);
          if (safeUrl.isNotEmpty) {
            buf.writeln(
              '      <li><a href="${LegalClauses.escapeHtml(safeUrl)}" target="_blank" rel="noopener noreferrer">${LegalClauses.escapeHtml(link.label)}</a>$desc</li>',
            );
          } else {
            buf.writeln(
              '      <li><strong>${LegalClauses.escapeHtml(link.label)}</strong>$desc</li>',
            );
          }
        }
        buf.writeln('    </ul>');
      }
      buf.writeln('  </section>');
    }
    buf.writeln('</article>');
    return buf.toString();
  }

  /// Structured, XSS-safe JSON representation consumed by `web/p.html`.
  Map<String, dynamic> toStructuredJson() => <String, dynamic>{
        'title': title,
        'subtitle': subtitle,
        'effectiveDate': effectiveDate,
        'sections': [
          for (final s in sections)
            <String, dynamic>{
              'id': s.id,
              'title': s.title,
              if (s.paragraphs.isNotEmpty) 'paragraphs': s.paragraphs,
              if (s.bullets.isNotEmpty) 'bullets': s.bullets,
              if (s.links.isNotEmpty)
                'links': [
                  for (final link in s.links)
                    <String, dynamic>{
                      'label': link.label,
                      'url': LegalClauses.sanitizeWebUrl(link.url),
                      if (link.description != null && link.description!.isNotEmpty)
                        'description': link.description,
                    },
                ],
            },
        ],
      };
}

/// Curated catalogs and deterministic legal document generator for App Store & Google Play.
class LegalClauses {
  const LegalClauses._();

  /// Curated third-party SDK catalog with verified official privacy URLs.
  static const List<SdkItem> builtInSdks = [
    SdkItem(
      id: 'firebase_analytics',
      name: 'Google Analytics for Firebase',
      category: SdkCategory.analytics,
      officialPrivacyUrl: 'https://firebase.google.com/support/privacy',
      legalSnippet: 'Collects anonymized usage events, session durations, and device properties to help improve app stability and features.',
    ),
    SdkItem(
      id: 'firebase_crashlytics',
      name: 'Firebase Crashlytics',
      category: SdkCategory.crashReporting,
      officialPrivacyUrl: 'https://firebase.google.com/support/privacy',
      legalSnippet: 'Collects crash stack traces, installation UUIDs, and device state at crash time to diagnose and fix bugs.',
    ),
    SdkItem(
      id: 'firebase_auth',
      name: 'Firebase Authentication',
      category: SdkCategory.authAndCloud,
      officialPrivacyUrl: 'https://firebase.google.com/support/privacy',
      legalSnippet: 'Manages user sign-in credentials, authentication tokens, and basic account identifiers securely.',
    ),
    SdkItem(
      id: 'cloud_firestore',
      name: 'Cloud Firestore',
      category: SdkCategory.authAndCloud,
      officialPrivacyUrl: 'https://firebase.google.com/support/privacy',
      legalSnippet: 'Stores and synchronizes user-created app data securely across devices using Google Cloud infrastructure.',
    ),
    SdkItem(
      id: 'google_admob',
      name: 'Google AdMob',
      category: SdkCategory.ads,
      officialPrivacyUrl: 'https://policies.google.com/privacy',
      legalSnippet: 'Displays banner, interstitial, or rewarded advertisements and may use advertising identifiers (IDFA/AAID) subject to your consent.',
    ),
    SdkItem(
      id: 'revenuecat',
      name: 'RevenueCat',
      category: SdkCategory.payments,
      officialPrivacyUrl: 'https://www.revenuecat.com/privacy',
      legalSnippet: 'Validates purchase receipts and manages in-app subscription entitlements across App Store and Google Play.',
    ),
    SdkItem(
      id: 'apple_iap',
      name: 'Apple In-App Purchases',
      category: SdkCategory.payments,
      officialPrivacyUrl: 'https://www.apple.com/legal/privacy/',
      legalSnippet: 'Processes iOS purchases and auto-renewing subscriptions directly through your Apple ID account.',
    ),
    SdkItem(
      id: 'google_play_billing',
      name: 'Google Play Billing',
      category: SdkCategory.payments,
      officialPrivacyUrl: 'https://policies.google.com/privacy',
      legalSnippet: 'Processes Android purchases and subscriptions directly through your Google Play account.',
    ),
    SdkItem(
      id: 'stripe',
      name: 'Stripe',
      category: SdkCategory.payments,
      officialPrivacyUrl: 'https://stripe.com/privacy',
      legalSnippet: 'Processes payment transactions securely; full card details are handled directly by Stripe and never stored on our servers.',
    ),
    SdkItem(
      id: 'onesignal',
      name: 'OneSignal',
      category: SdkCategory.notifications,
      officialPrivacyUrl: 'https://onesignal.com/privacy_policy',
      legalSnippet: 'Delivers push notifications using device push tokens and notification preference settings.',
    ),
    SdkItem(
      id: 'sentry',
      name: 'Sentry',
      category: SdkCategory.crashReporting,
      officialPrivacyUrl: 'https://sentry.io/privacy/',
      legalSnippet: 'Captures runtime error telemetry, performance traces, and device metadata to identify and resolve software defects.',
    ),
    SdkItem(
      id: 'posthog',
      name: 'PostHog',
      category: SdkCategory.analytics,
      officialPrivacyUrl: 'https://posthog.com/privacy',
      legalSnippet: 'Measures anonymized product analytics and feature usage to guide improvements.',
    ),
    SdkItem(
      id: 'mixpanel',
      name: 'Mixpanel',
      category: SdkCategory.analytics,
      officialPrivacyUrl: 'https://mixpanel.com/legal/privacy-policy/',
      legalSnippet: 'Tracks in-app interaction events and retention metrics to improve user experience.',
    ),
    SdkItem(
      id: 'supabase',
      name: 'Supabase',
      category: SdkCategory.authAndCloud,
      officialPrivacyUrl: 'https://supabase.com/privacy',
      legalSnippet: 'Provides hosted database storage, authentication, and backend APIs for syncing app state.',
    ),
    SdkItem(
      id: 'unity_ads',
      name: 'Unity Ads',
      category: SdkCategory.ads,
      officialPrivacyUrl: 'https://unity.com/legal/privacy-policy',
      legalSnippet: 'Serves in-game advertising and measures ad engagement using device and advertising identifiers.',
    ),
    SdkItem(
      id: 'applovin',
      name: 'AppLovin MAX',
      category: SdkCategory.ads,
      officialPrivacyUrl: 'https://www.applovin.com/privacy/',
      legalSnippet: 'Mediates mobile advertisements and measures ad impressions in compliance with regional consent signals.',
    ),
    SdkItem(
      id: 'meta_audience',
      name: 'Meta Audience Network',
      category: SdkCategory.ads,
      officialPrivacyUrl: 'https://www.facebook.com/privacy/policy/',
      legalSnippet: 'Delivers targeted or contextual mobile advertisements and measures ad campaign attribution.',
    ),
    SdkItem(
      id: 'openai_api',
      name: 'OpenAI API',
      category: SdkCategory.ai,
      officialPrivacyUrl: 'https://openai.com/policies/privacy-policy',
      legalSnippet: 'Processes user-submitted prompts to generate AI-assisted responses within the application.',
    ),
  ];

  /// Standard mobile/app device permissions catalog.
  static const List<DevicePermissionItem> builtInPermissions = [
    DevicePermissionItem(
      id: 'camera',
      label: 'Camera',
      shortPurpose: 'Scan codes or capture photos/video',
      legalClause: 'Camera access is requested only when you actively capture photos, scan QR/barcodes, or record media inside the app. Media is never captured in the background.',
    ),
    DevicePermissionItem(
      id: 'photos',
      label: 'Photo Library',
      shortPurpose: 'Import or save images',
      legalClause: 'Photo Library access is used strictly when you select images to import or save generated content to your device.',
    ),
    DevicePermissionItem(
      id: 'location',
      label: 'Location',
      shortPurpose: 'Location-aware features',
      legalClause: 'Location data (approximate or precise, depending on your OS permission grant) is used only to power location-based features while using the app. You can revoke access anytime in device settings.',
    ),
    DevicePermissionItem(
      id: 'notifications',
      label: 'Push Notifications',
      shortPurpose: 'Alerts & reminders',
      legalClause: 'Notification permissions allow the app to send timely reminders or service updates. You can disable notifications at any time in your operating system settings.',
    ),
    DevicePermissionItem(
      id: 'microphone',
      label: 'Microphone',
      shortPurpose: 'Voice input or audio recording',
      legalClause: 'Microphone access is used solely when you initiate audio recording or voice input features.',
    ),
    DevicePermissionItem(
      id: 'contacts',
      label: 'Contacts',
      shortPurpose: 'Invite or share with contacts',
      legalClause: 'Contacts access is requested only to help you select recipients or invite friends at your direction. We do not harvest or sell your address book.',
    ),
    DevicePermissionItem(
      id: 'biometrics',
      label: 'Biometrics / Face ID',
      shortPurpose: 'Local app lock & sign-in',
      legalClause: 'Biometric authentication (Face ID, Touch ID, or Android Biometrics) is handled entirely by your device operating system. The app never reads, accesses, or stores raw biometric templates.',
    ),
    DevicePermissionItem(
      id: 'bluetooth',
      label: 'Bluetooth',
      shortPurpose: 'Connect nearby accessories',
      legalClause: 'Bluetooth access is used only to discover and communicate with nearby paired devices or accessories.',
    ),
    DevicePermissionItem(
      id: 'health',
      label: 'HealthKit / Health Connect',
      shortPurpose: 'Sync wellness metrics',
      legalClause: 'Health and fitness data accessed via Apple HealthKit or Google Health Connect is used strictly to display or log your wellness metrics inside the app and is never sold or used for advertising.',
    ),
  ];

  static final Map<String, SdkItem> _sdkById = {
    for (final sdk in builtInSdks) sdk.id: sdk,
  };

  static final Map<String, DevicePermissionItem> _permById = {
    for (final p in builtInPermissions) p.id: p,
  };

  /// Returns all active SDKs (selected built-in + custom SDKs).
  static List<SdkItem> resolveSdks(PolicyConfig config) {
    final result = <SdkItem>[
      for (final id in config.selectedSdkIds)
        if (_sdkById.containsKey(id)) _sdkById[id]!,
      ...config.customSdks,
    ];
    return result;
  }

  /// Returns all active device permission items.
  static List<DevicePermissionItem> resolvePermissions(PolicyConfig config) {
    return [
      for (final id in config.permissions)
        if (_permById.containsKey(id)) _permById[id]!,
    ];
  }

  static String _displayApp(PolicyConfig c) => c.appName.trim().isEmpty ? 'the Application' : c.appName.trim();
  static String _displayDev(PolicyConfig c) => c.devName.trim().isEmpty ? 'the Developer' : c.devName.trim();
  static String _displayEmail(PolicyConfig c) => c.email.trim().isEmpty ? 'support@example.com' : c.email.trim();

  static String _platformPhrase(PolicyConfig c) {
    if (c.platforms.isEmpty) return 'supported platforms';
    final names = c.platforms.map((e) => e.label).toList();
    if (names.length == 1) return names.first;
    if (names.length == 2) return '${names[0]} and ${names[1]}';
    return '${names.sublist(0, names.length - 1).join(', ')}, and ${names.last}';
  }

  /// Generates a comprehensive, store-ready Privacy Policy document.
  static LegalDocument buildPrivacyPolicy(PolicyConfig config) {
    final app = _displayApp(config);
    final dev = _displayDev(config);
    final email = _displayEmail(config);
    final sdks = resolveSdks(config);
    final perms = resolvePermissions(config);
    final sections = <LegalSection>[];

    // 1. Introduction
    sections.add(
      LegalSection(
        id: 'overview',
        title: 'Overview',
        paragraphs: [
          'This Privacy Policy explains how $dev ("we", "us", or "our") handles information when you use $app (the "Application"), available on ${_platformPhrase(config)}.',
          if (config.collectsNoData)
            '$app is designed with privacy first. We do not collect, store, sell, or share any personal information from your device. All core functionality runs locally on your device.'
          else
            'We are committed to protecting your privacy and being transparent about any data processed to operate, secure, and improve $app.',
        ],
      ),
    );

    // 2. Information Collection & Usage
    if (config.collectsNoData) {
      sections.add(
        LegalSection(
          id: 'data-collection',
          title: 'Information We Collect',
          paragraphs: [
            'We do not collect personally identifiable information (such as your name, email address, phone number, or precise location), nor do we embed third-party analytics or advertising trackers in $app.',
            'If you contact us directly via email ($email) for support, we will only use your email address and message contents to respond to your inquiry.',
          ],
        ),
      );
    } else {
      final bullets = <String>[];
      if (config.accountDeletion || config.selectedSdkIds.contains('firebase_auth') || config.selectedSdkIds.contains('supabase')) {
        bullets.add('Account Information: Identifiers such as email address, display name, or authentication tokens when you voluntarily create or sign into an account.');
      }
      if (sdks.any((s) => s.category == SdkCategory.analytics || s.category == SdkCategory.crashReporting)) {
        bullets.add('Diagnostics & Usage Telemetry: Anonymized crash logs, performance metrics, app version, OS version, and interaction events used strictly to fix bugs and improve reliability.');
      }
      if (sdks.any((s) => s.category == SdkCategory.ads)) {
        bullets.add('Advertising Identifiers: Resettable device advertising IDs (IDFA on iOS with App Tracking Transparency consent, or AAID on Android) and coarse interaction data used by advertising partners.');
      }
      if (sdks.any((s) => s.category == SdkCategory.payments) ||
          config.monetization == MonetizationModel.freemiumIap ||
          config.monetization == MonetizationModel.subscriptions) {
        bullets.add('Purchase & Subscription Status: Transaction receipts and entitlement status (e.g., active subscription tier) provided by the app store or payment processor. We never see or store your payment card number.');
      }
      if (sdks.any((s) => s.category == SdkCategory.notifications)) {
        bullets.add('Push Tokens: Device notification tokens required to route alerts you have opted into.');
      }
      if (sdks.any((s) => s.category == SdkCategory.ai)) {
        bullets.add('User-Submitted Prompts: Inputs you explicitly submit to AI-powered features, transmitted securely to generate responses.');
      }
      if (bullets.isEmpty) {
        bullets.add('Operational Data: Minimal technical metadata strictly necessary to deliver the features you request inside $app.');
      }

      sections.add(
        LegalSection(
          id: 'data-collection',
          title: 'Information We Collect & How It Is Used',
          paragraphs: [
            'Depending on the features you use in $app, the following categories of data may be processed:',
          ],
          bullets: bullets,
        ),
      );
    }

    // 3. Device Permissions (if any)
    if (perms.isNotEmpty) {
      sections.add(
        LegalSection(
          id: 'permissions',
          title: 'Device Permissions',
          paragraphs: [
            '$app requests only the device permissions needed for the specific features you choose to use. You can review or revoke any permission at any time through your device settings:',
          ],
          bullets: perms.map((p) => '${p.label}: ${p.legalClause}').toList(),
        ),
      );
    }

    // 4. Third-Party Services & SDKs (if any)
    if (sdks.isNotEmpty) {
      sections.add(
        LegalSection(
          id: 'third-party-sdks',
          title: 'Third-Party Services & SDKs',
          paragraphs: [
            '$app integrates trusted third-party service providers to deliver analytics, crash reporting, cloud sync, payments, or advertising. Each provider processes data in accordance with its own privacy policy:',
          ],
          links: sdks
              .map(
                (sdk) => LegalLink(
                  label: sdk.name,
                  url: sdk.officialPrivacyUrl.isEmpty ? 'https://www.google.com/search?q=${Uri.encodeComponent('${sdk.name} privacy policy')}' : sdk.officialPrivacyUrl,
                  description: sdk.legalSnippet,
                ),
              )
              .toList(),
        ),
      );
    }

    // 5. Data Retention & Account Deletion
    if (config.accountDeletion) {
      sections.add(
        LegalSection(
          id: 'account-deletion',
          title: 'Data Retention & Account Deletion',
          paragraphs: [
            'We retain your account and associated data only for as long as your account remains active or as necessary to provide $app and comply with legal obligations.',
            'In compliance with Apple App Store and Google Play Data Safety requirements, you may request permanent deletion of your account and all associated personal data at any time:',
          ],
          bullets: [
            'In-App: Open $app Settings > Account > Delete Account to permanently erase your profile and synced data.',
            'By Email: Send a deletion request from your registered email address to $email with the subject "Account Deletion Request — $app". We will complete verified requests within 30 days.',
          ],
        ),
      );
    } else {
      sections.add(
        LegalSection(
          id: 'retention',
          title: 'Data Retention & Security',
          paragraphs: [
            if (config.collectsNoData)
              'Because $app stores preferences and data locally on your device, uninstalling the Application removes locally stored data according to your operating system\'s standard behavior.'
            else
              'We retain diagnostic and service data only for as long as reasonably necessary to operate and improve $app. All network transmissions use industry-standard HTTPS/TLS encryption in transit.',
          ],
        ),
      );
    }

    // 6. GDPR Rights
    if (config.gdpr) {
      sections.add(
        LegalSection(
          id: 'gdpr',
          title: 'European Economic Area & UK Privacy Rights (GDPR)',
          paragraphs: [
            'If you are located in the European Economic Area (EEA), the United Kingdom, or Switzerland, we process personal data only when a lawful basis applies (such as your consent, performance of a contract, or our legitimate interest in maintaining app security and stability). Under the GDPR, you have the right to:',
          ],
          bullets: const [
            'Access a copy of the personal data we hold about you.',
            'Request correction of inaccurate or incomplete personal data.',
            'Request erasure ("right to be forgotten") or restriction of processing.',
            'Receive your data in a portable format and object to certain processing.',
            'Withdraw consent at any time without affecting prior lawful processing, and lodge a complaint with your local data protection authority.',
          ],
        ),
      );
    }

    // 7. CCPA / CPRA Rights
    if (config.ccpa) {
      sections.add(
        LegalSection(
          id: 'ccpa',
          title: 'California Privacy Rights (CCPA / CPRA)',
          paragraphs: [
            'If you are a California resident, the California Consumer Privacy Act (CCPA), as amended by the CPRA, grants you specific rights regarding your personal information:',
          ],
          bullets: [
            'Right to Know: Request disclosure of the categories and specific pieces of personal information collected about you.',
            'Right to Delete & Correct: Request deletion or correction of personal information we hold, subject to statutory exceptions.',
            'No Sale of Personal Information: $dev does not sell your personal information for monetary consideration. Where advertising SDKs are enabled, you may opt out of personalized advertising through your device privacy settings (Limit Ad Tracking / ATT).',
            'Non-Discrimination: We will never discriminate against you for exercising any CCPA/CPRA privacy right.',
          ],
        ),
      );
    }

    // 8. Children's Privacy (COPPA)
    if (config.coppa) {
      sections.add(
        LegalSection(
          id: 'children',
          title: 'Children\'s Privacy (COPPA)',
          paragraphs: [
            '$app is not directed to children under the age of 13 (or the equivalent minimum age of digital consent in your jurisdiction, such as 16 in parts of the EEA). We do not knowingly collect personal information from children.',
            'If you are a parent or guardian and believe a child has provided personal data to us, please contact us immediately at $email so we can promptly delete such information.',
          ],
        ),
      );
    }

    // 9. Custom Clauses
    if (config.customClause.trim().isNotEmpty) {
      sections.add(
        LegalSection(
          id: 'additional-disclosures',
          title: 'Additional Disclosures',
          paragraphs: config.customClause
              .trim()
              .split(RegExp(r'\n{2,}'))
              .map((p) => p.trim())
              .where((p) => p.isNotEmpty)
              .toList(),
        ),
      );
    }

    // 10. Changes & Contact
    sections.add(
      LegalSection(
        id: 'contact',
        title: 'Changes to This Policy & Contact Us',
        paragraphs: [
          'We may update this Privacy Policy from time to time to reflect changes in $app, third-party services, or applicable laws. Any updates will be posted on this page with an updated Effective Date.',
          'If you have questions, privacy requests, or concerns regarding $app, please contact $dev:',
        ],
        bullets: [
          'Developer / Publisher: $dev',
          'Email: $email',
          if (config.supportUrl.trim().isNotEmpty) 'Support Website: ${config.supportUrl.trim()}',
        ],
      ),
    );

    return LegalDocument(
      title: '$app — Privacy Policy',
      subtitle: 'Published by $dev',
      effectiveDate: config.effectiveDate,
      sections: sections,
    );
  }

  /// Generates a store-ready Terms & Conditions document.
  static LegalDocument buildTermsAndConditions(PolicyConfig config) {
    final app = _displayApp(config);
    final dev = _displayDev(config);
    final email = _displayEmail(config);
    final sections = <LegalSection>[];

    // 1. Acceptance
    sections.add(
      LegalSection(
        id: 'acceptance',
        title: 'Acceptance of Terms',
        paragraphs: [
          'By downloading, installing, accessing, or using $app (the "Application") provided by $dev ("we", "us", or "our") on ${_platformPhrase(config)}, you agree to be bound by these Terms & Conditions ("Terms"). If you do not agree to these Terms, please do not use the Application.',
        ],
      ),
    );

    // 2. License & Acceptable Use
    sections.add(
      LegalSection(
        id: 'license',
        title: 'License & Acceptable Use',
        paragraphs: [
          'Subject to your compliance with these Terms, $dev grants you a limited, non-exclusive, non-transferable, revocable license to download and use $app for your personal, non-commercial use (unless explicitly authorized otherwise).',
          'You agree not to:',
        ],
        bullets: const [
          'Reverse engineer, decompile, disassemble, or attempt to extract the source code of the Application except as permitted by applicable law.',
          'Use the Application for any unlawful purpose, to violate third-party rights, or to interfere with the security or integrity of our services.',
          'Circumvent subscription entitlements, paywalls, rate limits, or technical safeguards.',
        ],
      ),
    );

    // 3. Monetization, Purchases & Subscriptions
    if (config.monetization == MonetizationModel.subscriptions) {
      sections.add(
        LegalSection(
          id: 'subscriptions',
          title: 'Subscriptions, Billing & Auto-Renewal',
          paragraphs: [
            '$app offers optional auto-renewing subscriptions and/or in-app purchases billed through the Apple App Store, Google Play Store, or our designated payment processor.',
          ],
          bullets: const [
            'Payment is charged to your App Store or Google Play account upon confirmation of purchase.',
            'Subscriptions automatically renew for the same duration and price unless auto-renew is turned off at least 24 hours before the end of the current billing period.',
            'You can manage or cancel your subscription at any time in your Apple ID Account Settings or Google Play Subscriptions settings.',
            'Refunds are handled exclusively by Apple or Google in accordance with their respective store refund policies.',
          ],
        ),
      );
    } else if (config.monetization == MonetizationModel.freemiumIap || config.monetization == MonetizationModel.paid) {
      sections.add(
        LegalSection(
          id: 'purchases',
          title: 'Purchases & Refunds',
          paragraphs: [
            if (config.monetization == MonetizationModel.paid)
              '$app is distributed as a paid application via official app stores.'
            else
              '$app is free to download and offers optional paid upgrades or in-app purchases.',
            'All purchases are processed securely by Apple App Store, Google Play, or our payment provider. Refunds and billing disputes are governed by the applicable storefront\'s policies.',
          ],
        ),
      );
    } else if (config.monetization == MonetizationModel.adSupported) {
      sections.add(
        LegalSection(
          id: 'advertising',
          title: 'Third-Party Advertising',
          paragraphs: [
            '$app is provided free of charge and supported by third-party advertisements. We are not responsible for the content, accuracy, or practices of external websites or offers promoted in third-party ads.',
          ],
        ),
      );
    }

    // 4. Platform-Specific Store Terms (Apple & Google)
    final storeBullets = <String>[];
    if (config.platforms.contains(AppPlatform.ios)) {
      storeBullets.add(
        'Apple App Store: These Terms are between you and $dev only, not Apple Inc. Apple has no obligation to furnish maintenance or support for $app. Apple and its subsidiaries are third-party beneficiaries of these Terms and may enforce them against you.',
      );
    }
    if (config.platforms.contains(AppPlatform.android)) {
      storeBullets.add(
        'Google Play: Your download and use of $app via Google Play is also subject to the Google Play Terms of Service. Google is not responsible for the Application or its content.',
      );
    }
    if (storeBullets.isNotEmpty) {
      sections.add(
        LegalSection(
          id: 'store-terms',
          title: 'App Store & Platform Terms',
          paragraphs: [
            'Where you obtain $app through a third-party app marketplace, the following platform terms apply:',
          ],
          bullets: storeBullets,
        ),
      );
    }

    // 5. Intellectual Property
    sections.add(
      LegalSection(
        id: 'intellectual-property',
        title: 'Intellectual Property',
        paragraphs: [
          'All trademarks, logos, designs, text, graphics, and software underlying $app are the intellectual property of $dev or its licensors and are protected by copyright and applicable intellectual property laws.',
        ],
      ),
    );

    // 6. Disclaimer & Limitation of Liability
    sections.add(
      LegalSection(
        id: 'liability',
        title: 'Disclaimer of Warranties & Limitation of Liability',
        paragraphs: [
          '$app is provided on an "AS IS" and "AS AVAILABLE" basis without warranties of any kind, whether express or implied, including implied warranties of merchantability, fitness for a particular purpose, or non-infringement.',
          'To the maximum extent permitted by applicable law, $dev shall not be liable for any indirect, incidental, special, consequential, or punitive damages, or any loss of data, revenue, or profits arising out of your use or inability to use the Application.',
        ],
      ),
    );

    // 7. Custom Clauses
    if (config.customClause.trim().isNotEmpty) {
      sections.add(
        LegalSection(
          id: 'custom-terms',
          title: 'Additional Terms',
          paragraphs: config.customClause
              .trim()
              .split(RegExp(r'\n{2,}'))
              .map((p) => p.trim())
              .where((p) => p.isNotEmpty)
              .toList(),
        ),
      );
    }

    // 8. Changes & Contact
    sections.add(
      LegalSection(
        id: 'terms-contact',
        title: 'Modifications & Contact',
        paragraphs: [
          'We reserve the right to update or modify $app and these Terms at any time. Continued use of the Application after changes take effect constitutes acceptance of the revised Terms.',
          'Questions about these Terms may be directed to $dev at $email${config.supportUrl.trim().isNotEmpty ? ' or via ${config.supportUrl.trim()}' : ''}.',
        ],
      ),
    );

    return LegalDocument(
      title: '$app — Terms & Conditions',
      subtitle: 'Published by $dev',
      effectiveDate: config.effectiveDate,
      sections: sections,
    );
  }

  /// Generates Markdown for the currently configured document scope.
  static String buildMarkdown(PolicyConfig config) {
    return switch (config.docType) {
      PolicyDocType.privacyPolicy => buildPrivacyPolicy(config).toMarkdown(),
      PolicyDocType.termsAndConditions => buildTermsAndConditions(config).toMarkdown(),
      PolicyDocType.both =>
        '${buildPrivacyPolicy(config).toMarkdown()}\n\n---\n\n${buildTermsAndConditions(config).toMarkdown()}',
    };
  }

  /// Generates a complete, clean, natural, self-contained HTML file ready to upload to any static host.
  ///
  /// Uses the developer's customized [PolicyTemplateStyle] (typography, accent color,
  /// light/dark theme, optional logo & custom footer note) with ZERO Claymorphism and
  /// ZERO Privacly branding.
  static String buildStandaloneHtml(PolicyConfig config) {
    final app = _displayApp(config);
    final dev = _displayDev(config);
    final style = config.templateStyle;
    final accent = PolicyTemplateStyle.normalizeHex(style.accentHex);
    final isDark = style.themeMode == PolicyThemeMode.dark;
    final isSystem = style.themeMode == PolicyThemeMode.system;
    final isFlat = style.layoutStyle == PolicyLayoutStyle.minimalFlat;

    final pageTitle = switch (config.docType) {
      PolicyDocType.privacyPolicy => '$app — Privacy Policy',
      PolicyDocType.termsAndConditions => '$app — Terms & Conditions',
      PolicyDocType.both => '$app — Privacy Policy & Terms',
    };

    final bodyBuffer = StringBuffer();
    final safeLogoUrl = sanitizeHttpsUrl(style.logoUrl);
    if (safeLogoUrl.isNotEmpty || style.headerTagline.trim().isNotEmpty) {
      bodyBuffer.writeln('  <div class="brand-banner">');
      if (safeLogoUrl.isNotEmpty) {
        bodyBuffer.writeln(
          '    <img class="brand-logo" src="${escapeHtml(safeLogoUrl)}" alt="${escapeHtml(app)} logo">',
        );
      }
      if (style.headerTagline.trim().isNotEmpty) {
        bodyBuffer.writeln('    <p class="brand-tagline">${escapeHtml(style.headerTagline.trim())}</p>');
      }
      bodyBuffer.writeln('  </div>');
    }

    if (config.docType == PolicyDocType.privacyPolicy || config.docType == PolicyDocType.both) {
      bodyBuffer.writeln(buildPrivacyPolicy(config).toHtmlFragment());
    }
    if (config.docType == PolicyDocType.both) {
      bodyBuffer.writeln('  <hr class="doc-divider">');
    }
    if (config.docType == PolicyDocType.termsAndConditions || config.docType == PolicyDocType.both) {
      bodyBuffer.writeln(buildTermsAndConditions(config).toHtmlFragment());
    }

    final footerText = style.footerNote.trim().isNotEmpty
        ? escapeHtml(style.footerNote.trim())
        : '&copy; ${DateTime.now().year} ${escapeHtml(dev)}. All rights reserved.';

    final bgLight = isFlat ? '#FFFFFF' : '#F8FAFC';
    const surfaceLight = '#FFFFFF';
    const inkLight = '#0F172A';
    const mutedLight = '#475569';
    const borderLight = '#E2E8F0';

    final bgDark = isFlat ? '#0B0F19' : '#090D16';
    const surfaceDark = '#111827';
    const inkDark = '#F8FAFC';
    const mutedDark = '#94A3B8';
    const borderDark = '#1E293B';

    return '''<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>${escapeHtml(pageTitle)}</title>
  <style>
    :root {
      --bg: ${isDark ? bgDark : bgLight};
      --surface: ${isDark ? surfaceDark : surfaceLight};
      --primary: $accent;
      --ink: ${isDark ? inkDark : inkLight};
      --muted: ${isDark ? mutedDark : mutedLight};
      --border: ${isDark ? borderDark : borderLight};
    }
${isSystem ? '''
    @media (prefers-color-scheme: dark) {
      :root {
        --bg: $bgDark;
        --surface: $surfaceDark;
        --ink: $inkDark;
        --muted: $mutedDark;
        --border: $borderDark;
      }
    }''' : ''}
    * { box-sizing: border-box; }
    body {
      margin: 0;
      padding: ${isFlat ? '24px 16px 56px' : '40px 16px 72px'};
      background: var(--bg);
      color: var(--ink);
      font-family: ${style.fontFamily.cssStack};
      line-height: 1.7;
      -webkit-font-smoothing: antialiased;
    }
    main {
      max-width: 780px;
      margin: 0 auto;
      background: var(--surface);
      ${isFlat ? 'padding: 16px 8px;' : 'border: 1px solid var(--border); border-radius: 12px; padding: 44px clamp(20px, 5vw, 52px); box-shadow: 0 1px 3px rgba(0, 0, 0, 0.04);'}
    }
    .brand-banner {
      display: flex;
      align-items: center;
      gap: 14px;
      margin-bottom: 20px;
    }
    .brand-logo {
      width: 44px;
      height: 44px;
      border-radius: 10px;
      object-fit: cover;
      border: 1px solid var(--border);
    }
    .brand-tagline {
      margin: 0;
      font-size: 0.92rem;
      color: var(--muted);
      font-weight: 500;
    }
    .doc-header {
      border-bottom: 1px solid var(--border);
      padding-bottom: 20px;
      margin-bottom: 30px;
    }
    h1 {
      margin: 0 0 8px;
      font-size: clamp(1.65rem, 3.2vw, 2.15rem);
      color: var(--ink);
      letter-spacing: -0.02em;
      line-height: 1.25;
    }
    .doc-meta {
      margin: 0;
      font-size: 0.92rem;
      color: var(--muted);
      font-weight: 500;
    }
    section { margin-bottom: 28px; }
    h2 {
      margin: 0 0 10px;
      font-size: 1.18rem;
      color: var(--ink);
      letter-spacing: -0.01em;
    }
    p { margin: 0 0 12px; color: var(--ink); }
    ul { margin: 0 0 12px; padding-left: 22px; }
    li { margin-bottom: 8px; }
    a { color: var(--primary); font-weight: 600; text-decoration: underline; text-underline-offset: 2px; }
    .doc-divider { border: 0; border-top: 1px solid var(--border); margin: 44px 0; }
    footer {
      max-width: 780px;
      margin: 28px auto 0;
      padding-top: 16px;
      text-align: center;
      font-size: 0.85rem;
      color: var(--muted);
    }
  </style>
</head>
<body>
  <main>
${bodyBuffer.toString().trimRight()}
  </main>
  <footer>$footerText</footer>
</body>
</html>
''';
  }

  /// Generates structured, XSS-safe JSON stored in Firestore `/policies/{slugId}`
  /// and rendered via `textContent` in `web/p.html`.
  static Map<String, dynamic> buildPublicDocumentJson(PolicyConfig config) {
    final app = _displayApp(config);
    final dev = _displayDev(config);
    final style = config.templateStyle;
    final includePrivacy =
        config.docType == PolicyDocType.privacyPolicy || config.docType == PolicyDocType.both;
    final includeTerms =
        config.docType == PolicyDocType.termsAndConditions || config.docType == PolicyDocType.both;

    return <String, dynamic>{
      'v': 1,
      'appName': app,
      'devName': dev,
      'supportUrl': sanitizeWebUrl(config.supportUrl),
      'effectiveDate': config.effectiveDate,
      'docType': config.docType.code,
      'style': <String, dynamic>{
        'theme': style.themeMode.code,
        'font': style.fontFamily.code,
        'layout': style.layoutStyle.code,
        'accent': PolicyTemplateStyle.normalizeHex(style.accentHex),
        'logoUrl': sanitizeHttpsUrl(style.logoUrl),
        'tagline': style.headerTagline.trim(),
        'footerNote': style.footerNote.trim(),
        'toc': style.showTableOfContents,
      },
      if (includePrivacy) 'privacy': buildPrivacyPolicy(config).toStructuredJson(),
      if (includeTerms) 'terms': buildTermsAndConditions(config).toStructuredJson(),
    };
  }

  /// Strips any URL that does not use `https://` with a valid host (for mixed-content-safe images).
  static String sanitizeHttpsUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final uri = Uri.tryParse(trimmed);
    if (uri == null || !uri.isScheme('https') || uri.host.isEmpty) {
      return '';
    }
    return uri.toString();
  }

  /// Strips any URL that does not use `https://` or `http://` with a valid host.
  static String sanitizeWebUrl(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return '';
    final uri = Uri.tryParse(trimmed);
    if (uri == null || (!uri.isScheme('https') && !uri.isScheme('http')) || uri.host.isEmpty) {
      return '';
    }
    return uri.toString();
  }

  static String escapeHtml(String input) {
    return input
        .replaceAll('&', '&amp;')
        .replaceAll('<', '&lt;')
        .replaceAll('>', '&gt;')
        .replaceAll('"', '&quot;')
        .replaceAll("'", '&#39;');
  }
}
