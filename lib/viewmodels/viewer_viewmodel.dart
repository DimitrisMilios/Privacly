import 'package:flutter/foundation.dart';

import '../core/constants/legal_clauses.dart';
import '../core/services/url_codec_service.dart';
import '../core/services/web_export_service.dart';
import '../models/policy_config.dart';
import 'generator_viewmodel.dart';

/// MVVM ViewModel for the standalone distraction-free `/view?d=...` public reader.
class ViewerViewModel extends ChangeNotifier {
  final UrlCodecService _codec;
  final WebExportService _exportService;
  final String? rawPayload;

  PolicyConfig? _config;
  String? _errorMessage;
  LegalDocument? _privacyDoc;
  LegalDocument? _termsDoc;
  ActiveDocTab _activeTab = ActiveDocTab.privacy;

  ViewerViewModel({
    required this.rawPayload,
    UrlCodecService codec = const UrlCodecService(),
    WebExportService exportService = const WebExportService(),
  })  : _codec = codec,
        _exportService = exportService {
    _parsePayload();
  }

  void _parsePayload() {
    final payload = rawPayload?.trim() ?? '';
    if (payload.isEmpty) {
      _errorMessage = 'No policy data was found in this URL. Make sure you copied the full ?d= link.';
      _exportService.setDocumentTitle('Privacly — Policy Not Found');
      return;
    }

    try {
      final parsed = _codec.decode(payload);
      _config = parsed;
      _privacyDoc = LegalClauses.buildPrivacyPolicy(parsed);
      _termsDoc = LegalClauses.buildTermsAndConditions(parsed);
      _activeTab = parsed.docType == PolicyDocType.termsAndConditions
          ? ActiveDocTab.terms
          : ActiveDocTab.privacy;
      _updateBrowserTitle();
    } on UrlCodecException catch (e) {
      _errorMessage = e.message;
      _exportService.setDocumentTitle('Privacly — Invalid Policy Link');
    }
  }

  PolicyConfig? get config => _config;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null || _config == null;

  ActiveDocTab get activeTab => _activeTab;
  bool get canSwitchTabs => _config?.docType == PolicyDocType.both;

  LegalDocument? get activeDocument {
    if (hasError) return null;
    return _activeTab == ActiveDocTab.terms ? _termsDoc : _privacyDoc;
  }

  String get duplicatePath => rawPayload != null && rawPayload!.trim().isNotEmpty ? '/?d=${rawPayload!.trim()}' : '/';

  void setActiveTab(ActiveDocTab tab) {
    if (!canSwitchTabs || _activeTab == tab) return;
    _activeTab = tab;
    _updateBrowserTitle();
    notifyListeners();
  }

  void printDocument() {
    _exportService.printCurrentPage();
  }

  void openExternalUrl(String url) {
    _exportService.openInNewTab(url);
  }

  Future<ExportActionResult> copyShareLink() async {
    final payload = rawPayload?.trim() ?? '';
    if (payload.isEmpty) {
      return const ExportActionResult(success: false, message: 'No shareable URL available.');
    }
    final origin = _exportService.getCurrentOrigin();
    final url = '$origin/view?d=$payload';
    await _exportService.copyToClipboard(url);
    return const ExportActionResult(success: true, message: 'Policy link copied to clipboard.');
  }

  void _updateBrowserTitle() {
    final doc = activeDocument;
    if (doc != null) {
      _exportService.setDocumentTitle(doc.title);
    }
  }
}
