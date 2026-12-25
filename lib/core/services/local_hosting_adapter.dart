import 'dart:convert';

import '../../models/hosted_project.dart';
import 'hosting_backend.dart';
import 'url_codec_service.dart';
import 'web_export_service.dart';

/// Local persistence adapter (browser `localStorage` + VM in-memory fallback)
/// used for automated TDD tests and unconfigured local previews.
class LocalHostingAdapter extends PolicyHostingBackend {
  static const String _authStorageKey = 'privacly_auth_user_v1';
  static const String _projectsStorageKey = 'privacly_hosted_projects_v1';
  static const String _publicIndexStorageKey = 'privacly_public_index_v1';

  static final Map<String, String> _memoryStore = {};

  final UrlCodecService _codec;
  final WebExportService _storage;

  LocalHostingAdapter({
    UrlCodecService codec = const UrlCodecService(),
    WebExportService storage = const WebExportService(),
  })  : _codec = codec,
        _storage = storage;

  static void clearMemoryStoreForTests() {
    _memoryStore.clear();
  }

  @override
  bool get isLiveCloud => false;

  String? _readKey(String key) => _storage.readCustomKey(key) ?? _memoryStore[key];

  void _writeKey(String key, String value) {
    _memoryStore[key] = value;
    _storage.saveCustomKey(key, value);
  }

  void _removeKey(String key) {
    _memoryStore.remove(key);
    _storage.removeCustomKey(key);
  }

  @override
  AuthUser? loadCachedPublisher() {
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

  @override
  Future<AuthUser?> restorePublisher() async => loadCachedPublisher();

  @override
  Future<AuthUser> signInWithProvider({
    required AuthProviderType provider,
    String? customEmail,
    String? customDisplayName,
  }) async {
    final cleanEmail = (customEmail?.trim().isNotEmpty == true)
        ? customEmail!.trim().toLowerCase()
        : (provider == AuthProviderType.github ? 'developer@users.noreply.github.com' : 'developer@gmail.com');
    final cleanName = (customDisplayName?.trim().isNotEmpty == true)
        ? customDisplayName!.trim()
        : cleanEmail.split('@').first;

    final uid = _deterministicUid('${provider.providerId}:$cleanEmail');
    final existing = loadCachedPublisher();
    final user = AuthUser(
      uid: uid,
      displayName: cleanName,
      email: cleanEmail,
      provider: provider,
      legalConsentAccepted: existing?.uid == uid ? existing!.legalConsentAccepted : false,
      legalConsentAcceptedAt: existing?.uid == uid ? existing!.legalConsentAcceptedAt : null,
    );
    _writeKey(_authStorageKey, jsonEncode(user.toJson()));
    return user;
  }

  @override
  Future<AuthUser> saveLegalConsent(
    AuthUser publisher, {
    required int currentProjectCount,
  }) async {
    final updated = publisher.copyWith(
      legalConsentAccepted: true,
      legalConsentAcceptedAt: DateTime.now(),
    );
    _writeKey(_authStorageKey, jsonEncode(updated.toJson()));
    return updated;
  }

  @override
  Future<void> signOut() async {
    _removeKey(_authStorageKey);
  }

  @override
  Future<List<HostedProject>> loadProjects(String uid) async {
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

  @override
  Future<void> writeProject({
    required AuthUser publisher,
    required HostedProject project,
    required String documentJson,
    required int totalProjectCount,
  }) async {
    final current = List<HostedProject>.from(await loadProjects(publisher.uid));
    final idx = current.indexWhere((p) => p.slugId == project.slugId);
    if (idx >= 0) {
      current[idx] = project;
    } else {
      current.add(project);
    }
    current.sort((a, b) => a.slotIndex.compareTo(b.slotIndex));
    _writeKey(
      '${_projectsStorageKey}_${publisher.uid}',
      jsonEncode(current.map((e) => e.toJson()).toList()),
    );

    final publicMap = _loadPublicIndex();
    publicMap[project.slugId] = <String, dynamic>{
      ...project.toJson(),
      'documentJson': documentJson,
    };
    _savePublicIndex(publicMap);
  }

  @override
  Future<void> deleteProject({
    required AuthUser publisher,
    required HostedProject project,
    required int remainingProjectCount,
  }) async {
    final current = List<HostedProject>.from(await loadProjects(publisher.uid))
      ..removeWhere((p) => p.slugId == project.slugId);
    _writeKey(
      '${_projectsStorageKey}_${publisher.uid}',
      jsonEncode(current.map((e) => e.toJson()).toList()),
    );

    final publicMap = _loadPublicIndex()..remove(project.slugId);
    _savePublicIndex(publicMap);
  }

  @override
  Future<void> deleteAccountAndAllData({
    required AuthUser publisher,
    required List<HostedProject> projects,
  }) async {
    final publicMap = _loadPublicIndex();
    for (final p in projects) {
      publicMap.remove(p.slugId);
    }
    _savePublicIndex(publicMap);
    _removeKey('${_projectsStorageKey}_${publisher.uid}');
    _removeKey(_authStorageKey);
  }

  @override
  Future<HostedProject?> fetchPublicProject(String slugId) async {
    final cleanSlug = slugId.trim().toLowerCase();
    if (cleanSlug.isEmpty) return null;
    final entry = _loadPublicIndex()[cleanSlug];
    if (entry is! Map<String, dynamic>) return null;
    final payload = (entry['payload'] as String? ?? '').trim();
    if (payload.isEmpty) return null;
    try {
      final decoded = _codec.decode(payload);
      return HostedProject.fromJson(json: entry, decodedConfig: decoded);
    } catch (_) {
      return null;
    }
  }

  String? readStoredDocumentJson(String slugId) {
    final entry = _loadPublicIndex()[slugId.trim().toLowerCase()];
    if (entry is Map<String, dynamic>) {
      return entry['documentJson'] as String?;
    }
    return null;
  }

  Map<String, dynamic> _loadPublicIndex() {
    final raw = _readKey(_publicIndexStorageKey);
    if (raw == null || raw.trim().isEmpty) return <String, dynamic>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) return Map<String, dynamic>.from(decoded);
    } catch (_) {}
    return <String, dynamic>{};
  }

  void _savePublicIndex(Map<String, dynamic> index) {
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
}
