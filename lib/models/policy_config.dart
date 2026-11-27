import 'package:flutter/foundation.dart';

import 'policy_template_style.dart';
import 'sdk_item.dart';

/// Which legal documents are generated and hosted in the link.
enum PolicyDocType {
  privacyPolicy('Privacy Policy', 'privacy'),
  termsAndConditions('Terms & Conditions', 'terms'),
  both('Both (Tabbed)', 'both');

  final String label;
  final String code;
  const PolicyDocType(this.label, this.code);

  static PolicyDocType fromCode(String? code) {
    return PolicyDocType.values.firstWhere(
      (e) => e.code == code,
      orElse: () => PolicyDocType.both,
    );
  }
}

/// Target distribution platforms for the application.
enum AppPlatform {
  ios('iOS / App Store', 'i'),
  android('Android / Google Play', 'a'),
  web('Web', 'w'),
  desktop('macOS / Desktop', 'd');

  final String label;
  final String code;
  const AppPlatform(this.label, this.code);

  static AppPlatform? fromCode(String code) {
    for (final p in AppPlatform.values) {
      if (p.code == code) return p;
    }
    return null;
  }
}

/// App monetization model used to tailor billing & subscription clauses.
enum MonetizationModel {
  free('Free', 'f'),
  adSupported('Free + Ads', 'a'),
  freemiumIap('Freemium / IAP', 'i'),
  paid('Paid Upfront', 'p'),
  subscriptions('Subscriptions', 's');

  final String label;
  final String code;
  const MonetizationModel(this.label, this.code);

  static MonetizationModel fromCode(String? code) {
    return MonetizationModel.values.firstWhere(
      (e) => e.code == code,
      orElse: () => MonetizationModel.free,
    );
  }
}

/// Immutable configuration state that fully describes a hosted legal document.
@immutable
class PolicyConfig {
  final String appName;
  final String devName;
  final String email;
  final String supportUrl;
  final String effectiveDate;
  final Set<AppPlatform> platforms;
  final MonetizationModel monetization;
  final Set<String> selectedSdkIds;
  final List<SdkItem> customSdks;
  final Set<String> permissions;
  final bool gdpr;
  final bool ccpa;
  final bool coppa;
  final bool accountDeletion;
  final PolicyDocType docType;
  final String customClause;
  final PolicyTemplateStyle templateStyle;

  const PolicyConfig({
    required this.appName,
    required this.devName,
    required this.email,
    this.supportUrl = '',
    required this.effectiveDate,
    this.platforms = const {AppPlatform.ios, AppPlatform.android},
    this.monetization = MonetizationModel.free,
    this.selectedSdkIds = const {},
    this.customSdks = const [],
    this.permissions = const {},
    this.gdpr = true,
    this.ccpa = true,
    this.coppa = true,
    this.accountDeletion = false,
    this.docType = PolicyDocType.both,
    this.customClause = '',
    this.templateStyle = const PolicyTemplateStyle(),
  });

