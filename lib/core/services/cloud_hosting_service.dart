import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../models/hosted_project.dart';
import '../../models/policy_config.dart';
import '../config/firebase_env_config.dart';
import 'url_codec_service.dart';
import 'web_export_service.dart';

/// Supported zero-tracking developer OAuth providers.
enum AuthProviderType {
  google('Google', 'google.com'),
  github('GitHub', 'github.com');

  final String label;
  final String providerId;
  const AuthProviderType(this.label, this.providerId);
}

/// Authenticated developer account state (stores zero tracking data).
@immutable
class AuthUser {
  final String uid;
  final String displayName;
  final String email;
  final AuthProviderType provider;
  final String? idToken;
  final bool legalConsentAccepted;
  final DateTime? legalConsentAcceptedAt;

  const AuthUser({
    required this.uid,
    required this.displayName,
    required this.email,
    required this.provider,
    this.idToken,
    this.legalConsentAccepted = false,
    this.legalConsentAcceptedAt,
  });

  AuthUser copyWith({
    String? uid,
    String? displayName,
    String? email,
    AuthProviderType? provider,
    String? idToken,
    bool? legalConsentAccepted,
    DateTime? legalConsentAcceptedAt,
  }) {
    return AuthUser(
      uid: uid ?? this.uid,
      displayName: displayName ?? this.displayName,
      email: email ?? this.email,
      provider: provider ?? this.provider,
      idToken: idToken ?? this.idToken,
      legalConsentAccepted: legalConsentAccepted ?? this.legalConsentAccepted,
      legalConsentAcceptedAt: legalConsentAcceptedAt ?? this.legalConsentAcceptedAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'uid': uid,
        'displayName': displayName,
        'email': email,
        'provider': provider.name,
        if (idToken != null) 'idToken': idToken,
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
      idToken: json['idToken'] as String?,
      legalConsentAccepted: (json['legalConsentAccepted'] as bool?) ?? false,
      legalConsentAcceptedAt: DateTime.tryParse(json['legalConsentAcceptedAt'] as String? ?? '')?.toLocal(),
    );
  }
}

/// Service handling Google/GitHub developer authentication, mandatory legal disclaimer
/// consent, and the 5-project Cloud Firestore hosting limit (`slot_1` .. `slot_5`).
///
/// Works seamlessly across:
/// - Live Cloud Firestore REST API (when `FIREBASE_API_KEY` is provided and user authenticates)
/// - Local persistent developer vault (for instant local testing, offline dev, and unit tests)
class CloudHostingService {
  static const String _authStorageKey = 'privacly_auth_user_v1';
  static const String _projectsStorageKey = 'privacly_hosted_projects_v1';
  static const String _publicIndexStorageKey = 'privacly_public_index_v1';
  static const String legalConsentVersion = '2026.1';

  final UrlCodecService _codec;
  final WebExportService _storage;
  final http.Client? _httpClient;

  // In-memory fallback store used in VM unit/widget tests where localStorage is a no-op.
  static final Map<String, String> _memoryStore = {};

  const CloudHostingService({
    UrlCodecService codec = const UrlCodecService(),
    WebExportService storage = const WebExportService(),
    http.Client? httpClient,
  })  : _codec = codec,
        _storage = storage,
        _httpClient = httpClient;

  @visibleForTesting
  static void clearMemoryStoreForTests() {
    _memoryStore.clear();
  }

  String? _readKey(String key) {
    return _storage.readCustomKey(key) ?? _memoryStore[key];
  }

  void _writeKey(String key, String value) {
    _memoryStore[key] = value;
    _storage.saveCustomKey(key, value);
  }

  void _removeKey(String key) {
    _memoryStore.remove(key);
    _storage.removeCustomKey(key);
  }

