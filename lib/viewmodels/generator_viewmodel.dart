import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/constants/legal_clauses.dart';
import '../core/services/url_codec_service.dart';
import '../core/services/web_export_service.dart';
import '../models/policy_config.dart';
import '../models/sdk_item.dart';

enum PreviewFormat {
  rendered('Rendered'),
  markdown('Markdown'),
  html('HTML');

  final String label;
  const PreviewFormat(this.label);
}

enum ActiveDocTab {
  privacy('Privacy Policy'),
  terms('Terms & Conditions');

  final String label;
  const ActiveDocTab(this.label);
}

enum PolicyPreset {
  zeroData('Zero-Data Utility'),
  firebaseAdMob('Firebase + AdMob'),
  saasSubscription('SaaS / Subscription');

  final String label;
  const PolicyPreset(this.label);
}

class ExportActionResult {
  final bool success;
  final String message;

  const ExportActionResult({required this.success, required this.message});
}

/// MVVM ViewModel for the Privacly Generator Studio (`/`).
///
/// Owns [PolicyConfig], validation, cached live document generation,
/// zero-backend URL encoding, localStorage draft persistence, and exports.
class GeneratorViewModel extends ChangeNotifier {
  final UrlCodecService _codec;
  final WebExportService _exportService;

  late PolicyConfig _config;
  PreviewFormat _previewFormat = PreviewFormat.rendered;
  ActiveDocTab _previewDocTab = ActiveDocTab.privacy;
  String _sdkSearchQuery = '';
  int _mobilePaneIndex = 0;
  int _formRevision = 0;
  String? _initialBannerMessage;

  // Cached derived artifacts recomputed only when _config changes.
  late LegalDocument _privacyDoc;
  late LegalDocument _termsDoc;
  late String _markdownOutput;
  late String _htmlOutput;
  late String _encodedPayload;
  late String _hostedUrl;

  GeneratorViewModel({
    UrlCodecService codec = const UrlCodecService(),
    WebExportService exportService = const WebExportService(),
    String? initialAppName,
    String? initialEncodedPayload,
  })  : _codec = codec,
        _exportService = exportService {
    _config = _resolveInitialConfig(
      initialAppName: initialAppName,
      initialEncodedPayload: initialEncodedPayload,
    );
    _recomputeArtifacts();
    _syncPreviewTab();
    _exportService.setDocumentTitle('Privacly — Instant App Privacy Policy & Terms Generator');
  }

  PolicyConfig _resolveInitialConfig({
    String? initialAppName,
    String? initialEncodedPayload,
  }) {
    PolicyConfig? resolved;

    // 1. Incoming ?d=... (from "Duplicate in Privacly").
    if (initialEncodedPayload != null && initialEncodedPayload.trim().isNotEmpty) {
      try {
        resolved = _codec.decode(initialEncodedPayload);
        _initialBannerMessage = 'Loaded policy copy from shared link.';
      } on UrlCodecException {
        _initialBannerMessage = 'Could not decode shared link; started a fresh draft.';
      }
    }

    // 2. Auto-saved draft in localStorage.
    if (resolved == null) {
      final raw = _exportService.loadDraft();
      if (raw != null && raw.trim().isNotEmpty) {
        try {
          final map = jsonDecode(raw);
          if (map is Map<String, dynamic>) {
            resolved = PolicyConfig.fromCompactJson(map);
          }
        } catch (_) {
          // Ignore stale/invalid localStorage data.
        }
      }
    }

    // 3. Default initial config.
    resolved ??= PolicyConfig.initial();

    // 4. Incoming ?appName=... overrides appName cleanly.
    if (initialAppName != null && initialAppName.trim().isNotEmpty) {
      resolved = resolved.copyWith(appName: initialAppName.trim());
    }

    return resolved;
  }

  // Getters
  PolicyConfig get config => _config;
  PreviewFormat get previewFormat => _previewFormat;
  ActiveDocTab get previewDocTab => _previewDocTab;
  String get sdkSearchQuery => _sdkSearchQuery;
  int get mobilePaneIndex => _mobilePaneIndex;
  int get formRevision => _formRevision;
  String? consumeInitialBannerMessage() {
    final msg = _initialBannerMessage;
    _initialBannerMessage = null;
    return msg;
  }

  LegalDocument get privacyDoc => _privacyDoc;
  LegalDocument get termsDoc => _termsDoc;
  LegalDocument get activeRenderedDoc =>
      _previewDocTab == ActiveDocTab.terms ? _termsDoc : _privacyDoc;

  String get markdownOutput => _markdownOutput;
  String get htmlOutput => _htmlOutput;
  String get encodedPayload => _encodedPayload;
  String get hostedUrl => _hostedUrl;
  int get hostedUrlLength => _hostedUrl.length;
  bool get isUrlCompact => hostedUrlLength <= UrlCodecService.recommendedMaxUrlLength;

  bool get showDocTabToggle => _config.docType == PolicyDocType.both;