  static String todayIso() {
    final now = DateTime.now();
    final y = now.year.toString().padLeft(4, '0');
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  /// Default initial studio state (clean indie app ready to customize).
  factory PolicyConfig.initial({String? appName}) => PolicyConfig(
        appName: appName?.trim().isNotEmpty == true ? appName!.trim() : 'My Indie App',
        devName: 'Indie Studio',
        email: 'support@example.com',
        supportUrl: '',
        effectiveDate: todayIso(),
        platforms: const {AppPlatform.ios, AppPlatform.android},
        monetization: MonetizationModel.free,
        selectedSdkIds: const {'firebase_analytics', 'firebase_crashlytics'},
        customSdks: const [],
        permissions: const {},
        gdpr: true,
        ccpa: true,
        coppa: true,
        accountDeletion: false,
        docType: PolicyDocType.both,
        customClause: '',
      );

  /// Quick preset: Zero-Data Offline Utility.
  factory PolicyConfig.zeroDataUtility({String? appName, String? devName, String? email}) => PolicyConfig(
        appName: appName?.trim().isNotEmpty == true ? appName!.trim() : 'Focus Timer',
        devName: devName?.trim().isNotEmpty == true ? devName!.trim() : 'Indie Studio',
        email: email?.trim().isNotEmpty == true ? email!.trim() : 'support@example.com',
        effectiveDate: todayIso(),
        platforms: const {AppPlatform.ios, AppPlatform.android},
        monetization: MonetizationModel.free,
        selectedSdkIds: const {},
        customSdks: const [],
        permissions: const {},
        gdpr: true,
        ccpa: true,
        coppa: true,
        accountDeletion: false,
        docType: PolicyDocType.both,
      );

  /// Quick preset: Ad-Supported Mobile App (Firebase + AdMob).
  factory PolicyConfig.firebaseAdMob({String? appName, String? devName, String? email}) => PolicyConfig(
        appName: appName?.trim().isNotEmpty == true ? appName!.trim() : 'Arcade Dash',
        devName: devName?.trim().isNotEmpty == true ? devName!.trim() : 'Indie Studio',
        email: email?.trim().isNotEmpty == true ? email!.trim() : 'support@example.com',
        effectiveDate: todayIso(),
        platforms: const {AppPlatform.ios, AppPlatform.android},
        monetization: MonetizationModel.adSupported,
        selectedSdkIds: const {'firebase_analytics', 'firebase_crashlytics', 'google_admob'},
        customSdks: const [],
        permissions: const {'notifications'},
        gdpr: true,
        ccpa: true,
        coppa: true,
        accountDeletion: false,
        docType: PolicyDocType.both,
      );

  /// Quick preset: SaaS / Subscription App (Auth + RevenueCat + Account Deletion).
  factory PolicyConfig.saasSubscription({String? appName, String? devName, String? email}) => PolicyConfig(
        appName: appName?.trim().isNotEmpty == true ? appName!.trim() : 'Cloud Notes Pro',
        devName: devName?.trim().isNotEmpty == true ? devName!.trim() : 'Indie Studio',
        email: email?.trim().isNotEmpty == true ? email!.trim() : 'support@example.com',
        effectiveDate: todayIso(),
        platforms: const {AppPlatform.ios, AppPlatform.android, AppPlatform.web},
        monetization: MonetizationModel.subscriptions,
        selectedSdkIds: const {
          'firebase_auth',
          'cloud_firestore',
          'firebase_crashlytics',
          'revenuecat',
          'apple_iap',
          'google_play_billing',
        },
        customSdks: const [],
        permissions: const {'notifications', 'camera', 'photos'},
        gdpr: true,
        ccpa: true,
        coppa: true,
        accountDeletion: true,
        docType: PolicyDocType.both,
      );

  bool get hasThirdPartySdks => selectedSdkIds.isNotEmpty || customSdks.isNotEmpty;
  bool get collectsNoData => !hasThirdPartySdks && permissions.isEmpty && !accountDeletion;

  PolicyConfig copyWith({
    String? appName,
    String? devName,
    String? email,
    String? supportUrl,
    String? effectiveDate,
    Set<AppPlatform>? platforms,
    MonetizationModel? monetization,
    Set<String>? selectedSdkIds,
    List<SdkItem>? customSdks,
    Set<String>? permissions,
    bool? gdpr,
    bool? ccpa,
    bool? coppa,
    bool? accountDeletion,
    PolicyDocType? docType,
    String? customClause,
    PolicyTemplateStyle? templateStyle,
  }) {
    return PolicyConfig(
      appName: appName ?? this.appName,
      devName: devName ?? this.devName,
      email: email ?? this.email,
      supportUrl: supportUrl ?? this.supportUrl,
      effectiveDate: effectiveDate ?? this.effectiveDate,
      platforms: platforms ?? this.platforms,
      monetization: monetization ?? this.monetization,
      selectedSdkIds: selectedSdkIds ?? this.selectedSdkIds,
      customSdks: customSdks ?? this.customSdks,
      permissions: permissions ?? this.permissions,
      gdpr: gdpr ?? this.gdpr,
      ccpa: ccpa ?? this.ccpa,
      coppa: coppa ?? this.coppa,
      accountDeletion: accountDeletion ?? this.accountDeletion,
      docType: docType ?? this.docType,
      customClause: customClause ?? this.customClause,
      templateStyle: templateStyle ?? this.templateStyle,
    );
  }

  /// Compact key encoding for minimal URL length in `?d=...`.
  Map<String, dynamic> toCompactJson({int version = 1}) {
    var flags = 0;
    if (gdpr) flags |= 1 << 0;
    if (ccpa) flags |= 1 << 1;
    if (coppa) flags |= 1 << 2;
    if (accountDeletion) flags |= 1 << 3;

    final sortedSdks = selectedSdkIds.toList()..sort();
    final sortedPerms = permissions.toList()..sort();
    final sortedPlatforms = platforms.map((e) => e.code).toList()..sort();
    final styleJson = templateStyle.toCompactJson();

    return <String, dynamic>{
      'v': version,
      'a': appName.trim(),
      'd': devName.trim(),
      'e': email.trim(),
      if (supportUrl.trim().isNotEmpty) 'u': supportUrl.trim(),
      't': effectiveDate.trim(),
      'p': sortedPlatforms,
      'm': monetization.code,
      if (sortedSdks.isNotEmpty) 's': sortedSdks,
      if (customSdks.isNotEmpty) 'cs': customSdks.map((e) => e.toCompactJson()).toList(),
      if (sortedPerms.isNotEmpty) 'pr': sortedPerms,
      'f': flags,
      'dt': docType.code,
      if (customClause.trim().isNotEmpty) 'cc': customClause.trim(),
      if (styleJson.isNotEmpty) 'ts': styleJson,
    };
  }

  factory PolicyConfig.fromCompactJson(Map<String, dynamic> json) {
    final flags = (json['f'] as int?) ?? 0;
    final rawPlatforms = (json['p'] as List<dynamic>? ?? const <dynamic>[])
        .map((e) => AppPlatform.fromCode(e.toString()))
        .whereType<AppPlatform>()
        .toSet();
    final rawSdks = (json['s'] as List<dynamic>? ?? const <dynamic>[]).map((e) => e.toString()).toSet();
    final rawCustom = (json['cs'] as List<dynamic>? ?? const <dynamic>[]);
    final customSdks = <SdkItem>[
      for (var i = 0; i < rawCustom.length; i++)
        if (rawCustom[i] is Map<String, dynamic>) SdkItem.fromCompactJson(rawCustom[i] as Map<String, dynamic>, index: i),
    ];
    final rawPerms = (json['pr'] as List<dynamic>? ?? const <dynamic>[]).map((e) => e.toString()).toSet();
    final rawStyle = json['ts'];

    return PolicyConfig(
      appName: (json['a'] as String? ?? 'Application').trim(),
      devName: (json['d'] as String? ?? 'Developer').trim(),
      email: (json['e'] as String? ?? '').trim(),
      supportUrl: (json['u'] as String? ?? '').trim(),
      effectiveDate: (json['t'] as String? ?? todayIso()).trim(),
      platforms: rawPlatforms.isEmpty ? const {AppPlatform.ios, AppPlatform.android} : rawPlatforms,
      monetization: MonetizationModel.fromCode(json['m'] as String?),
      selectedSdkIds: rawSdks,
      customSdks: customSdks,
      permissions: rawPerms,
      gdpr: (flags & (1 << 0)) != 0,
      ccpa: (flags & (1 << 1)) != 0,
      coppa: (flags & (1 << 2)) != 0,
      accountDeletion: (flags & (1 << 3)) != 0,
      docType: PolicyDocType.fromCode(json['dt'] as String?),
      customClause: (json['cc'] as String? ?? '').trim(),
      templateStyle: rawStyle is Map<String, dynamic>
          ? PolicyTemplateStyle.fromCompactJson(rawStyle)
          : const PolicyTemplateStyle(),
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is PolicyConfig &&
        other.appName == appName &&
        other.devName == devName &&
        other.email == email &&
        other.supportUrl == supportUrl &&
        other.effectiveDate == effectiveDate &&
        setEquals(other.platforms, platforms) &&
        other.monetization == monetization &&
        setEquals(other.selectedSdkIds, selectedSdkIds) &&
        listEquals(other.customSdks, customSdks) &&
        setEquals(other.permissions, permissions) &&
        other.gdpr == gdpr &&
        other.ccpa == ccpa &&
        other.coppa == coppa &&
        other.accountDeletion == accountDeletion &&
        other.docType == docType &&
        other.customClause == customClause &&
        other.templateStyle == templateStyle;
  }

  @override
  int get hashCode => Object.hash(
        appName,
        devName,
        email,
        supportUrl,
        effectiveDate,
        Object.hashAllUnordered(platforms),
        monetization,
        Object.hashAllUnordered(selectedSdkIds),
        Object.hashAll(customSdks),
        Object.hashAllUnordered(permissions),
        gdpr,
        ccpa,
        coppa,
        accountDeletion,
        docType,
        customClause,
        templateStyle,
      );
}
