import 'package:flutter_test/flutter_test.dart';
import 'package:privacly/core/services/cloud_hosting_service.dart';
import 'package:privacly/core/services/local_hosting_adapter.dart';
import 'package:privacly/core/services/web_export_service.dart';
import 'package:privacly/viewmodels/document_preview_viewmodel.dart';
import 'package:privacly/viewmodels/policy_editor_viewmodel.dart';
import 'package:privacly/viewmodels/publisher_hosting_viewmodel.dart';
import 'package:privacly/viewmodels/studio_shell_viewmodel.dart';
import 'package:privacly/viewmodels/viewer_viewmodel.dart';

class _InMemoryExportService extends WebExportService {
  final List<String> copied = [];

  @override
  Future<void> copyToClipboard(String text) async {
    copied.add(text);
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

  group('PublisherHostingViewModel & StudioShellViewModel', () {
    test('enforces auth, Liability Shield consent, 5-slot cap, slug immutability, and Erasure', () async {
      final export = _InMemoryExportService();
      final hostingService = CloudHostingService(backend: LocalHostingAdapter());
      final editor = PolicyEditorViewModel(
        exportService: export,
        initialAppName: 'App One',
        draftSaveDebounce: Duration.zero,
      );
      final hosting = PublisherHostingViewModel(
        hostingService: hostingService,
        autoRestoreSession: false,
      );
      final preview = DocumentPreviewViewModel(
        editor: editor,
        hosting: hosting,
        exportService: export,
        textDebounce: Duration.zero,
      );
      final shell = StudioShellViewModel(
        editor: editor,
        hosting: hosting,
        preview: preview,
        exportService: export,
      );
      addTearDown(() {
        shell.dispose();
        preview.dispose();
        hosting.dispose();
        editor.dispose();
      });

      // 1. Blocked before sign-in.
      final unauth = await shell.publishOrUpdateHostedPolicy();
      expect(unauth.success, isFalse);
      expect(unauth.requiresAuth, isTrue);

      // 2. Sign in without Liability Shield consent.
      await hosting.signIn(
        provider: AuthProviderType.github,
        email: 'dimitris@github.com',
        displayName: 'Dimitris',
        acceptLegalConsent: false,
      );
      expect(hosting.isSignedIn, isTrue);
      expect(hosting.hasAcceptedLegalConsent, isFalse);

      final noConsent = await shell.publishOrUpdateHostedPolicy();
      expect(noConsent.success, isFalse);
      expect(noConsent.requiresLegalConsent, isTrue);

      // 3. Accept Liability Shield.
      await hosting.acceptLegalDisclaimer();
      expect(hosting.hasAcceptedLegalConsent, isTrue);

      // 4. Publish 5 Hosted Policies across slots 1..5.
      for (var i = 1; i <= 5; i++) {
        shell.startNewProjectDraft();
        editor.setAppName('Indie App $i');
        final res = await shell.publishOrUpdateHostedPolicy();
        expect(res.success, isTrue);
        expect(hosting.hostedProjectCount, equals(i));
      }

      // 5. 6th Hosted Policy is blocked.
      shell.startNewProjectDraft();
      editor.setAppName('Indie App 6');
      final sixth = await shell.publishOrUpdateHostedPolicy();
      expect(sixth.success, isFalse);
      expect(sixth.message, contains('limit of 5'));
      expect(hosting.hostedProjectCount, equals(5));

      // 6. Updating slot 1 in place preserves immutable Policy Slug.
      final slot1 = hosting.hostedProjects.first;
      shell.selectHostedProject(slot1);
      expect(shell.hasUnsavedChanges, isFalse);

      // Smart primary action copies existing URL when synced (zero extra slots).
      final copiedSync = await shell.publishUpdateOrCopyPrimaryAction();
      expect(copiedSync.success, isTrue);
      expect(copiedSync.message, contains('Copied'));
      expect(hosting.hostedProjectCount, equals(5));

      editor.setAppName('Indie App 1 Updated');
      expect(shell.hasUnsavedChanges, isTrue);

      final updated = await shell.publishUpdateOrCopyPrimaryAction();
      expect(updated.success, isTrue);
      expect(shell.hasUnsavedChanges, isFalse);
      expect(hosting.activeProjectSlugId, equals(slot1.slugId));

      // 7. Deleting slot 2 via ViewModel frees slot 2 for immediate reuse.
      final slot2 = hosting.hostedProjects.firstWhere((p) => p.slotIndex == 2);
      final deleteRes = await hosting.deleteHostedProject(slot2.slugId);
      expect(deleteRes.success, isTrue);
      expect(hosting.hostedProjectCount, equals(4));

      shell.startNewProjectDraft();
      editor.setAppName('Reclaimed Slot 2 App');
      final reclaimedRes = await shell.publishOrUpdateHostedPolicy();
      expect(reclaimedRes.success, isTrue);
      expect(hosting.activeHostedProject?.slotIndex, equals(2));
      expect(hosting.hostedProjectCount, equals(5));

      // 8. Public viewer reads the updated Hosted Policy by Policy Slug.
      final viewer = ViewerViewModel(
        slugId: slot1.slugId,
        hostingService: hostingService,
      );
      await Future<void>.delayed(Duration.zero);
      expect(viewer.hasError, isFalse);
      expect(viewer.config?.appName, equals('Indie App 1 Updated'));

      // 9. One-click Erasure wipes account and all slots.
      final erased = await hosting.deleteAccountAndAllHostedPolicies();
      expect(erased.success, isTrue);
      expect(hosting.isSignedIn, isFalse);
      expect(hosting.hostedProjectCount, equals(0));
    });
  });
}
