import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/constants/legal_clauses.dart';
import '../core/services/url_codec_service.dart';
import '../core/services/web_export_service.dart';
import '../models/policy_config.dart';
import '../models/policy_template_style.dart';
import '../models/sdk_item.dart';
import '../models/studio_types.dart';

/// Pure-Dart MVVM ViewModel owning Policy Configuration authoring, validation,
/// Presets, SDK filtering/custom SDKs, and debounced local draft persistence.
///
/// Performs zero Legal Document, Markdown, HTML, or Stateless Link generation
/// during keystrokes (ADR-0005).
class PolicyEditorViewModel extends ChangeNotifier {
  static const Duration defaultDraftSaveDebounce = Duration(milliseconds: 400);

  final UrlCodecService _codec;
  final WebExportService _exportService;
  final Duration _draftSaveDebounce;

  late PolicyConfig _config;
  String _sdkSearchQuery = '';
  String _cachedSearchQuery = '';
  List<SdkItem> _cachedFilteredSdks = LegalClauses.builtInSdks;
  int _formRevision = 0;
  bool _lastMutationWasTextInput = false;
  String? _initialBannerMessage;
  Timer? _draftSaveTimer;
  bool _disposed = false;

  PolicyEditorViewModel({
    UrlCodecService codec = const UrlCodecService(),
    WebExportService exportService = const WebExportService(),
    String? initialAppName,
    String? initialEncodedPayload,
    Duration draftSaveDebounce = defaultDraftSaveDebounce,
  })  : _codec = codec,
        _exportService = exportService,
        _draftSaveDebounce = draftSaveDebounce {
    _config = _resolveInitialConfig(
      initialAppName: initialAppName,
      initialEncodedPayload: initialEncodedPayload,
    );
    _exportService.setDocumentTitle('Privacly — App Privacy Policy & Terms Studio');
  }

  PolicyConfig _resolveInitialConfig({
    String? initialAppName,
    String? initialEncodedPayload,
  }) {
    PolicyConfig? resolved;

    if (initialEncodedPayload != null && initialEncodedPayload.trim().isNotEmpty) {
      try {
        resolved = _codec.decode(initialEncodedPayload);
        _initialBannerMessage = 'Loaded policy configuration.';
      } on UrlCodecException {
        _initialBannerMessage = 'Could not decode link; started a fresh draft.';
      }
    }

    if (resolved == null) {
      final raw = _exportService.loadDraft();
      if (raw != null && raw.trim().isNotEmpty) {
        try {
          final map = jsonDecode(raw);
          if (map is Map<String, dynamic>) {
            resolved = PolicyConfig.fromCompactJson(map);
          }
        } catch (_) {}
      }
    }

    resolved ??= PolicyConfig.initial();

    if (initialAppName != null && initialAppName.trim().isNotEmpty) {
      resolved = resolved.copyWith(appName: initialAppName.trim());
    }

    return resolved;
  }

  PolicyConfig get config => _config;
  PolicyTemplateStyle get templateStyle => _config.templateStyle;
  String get sdkSearchQuery => _sdkSearchQuery;
  int get formRevision => _formRevision;
  bool get lastMutationWasTextInput => _lastMutationWasTextInput;

  String? consumeInitialBannerMessage() {
    final msg = _initialBannerMessage;
    _initialBannerMessage = null;
    return msg;
  }

  List<SdkItem> get filteredBuiltInSdks {
    if (_cachedSearchQuery == _sdkSearchQuery) {
      return _cachedFilteredSdks;
    }
    _cachedSearchQuery = _sdkSearchQuery;
    final q = _sdkSearchQuery.trim().toLowerCase();
    if (q.isEmpty) {
      _cachedFilteredSdks = LegalClauses.builtInSdks;
    } else {
      _cachedFilteredSdks = LegalClauses.builtInSdks
          .where(
            (sdk) =>
                sdk.name.toLowerCase().contains(q) ||
                sdk.category.label.toLowerCase().contains(q),
          )
          .toList(growable: false);
    }
    return _cachedFilteredSdks;
  }

  // Validation
  static final RegExp _emailRegex = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  String? get appNameError => _config.appName.trim().isEmpty ? 'App name is required' : null;
  String? get devNameError => _config.devName.trim().isEmpty ? 'Developer or studio name is required' : null;

  String? get emailError {
    final value = _config.email.trim();
    if (value.isEmpty) return 'Contact email is required by App Store & Google Play';
    if (!_emailRegex.hasMatch(value)) return 'Enter a valid email address';
    return null;
  }

