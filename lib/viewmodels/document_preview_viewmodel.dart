import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/constants/legal_clauses.dart';
import '../core/services/document_artifact_generator.dart';
import '../core/services/url_codec_service.dart';
import '../core/services/web_export_service.dart';
import '../models/policy_config.dart';
import '../models/studio_types.dart';
import 'policy_editor_viewmodel.dart';
import 'publisher_hosting_viewmodel.dart';

/// Pure-Dart MVVM ViewModel owning Studio preview state, debounced Legal Document
/// generation, and lazy on-demand Markdown, standalone HTML, and Stateless Link
/// payload generation (ADR-0005).
class DocumentPreviewViewModel extends ChangeNotifier {
  static const Duration defaultTextDebounce = Duration(milliseconds: 150);

  final PolicyEditorViewModel _editor;
  final PublisherHostingViewModel _hosting;
  final DocumentArtifactGenerator _generator;
  final UrlCodecService _codec;
  final WebExportService _exportService;
  final Duration _textDebounce;

  PreviewFormat _previewFormat = PreviewFormat.rendered;
  ActiveDocTab _previewDocTab = ActiveDocTab.privacy;

  late PolicyConfig _lastObservedConfig;
  late PolicyConfig _renderedConfig;
  LegalDocument? _privacyDoc;
  LegalDocument? _termsDoc;

  // Lazy export caches (computed only on demand, invalidated on PolicyConfig change).
  PolicyConfig? _markdownConfig;
  String? _cachedMarkdown;
  PolicyConfig? _htmlConfig;
  String? _cachedHtml;
  PolicyConfig? _encodedConfig;
  String? _cachedEncodedPayload;

  String? _lastActiveSlugId;
  Timer? _debounceTimer;
  bool _disposed = false;

  DocumentPreviewViewModel({
    required PolicyEditorViewModel editor,
    required PublisherHostingViewModel hosting,
    DocumentArtifactGenerator generator = const LegalClausesArtifactGenerator(),
    UrlCodecService codec = const UrlCodecService(),
    WebExportService exportService = const WebExportService(),
    Duration textDebounce = defaultTextDebounce,
  })  : _editor = editor,
        _hosting = hosting,
        _generator = generator,
        _codec = codec,
        _exportService = exportService,
        _textDebounce = textDebounce {
    _lastObservedConfig = _editor.config;
    _renderedConfig = _editor.config;
    _lastActiveSlugId = _hosting.activeProjectSlugId;
    _syncPreviewTab(_renderedConfig.docType);
    _editor.addListener(_onEditorChanged);
    _hosting.addListener(_onHostingChanged);
  }

  PreviewFormat get previewFormat => _previewFormat;
  ActiveDocTab get previewDocTab => _previewDocTab;
  PolicyConfig get renderedConfig => _renderedConfig;
  bool get showDocTabToggle => _renderedConfig.docType == PolicyDocType.both;

  LegalDocument get privacyDoc => _privacyDoc ??= _generator.buildPrivacyPolicy(_renderedConfig);
  LegalDocument get termsDoc => _termsDoc ??= _generator.buildTermsAndConditions(_renderedConfig);

  LegalDocument get activeRenderedDoc =>
      _previewDocTab == ActiveDocTab.terms ? termsDoc : privacyDoc;

  /// Lazily builds and caches Markdown only when requested (HTML/MD tab or Copy).
  String get markdownOutput {
    final current = _editor.config;
    if (_markdownConfig == current && _cachedMarkdown != null) {
      return _cachedMarkdown!;
    }
    _markdownConfig = current;
    _cachedMarkdown = _generator.buildMarkdown(current);
    return _cachedMarkdown!;
  }

  /// Lazily builds and caches standalone HTML only when requested (HTML tab, Copy, Download).
  String get htmlOutput {
    final current = _editor.config;
    if (_htmlConfig == current && _cachedHtml != null) {
      return _cachedHtml!;
    }
    _htmlConfig = current;
    _cachedHtml = _generator.buildStandaloneHtml(current);
    return _cachedHtml!;
  }

  /// Lazily ZLib-encodes the Stateless Link payload once per distinct PolicyConfig.
  String get encodedPayload {
    final current = _editor.config;
    if (_encodedConfig == current && _cachedEncodedPayload != null) {
      return _cachedEncodedPayload!;
    }
    _encodedConfig = current;
    _cachedEncodedPayload = _codec.encode(current);
    return _cachedEncodedPayload!;
  }

  /// Returns `/p/<Policy Slug>` when editing an active Hosted Policy (zero ZLib work),
  /// or builds the single-pass `/view?d=...` Stateless Link lazily.
  String get hostedUrl {
    final origin = _exportService.getCurrentOrigin();
    final hosted = _hosting.activePublicUrl(origin);
    if (hosted != null) return hosted;
    final cleanOrigin = origin.endsWith('/') ? origin.substring(0, origin.length - 1) : origin;
    return '$cleanOrigin/view?d=$encodedPayload';
  }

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

  ActionResult openHostedPreview() {
    if (!_editor.isValid) {
      return const ActionResult(
        success: false,
        message: 'Fix required fields before opening the live policy page.',
      );
    }
    _exportService.openInNewTab(hostedUrl);
    return const ActionResult(success: true, message: 'Opened live policy page in a new tab.');
  }

  Future<ActionResult> copyMarkdown() async {
    await _exportService.copyToClipboard(markdownOutput);
    return const ActionResult(success: true, message: 'Markdown copied to clipboard.');
  }

  Future<ActionResult> copyHtml() async {
    await _exportService.copyToClipboard(htmlOutput);
    return const ActionResult(success: true, message: 'Standalone HTML copied to clipboard.');
  }

  ActionResult downloadHtml() {
    final filename = _editor.suggestedHtmlFilename;
    _exportService.downloadHtmlFile(filename: filename, htmlContent: htmlOutput);
    return ActionResult(success: true, message: 'Downloaded $filename');
  }

  void openExternalUrl(String url) {
    _exportService.openInNewTab(url);
  }

  void _onEditorChanged() {
    final nextConfig = _editor.config;
    // Ignore non-config editor changes such as SDK search query updates.
    if (nextConfig == _lastObservedConfig) return;
    _lastObservedConfig = nextConfig;

    if (_editor.lastMutationWasTextInput && _textDebounce > Duration.zero) {
      _debounceTimer?.cancel();
      _debounceTimer = Timer(_textDebounce, () {
        if (_disposed) return;
        _commitRenderedConfig(_editor.config);
      });
    } else {
      _debounceTimer?.cancel();
      _commitRenderedConfig(nextConfig);
    }
  }

  void _onHostingChanged() {
    final slug = _hosting.activeProjectSlugId;
    if (slug == _lastActiveSlugId) return;
    _lastActiveSlugId = slug;
    notifyListeners();
  }

  void _commitRenderedConfig(PolicyConfig config) {
    _renderedConfig = config;
    _privacyDoc = null;
    _termsDoc = null;
    _syncPreviewTab(config.docType);
    notifyListeners();
  }

  void _syncPreviewTab(PolicyDocType docType) {
    if (docType == PolicyDocType.privacyPolicy) {
      _previewDocTab = ActiveDocTab.privacy;
    } else if (docType == PolicyDocType.termsAndConditions) {
      _previewDocTab = ActiveDocTab.terms;
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _debounceTimer?.cancel();
    _editor.removeListener(_onEditorChanged);
    _hosting.removeListener(_onHostingChanged);
    super.dispose();
  }
}
