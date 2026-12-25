import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../core/constants/legal_clauses.dart';
import '../core/services/cloud_hosting_service.dart';
import '../core/services/url_codec_service.dart';
import '../core/services/web_export_service.dart';
import '../models/hosted_project.dart';
import '../models/policy_config.dart';
import '../models/policy_template_style.dart';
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
  final bool requiresAuth;
  final bool requiresLegalConsent;

  const ExportActionResult({
    required this.success,
    required this.message,
    this.requiresAuth = false,
    this.requiresLegalConsent = false,
  });
}

/// MVVM ViewModel for the Privacly Generator Studio (`/`).
///
/// Owns [PolicyConfig], [PolicyTemplateStyle], validation, cached live document generation,
/// Google/GitHub developer authentication, mandatory legal disclaimer consent,
/// and the 5-project Cloud Hosting slots (`slot_1` .. `slot_5`).
class GeneratorViewModel extends ChangeNotifier {
  final UrlCodecService _codec;
  final WebExportService _exportService;
  final CloudHostingService _hostingService;

  late PolicyConfig _config;
  PreviewFormat _previewFormat = PreviewFormat.rendered;
  ActiveDocTab _previewDocTab = ActiveDocTab.privacy;
  String _sdkSearchQuery = '';
  int _mobilePaneIndex = 0;
  int _formRevision = 0;
  String? _initialBannerMessage;

