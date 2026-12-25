import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privacly/core/constants/legal_clauses.dart';
import 'package:privacly/core/services/cloud_hosting_service.dart';
import 'package:privacly/core/services/document_artifact_generator.dart';
import 'package:privacly/core/services/local_hosting_adapter.dart';
import 'package:privacly/core/services/url_codec_service.dart';
import 'package:privacly/core/services/web_export_service.dart';
import 'package:privacly/models/policy_config.dart';
import 'package:privacly/models/studio_types.dart';
import 'package:privacly/viewmodels/document_preview_viewmodel.dart';
import 'package:privacly/viewmodels/policy_editor_viewmodel.dart';
import 'package:privacly/viewmodels/publisher_hosting_viewmodel.dart';

class _CountingArtifactGenerator extends DocumentArtifactGenerator {
  final LegalClausesArtifactGenerator _inner = const LegalClausesArtifactGenerator();
  int privacyBuilds = 0;
  int termsBuilds = 0;
  int markdownBuilds = 0;
  int htmlBuilds = 0;

  @override
  LegalDocument buildPrivacyPolicy(PolicyConfig config) {
    privacyBuilds++;
    return _inner.buildPrivacyPolicy(config);
  }

  @override
  LegalDocument buildTermsAndConditions(PolicyConfig config) {
    termsBuilds++;
    return _inner.buildTermsAndConditions(config);
  }

  @override
  String buildMarkdown(PolicyConfig config) {
    markdownBuilds++;
    return _inner.buildMarkdown(config);
  }

  @override
  String buildStandaloneHtml(PolicyConfig config) {
    htmlBuilds++;
    return _inner.buildStandaloneHtml(config);
  }
}

class _CountingUrlCodecService extends UrlCodecService {
  int encodeCalls = 0;

  @override
  String encode(PolicyConfig config) {
    encodeCalls++;
    return super.encode(config);
  }
}

class _MemoryExportService extends WebExportService {
  String? lastCopied;
  String? lastDownloadedFilename;
  String? lastOpenedUrl;

  @override
  Future<void> copyToClipboard(String text) async {
    lastCopied = text;
  }

  @override
  void downloadHtmlFile({required String filename, required String htmlContent}) {
    lastDownloadedFilename = filename;
  }

  @override
  void openInNewTab(String url) {
    lastOpenedUrl = url;
  }

  @override
  String getCurrentOrigin() => 'https://privacly.web.app';

  @override
  void setDocumentTitle(String title) {}

  @override
  void saveDraft(String jsonString) {}

  @override
  String? loadDraft() => null;

  @override
  void clearDraft() {}
}