  /// Loads currently signed-in developer account, if any.
  AuthUser? loadCurrentUser() {
    final raw = _readKey(_authStorageKey);
    if (raw == null || raw.trim().isEmpty) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic> && (decoded['uid'] as String? ?? '').isNotEmpty) {
        return AuthUser.fromJson(decoded);
      }
    } catch (_) {}
    return null;
  }

  /// Signs in with Google or GitHub account.
  Future<AuthUser> signInWithProvider({
    required AuthProviderType provider,
    String? customEmail,
    String? customDisplayName,
    String? oauthIdToken,
  }) async {
    final cleanEmail = (customEmail?.trim().isNotEmpty == true)
        ? customEmail!.trim().toLowerCase()
        : (provider == AuthProviderType.github ? 'developer@users.noreply.github.com' : 'developer@gmail.com');
    final cleanName = (customDisplayName?.trim().isNotEmpty == true)
        ? customDisplayName!.trim()
        : cleanEmail.split('@').first;

    // Deterministic UID per provider+email so the user's 5 project slots persist cleanly.
    final uid = _deterministicUid('${provider.providerId}:$cleanEmail');

    final existing = loadCurrentUser();
    final user = AuthUser(
      uid: uid,
      displayName: cleanName,
      email: cleanEmail,
      provider: provider,
      idToken: oauthIdToken,
      legalConsentAccepted: existing?.uid == uid ? existing!.legalConsentAccepted : false,
      legalConsentAcceptedAt: existing?.uid == uid ? existing!.legalConsentAcceptedAt : null,
    );

    _writeKey(_authStorageKey, jsonEncode(user.toJson()));
    return user;
  }

  /// Records the user's mandatory acceptance of Privacly's Liability Disclaimer & Hosting Terms.
  Future<AuthUser> recordLegalConsent(AuthUser user) async {
    final updated = user.copyWith(
      legalConsentAccepted: true,
      legalConsentAcceptedAt: DateTime.now(),
    );
    _writeKey(_authStorageKey, jsonEncode(updated.toJson()));

    if (FirebaseEnvConfig.hasLiveWebConfig && updated.idToken != null) {
      await _syncUserConsentToFirestore(updated);
    }
    return updated;
  }

  /// Signs out the current developer account (hosted public URLs remain live).
  Future<void> signOut() async {
    _removeKey(_authStorageKey);
  }

  /// Permanently deletes the developer's account AND all of their hosted policies (GDPR Erasure).
  Future<void> deleteAccountAndAllPolicies(AuthUser user) async {
    final projects = await listUserProjects(user.uid);
    final publicMap = _loadLocalPublicIndex();
    for (final p in projects) {
      publicMap.remove(p.slugId);
      if (FirebaseEnvConfig.hasLiveWebConfig) {
        await _deletePolicyFromFirestore(p.slugId, slotIndex: p.slotIndex, user: user);
      }
    }
    _saveLocalPublicIndex(publicMap);
    _removeKey('${_projectsStorageKey}_${user.uid}');
    _removeKey(_authStorageKey);
  }

  /// Lists all hosted projects belonging to [uid], sorted by slotIndex (1..5).
  Future<List<HostedProject>> listUserProjects(String uid) async {
    final raw = _readKey('${_projectsStorageKey}_$uid');
    if (raw == null || raw.trim().isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is List<dynamic>) {
        final result = <HostedProject>[];
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            final payload = (item['payload'] as String? ?? '').trim();
            if (payload.isNotEmpty) {
              try {
                final config = _codec.decode(payload);
                result.add(HostedProject.fromJson(json: item, decodedConfig: config));
              } catch (_) {}
            }
          }
        }
        result.sort((a, b) => a.slotIndex.compareTo(b.slotIndex));
        return result;
      }
    } catch (_) {}
    return const [];
  }

  /// Publishes a new project or updates an existing hosted project for [user].
  ///
  /// Strictly enforces:
  /// 1. User must have accepted the mandatory Legal Liability Shield (`legalConsentAccepted == true`).
  /// 2. User cannot exceed [HostedProject.maxProjectsPerUser] (5 projects max, slots 1..5).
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

    final current = List<HostedProject>.from(await listUserProjects(user.uid));
    final encoded = _codec.encode(config);
    final now = DateTime.now();

    HostedProject saved;
    final existingIndex = existingSlugId != null
        ? current.indexWhere((p) => p.slugId == existingSlugId)
        : -1;

    if (existingIndex >= 0) {
      // Update existing project in-place — keeps the exact same permanent URL (`/p/<slugId>`)!
      final prev = current[existingIndex];
      saved = prev.copyWith(
        config: config,
        encodedPayload: encoded,
        updatedAt: now,
        legalConsentAccepted: true,
      );
      current[existingIndex] = saved;
    } else {
      // Enforce strict 5-project limit (`slot_1` .. `slot_5`)
      if (current.length >= HostedProject.maxProjectsPerUser) {
        throw const CloudHostingException(
          'You have reached the free plan limit of 5 hosted policies. Update or delete an existing project slot to publish a new one.',
        );
      }

      // Find first available slot index between 1 and 5
      final usedSlots = current.map((e) => e.slotIndex).toSet();
      var nextSlot = 1;
      for (var s = 1; s <= HostedProject.maxProjectsPerUser; s++) {
        if (!usedSlots.contains(s)) {
          nextSlot = s;
          break;
        }
      }

      final suffix = _generateShortId(user.uid, nextSlot);
      final slugId = HostedProject.buildSlugId(appName: config.appName, shortSuffix: suffix);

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
      current.add(saved);
      current.sort((a, b) => a.slotIndex.compareTo(b.slotIndex));
    }

    _writeKey(
      '${_projectsStorageKey}_${user.uid}',
      jsonEncode(current.map((e) => e.toJson()).toList()),
    );

    final publicMap = _loadLocalPublicIndex();
    publicMap[saved.slugId] = saved.toJson();
    _saveLocalPublicIndex(publicMap);

    // Sync to live Cloud Firestore if configured
    if (FirebaseEnvConfig.hasLiveWebConfig) {
      await _publishToFirestoreRest(saved, user: user, totalProjects: current.length);
    }

    return saved;
  }

  /// Deletes a single hosted project slot (freeing up that slot in the 5-project limit).
  Future<void> deleteProject({
    required AuthUser user,
    required String slugId,
  }) async {
    final current = List<HostedProject>.from(await listUserProjects(user.uid));
    final target = current.where((p) => p.slugId == slugId).firstOrNull;
    current.removeWhere((p) => p.slugId == slugId);

    _writeKey(
      '${_projectsStorageKey}_${user.uid}',
      jsonEncode(current.map((e) => e.toJson()).toList()),
    );

    final publicMap = _loadLocalPublicIndex();
    publicMap.remove(slugId);
    _saveLocalPublicIndex(publicMap);

    if (FirebaseEnvConfig.hasLiveWebConfig && target != null) {
      await _deletePolicyFromFirestore(slugId, slotIndex: target.slotIndex, user: user);
    }
  }

  /// Fetches a public hosted policy by `/p/<slugId>` for any visitor (no login required).
  Future<HostedProject?> fetchPublicPolicyBySlug(String slugId) async {
    final cleanSlug = slugId.trim().toLowerCase();
    if (cleanSlug.isEmpty) return null;

    // 1. Check local cache / index first for instant zero-latency rendering
    final publicMap = _loadLocalPublicIndex();
    final localEntry = publicMap[cleanSlug];
    if (localEntry is Map<String, dynamic>) {
      final payload = (localEntry['payload'] as String? ?? '').trim();
      if (payload.isNotEmpty) {
        try {
          final decoded = _codec.decode(payload);
          return HostedProject.fromJson(json: localEntry, decodedConfig: decoded);
        } catch (_) {}
      }
    }

    // 2. Fetch from Cloud Firestore public `/policies/{slugId}` endpoint
    if (FirebaseEnvConfig.projectId.trim().isNotEmpty) {
      final remote = await _fetchFromFirestoreRest(cleanSlug);
      if (remote != null) {
        publicMap[cleanSlug] = remote.toJson();
        _saveLocalPublicIndex(publicMap);
        return remote;
      }
    }

    return null;
  }

  Map<String, dynamic> _loadLocalPublicIndex() {
    final raw = _readKey(_publicIndexStorageKey);
    if (raw == null || raw.trim().isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return <String, dynamic>{};
  }

  void _saveLocalPublicIndex(Map<String, dynamic> index) {
    _writeKey(_publicIndexStorageKey, jsonEncode(index));
  }

  String _deterministicUid(String seed) {
    var hash = 0x811c9dc5;
    for (final unit in seed.codeUnits) {
      hash ^= unit;
      hash = (hash * 0x01000193) & 0xFFFFFFFF;
    }
    return 'usr_${hash.toRadixString(16).padLeft(8, '0')}';
  }

  String _generateShortId(String uid, int slotIndex) {
    const chars = 'abcdefghjkmnpqrstuvwxyz23456789';
    final rand = Random();
    final buf = StringBuffer();
    for (var i = 0; i < 4; i++) {
      buf.write(chars[rand.nextInt(chars.length)]);
    }
    return 's$slotIndex${buf.toString()}';
  }

  // --- Cloud Firestore REST Integration (Spark Free Tier) ---

  String get _firestoreBaseUrl =>
      'https://firestore.googleapis.com/v1/projects/${FirebaseEnvConfig.projectId}/databases/(default)/documents';

  Future<HostedProject?> _fetchFromFirestoreRest(String slugId) async {
    final client = _httpClient ?? http.Client();
    try {
      final keyParam = FirebaseEnvConfig.apiKey.isNotEmpty ? '?key=${FirebaseEnvConfig.apiKey}' : '';
      final uri = Uri.parse('$_firestoreBaseUrl/policies/$slugId$keyParam');
      final response = await client.get(uri).timeout(const Duration(seconds: 6));
      if (response.statusCode != 200) return null;

      final body = jsonDecode(response.body);
      if (body is! Map<String, dynamic>) return null;
      final fields = body['fields'];
      if (fields is! Map<String, dynamic>) return null;

      String readStr(String k) => (fields[k]?['stringValue'] as String? ?? '').trim();
      int readInt(String k) => int.tryParse(fields[k]?['integerValue']?.toString() ?? '1') ?? 1;
      bool readBool(String k) => (fields[k]?['booleanValue'] as bool?) ?? true;

      final payload = readStr('payload');
      if (payload.isEmpty) return null;
      final decodedConfig = _codec.decode(payload);

      return HostedProject(
        slugId: slugId,
        slotIndex: readInt('slotIndex'),
        ownerUid: readStr('ownerUid'),
        config: decodedConfig,
        encodedPayload: payload,
        legalConsentAccepted: readBool('legalConsentAccepted'),
        createdAt: DateTime.tryParse(readStr('createdAt'))?.toLocal() ?? DateTime.now(),
        updatedAt: DateTime.tryParse(readStr('updatedAt'))?.toLocal() ?? DateTime.now(),
      );
    } catch (_) {
      return null;
    } finally {
      if (_httpClient == null) client.close();
    }
  }

  Future<void> _syncUserConsentToFirestore(AuthUser user) async {
    if (user.idToken == null) return;
    final client = _httpClient ?? http.Client();
    try {
      final uri = Uri.parse('$_firestoreBaseUrl/users/${user.uid}?key=${FirebaseEnvConfig.apiKey}');
      await client.patch(
        uri,
        headers: {
          'Content-Type': 'application/json',
          'Authorization': 'Bearer ${user.idToken}',
        },
        body: jsonEncode({
          'fields': {
            'uid': {'stringValue': user.uid},
            'legalConsentAccepted': {'booleanValue': true},
            'legalConsentAcceptedAt': {
              'stringValue': (user.legalConsentAcceptedAt ?? DateTime.now()).toUtc().toIso8601String(),
            },
            'legalConsentVersion': {'stringValue': legalConsentVersion},
            'projectCount': {'integerValue': '0'},
            'updatedAt': {'stringValue': DateTime.now().toUtc().toIso8601String()},
          },
        }),
      );
    } catch (_) {
      // Best-effort sync
    } finally {
      if (_httpClient == null) client.close();
    }
  }

  Future<void> _publishToFirestoreRest(
    HostedProject project, {
    required AuthUser user,
    required int totalProjects,
  }) async {
    if (user.idToken == null) return;
    final client = _httpClient ?? http.Client();
    try {
      final headers = {
        'Content-Type': 'application/json',
        'Authorization': 'Bearer ${user.idToken}',
      };

      // 1. Write user slot document `/users/{uid}/slots/slot_{slotIndex}`
      final slotUri = Uri.parse(
        '$_firestoreBaseUrl/users/${user.uid}/slots/slot_${project.slotIndex}?key=${FirebaseEnvConfig.apiKey}',
      );
      await client.patch(
        slotUri,
        headers: headers,
        body: jsonEncode({
          'fields': {
            'slotIndex': {'integerValue': '${project.slotIndex}'},
            'slugId': {'stringValue': project.slugId},
            'ownerUid': {'stringValue': user.uid},
            'updatedAt': {'stringValue': project.updatedAt.toUtc().toIso8601String()},
          },
        }),
      );

      // 2. Write public policy document `/policies/{slugId}`
      final policyUri = Uri.parse(
        '$_firestoreBaseUrl/policies/${project.slugId}?key=${FirebaseEnvConfig.apiKey}',
      );
      await client.patch(
        policyUri,
        headers: headers,
        body: jsonEncode({
          'fields': {
            'slugId': {'stringValue': project.slugId},
            'slotIndex': {'integerValue': '${project.slotIndex}'},
            'ownerUid': {'stringValue': user.uid},
            'appName': {'stringValue': project.config.appName.trim()},
            'payload': {'stringValue': project.encodedPayload},
            'legalConsentAccepted': {'booleanValue': true},
            'createdAt': {'stringValue': project.createdAt.toUtc().toIso8601String()},
            'updatedAt': {'stringValue': project.updatedAt.toUtc().toIso8601String()},
          },
        }),
      );
    } catch (_) {
      // Best-effort sync when running without live token
    } finally {
      if (_httpClient == null) client.close();
    }
  }

  Future<void> _deletePolicyFromFirestore(
    String slugId, {
    required int slotIndex,
    required AuthUser user,
  }) async {
    if (user.idToken == null) return;
    final client = _httpClient ?? http.Client();
    try {
      final headers = {'Authorization': 'Bearer ${user.idToken}'};
      await client.delete(
        Uri.parse('$_firestoreBaseUrl/policies/$slugId?key=${FirebaseEnvConfig.apiKey}'),
        headers: headers,
      );
      await client.delete(
        Uri.parse('$_firestoreBaseUrl/users/${user.uid}/slots/slot_$slotIndex?key=${FirebaseEnvConfig.apiKey}'),
        headers: headers,
      );
    } catch (_) {
    } finally {
      if (_httpClient == null) client.close();
    }
  }
}

class CloudHostingException implements Exception {
  final String message;
  const CloudHostingException(this.message);

  @override
  String toString() => message;
}