  // Auth & 5-Project Cloud Hosting state
  AuthUser? _currentUser;
  List<HostedProject> _hostedProjects = const [];
  String? _activeProjectSlugId;
  bool _isPublishing = false;
  bool _isAuthBusy = false;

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
    CloudHostingService? hostingService,
    String? initialAppName,
    String? initialEncodedPayload,
  })  : _codec = codec,
        _exportService = exportService,
        _hostingService = hostingService ?? CloudHostingService(codec: codec, storage: exportService) {
    _config = _resolveInitialConfig(
      initialAppName: initialAppName,
      initialEncodedPayload: initialEncodedPayload,
    );
    _currentUser = _hostingService.loadCurrentUser();
    _recomputeArtifacts();
    _syncPreviewTab();
    _exportService.setDocumentTitle('Privacly — App Privacy Policy & Terms Studio');
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    try {
      final restored = await _hostingService.restoreCurrentUser();
      _currentUser = restored;
      if (restored != null) {
        await _refreshHostedProjects();
      } else {
        notifyListeners();
      }
    } catch (_) {
      // Non-fatal on startup; user can sign in explicitly.
    }
  }

  Future<void> _refreshHostedProjects() async {
    final user = _currentUser;
    if (user == null) {
      _hostedProjects = const [];
      _activeProjectSlugId = null;
      notifyListeners();
      return;
    }
    _hostedProjects = await _hostingService.listUserProjects(user.uid);
    if (_activeProjectSlugId != null && !_hostedProjects.any((p) => p.slugId == _activeProjectSlugId)) {
      _activeProjectSlugId = null;
    }
    _recomputeArtifacts();
    notifyListeners();
  }

  PolicyConfig _resolveInitialConfig({
    String? initialAppName,
    String? initialEncodedPayload,
  }) {
    PolicyConfig? resolved;

    // 1. Incoming ?d=...
    if (initialEncodedPayload != null && initialEncodedPayload.trim().isNotEmpty) {
      try {
        resolved = _codec.decode(initialEncodedPayload);
        _initialBannerMessage = 'Loaded policy configuration.';
      } on UrlCodecException {
        _initialBannerMessage = 'Could not decode link; started a fresh draft.';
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
        } catch (_) {}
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
  PolicyTemplateStyle get templateStyle => _config.templateStyle;
  PreviewFormat get previewFormat => _previewFormat;
  ActiveDocTab get previewDocTab => _previewDocTab;
  String get sdkSearchQuery => _sdkSearchQuery;
  int get mobilePaneIndex => _mobilePaneIndex;
  int get formRevision => _formRevision;

  AuthUser? get currentUser => _currentUser;
  bool get isLiveCloudMode => _hostingService.isLiveCloud;
  bool get isSignedIn => _currentUser != null;
  bool get hasAcceptedLegalConsent => _currentUser?.legalConsentAccepted == true;
  List<HostedProject> get hostedProjects => _hostedProjects;
  int get hostedProjectCount => _hostedProjects.length;
  int get maxProjects => HostedProject.maxProjectsPerUser;
  bool get hasReachedProjectLimit =>
      _activeProjectSlugId == null && _hostedProjects.length >= HostedProject.maxProjectsPerUser;
  String? get activeProjectSlugId => _activeProjectSlugId;
  bool get isPublishing => _isPublishing;
  bool get isAuthBusy => _isAuthBusy;

  HostedProject? get activeHostedProject {
    if (_activeProjectSlugId == null) return null;
    for (final p in _hostedProjects) {
      if (p.slugId == _activeProjectSlugId) return p;
    }
    return null;
  }

  /// True when an already-published `/p/<slug>` slot has local edits not yet synced.
  bool get hasUnsavedChanges {
    final active = activeHostedProject;
    if (active == null) return false;
    return active.config != _config;
  }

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

  // --- Auth & 5-Project Hosting Actions ---

  Future<ExportActionResult> signIn({
    required AuthProviderType provider,
    String? email,
    String? displayName,
    bool acceptLegalConsent = false,
  }) async {
    _isAuthBusy = true;
    notifyListeners();
    try {
      var user = await _hostingService.signInWithProvider(
        provider: provider,
        customEmail: email,
        customDisplayName: displayName,
      );
      _currentUser = user;
      await _refreshHostedProjects();
      if (acceptLegalConsent && !user.legalConsentAccepted) {
        user = await _hostingService.recordLegalConsent(
          user,
          currentProjectCount: _hostedProjects.length,
        );
        _currentUser = user;
        notifyListeners();
      }
      return ExportActionResult(
        success: true,
        message: 'Signed in with ${provider.label} as ${user.email}. (${_hostedProjects.length}/$maxProjects slots used)',
      );
    } on CloudHostingException catch (e) {
      return ExportActionResult(success: false, message: e.message);
    } catch (e) {
      return ExportActionResult(success: false, message: 'Sign-in failed: $e');
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<ExportActionResult> acceptLegalDisclaimer() async {
    final user = _currentUser;
    if (user == null) {
      return const ExportActionResult(
        success: false,
        message: 'Sign in with Google or GitHub first.',
        requiresAuth: true,
      );
    }
    _isAuthBusy = true;
    notifyListeners();
    try {
      _currentUser = await _hostingService.recordLegalConsent(
        user,
        currentProjectCount: _hostedProjects.length,
      );
      return const ExportActionResult(
        success: true,
        message: 'Legal disclaimer accepted. You can now publish up to 5 hosted policies.',
      );
    } on CloudHostingException catch (e) {
      return ExportActionResult(success: false, message: e.message);
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<ExportActionResult> signOut() async {
    _isAuthBusy = true;
    notifyListeners();
    try {
      await _hostingService.signOut();
      _currentUser = null;
      _hostedProjects = const [];
      _activeProjectSlugId = null;
      _recomputeArtifacts();
      return const ExportActionResult(success: true, message: 'Signed out of your developer account.');
    } catch (e) {
      return ExportActionResult(success: false, message: 'Sign-out failed: $e');
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  Future<ExportActionResult> deleteAccountAndAllHostedPolicies() async {
    final user = _currentUser;
    if (user == null) {
      return const ExportActionResult(success: false, message: 'No active account.');
    }
    _isAuthBusy = true;
    notifyListeners();
    try {
      await _hostingService.deleteAccountAndAllPolicies(user);
      _currentUser = null;
      _hostedProjects = const [];
      _activeProjectSlugId = null;
      _recomputeArtifacts();
      return const ExportActionResult(
        success: true,
        message: 'Account and all hosted privacy policy links permanently deleted.',
      );
    } on CloudHostingException catch (e) {
      return ExportActionResult(success: false, message: e.message);
    } finally {
      _isAuthBusy = false;
      notifyListeners();
    }
  }

  /// Creates a new project draft slot so the next publish creates a fresh `/p/<slug-id>`.
  void startNewProjectDraft() {
    _activeProjectSlugId = null;
    _formRevision++;
    _updateConfig(
      PolicyConfig.initial().copyWith(
        devName: _config.devName,
        email: _config.email,
        supportUrl: _config.supportUrl,
        templateStyle: _config.templateStyle,
      ),
    );
  }

  /// Loads one of the developer's 5 hosted projects into the studio for live editing.
  void selectHostedProject(HostedProject project) {
    _activeProjectSlugId = project.slugId;
    _formRevision++;
    _updateConfig(project.config);
  }

  /// Smart primary dock action: copies the existing synced `/p/<slug>` URL
  /// immediately without redundant writes, or publishes/updates when new or dirty.
  Future<ExportActionResult> publishUpdateOrCopyPrimaryAction() {
    if (activeHostedProject != null && !hasUnsavedChanges) {
      return copyHostedLink();
    }
    return publishOrUpdateHostedPolicy();
  }

  /// Publishes a new `/p/<slug-id>` policy or updates the currently selected project slot.
  Future<ExportActionResult> publishOrUpdateHostedPolicy() async {
    if (!isValid) {
      return const ExportActionResult(
        success: false,
        message: 'Fill in App Name, Developer, and a valid Email before publishing.',
      );
    }
    final user = _currentUser;
    if (user == null) {
      return const ExportActionResult(
        success: false,
        message: 'Sign in with Google or GitHub to publish & host your policy link (up to 5 free projects).',
        requiresAuth: true,
      );
    }
    if (!user.legalConsentAccepted) {
      return const ExportActionResult(
        success: false,
        message: 'Please accept the mandatory Non-Liability & Hosting Terms before publishing.',
        requiresLegalConsent: true,
      );
    }

    _isPublishing = true;
    notifyListeners();
    try {
      final isUpdate = _activeProjectSlugId != null;
      final saved = await _hostingService.saveOrPublishProject(
        user: user,
        config: _config,
        existingSlugId: _activeProjectSlugId,
      );
      _activeProjectSlugId = saved.slugId;
      _hostedProjects = await _hostingService.listUserProjects(user.uid);
      _recomputeArtifacts();
      await _exportService.copyToClipboard(_hostedUrl);
      return ExportActionResult(
        success: true,
        message: isUpdate
            ? 'Updated /p/${saved.slugId} (Slot ${saved.slotIndex}/$maxProjects) & copied link!'
            : 'Published /p/${saved.slugId} (Slot ${saved.slotIndex}/$maxProjects) & copied link!',
      );
    } on CloudHostingException catch (e) {
      return ExportActionResult(success: false, message: e.message);
    } finally {
      _isPublishing = false;
      notifyListeners();
    }
  }

  Future<ExportActionResult> deleteHostedProject(String slugId) async {
    final user = _currentUser;
    if (user == null) {
      return const ExportActionResult(success: false, message: 'Sign in required.');
    }
    try {
      await _hostingService.deleteProject(user: user, slugId: slugId);
      if (_activeProjectSlugId == slugId) {
        _activeProjectSlugId = null;
      }
      _hostedProjects = await _hostingService.listUserProjects(user.uid);
      _recomputeArtifacts();
      notifyListeners();
      return ExportActionResult(
        success: true,
        message: 'Deleted /p/$slugId (${_hostedProjects.length}/$maxProjects slots used).',
      );
    } on CloudHostingException catch (e) {
      return ExportActionResult(success: false, message: e.message);
    }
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

  // Template Style Mutations (Natural non-claymorphism public page design)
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

  void setTemplateLogoUrl(String url) {
    _updateConfig(_config.copyWith(templateStyle: _config.templateStyle.copyWith(logoUrl: url)));
  }

  void setTemplateHeaderTagline(String tagline) {
    _updateConfig(_config.copyWith(templateStyle: _config.templateStyle.copyWith(headerTagline: tagline)));
  }

  void setTemplateFooterNote(String note) {
    _updateConfig(_config.copyWith(templateStyle: _config.templateStyle.copyWith(footerNote: note)));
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
    _updateConfig(next.copyWith(templateStyle: _config.templateStyle));
  }

  void resetDraft() {
    _exportService.clearDraft();
    _sdkSearchQuery = '';
    _activeProjectSlugId = null;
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
    if (!isSignedIn) {
      return const ExportActionResult(
        success: false,
        message: 'Sign in with Google or GitHub to publish & copy your hosted policy link.',
        requiresAuth: true,
      );
    }
    if (_activeProjectSlugId == null) {
      return publishOrUpdateHostedPolicy();
    }
    await _exportService.copyToClipboard(_hostedUrl);
    return ExportActionResult(
      success: true,
      message: 'Copied $_hostedUrl — ready for App Store Connect & Google Play!',
    );
  }

  ExportActionResult openHostedPreview() {
    if (!isValid) {
      return const ExportActionResult(
        success: false,
        message: 'Fix required fields before opening the live policy page.',
      );
    }
    _exportService.openInNewTab(_hostedUrl);
    return const ExportActionResult(success: true, message: 'Opened live policy page in a new tab.');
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
    final origin = _exportService.getCurrentOrigin();
    if (_activeProjectSlugId != null && _activeProjectSlugId!.isNotEmpty) {
      final cleanOrigin = origin.endsWith('/') ? origin.substring(0, origin.length - 1) : origin;
      _hostedUrl = '$cleanOrigin/p/$_activeProjectSlugId';
    } else {
      _hostedUrl = _codec.buildHostedUrl(_config, origin: origin);
    }
  }

  void _syncPreviewTab() {
    if (_config.docType == PolicyDocType.privacyPolicy) {
      _previewDocTab = ActiveDocTab.privacy;
    } else if (_config.docType == PolicyDocType.termsAndConditions) {
      _previewDocTab = ActiveDocTab.terms;
    }
  }
}