void main() {
  setUp(() {
    CloudHostingService.clearMemoryStoreForTests();
  });

  group('DocumentPreviewViewModel (ADR-0005 Debounced & Lazy Pipeline)', () {
    test('debounces LegalDocument builds while typing and performs zero Markdown/HTML/ZLib work', () {
      fakeAsync((async) {
        final export = _MemoryExportService();
        final generator = _CountingArtifactGenerator();
        final codec = _CountingUrlCodecService();
        final editor = PolicyEditorViewModel(codec: codec, exportService: export);
        final hosting = PublisherHostingViewModel(
          hostingService: CloudHostingService(backend: LocalHostingAdapter()),
          autoRestoreSession: false,
        );
        final preview = DocumentPreviewViewModel(
          editor: editor,
          hosting: hosting,
          generator: generator,
          codec: codec,
          exportService: export,
        );
        addTearDown(() {
          preview.dispose();
          hosting.dispose();
          editor.dispose();
        });

        // Initial render builds only the active tab (Privacy), never Terms/MD/HTML/ZLib.
        expect(preview.activeRenderedDoc.title, contains('My Indie App'));
        expect(generator.privacyBuilds, equals(1));
        expect(generator.termsBuilds, equals(0));
        expect(generator.markdownBuilds, equals(0));
        expect(generator.htmlBuilds, equals(0));
        expect(codec.encodeCalls, equals(0));

        var previewNotifications = 0;
        preview.addListener(() => previewNotifications++);

        // Rapid typing must NOT rebuild documents or export artifacts synchronously.
        editor.setAppName('Q');
        editor.setAppName('Qu');
        editor.setAppName('Qui');
        editor.setAppName('Quiet');
        expect(previewNotifications, equals(0));
        expect(generator.privacyBuilds, equals(1));
        expect(generator.markdownBuilds, equals(0));
        expect(generator.htmlBuilds, equals(0));
        expect(codec.encodeCalls, equals(0));

        // SDK search updates must NEVER trigger preview notifications or builds.
        editor.setSdkSearchQuery('firebase');
        expect(previewNotifications, equals(0));

        // After 150ms debounce fires, preview refreshes once.
        async.elapse(const Duration(milliseconds: 160));
        expect(previewNotifications, equals(1));
        expect(preview.activeRenderedDoc.title, contains('Quiet'));
        expect(generator.privacyBuilds, equals(2));
        expect(generator.markdownBuilds, equals(0));
        expect(generator.htmlBuilds, equals(0));
        expect(codec.encodeCalls, equals(0));
      });
    });

    test('updates immediately on discrete toggles and caches lazy Markdown/HTML/Stateless Link artifacts', () async {
      final export = _MemoryExportService();
      final generator = _CountingArtifactGenerator();
      final codec = _CountingUrlCodecService();
      final editor = PolicyEditorViewModel(codec: codec, exportService: export);
      final hosting = PublisherHostingViewModel(
        hostingService: CloudHostingService(backend: LocalHostingAdapter()),
        autoRestoreSession: false,
      );
      final preview = DocumentPreviewViewModel(
        editor: editor,
        hosting: hosting,
        generator: generator,
        codec: codec,
        exportService: export,
      );
      addTearDown(() {
        preview.dispose();
        hosting.dispose();
        editor.dispose();
      });

      var previewNotifications = 0;
      preview.addListener(() => previewNotifications++);

      // Discrete control updates immediately (no debounce wait).
      editor.setDocType(PolicyDocType.termsAndConditions);
      expect(previewNotifications, equals(1));
      expect(preview.previewDocTab, equals(ActiveDocTab.terms));
      expect(preview.showDocTabToggle, isFalse);

      // Markdown computed lazily once and cached across repeat reads.
      final md1 = preview.markdownOutput;
      final md2 = preview.markdownOutput;
      expect(md1, equals(md2));
      expect(generator.markdownBuilds, equals(1));

      // HTML computed lazily once and cached across Copy + Download.
      await preview.copyHtml();
      preview.downloadHtml();
      expect(generator.htmlBuilds, equals(1));
      expect(export.lastCopied, equals(preview.htmlOutput));
      expect(export.lastDownloadedFilename, endsWith('.html'));

      // Stateless Link encodes ZLib strictly ONCE across encodedPayload + hostedUrl.
      final url = preview.hostedUrl;
      expect(url, startsWith('https://privacly.web.app/view?d='));
      expect(preview.encodedPayload, isNotEmpty);
      expect(codec.encodeCalls, equals(1));

      // When an active Hosted Policy slug exists, hostedUrl uses /p/<slug> with zero extra ZLib work.
      hosting.setActiveProjectSlug('quiet-s1ab2c');
      expect(preview.hostedUrl, equals('https://privacly.web.app/p/quiet-s1ab2c'));
      expect(codec.encodeCalls, equals(1));

      // Verify openHostedPreview & openExternalUrl dispatch cleanly via WebExportService seam.
      final openRes = preview.openHostedPreview();
      expect(openRes.success, isTrue);
      expect(export.lastOpenedUrl, equals('https://privacly.web.app/p/quiet-s1ab2c'));

      preview.openExternalUrl('https://firebase.google.com/support/privacy');
      expect(export.lastOpenedUrl, equals('https://firebase.google.com/support/privacy'));
    });
  });
}
