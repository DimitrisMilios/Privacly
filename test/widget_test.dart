import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:privacly/core/constants/legal_clauses.dart';
import 'package:privacly/core/services/cloud_hosting_service.dart';
import 'package:privacly/core/services/url_codec_service.dart';
import 'package:privacly/main.dart';
import 'package:privacly/models/policy_config.dart';
import 'package:privacly/models/policy_template_style.dart';
import 'package:privacly/models/sdk_item.dart';
import 'package:privacly/viewmodels/generator_viewmodel.dart';
import 'package:privacly/viewmodels/viewer_viewmodel.dart';

void main() {
  setUpAll(() {
    GoogleFonts.config.allowRuntimeFetching = false;
  });

  setUp(() {
    CloudHostingService.clearMemoryStoreForTests();
  });

  group('UrlCodecService & PolicyTemplateStyle', () {
    const codec = UrlCodecService();

    test('round-trips full PolicyConfig including custom SDKs, flags, and natural templateStyle', () {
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
        templateStyle: const PolicyTemplateStyle(
          themeMode: PolicyThemeMode.dark,
          fontFamily: PolicyFontFamily.serif,
          layoutStyle: PolicyLayoutStyle.minimalFlat,
          accentHex: '#059669',
          logoUrl: 'https://mockuply.app/icon.png',
          headerTagline: 'Official Legal Center',
          footerNote: '© 2026 Dimitris Studio. All rights reserved.',
          showTableOfContents: false,
        ),
      );

      final encoded = codec.encode(original);
      expect(encoded.contains('='), isFalse);
      expect(encoded.length, lessThan(900));

      final decoded = codec.decode(encoded);
      expect(decoded, equals(original));
      expect(decoded.templateStyle.fontFamily, equals(PolicyFontFamily.serif));
      expect(decoded.templateStyle.accentHex, equals('#059669'));
    });

    test('throws UrlCodecException on empty or corrupted payload', () {
      expect(() => codec.decode(''), throwsA(isA<UrlCodecException>()));
      expect(() => codec.decode('not-valid-zlib-data!!!'), throwsA(isA<UrlCodecException>()));
    });
  });

  group('LegalClauses & Natural HTML Generator', () {
    test('zero-data config omits third-party SDK section and declares zero-data', () {
      final config = PolicyConfig.zeroDataUtility(appName: 'Quiet Clock');
      final doc = LegalClauses.buildPrivacyPolicy(config);

      expect(doc.title, contains('Quiet Clock'));
      expect(doc.sections.any((s) => s.id == 'third-party-sdks'), isFalse);
      expect(doc.toMarkdown(), contains('do not collect, store, sell, or share'));
    });

    test('generates natural HTML with zero Privacly branding and escapes XSS safely', () {
      final config = PolicyConfig.saasSubscription(appName: 'Notes <script>alert(1)</script>').copyWith(
        templateStyle: const PolicyTemplateStyle(
          accentHex: '#059669',
          footerNote: '© 2026 My Own Company LLC',
        ),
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
      expect(html, contains('#059669'));
      expect(html, contains('© 2026 My Own Company LLC'));
      expect(html, isNot(contains('Generated with Privacly')));
      expect(html, isNot(contains('<script>alert(1)</script>')));
      expect(html, contains('&lt;script&gt;alert(1)&lt;/script&gt;'));
    });
  });

  group('5-Project Cloud Hosting, Auth & Legal Consent Shield', () {
    test('requires login and mandatory legal consent before publishing, and enforces 5-project max limit', () async {
      final vm = GeneratorViewModel(initialAppName: 'App One');

      // 1. Cannot publish without login
      final unauthRes = await vm.publishOrUpdateHostedPolicy();
      expect(unauthRes.success, isFalse);
      expect(unauthRes.requiresAuth, isTrue);

      // 2. Sign in with GitHub without accepting legal consent yet
      await vm.signIn(
        provider: AuthProviderType.github,
        email: 'dimitris@github.com',
        displayName: 'Dimitris',
        acceptLegalConsent: false,
      );
      expect(vm.isSignedIn, isTrue);
      expect(vm.hasAcceptedLegalConsent, isFalse);

      final noConsentRes = await vm.publishOrUpdateHostedPolicy();
      expect(noConsentRes.success, isFalse);
      expect(noConsentRes.requiresLegalConsent, isTrue);

      // 3. Accept legal disclaimer
      await vm.acceptLegalDisclaimer();
      expect(vm.hasAcceptedLegalConsent, isTrue);

      // 4. Publish 5 distinct projects (Slots 1..5)
      for (var i = 1; i <= 5; i++) {
        vm.startNewProjectDraft();
        vm.setAppName('Indie App $i');
        final res = await vm.publishOrUpdateHostedPolicy();
        expect(res.success, isTrue);
        expect(vm.hostedProjectCount, equals(i));
      }

      // 5. Attempting a 6th project is strictly blocked
      vm.startNewProjectDraft();
      vm.setAppName('Indie App 6 Overflow');
      final sixthRes = await vm.publishOrUpdateHostedPolicy();
      expect(sixthRes.success, isFalse);
      expect(sixthRes.message, contains('limit of 5'));
      expect(vm.hostedProjectCount, equals(5));

      // 6. Updating an existing project in-place succeeds and keeps the same /p/<slug> URL
      final slot1Project = vm.hostedProjects.first;
      vm.selectHostedProject(slot1Project);
      vm.setAppName('Indie App 1 Updated');
      final updateRes = await vm.publishOrUpdateHostedPolicy();
      expect(updateRes.success, isTrue);
      expect(vm.activeProjectSlugId, equals(slot1Project.slugId));

      // 7. Public viewer loads /p/<slug> without any login or edit buttons
      final publicViewer = ViewerViewModel(slugId: slot1Project.slugId);
      await Future<void>.delayed(Duration.zero);
      expect(publicViewer.hasError, isFalse);
      expect(publicViewer.config?.appName, equals('Indie App 1 Updated'));

      // 8. One-click Account & Policy Deletion erases everything
      final deleteAllRes = await vm.deleteAccountAndAllHostedPolicies();
      expect(deleteAllRes.success, isTrue);
      expect(vm.isSignedIn, isFalse);
      expect(vm.hostedProjectCount, equals(0));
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
      expect(find.text('Publish & Copy /p/ Link'), findsOneWidget);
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

    testWidgets('PolicyViewerScreen renders clean natural document with zero Privacly edit buttons', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      const codec = UrlCodecService();
      final payload = codec.encode(PolicyConfig.zeroDataUtility(appName: 'Pocket Vault'));

      await tester.pumpWidget(PrivaclyApp(initialRoute: '/view?d=$payload'));
      await tester.pumpAndSettle();

      expect(find.text('Pocket Vault — Privacy Policy'), findsOneWidget);
      // Verify zero Privacly branding or edit buttons on public viewer page
      expect(find.text('Duplicate in Privacly'), findsNothing);
      expect(find.text('Hosted zero-backend with Privacly'), findsNothing);
    });

    testWidgets('PrivaclyLegalScreen renders liability shield at /legal', (tester) async {
      tester.view.physicalSize = const Size(1280, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const PrivaclyApp(initialRoute: '/legal'));
      await tester.pumpAndSettle();

      expect(find.text('Open-Source Liability Shield & Terms of Service'), findsOneWidget);
      expect(find.textContaining('No Legal Advice'), findsWidgets);
    });
  });
}
