import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart' as fb_auth;

import '../../models/hosted_project.dart';
import 'hosting_backend.dart';
import 'url_codec_service.dart';

/// Production Firebase adapter implementing [PolicyHostingBackend] with real
/// Google/GitHub OAuth popups and atomic Cloud Firestore `WriteBatch` commits.
class FirebaseHostingAdapter extends PolicyHostingBackend {
  final UrlCodecService _codec;
  final fb_auth.FirebaseAuth _auth;
  final FirebaseFirestore _firestore;

  FirebaseHostingAdapter({
    UrlCodecService codec = const UrlCodecService(),
    fb_auth.FirebaseAuth? auth,
    FirebaseFirestore? firestore,
  })  : _codec = codec,
        _auth = auth ?? fb_auth.FirebaseAuth.instance,
        _firestore = firestore ?? FirebaseFirestore.instance;

  @override
  bool get isLiveCloud => true;

  @override
  AuthUser? loadCachedPublisher() {
    final fbUser = _auth.currentUser;
    if (fbUser == null) return null;
    return _mapFirebaseUser(fbUser, legalConsentAccepted: false);
  }

  @override
  Future<AuthUser?> restorePublisher() async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) return null;
    return _hydratePublisherWithConsent(fbUser);
  }

  @override
  Future<AuthUser> signInWithProvider({
    required AuthProviderType provider,
    String? customEmail,
    String? customDisplayName,
  }) async {
    try {
      final oauthProvider = _oauthProviderFor(provider);
      final credential = await _auth.signInWithPopup(oauthProvider);
      final fbUser = credential.user;
      if (fbUser == null) {
        throw const CloudHostingException('Sign-in did not return an authenticated account.');
      }
      return await _hydratePublisherWithConsent(fbUser, fallbackProvider: provider);
    } on fb_auth.FirebaseAuthException catch (e) {
      throw CloudHostingException(_friendlyAuthError(e, provider));
    } catch (e) {
      if (e is CloudHostingException) rethrow;
      throw CloudHostingException('Could not complete ${provider.label} sign-in: $e');
    }
  }

  @override
  Future<AuthUser> saveLegalConsent(
    AuthUser publisher, {
    required int currentProjectCount,
  }) async {
    final now = DateTime.now();
    try {
      await _firestore.collection('users').doc(publisher.uid).set(
            _buildPublisherProfileDoc(
              uid: publisher.uid,
              consentAcceptedAt: now,
              projectCount: currentProjectCount,
              updatedAt: now,
            ),
            SetOptions(merge: true),
          );
      return publisher.copyWith(
        legalConsentAccepted: true,
        legalConsentAcceptedAt: now,
      );
    } on FirebaseException catch (e) {
      throw CloudHostingException('Failed to save legal consent: ${e.message ?? e.code}');
    }
  }

  @override
  Future<void> signOut() async {
    await _auth.signOut();
  }

  @override
  Future<List<HostedProject>> loadProjects(String uid) async {
    try {
      final snap = await _firestore
          .collection('policies')
          .where('ownerUid', isEqualTo: uid)
          .get();

      final result = <HostedProject>[];
      for (final doc in snap.docs) {
        final data = doc.data();
        final payload = (data['payload'] as String? ?? '').trim();
        if (payload.isEmpty) continue;
        try {
          final config = _codec.decode(payload);
          result.add(
            HostedProject.fromJson(
              json: <String, dynamic>{...data, 'slugId': doc.id},
              decodedConfig: config,
            ),
          );
        } catch (_) {}
      }
      result.sort((a, b) => a.slotIndex.compareTo(b.slotIndex));
      return result;
    } on FirebaseException catch (e) {
      throw CloudHostingException('Could not load your hosted projects: ${e.message ?? e.code}');
    }
  }

  @override
  Future<void> writeProject({
    required AuthUser publisher,
    required HostedProject project,
    required String documentJson,
    required int totalProjectCount,
  }) async {
    final isoNow = project.updatedAt.toUtc().toIso8601String();
    final consentAt = publisher.legalConsentAcceptedAt ?? DateTime.now();

    final batch = _firestore.batch();
    final userRef = _firestore.collection('users').doc(publisher.uid);
    final slotRef = userRef.collection('slots').doc('slot_${project.slotIndex}');
    final policyRef = _firestore.collection('policies').doc(project.slugId);

    batch.set(
      userRef,
      _buildPublisherProfileDoc(
        uid: publisher.uid,
        consentAcceptedAt: consentAt,
        projectCount: totalProjectCount,
        updatedAt: project.updatedAt,
      ),
    );

    batch.set(slotRef, <String, dynamic>{
      'slotIndex': project.slotIndex,
      'slugId': project.slugId,
      'ownerUid': publisher.uid,
      'updatedAt': isoNow,
    });

    batch.set(policyRef, <String, dynamic>{
      'slugId': project.slugId,
      'slotIndex': project.slotIndex,
      'ownerUid': publisher.uid,
      'appName': project.config.appName.trim(),
      'payload': project.encodedPayload,
      'documentJson': documentJson,
      'legalConsentAccepted': true,
      'createdAt': project.createdAt.toUtc().toIso8601String(),
      'updatedAt': isoNow,
    });

    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw CloudHostingException('Failed to publish policy to Cloud Firestore: ${e.message ?? e.code}');
    }
  }

  @override
  Future<void> deleteProject({
    required AuthUser publisher,
    required HostedProject project,
    required int remainingProjectCount,
  }) async {
    final now = DateTime.now();
    final consentAt = publisher.legalConsentAcceptedAt ?? now;

    final batch = _firestore.batch();
    final userRef = _firestore.collection('users').doc(publisher.uid);
    final slotRef = userRef.collection('slots').doc('slot_${project.slotIndex}');
    final policyRef = _firestore.collection('policies').doc(project.slugId);

    batch.delete(policyRef);
    batch.delete(slotRef);
    batch.set(
      userRef,
      _buildPublisherProfileDoc(
        uid: publisher.uid,
        consentAcceptedAt: consentAt,
        projectCount: remainingProjectCount,
        updatedAt: now,
      ),
    );

    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw CloudHostingException('Failed to delete hosted policy: ${e.message ?? e.code}');
    }
  }

  @override
  Future<void> deleteAccountAndAllData({
    required AuthUser publisher,
    required List<HostedProject> projects,
  }) async {
    final fbUser = _auth.currentUser;
    if (fbUser == null) {
      throw const CloudHostingException('No signed-in Firebase account found.');
    }

    // 1. Atomically delete every hosted policy, each fixed slot (once), and the user profile.
    final batch = _firestore.batch();
    final userRef = _firestore.collection('users').doc(publisher.uid);
    for (final p in projects) {
      batch.delete(_firestore.collection('policies').doc(p.slugId));
    }
    for (var s = 1; s <= HostedProject.maxProjectsPerUser; s++) {
      batch.delete(userRef.collection('slots').doc('slot_$s'));
    }
    batch.delete(userRef);

    try {
      await batch.commit();
    } on FirebaseException catch (e) {
      throw CloudHostingException('Could not erase Firestore policy data: ${e.message ?? e.code}');
    }

    // 2. Delete the Firebase Auth account (with automatic popup re-auth if session is stale).
    try {
      await fbUser.delete();
    } on fb_auth.FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        try {
          await fbUser.reauthenticateWithPopup(_oauthProviderFor(publisher.provider));
          await fbUser.delete();
          return;
        } on fb_auth.FirebaseAuthException catch (reAuthErr) {
          throw CloudHostingException(
            'Your hosted policies were erased, but account deletion requires signing in again: '
            '${reAuthErr.message ?? reAuthErr.code}',
          );
        }
      }
      throw CloudHostingException(
        'Your hosted policies were erased, but Firebase account deletion failed: ${e.message ?? e.code}',
      );
    }
  }

  @override
  Future<HostedProject?> fetchPublicProject(String slugId) async {
    final cleanSlug = slugId.trim().toLowerCase();
    if (cleanSlug.isEmpty) return null;
    try {
      final doc = await _firestore.collection('policies').doc(cleanSlug).get();
      if (!doc.exists) return null;
      final data = doc.data();
      if (data == null) return null;
      final payload = (data['payload'] as String? ?? '').trim();
      if (payload.isEmpty) return null;
      final config = _codec.decode(payload);
      return HostedProject.fromJson(
        json: <String, dynamic>{...data, 'slugId': doc.id},
        decodedConfig: config,
      );
    } catch (_) {
      return null;
    }
  }

  Map<String, dynamic> _buildPublisherProfileDoc({
    required String uid,
    required DateTime consentAcceptedAt,
    required int projectCount,
    required DateTime updatedAt,
  }) {
    return <String, dynamic>{
      'uid': uid,
      'legalConsentAccepted': true,
      'legalConsentAcceptedAt': consentAcceptedAt.toUtc().toIso8601String(),
      'legalConsentVersion': PolicyHostingBackend.legalConsentVersion,
      'projectCount': projectCount.clamp(0, HostedProject.maxProjectsPerUser),
      'updatedAt': updatedAt.toUtc().toIso8601String(),
    };
  }

  Future<AuthUser> _hydratePublisherWithConsent(
    fb_auth.User fbUser, {
    AuthProviderType? fallbackProvider,
  }) async {
    var consentAccepted = false;
    DateTime? consentAt;
    try {
      final snap = await _firestore.collection('users').doc(fbUser.uid).get();
      final data = snap.data();
      if (data != null) {
        consentAccepted = (data['legalConsentAccepted'] as bool?) ?? false;
        consentAt = DateTime.tryParse(data['legalConsentAcceptedAt'] as String? ?? '')?.toLocal();
      }
    } catch (_) {}
    return _mapFirebaseUser(
      fbUser,
      fallbackProvider: fallbackProvider,
      legalConsentAccepted: consentAccepted,
      legalConsentAcceptedAt: consentAt,
    );
  }

  AuthUser _mapFirebaseUser(
    fb_auth.User fbUser, {
    AuthProviderType? fallbackProvider,
    required bool legalConsentAccepted,
    DateTime? legalConsentAcceptedAt,
  }) {
    final providerId = fbUser.providerData.isNotEmpty ? fbUser.providerData.first.providerId : '';
    final resolvedProvider = providerId == AuthProviderType.github.providerId
        ? AuthProviderType.github
        : (providerId == AuthProviderType.google.providerId
            ? AuthProviderType.google
            : (fallbackProvider ?? AuthProviderType.google));

    return AuthUser(
      uid: fbUser.uid,
      displayName: (fbUser.displayName?.trim().isNotEmpty == true)
          ? fbUser.displayName!.trim()
          : (fbUser.email?.split('@').first ?? 'Developer'),
      email: (fbUser.email ?? '').trim(),
      provider: resolvedProvider,
      legalConsentAccepted: legalConsentAccepted,
      legalConsentAcceptedAt: legalConsentAcceptedAt,
    );
  }

  fb_auth.AuthProvider _oauthProviderFor(AuthProviderType provider) {
    return switch (provider) {
      AuthProviderType.google => fb_auth.GoogleAuthProvider(),
      AuthProviderType.github => fb_auth.GithubAuthProvider(),
    };
  }

  String _friendlyAuthError(fb_auth.FirebaseAuthException e, AuthProviderType provider) {
    return switch (e.code) {
      'popup-closed-by-user' => '${provider.label} sign-in popup was closed before completing.',
      'popup-blocked' => 'Your browser blocked the ${provider.label} sign-in popup. Please allow popups and try again.',
      'account-exists-with-different-credential' =>
        'An account already exists with the same email using a different sign-in provider.',
      'unauthorized-domain' =>
        'This domain is not yet authorized in Firebase Authentication → Settings → Authorized domains.',
      _ => '${provider.label} sign-in failed: ${e.message ?? e.code}',
    };
  }
}