  List<SdkItem> get filteredBuiltInSdks {
    final q = _sdkSearchQuery.trim().toLowerCase();
    if (q.isEmpty) return LegalClauses.builtInSdks;
    return LegalClauses.builtInSdks
        .where(
          (sdk) =>
              sdk.name.toLowerCase().contains(q) ||
              sdk.category.label.toLowerCase().contains(q),
        )
        .toList(growable: false);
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

  // Mutations
  void setAppName(String value) => _updateConfig(_config.copyWith(appName: value));
  void setDevName(String value) => _updateConfig(_config.copyWith(devName: value));
  void setEmail(String value) => _updateConfig(_config.copyWith(email: value));
  void setSupportUrl(String value) => _updateConfig(_config.copyWith(supportUrl: value));
  void setEffectiveDate(String value) => _updateConfig(_config.copyWith(effectiveDate: value));
  void setCustomClause(String value) => _updateConfig(_config.copyWith(customClause: value));

  void setDocType(PolicyDocType value) {
    _updateConfig(_config.copyWith(docType: value));
  }

  void setMonetization(MonetizationModel value) {
    _updateConfig(_config.copyWith(monetization: value));
  }

  void togglePlatform(AppPlatform platform) {
    final next = Set<AppPlatform>.from(_config.platforms);
    if (next.contains(platform)) {
      if (next.length == 1) return; // Always keep at least one platform selected.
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

  ExportActionResult addCustomSdk({
    required String name,
    required SdkCategory category,
    required String privacyUrl,
    required String legalSnippet,
  }) {
    final cleanName = name.trim();
    final cleanUrl = privacyUrl.trim();
    if (cleanName.isEmpty) {
      return const ExportActionResult(success: false, message: 'SDK name is required.');
    }
    if (cleanUrl.isNotEmpty) {
      final uri = Uri.tryParse(cleanUrl);
      if (uri == null || (!uri.isScheme('http') && !uri.isScheme('https')) || uri.host.isEmpty) {
        return const ExportActionResult(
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
    return ExportActionResult(success: true, message: 'Added $cleanName to your policy.');
  }

  void removeCustomSdk(String id) {
    final next = _config.customSdks.where((s) => s.id != id).toList(growable: false);
    _updateConfig(_config.copyWith(customSdks: next));
  }

  void setGdpr(bool value) => _updateConfig(_config.copyWith(gdpr: value));
  void setCcpa(bool value) => _updateConfig(_config.copyWith(ccpa: value));
  void setCoppa(bool value) => _updateConfig(_config.copyWith(coppa: value));
  void setAccountDeletion(bool value) => _updateConfig(_config.copyWith(accountDeletion: value));

  void setPreviewFormat(PreviewFormat format) {
    if (_previewFormat == format) return;
    _previewFormat = format;
    notifyListeners();
  }

  void setPreviewDocTab(ActiveDocTab tab) {
    if (_previewDocTab == tab) return;
    _previewDocTab = tab;
    notifyListeners();
  }

  void setSdkSearchQuery(String query) {
    if (_sdkSearchQuery == query) return;
    _sdkSearchQuery = query;
    notifyListeners();
  }

  void setMobilePaneIndex(int index) {
    if (_mobilePaneIndex == index) return;
    _mobilePaneIndex = index;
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
    _updateConfig(next);
  }

  void resetDraft() {
    _exportService.clearDraft();
    _sdkSearchQuery = '';
    _formRevision++;
    _updateConfig(PolicyConfig.initial());
  }

  // Export actions
  Future<ExportActionResult> copyHostedLink() async {
    if (!isValid) {
      return const ExportActionResult(
        success: false,
        message: 'Fill in App Name, Developer, and a valid Email before copying your hosted link.',
      );
    }
    await _exportService.copyToClipboard(_hostedUrl);
    return const ExportActionResult(
      success: true,
      message: 'Hosted /view link copied — ready to paste into App Store Connect & Google Play!',
    );
  }

  ExportActionResult openHostedPreview() {
    if (!isValid) {
      return const ExportActionResult(
        success: false,
        message: 'Fix required fields before opening the live /view page.',
      );
    }
    _exportService.openInNewTab(_hostedUrl);
    return const ExportActionResult(success: true, message: 'Opened live /view page in a new tab.');
  }

  Future<ExportActionResult> copyMarkdown() async {
    await _exportService.copyToClipboard(_markdownOutput);
    return const ExportActionResult(success: true, message: 'Markdown copied to clipboard.');
  }

  Future<ExportActionResult> copyHtml() async {
    await _exportService.copyToClipboard(_htmlOutput);
    return const ExportActionResult(success: true, message: 'Standalone HTML copied to clipboard.');
  }

  ExportActionResult downloadHtml() {
    _exportService.downloadHtmlFile(filename: suggestedHtmlFilename, htmlContent: _htmlOutput);
    return ExportActionResult(success: true, message: 'Downloaded $suggestedHtmlFilename');
  }

  void openExternalUrl(String url) {
    _exportService.openInNewTab(url);
  }

  void _updateConfig(PolicyConfig next) {
    if (next == _config) return;
    _config = next;
    _recomputeArtifacts();
    _syncPreviewTab();
    _exportService.saveDraft(jsonEncode(_config.toCompactJson()));
    notifyListeners();
  }

  void _recomputeArtifacts() {
    _privacyDoc = LegalClauses.buildPrivacyPolicy(_config);
    _termsDoc = LegalClauses.buildTermsAndConditions(_config);
    _markdownOutput = LegalClauses.buildMarkdown(_config);
    _htmlOutput = LegalClauses.buildStandaloneHtml(_config);
    _encodedPayload = _codec.encode(_config);
    _hostedUrl = _codec.buildHostedUrl(_config, origin: _exportService.getCurrentOrigin());
  }

  void _syncPreviewTab() {
    if (_config.docType == PolicyDocType.privacyPolicy) {
      _previewDocTab = ActiveDocTab.privacy;
    } else if (_config.docType == PolicyDocType.termsAndConditions) {
      _previewDocTab = ActiveDocTab.terms;
    }
  }
}