  String? get supportUrlError {
    final value = _config.supportUrl.trim();
    if (value.isEmpty) return null;
    final uri = Uri.tryParse(value);
    if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https')) || uri.host.isEmpty) {
      return 'Must start with https:// or http://';
    }
    return null;
  }

  bool get isValid =>
      appNameError == null &&
      devNameError == null &&
      emailError == null &&
      supportUrlError == null &&
      _config.platforms.isNotEmpty;

  String get suggestedHtmlFilename {
    final slug = _config.appName
        .trim()
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9]+'), '-')
        .replaceAll(RegExp(r'^-+|-+$'), '');
    final base = slug.isEmpty ? 'app' : slug;
    final suffix = switch (_config.docType) {
      PolicyDocType.privacyPolicy => 'privacy-policy',
      PolicyDocType.termsAndConditions => 'terms-and-conditions',
      PolicyDocType.both => 'legal-policies',
    };
    return '$base-$suffix.html';
  }

  // Text-input mutations (debounced preview + debounced draft save)
  void setAppName(String value) => _updateConfig(_config.copyWith(appName: value), isTextInput: true);
  void setDevName(String value) => _updateConfig(_config.copyWith(devName: value), isTextInput: true);
  void setEmail(String value) => _updateConfig(_config.copyWith(email: value), isTextInput: true);
  void setSupportUrl(String value) => _updateConfig(_config.copyWith(supportUrl: value), isTextInput: true);
  void setEffectiveDate(String value) => _updateConfig(_config.copyWith(effectiveDate: value), isTextInput: true);
  void setCustomClause(String value) => _updateConfig(_config.copyWith(customClause: value), isTextInput: true);

  void setTemplateLogoUrl(String url) {
    _updateConfig(
      _config.copyWith(templateStyle: _config.templateStyle.copyWith(logoUrl: url)),
      isTextInput: true,
    );
  }

  void setTemplateHeaderTagline(String tagline) {
    _updateConfig(
      _config.copyWith(templateStyle: _config.templateStyle.copyWith(headerTagline: tagline)),
      isTextInput: true,
    );
  }

  void setTemplateFooterNote(String note) {
    _updateConfig(
      _config.copyWith(templateStyle: _config.templateStyle.copyWith(footerNote: note)),
      isTextInput: true,
    );
  }

  // Discrete control mutations (immediate preview refresh + debounced draft save)
  void setDocType(PolicyDocType value) => _updateConfig(_config.copyWith(docType: value));
  void setMonetization(MonetizationModel value) => _updateConfig(_config.copyWith(monetization: value));

  void setTemplateThemeMode(PolicyThemeMode mode) {
    _updateConfig(_config.copyWith(templateStyle: _config.templateStyle.copyWith(themeMode: mode)));
  }

  void setTemplateFontFamily(PolicyFontFamily family) {
    _updateConfig(_config.copyWith(templateStyle: _config.templateStyle.copyWith(fontFamily: family)));
  }

  void setTemplateLayoutStyle(PolicyLayoutStyle layout) {
    _updateConfig(_config.copyWith(templateStyle: _config.templateStyle.copyWith(layoutStyle: layout)));
  }

  void setTemplateAccentHex(String hex) {
    _updateConfig(_config.copyWith(templateStyle: _config.templateStyle.copyWith(accentHex: hex)));
  }

  void setTemplateShowToc(bool show) {
    _updateConfig(_config.copyWith(templateStyle: _config.templateStyle.copyWith(showTableOfContents: show)));
  }

  void togglePlatform(AppPlatform platform) {
    final next = Set<AppPlatform>.from(_config.platforms);
    if (next.contains(platform)) {
      if (next.length == 1) return;
      next.remove(platform);
    } else {
      next.add(platform);
    }
    _updateConfig(_config.copyWith(platforms: next));
  }

  void toggleSdk(String sdkId) {
    final next = Set<String>.from(_config.selectedSdkIds);
    if (next.contains(sdkId)) {
      next.remove(sdkId);
    } else {
      next.add(sdkId);
    }
    _updateConfig(_config.copyWith(selectedSdkIds: next));
  }

  void togglePermission(String permissionId) {
    final next = Set<String>.from(_config.permissions);
    if (next.contains(permissionId)) {
      next.remove(permissionId);
    } else {
      next.add(permissionId);
    }
    _updateConfig(_config.copyWith(permissions: next));
  }

  ActionResult addCustomSdk({
    required String name,
    required SdkCategory category,
    required String privacyUrl,
    required String legalSnippet,
  }) {
    final cleanName = name.trim();
    final cleanUrl = privacyUrl.trim();
    if (cleanName.isEmpty) {
      return const ActionResult(success: false, message: 'SDK name is required.');
    }
    if (cleanUrl.isNotEmpty) {
      final uri = Uri.tryParse(cleanUrl);
      if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https')) || uri.host.isEmpty) {
        return const ActionResult(
          success: false,
          message: 'Privacy URL must start with https:// or http://.',
        );
      }
    }
    final next = List<SdkItem>.from(_config.customSdks)
      ..add(
        SdkItem(
          id: 'custom_${DateTime.now().microsecondsSinceEpoch}',
          name: cleanName,
          category: category,
          officialPrivacyUrl: cleanUrl,
          legalSnippet: legalSnippet.trim().isEmpty
              ? 'Processes operational data strictly necessary to provide $cleanName functionality.'
              : legalSnippet.trim(),
          isCustom: true,
        ),
      );
    _updateConfig(_config.copyWith(customSdks: next));
    return ActionResult(success: true, message: 'Added $cleanName to your policy.');
  }

  void removeCustomSdk(String id) {
    final next = _config.customSdks.where((s) => s.id != id).toList(growable: false);
    _updateConfig(_config.copyWith(customSdks: next));
  }

  void setGdpr(bool value) => _updateConfig(_config.copyWith(gdpr: value));
  void setCcpa(bool value) => _updateConfig(_config.copyWith(ccpa: value));
  void setCoppa(bool value) => _updateConfig(_config.copyWith(coppa: value));
  void setAccountDeletion(bool value) => _updateConfig(_config.copyWith(accountDeletion: value));

  void setSdkSearchQuery(String query) {
    if (_sdkSearchQuery == query) return;
    _sdkSearchQuery = query;
    notifyListeners();
  }

  void applyPreset(PolicyPreset preset) {
    final keepApp = _config.appName.trim().isNotEmpty && _config.appName != 'My Indie App' ? _config.appName : null;
    final keepDev = _config.devName.trim().isNotEmpty && _config.devName != 'Indie Studio' ? _config.devName : null;
    final keepEmail =
        _config.email.trim().isNotEmpty && _config.email != 'support@example.com' ? _config.email : null;

    final next = switch (preset) {
      PolicyPreset.zeroData => PolicyConfig.zeroDataUtility(appName: keepApp, devName: keepDev, email: keepEmail),
      PolicyPreset.firebaseAdMob => PolicyConfig.firebaseAdMob(appName: keepApp, devName: keepDev, email: keepEmail),
      PolicyPreset.saasSubscription =>
        PolicyConfig.saasSubscription(appName: keepApp, devName: keepDev, email: keepEmail),
    };
    _formRevision++;
    _updateConfig(next.copyWith(templateStyle: _config.templateStyle), flushDraftNow: true);
  }

  /// Replaces the entire Policy Configuration (used when selecting a Hosted Policy slot).
  void loadConfig(PolicyConfig next) {
    _formRevision++;
    _lastMutationWasTextInput = false;
    final changed = next != _config;
    _config = next;
    _flushDraftNow();
    if (changed) {
      notifyListeners();
    } else {
      // Ensure form controllers still resync on explicit reload.
      notifyListeners();
    }
  }

  /// Seeds a fresh project draft while preserving developer profile and Template Style.
  void startNewDraftKeepingProfile() {
    loadConfig(
      PolicyConfig.initial().copyWith(
        devName: _config.devName,
        email: _config.email,
        supportUrl: _config.supportUrl,
        templateStyle: _config.templateStyle,
      ),
    );
  }

  /// Resets the Studio draft back to defaults and clears saved browser draft.
  void resetDraft() {
    _draftSaveTimer?.cancel();
    _exportService.clearDraft();
    _sdkSearchQuery = '';
    _formRevision++;
    _lastMutationWasTextInput = false;
    _config = PolicyConfig.initial();
    notifyListeners();
  }

  void _updateConfig(
    PolicyConfig next, {
    bool isTextInput = false,
    bool flushDraftNow = false,
  }) {
    if (next == _config) return;
    _config = next;
    _lastMutationWasTextInput = isTextInput;
    if (flushDraftNow) {
      _flushDraftNow();
    } else {
      _scheduleDraftSave();
    }
    notifyListeners();
  }

  void _scheduleDraftSave() {
    _draftSaveTimer?.cancel();
    if (_draftSaveDebounce <= Duration.zero) {
      _flushDraftNow();
      return;
    }
    _draftSaveTimer = Timer(_draftSaveDebounce, _flushDraftNow);
  }

  void _flushDraftNow() {
    _draftSaveTimer?.cancel();
    if (_disposed) return;
    _exportService.saveDraft(jsonEncode(_config.toCompactJson()));
  }

  @override
  void dispose() {
    _disposed = true;
    _draftSaveTimer?.cancel();
    super.dispose();
  }
}
