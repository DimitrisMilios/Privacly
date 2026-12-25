import 'package:flutter/foundation.dart';

import '../core/constants/legal_clauses.dart';
import '../core/services/cloud_hosting_service.dart';
import '../core/services/url_codec_service.dart';
import '../core/services/web_export_service.dart';
import '../models/policy_config.dart';
import '../models/studio_types.dart';

/// MVVM ViewModel for the standalone public policy reader (`/p/<slugId>` and `/view?d=...`).
class ViewerViewModel extends ChangeNotifier {
  final UrlCodecService _codec;
  final WebExportService _exportService;
  final CloudHostingService _hostingService;
  final String? rawPayload;
  final String? slugId;

  PolicyConfig? _config;
  String? _errorMessage;
  bool _isLoading = false;
  LegalDocument? _privacyDoc;
  LegalDocument? _termsDoc;
  ActiveDocTab _activeTab = ActiveDocTab.privacy;

  ViewerViewModel({
    this.rawPayload,
    this.slugId,
    UrlCodecService codec = const UrlCodecService(),
    WebExportService exportService = const WebExportService(),
    CloudHostingService? hostingService,
  })  : _codec = codec,
        _exportService = exportService,
        _hostingService = hostingService ?? CloudHostingService(codec: codec, storage: exportService) {
    _initialize();
  }

  Future<void> _initialize() async {
    final cleanSlug = slugId?.trim() ?? '';
    if (cleanSlug.isNotEmpty) {
      await _loadBySlug(cleanSlug);
      return;
    }
    _parsePayload();
  }

  Future<void> _loadBySlug(String cleanSlug) async {
    _isLoading = true;
    notifyListeners();

    final project = await _hostingService.fetchPublicPolicyBySlug(cleanSlug);
    _isLoading = false;

    if (project == null) {
      _errorMessage = 'The requested privacy policy page (/p/$cleanSlug) does not exist or has been removed by its publisher.';
      _exportService.setDocumentTitle('Document Not Found');
      notifyListeners();
      return;
    }

    _applyConfig(project.config);
    notifyListeners();
  }

  void _parsePayload() {
    final payload = rawPayload?.trim() ?? '';
    if (payload.isEmpty) {
      _errorMessage = 'No policy document was found at this URL.';
      _exportService.setDocumentTitle('Document Not Found');
      return;
    }

    try {
      final parsed = _codec.decode(payload);
      _applyConfig(parsed);
    } on UrlCodecException catch (e) {
      _errorMessage = e.message;
      _exportService.setDocumentTitle('Invalid Document Link');
    }
  }

  void _applyConfig(PolicyConfig parsed) {
    _config = parsed;
    _errorMessage = null;
    _privacyDoc = LegalClauses.buildPrivacyPolicy(parsed);
    _termsDoc = LegalClauses.buildTermsAndConditions(parsed);
    _activeTab = parsed.docType == PolicyDocType.termsAndConditions
        ? ActiveDocTab.terms
        : ActiveDocTab.privacy;
    _updateBrowserTitle();
  }

  PolicyConfig? get config => _config;
  String? get errorMessage => _errorMessage;
  bool get isLoading => _isLoading;
  bool get hasError => !_isLoading && (_errorMessage != null || _config == null);

  ActiveDocTab get activeTab => _activeTab;
  bool get canSwitchTabs => _config?.docType == PolicyDocType.both;

  LegalDocument? get activeDocument {
    if (_config == null || _errorMessage != null) return null;
    return _activeTab == ActiveDocTab.terms ? _termsDoc : _privacyDoc;
  }

  void setActiveTab(ActiveDocTab tab) {
    if (!canSwitchTabs || _activeTab == tab) return;
    _activeTab = tab;
    _updateBrowserTitle();
    notifyListeners();
  }

  void openExternalUrl(String url) {
    _exportService.openInNewTab(url);
  }

  void _updateBrowserTitle() {
    final doc = activeDocument;
    if (doc != null) {
      _exportService.setDocumentTitle(doc.title);
    }
  }
}
