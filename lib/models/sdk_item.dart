/// Categories for third-party SDKs and services bundled in an application.
enum SdkCategory {
  analytics('Analytics'),
  crashReporting('Crash & Monitoring'),
  ads('Advertising'),
  payments('Payments & IAP'),
  authAndCloud('Auth & Cloud'),
  notifications('Push & Messaging'),
  ai('AI & APIs'),
  other('Custom / Other');

  final String label;
  const SdkCategory(this.label);

  static SdkCategory fromId(String? value) {
    return SdkCategory.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SdkCategory.other,
    );
  }
}

/// Immutable descriptor for a built-in or user-defined third-party SDK.
class SdkItem {
  final String id;
  final String name;
  final SdkCategory category;
  final String officialPrivacyUrl;
  final String legalSnippet;
  final bool isCustom;

  const SdkItem({
    required this.id,
    required this.name,
    required this.category,
    required this.officialPrivacyUrl,
    required this.legalSnippet,
    this.isCustom = false,
  });

  Map<String, dynamic> toCompactJson() => {
        'n': name,
        'c': category.name,
        'u': officialPrivacyUrl,
        if (legalSnippet.trim().isNotEmpty) 's': legalSnippet.trim(),
      };

  factory SdkItem.fromCompactJson(Map<String, dynamic> json, {int index = 0}) {
    final name = (json['n'] as String? ?? 'Third-Party Service').trim();
    final url = (json['u'] as String? ?? '').trim();
    final snippet = (json['s'] as String? ?? '').trim();
    return SdkItem(
      id: 'custom_${index}_${name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]'), '')}',
      name: name,
      category: SdkCategory.fromId(json['c'] as String?),
      officialPrivacyUrl: url,
      legalSnippet: snippet.isEmpty
          ? 'Processes operational data strictly necessary to provide $name functionality within the app.'
          : snippet,
      isCustom: true,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is SdkItem &&
          other.id == id &&
          other.name == name &&
          other.category == category &&
          other.officialPrivacyUrl == officialPrivacyUrl &&
          other.legalSnippet == legalSnippet &&
          other.isCustom == isCustom;

  @override
  int get hashCode => Object.hash(id, name, category, officialPrivacyUrl, legalSnippet, isCustom);
}

/// Immutable descriptor for a device permission requested by an app.
class DevicePermissionItem {
  final String id;
  final String label;
  final String shortPurpose;
  final String legalClause;

  const DevicePermissionItem({
    required this.id,
    required this.label,
    required this.shortPurpose,
    required this.legalClause,
  });
}
