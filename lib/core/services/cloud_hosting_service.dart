import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../../models/hosted_project.dart';
import '../../models/policy_config.dart';
import '../config/firebase_bootstrap.dart';
import '../constants/legal_clauses.dart';
import 'firebase_hosting_adapter.dart';
import 'hosting_backend.dart';
import 'local_hosting_adapter.dart';
import 'url_codec_service.dart';
import 'web_export_service.dart';

export 'hosting_backend.dart' show AuthProviderType, AuthUser, CloudHostingException, PolicyHostingBackend;

/// Deep domain module governing Publisher authentication, mandatory Liability Shield
/// consent, the fixed 5-slot quota (`slot_1` .. `slot_5`), immutable Policy Slugs,
/// and structured XSS-safe `documentJson` publication.
class CloudHostingService {
  static const int maxAppNameChars = 120;
  static const int maxDocumentJsonBytes = 65536;
  static const int maxPayloadBytes = 16384;

  final UrlCodecService _codec;
  final PolicyHostingBackend _backend;

  CloudHostingService({
    UrlCodecService codec = const UrlCodecService(),
    WebExportService storage = const WebExportService(),
    PolicyHostingBackend? backend,
  })  : _codec = codec,
        _backend = backend ??
            (FirebaseBootstrap.isReady
                ? FirebaseHostingAdapter(codec: codec)
                : LocalHostingAdapter(codec: codec, storage: storage));

  @visibleForTesting
  static void clearMemoryStoreForTests() {
    LocalHostingAdapter.clearMemoryStoreForTests();
  }

  /// True when connected to live Firebase Auth + Cloud Firestore.
  bool get isLiveCloud => _backend.isLiveCloud;

  AuthUser? loadCurrentUser() => _backend.loadCachedPublisher();

  Future<AuthUser?> restoreCurrentUser() => _backend.restorePublisher();

  Future<AuthUser> signInWithProvider({
    required AuthProviderType provider,
    String? customEmail,
    String? customDisplayName,
  }) {
    return _backend.signInWithProvider(
      provider: provider,
      customEmail: customEmail,
      customDisplayName: customDisplayName,
    );
  }

  Future<AuthUser> recordLegalConsent(AuthUser publisher, {int currentProjectCount = 0}) {
    return _backend.saveLegalConsent(publisher, currentProjectCount: currentProjectCount);
  }

  Future<void> signOut() => _backend.signOut();

  Future<List<HostedProject>> listUserProjects(String uid) => _backend.loadProjects(uid);

  /// Publishes a new Hosted Policy or updates an existing slot in-place.
  ///
  /// Enforces:
  /// 1. Mandatory Liability Shield consent (`publisher.legalConsentAccepted == true`).
  /// 2. App Name length (`1..120` chars) matching `firestore.rules`.
  /// 3. Fixed 5-slot quota (`slot_1` .. `slot_5`) with automatic reuse of freed slots.
  /// 4. Permanent `slugId` immutability on updates so live store links never break.
  /// 5. Firestore Spark payload (<= 16 KB) & structured `documentJson` (<= 64 KB) limits.
  Future<HostedProject> saveOrPublishProject({
    required AuthUser user,
    required PolicyConfig config,
    String? existingSlugId,
  }) async {
    if (!user.legalConsentAccepted) {
      throw const CloudHostingException(
        'Please accept the Mandatory Legal Disclaimer & Hosting Terms before publishing.',
      );
    }

    final trimmedAppName = config.appName.trim();
    if (trimmedAppName.isEmpty || trimmedAppName.length > maxAppNameChars) {
      throw const CloudHostingException(
        'App Name must be between 1 and 120 characters to publish.',
      );
    }

    final current = List<HostedProject>.from(await _backend.loadProjects(user.uid));
    final encoded = _codec.encode(config);
    if (utf8.encode(encoded).length > maxPayloadBytes) {
      throw const CloudHostingException(
        'Your policy configuration exceeds the 16 KB free-tier limit. Shorten custom clauses and try again.',
      );
    }

    final structuredJson = jsonEncode(LegalClauses.buildPublicDocumentJson(config));
    if (utf8.encode(structuredJson).length > maxDocumentJsonBytes) {
      throw const CloudHostingException(
        'Your rendered policy document exceeds the 64 KB free-tier limit. Shorten custom clauses and try again.',
      );
    }

    final now = DateTime.now();
    final existingIndex = existingSlugId != null
        ? current.indexWhere((p) => p.slugId == existingSlugId)
        : -1;

    HostedProject saved;
    late final int totalProjectCount;

    if (existingIndex >= 0) {
      final prev = current[existingIndex];
      saved = prev.copyWith(
        config: config,
        encodedPayload: encoded,
        updatedAt: now,
        legalConsentAccepted: true,
      );
      totalProjectCount = current.length;
    } else {
      if (current.length >= HostedProject.maxProjectsPerUser) {
        throw const CloudHostingException(
          'You have reached the free plan limit of 5 hosted policies. Update or delete an existing project slot to publish a new one.',
        );
      }

      final usedSlots = current.map((e) => e.slotIndex).toSet();
      var nextSlot = 1;
      for (var s = 1; s <= HostedProject.maxProjectsPerUser; s++) {
        if (!usedSlots.contains(s)) {
          nextSlot = s;
          break;
        }
      }

      final suffix = _generateShortId(nextSlot);
      final slugId = HostedProject.buildSlugId(appName: trimmedAppName, shortSuffix: suffix);

      saved = HostedProject(
        slugId: slugId,
        slotIndex: nextSlot,
        ownerUid: user.uid,
        config: config,
        encodedPayload: encoded,
        createdAt: now,
        updatedAt: now,
        legalConsentAccepted: true,
      );
      totalProjectCount = current.length + 1;
    }

    await _backend.writeProject(
      publisher: user,
      project: saved,
      documentJson: structuredJson,
      totalProjectCount: totalProjectCount,
    );
    return saved;
  }

  Future<void> deleteProject({
    required AuthUser user,
    required String slugId,
  }) async {
    final current = await _backend.loadProjects(user.uid);
    final target = current.where((p) => p.slugId == slugId).firstOrNull;
    if (target == null) return;
    await _backend.deleteProject(
      publisher: user,
      project: target,
      remainingProjectCount: (current.length - 1).clamp(0, HostedProject.maxProjectsPerUser),
    );
  }

  Future<void> deleteAccountAndAllPolicies(AuthUser user) async {
    final projects = await _backend.loadProjects(user.uid);
    await _backend.deleteAccountAndAllData(publisher: user, projects: projects);
  }

  Future<HostedProject?> fetchPublicPolicyBySlug(String slugId) {
    return _backend.fetchPublicProject(slugId);
  }

  String _generateShortId(int slotIndex) {
    const chars = 'abcdefghjkmnpqrstuvwxyz23456789';
    final rand = Random();
    final buf = StringBuffer('s$slotIndex');
    for (var i = 0; i < 4; i++) {
      buf.write(chars[rand.nextInt(chars.length)]);
    }
    return buf.toString();
  }
}
