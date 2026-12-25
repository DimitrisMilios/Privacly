import 'package:flutter/services.dart';

import 'web_export_service_stub.dart'
    if (dart.library.js_interop) 'web_export_service_web.dart' as platform;

/// Browser export, clipboard, navigation, and localStorage facade.
///
/// Uses `package:web` when compiled for Flutter Web and safe no-ops in VM tests.
class WebExportService {
  const WebExportService();

  static const String draftStorageKey = 'privacly_draft_v1';

  Future<void> copyToClipboard(String text) async {
    await Clipboard.setData(ClipboardData(text: text));
  }

  void downloadHtmlFile({required String filename, required String htmlContent}) {
    platform.downloadHtmlFile(filename: filename, htmlContent: htmlContent);
  }

  /// Returns true only for `https://` or `http://` URLs with a non-empty host.
  static bool isSafeWebUrl(String raw) {
    final uri = Uri.tryParse(raw.trim());
    return uri != null && (uri.isScheme('https') || uri.isScheme('http')) && uri.host.isNotEmpty;
  }

  void openInNewTab(String url) {
    final trimmed = url.trim();
    if (!isSafeWebUrl(trimmed)) return;
    platform.openInNewTab(trimmed);
  }

  void printCurrentPage() {
    platform.printCurrentPage();
  }

  String getCurrentOrigin() => platform.getCurrentOrigin();

  void setDocumentTitle(String title) {
    platform.setDocumentTitle(title);
  }

  void saveDraft(String jsonString) {
    platform.saveLocalStorage(draftStorageKey, jsonString);
  }

  String? loadDraft() => platform.readLocalStorage(draftStorageKey);

  void clearDraft() {
    platform.removeLocalStorage(draftStorageKey);
  }

  void saveCustomKey(String key, String value) {
    platform.saveLocalStorage(key, value);
  }

  String? readCustomKey(String key) => platform.readLocalStorage(key);

  void removeCustomKey(String key) {
    platform.removeLocalStorage(key);
  }
}
