import 'package:flutter/foundation.dart';

import '../../models/hosted_project.dart';

/// Supported zero-tracking Publisher OAuth providers.
enum AuthProviderType {
  google('Google', 'google.com'),
  github('GitHub', 'github.com');

  final String label;
  final String providerId;
  const AuthProviderType(this.label, this.providerId);
}

/// Authenticated Publisher account state (stores zero tracking data).
@immutable
class AuthUser {
  final String uid;
  final String displayName;
  final String email;
  final AuthProviderType provider;
  final bool legalConsentAccepted;
  final DateTime? legalConsentAcceptedAt;

  const AuthUser({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.provider,
    this.legalConsentAccepted = false,
    this.legalConsentAcceptedAt,
  });

  AuthUser copyWith({
    String? uid,
    String? displayName,
    String? email,
    AuthProviderType? provider,
    bool? legalConsentAccepted,
    DateTime? legalConsentAcceptedAt,
  }) {
    return AuthUser(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      provider: provider ?? this.provider,
      legalConsentAccepted: legalConsentAccepted ?? this.legalConsentAccepted,
      legalConsentAcceptedAt: legalConsentAcceptedAt ?? this.legalConsentAcceptedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'provider': provider.name,
        'legalConsentAccepted': legalConsentAccepted,
        if (legalConsentAcceptedAt != null)
          'legalConsentAcceptedAt': legalConsentAcceptedAt!.toUtc().toIso8601String(),
      };

  factory AuthUser.fromJson(Map<String, dynamic> json) {
    final providerName = json['provider'] as String? ?? 'google';
    final provider = AuthProviderType.values.firstWhere(
      (e) => e.name == providerName,
      orElse: () => AuthProviderType.google,
    );
    return AuthUser(
      uid: (json['uid'] as String? ?? '').trim(),
      displayName: (json['displayName'] as String? ?? 'Developer').trim(),
      email: (json['email'] as String? ?? '').trim(),
      provider: provider,
      legalConsentAccepted: (json['legalConsentAccepted'] as bool?) ?? false,
      legalConsentAcceptedAt: DateTime.tryParse(json['legalConsentAcceptedAt'] as String? ?? '')?.toLocal(),
    );
  }
}

class CloudHostingException implements Exception {
  final String message;
  const CloudHostingException(this.message);

  @override
  String toString() => message;
}

/// External seam separating [CloudHostingService] domain invariants from
/// concrete authentication and Cloud Firestore storage adapters.
abstract class PolicyHostingBackend {
  static const String legalConsentVersion = '2026.1';

  /// True when backed by live Firebase Auth + Cloud Firestore.
  bool get isLiveCloud;

  /// Synchronously loads any locally cached Publisher session.
  AuthUser? loadCachedPublisher();

  /// Restores the active Publisher session from the backend (including consent status).
  Future<AuthUser?> restorePublisher();

  /// Authenticates a Publisher via Google or GitHub OAuth.
  Future<AuthUser> signInWithProvider({
    required AuthProviderType provider,
    String? customEmail,
    String? customDisplayName,
  });

  /// Persists the Publisher's Liability Shield acceptance.
  Future<AuthUser> saveLegalConsent(
    AuthUser publisher, {
    required int currentProjectCount,
  });

  /// Signs out the Publisher without affecting published Hosted Policies.
  Future<void> signOut();

  /// Loads all Hosted Policies belonging to [uid], sorted by slotIndex (1..5).
  Future<List<HostedProject>> loadProjects(String uid);

  /// Atomically persists the Publisher's slot, consent record, and public Hosted Policy.
  Future<void> writeProject({
    required AuthUser publisher,
    required HostedProject project,
    required String documentJson,
    required int totalProjectCount,
  });

  /// Atomically deletes a Hosted Policy and frees its Hosting Slot.
  Future<void> deleteProject({
    required AuthUser publisher,
    required HostedProject project,
    required int remainingProjectCount,
  });

  /// Permanently erases all Hosted Policies, slots, user record, and Auth account.
  Future<void> deleteAccountAndAllData({
    required AuthUser publisher,
    required List<HostedProject> projects,
  });

  /// Fetches a public Hosted Policy by [slugId] without requiring authentication.
  Future<HostedProject?> fetchPublicProject(String slugId);
}
