import 'dart:js_interop';

import 'package:web/web.dart' as web;

void downloadHtmlFile({required String filename, required String htmlContent}) {
  final parts = <JSAny>[htmlContent.toJS].toJS;
  final blob = web.Blob(parts, web.BlobPropertyBag(type: 'text/html;charset=utf-8'));
  final url = web.URL.createObjectURL(blob);
  final anchor = web.document.createElement('a') as web.HTMLAnchorElement
    ..href = url
    ..download = filename
    ..style.display = 'none';
  web.document.body?.append(anchor);
  anchor.click();
  anchor.remove();
  web.URL.revokeObjectURL(url);
}

void openInNewTab(String url) {
  web.window.open(url, '_blank', 'noopener,noreferrer');
}

void printCurrentPage() {
  web.window.print();
}

String getCurrentOrigin() {
  final origin = web.window.location.origin;
  if (origin.isNotEmpty && origin != 'null') return origin;
  return 'https://privacly.web.app';
}

void setDocumentTitle(String title) {
  web.document.title = title;
}

void saveLocalStorage(String key, String value) {
  try {
    web.window.localStorage.setItem(key, value);
  } catch (_) {
    // Ignore storage quota or private browsing errors gracefully.
  }
}

String? readLocalStorage(String key) {
  try {
    return web.window.localStorage.getItem(key);
  } catch (_) {
    return null;
  }
}

void removeLocalStorage(String key) {
  try {
    web.window.localStorage.removeItem(key);
  } catch (_) {
    // Ignore storage errors gracefully.
  }
}
