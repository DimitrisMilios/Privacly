import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:privacly/core/constants/legal_clauses.dart';
import 'package:privacly/core/services/url_codec_service.dart';
import 'package:privacly/main.dart';
import 'package:privacly/models/policy_config.dart';
import 'package:privacly/models/sdk_item.dart';
import 'package:privacly/viewmodels/generator_viewmodel.dart';
import 'package:privacly/viewmodels/viewer_viewmodel.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });
  group('UrlCodecService', () {
    const codec = UrlCodecService();

    test('round-trips full PolicyConfig including custom SDKs and flags', () {
      final original = PolicyConfig(
        appName: 'Mockuply Pro',
        devName: 'Dimitris Studio',
        email: 'privacy@mockuply.app',
        supportUrl: 'https://mockuply.web.app/support',
        effectiveDate: '2026-11-26',
        platforms: const {AppPlatform.ios, AppPlatform.android, AppPlatform.web},
        monetization: MonetizationModel.subscriptions,
        selectedSdkIds: const {'firebase_analytics', 'revenuecat', 'sentry'},
        customSdks: const [
          SdkItem(
            id: 'custom_0_adapty',
            name: 'Adapty',
            category: SdkCategory.payments,
            officialPrivacyUrl: 'https://adapty.io/privacy',
            legalSnippet: 'Manages subscription paywalls and receipts.',
            isCustom: true,
          ),
        ],
        permissions: const {'camera', 'notifications'},
        gdpr: true,
        ccpa: false,
        coppa: true,
        accountDeletion: true,
        docType: PolicyDocType.both,
        customClause: 'All disputes are governed by the laws of Greece.',
      );

      final encoded = codec.encode(original);
      expect(encoded.contains('='), isFalse);
      expect(encoded.length, lessThan(800));

      final decoded = codec.decode(encoded);
      expect(decoded, equals(original));
    });

    test('throws UrlCodecException on empty or corrupted payload', () {
      expect(() => codec.decode(''), throwsA(isA<UrlCodecException>()));
      expect(() => codec.decode('not-valid-zlib-data!!!'), throwsA(isA<UrlCodecException>()));
    });
  });

  group('LegalClauses', () {
    test('zero-data config omits third-party SDK section and declares zero-data', () {
      final config = PolicyConfig.zeroDataUtility(appName: 'Quiet Clock');
      final doc = LegalClauses.buildPrivacyPolicy(config);

      expect(doc.title, contains('Quiet Clock'));
      expect(doc.sections.any((s) => s.id == 'third-party-sdks'), isFalse);
      expect(doc.toMarkdown(), contains('do not collect, store, sell, or share'));
    });

    test('includes official SDK links, account deletion, and escapes HTML safely', () {
      final config = PolicyConfig.saasSubscription(appName: 'Notes <script>alert(1)</script>').copyWith(
        customSdks: const [
          SdkItem(
            id: 'custom_clerk',
            name: 'Clerk',
            category: SdkCategory.authAndCloud,
            officialPrivacyUrl: 'https://clerk.com/privacy',
            legalSnippet: 'Handles user authentication.',
            isCustom: true,
          ),
        ],
      );

      final html = LegalClauses.buildStandaloneHtml(config);
      expect(html, contains('https://www.revenuecat.com/privacy'));
      expect(html, contains('https://clerk.com/privacy'));
      expect(html, contains('Delete Account'));
      expect(html, isNot(contains('<script>alert(1)</script>')));
      expect(html, contains('&lt;script&gt;alert(1)&lt;/script&gt;'));
    });
  });

  group('ViewModels', () {
    test('GeneratorViewModel supports ?appName= prefill and validation', () {
      final vm = GeneratorViewModel(initialAppName: 'KursorQR');
      expect(vm.config.appName, equals('KursorQR'));
      expect(vm.isValid, isTrue);

      vm.setEmail('not-an-email');
      expect(vm.emailError, isNotNull);
      expect(vm.isValid, isFalse);

      vm.setEmail('hello@kursorqr.app');
      expect(vm.emailError, isNull);
      expect(vm.isValid, isTrue);
    });

    test('ViewerViewModel decodes hosted payload and supports tab switching', () {
      final gen = GeneratorViewModel(initialAppName: 'PrivaclyTest');
      final viewer = ViewerViewModel(rawPayload: gen.encodedPayload);

      expect(viewer.hasError, isFalse);
      expect(viewer.config?.appName, equals('PrivaclyTest'));
      expect(viewer.canSwitchTabs, isTrue);
      expect(viewer.activeDocument?.title, contains('Privacy Policy'));

      viewer.setActiveTab(ActiveDocTab.terms);
      expect(viewer.activeDocument?.title, contains('Terms & Conditions'));
    });

    test('ViewerViewModel handles invalid payload gracefully', () {
      final viewer = ViewerViewModel(rawPayload: 'corrupted_payload');
      expect(viewer.hasError, isTrue);
      expect(viewer.errorMessage, isNotNull);
    });
  });

  group('Widget smoke tests', () {
    testWidgets('PrivaclyApp renders GeneratorScreen on desktop without errors', (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const PrivaclyApp());
      await tester.pumpAndSettle();

      expect(find.text('Privacly'), findsOneWidget);
      expect(find.text('Copy Hosted Link'), findsOneWidget);
    });

    testWidgets('PrivaclyApp renders GeneratorScreen on mobile without overflow', (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const PrivaclyApp(initialRoute: '/?appName=MobileTestApp'));
      await tester.pumpAndSettle();

      expect(find.text('Privacly'), findsOneWidget);
      expect(find.text('Configure'), findsOneWidget);
      expect(find.text('Live Preview'), findsOneWidget);
    });

    testWidgets('PolicyViewerScreen renders decoded document on /view?d=...', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const codec = UrlCodecService();
      final payload = codec.encode(PolicyConfig.zeroDataUtility(appName: 'Pocket Vault'));

      await tester.pumpWidget(PrivaclyApp(initialRoute: '/view?d=$payload'));
      await tester.pumpAndSettle();

      expect(find.text('Pocket Vault — Privacy Policy'), findsOneWidget);
      expect(find.text('Duplicate in Privacly'), findsOneWidget);
    });

    testWidgets('PolicyViewerScreen shows recovery screen on corrupted /view?d=...', (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const PrivaclyApp(initialRoute: '/view?d=broken_payload'));
      await tester.pumpAndSettle();

      expect(find.text('Policy Link Unavailable'), findsOneWidget);
      expect(find.text('Create a New Policy'), findsOneWidget);
    });
  });
}
