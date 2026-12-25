import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privacly/core/services/web_export_service.dart';
import 'package:privacly/models/policy_config.dart';
import 'package:privacly/models/sdk_item.dart';
import 'package:privacly/models/studio_types.dart';
import 'package:privacly/viewmodels/policy_editor_viewmodel.dart';

class _RecordingWebExportService extends WebExportService {
  final List<String> savedDrafts = [];
  int clearCount = 0;
  String? storedDraft;

  @override
  void saveDraft(String jsonString) {
    storedDraft = jsonString;
    savedDrafts.add(jsonString);
  }

  @override
  String? loadDraft() => storedDraft;

  @override
  void clearDraft() {
    clearCount++;
    storedDraft = null;
  }

  @override
  void setDocumentTitle(String title) {}
}

void main() {
  group('PolicyEditorViewModel', () {
    test('debounces localStorage draft persistence across rapid keystrokes', () {
      fakeAsync((async) {
        final storage = _RecordingWebExportService();
        final vm = PolicyEditorViewModel(exportService: storage);
        addTearDown(vm.dispose);

        vm.setAppName('A');
        vm.setAppName('Ap');
        vm.setAppName('App');
        vm.setAppName('AppX');

        // Zero synchronous storage writes mid-typing.
        expect(storage.savedDrafts, isEmpty);
        expect(vm.lastMutationWasTextInput, isTrue);

        // Still not flushed before 400ms.
        async.elapse(const Duration(milliseconds: 300));
        expect(storage.savedDrafts, isEmpty);

        // Single coalesced write once typing pauses.
        async.elapse(const Duration(milliseconds: 150));
        expect(storage.savedDrafts.length, equals(1));
        expect(storage.savedDrafts.single, contains('"a":"AppX"'));
      });
    });

    test('validates required fields, email, and support URL cleanly', () {
      final vm = PolicyEditorViewModel(exportService: _RecordingWebExportService());
      addTearDown(vm.dispose);

      expect(vm.isValid, isTrue);

      vm.setAppName('   ');
      expect(vm.appNameError, isNotNull);
      expect(vm.isValid, isFalse);

      vm.setAppName('Focus Timer');
      vm.setEmail('not-an-email');
      expect(vm.emailError, isNotNull);
      expect(vm.isValid, isFalse);

      vm.setEmail('legal@focus.app');
      vm.setSupportUrl('ftp://bad.example.com');
      expect(vm.supportUrlError, isNotNull);
      expect(vm.isValid, isFalse);

      vm.setSupportUrl('https://focus.app/support');
      expect(vm.supportUrlError, isNull);
      expect(vm.isValid, isTrue);
    });

    test('filters built-in SDKs, validates custom SDKs, and preserves identity on Presets', () {
      final storage = _RecordingWebExportService();
      final vm = PolicyEditorViewModel(exportService: storage);
      addTearDown(vm.dispose);

      vm.setAppName('Arcade Dash');
      vm.setDevName('Pixel Craft');
      vm.setEmail('hi@pixelcraft.dev');

      vm.setSdkSearchQuery('admob');
      expect(vm.filteredBuiltInSdks.length, equals(1));
      expect(vm.filteredBuiltInSdks.first.id, equals('google_admob'));

      final badSdk = vm.addCustomSdk(
        name: 'BadSDK',
        category: SdkCategory.other,
        privacyUrl: 'javascript:alert(1)',
        legalSnippet: '',
      );
      expect(badSdk.success, isFalse);

      final goodSdk = vm.addCustomSdk(
        name: 'Adapty',
        category: SdkCategory.payments,
        privacyUrl: 'https://adapty.io/privacy',
        legalSnippet: 'Handles paywalls.',
      );
      expect(goodSdk.success, isTrue);
      expect(vm.config.customSdks.length, equals(1));

      final revBeforePreset = vm.formRevision;
      vm.applyPreset(PolicyPreset.zeroData);
      expect(vm.formRevision, greaterThan(revBeforePreset));
      expect(vm.config.appName, equals('Arcade Dash'));
      expect(vm.config.collectsNoData, isTrue);
      expect(vm.lastMutationWasTextInput, isFalse);

      vm.resetDraft();
      expect(storage.clearCount, equals(1));
      expect(vm.sdkSearchQuery, isEmpty);
      expect(vm.config.appName, equals(PolicyConfig.initial().appName));
    });
  });
}
