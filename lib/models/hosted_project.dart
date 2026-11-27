import 'package:flutter/foundation.dart';

import 'policy_config.dart';

/// Represents one of a developer's up to 5 hosted Privacy Policy / Terms projects.
///
/// Maps to `/users/{uid}/slots/slot_{slotIndex}` and `/policies/{slugId}` in Firestore.
@immutable
class HostedProject {
  static const int maxProjectsPerUser = 5;

  final String slugId;
  final int slotIndex; // 1 .. 5
  final String ownerUid;
  final PolicyConfig config;
  final String encodedPayload;
  final DateTime createdAt;
  final DateTime updatedAt;
  final bool legalConsentAccepted;

  const HostedProject({
    required this.slugId,
    required this.slotIndex,
    required this.ownerUid,
    required this.config,
    required this.encodedPayload,
    required this.createdAt,
    required this.updatedAt,
    this.legalConsentAccepted = true,
  });

  /// Builds a clean, collision-free URL slug + short deterministic/random suffix
  /// e.g. `mockuply-x9k2m`.
  static String buildSlugId({required String appName, required String shortSuffix}) {
    final cleanApp = appName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final base = cleanApp.isEmpty
        ? 'app'
        : (cleanApp.length > 36 ? cleanApp.substring(0, 36).replaceAll(RegExp(r'-+$'), '') : cleanApp);
    final suffix = shortSuffix
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]'), '');
    final safeSuffix = suffix.isEmpty ? 'p1' : suffix;
    return '$base-$safeSuffix';
  }

  String buildPublicUrl(String origin) {
    final cleanOrigin = origin.endsWith('/') ? origin.substring(0, origin.length - 1) : origin;
    return '$cleanOrigin/p/$slugId';
  }

  HostedProject copyWith({
    String? slugId,
    int? slotIndex,
    String? ownerUid,
    PolicyConfig? config,
    String? encodedPayload,
    DateTime? createdAt,
    DateTime? updatedAt,
    bool? legalConsentAccepted,
  }) {
    return HostedProject(
      slugId: slugId ?? this.slugId,
      slotIndex: slotIndex ?? this.slotIndex,
      ownerUid: ownerUid ?? this.ownerUid,
      config: config ?? this.config,
      encodedPayload: encodedPayload ?? this.encodedPayload,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      legalConsentAccepted: legalConsentAccepted ?? this.legalConsentAccepted,
    );
  }

  Map<String, dynamic> toJson() {
    return <String, dynamic>{
      'slugId': slugId,
      'slotIndex': slotIndex,
      'ownerUid': ownerUid,
      'appName': config.appName.trim().isEmpty ? 'Application' : config.appName.trim(),
      'devName': config.devName.trim(),
      'docType': config.docType.code,
      'payload': encodedPayload,
      'legalConsentAccepted': legalConsentAccepted,
      'createdAt': createdAt.toUtc().toIso8601String(),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  factory HostedProject.fromJson({
    required Map<String, dynamic> json,
    required PolicyConfig decodedConfig,
  }) {
    return HostedProject(
      slugId: (json['slugId'] as String? ?? '').trim(),
      slotIndex: (json['slotIndex'] as num?)?.toInt() ?? 1,
      ownerUid: (json['ownerUid'] as String? ?? '').trim(),
      config: decodedConfig,
      encodedPayload: (json['payload'] as String? ?? '').trim(),
      legalConsentAccepted: (json['legalConsentAccepted'] as bool?) ?? true,
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
      updatedAt: DateTime.tryParse(json['updatedAt'] as String? ?? '')?.toLocal() ?? DateTime.now(),
    );
  }
}
