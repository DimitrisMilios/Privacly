import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:privacly/core/constants/legal_clauses.dart';
import 'package:privacly/core/services/cloud_hosting_service.dart';
import 'package:privacly/core/services/local_hosting_adapter.dart';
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

    test('buildPublicDocumentJson emits structured schema for p.html and strips non-http(s) URLs', () {
      final config = PolicyConfig.saasSubscription(appName: 'SafeApp').copyWith(
        supportUrl: 'javascript:alert(1)',
        templateStyle: const PolicyTemplateStyle(
          themeMode: PolicyThemeMode.dark,
          fontFamily: PolicyFontFamily.serif,
          layoutStyle: PolicyLayoutStyle.minimalFlat,
          accentHex: '#059669',
          logoUrl: 'http://insecure.example.com/logo.png',
          headerTagline: 'Legal Portal',
          footerNote: '© 2026 SafeApp LLC',
          showTableOfContents: false,
        ),
        customSdks: const [
          SdkItem(
            id: 'custom_evil',
            name: 'EvilSDK',
            category: SdkCategory.other,
            officialPrivacyUrl: 'javascript:steal()',
            legalSnippet: 'Untrusted URL test.',
            isCustom: true,
          ),
        ],
      );

      final json = LegalClauses.buildPublicDocumentJson(config);
      expect(json['v'], equals(1));
      expect(json['appName'], equals('SafeApp'));
      expect(json['supportUrl'], equals(''));
      expect(json['docType'], equals('both'));

      final style = json['style'] as Map<String, dynamic>;
      expect(style['theme'], equals('dark'));
      expect(style['font'], equals('serif'));
      expect(style['layout'], equals('flat'));
      expect(style['accent'], equals('#059669'));
      expect(style['logoUrl'], equals(''));
      expect(style['toc'], isFalse);

      final privacy = json['privacy'] as Map<String, dynamic>;
      final sections = privacy['sections'] as List<dynamic>;
      expect(sections, isNotEmpty);
      final sdkSection = sections
          .cast<Map<String, dynamic>>()
          .firstWhere((s) => s['id'] == 'third-party-sdks');
      final links = (sdkSection['links'] as List<dynamic>).cast<Map<String, dynamic>>();
      final evilLink = links.firstWhere((l) => l['label'] == 'EvilSDK');
      expect(evilLink['url'], equals(''));
      expect(json['terms'], isA<Map<String, dynamic>>());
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

    test('CloudHostingService reuses freed slot, validates appName cap, and stores structured documentJson', () async {
      final adapter = LocalHostingAdapter();
      final service = CloudHostingService(backend: adapter);
      expect(service.isLiveCloud, isFalse);

      var user = await service.signInWithProvider(
        provider: AuthProviderType.google,
        customEmail: 'indie@studio.dev',
      );
      user = await service.recordLegalConsent(user);

      final restored = await service.restoreCurrentUser();
      expect(restored?.uid, equals(user.uid));
      expect(restored?.legalConsentAccepted, isTrue);

      // App Name > 120 chars must be rejected before writing to Firestore
      await expectLater(
        () => service.saveOrPublishProject(
          user: user,
          config: PolicyConfig.zeroDataUtility(appName: 'A' * 121),
        ),
        throwsA(isA<CloudHostingException>()),
      );

      final p1 = await service.saveOrPublishProject(
        user: user,
        config: PolicyConfig.zeroDataUtility(appName: 'App One'),
      );
      final p2 = await service.saveOrPublishProject(
        user: user,
        config: PolicyConfig.zeroDataUtility(appName: 'App Two'),
      );
      final p3 = await service.saveOrPublishProject(
        user: user,
        config: PolicyConfig.zeroDataUtility(appName: 'App Three'),
      );
      expect([p1.slotIndex, p2.slotIndex, p3.slotIndex], equals([1, 2, 3]));

      // Delete slot 2 -> next publish must reclaim slot 2 cleanly
      await service.deleteProject(user: user, slugId: p2.slugId);
      final pReclaimed = await service.saveOrPublishProject(
        user: user,
        config: PolicyConfig.firebaseAdMob(appName: 'Reclaimed App'),
      );
      expect(pReclaimed.slotIndex, equals(2));

      final storedDocJson = adapter.readStoredDocumentJson(pReclaimed.slugId);
      expect(storedDocJson, isNotNull);
      expect(storedDocJson, contains('"appName":"Reclaimed App"'));
    });

    test('GeneratorViewModel tracks hasUnsavedChanges and dispatches primary action cleanly', () async {
      final vm = GeneratorViewModel(initialAppName: 'SyncTest');
      expect(vm.isLiveCloudMode, isFalse);
      expect(vm.hasUnsavedChanges, isFalse);

      await vm.signIn(
        provider: AuthProviderType.google,
        email: 'sync@studio.dev',
        acceptLegalConsent: true,
      );

      final publishRes = await vm.publishUpdateOrCopyPrimaryAction();
      expect(publishRes.success, isTrue);
      expect(vm.hasUnsavedChanges, isFalse);

      // Synced click copies existing URL without creating a new slot
      final copyRes = await vm.publishUpdateOrCopyPrimaryAction();
      expect(copyRes.success, isTrue);
      expect(copyRes.message, contains('Copied'));
      expect(vm.hostedProjectCount, equals(1));

      vm.setAppName('SyncTest v2');
      expect(vm.hasUnsavedChanges, isTrue);

      final updateRes = await vm.publishUpdateOrCopyPrimaryAction();
      expect(updateRes.success, isTrue);
      expect(vm.hasUnsavedChanges, isFalse);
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

    testWidgets('PolicyViewerScreen renders Document Not Found recovery card on corrupted /view?d=', (tester) async {
      tester.view.physicalSize = const Size(1024, 768);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const PrivaclyApp(initialRoute: '/view?d=broken_payload'));
      await tester.pumpAndSettle();

      expect(find.text('Document Not Found'), findsOneWidget);
    });

    testWidgets('Sign-In modal displays OAuth buttons, Local Preview notice, and opens 5-slot dashboard after login',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      await tester.pumpWidget(const PrivaclyApp());
      await tester.pumpAndSettle();

      await tester.tap(find.text('Sign In (Google / GitHub)'));
      await tester.pumpAndSettle();

      expect(find.text('Continue with Google'), findsOneWidget);
      expect(find.text('Continue with GitHub'), findsOneWidget);
      expect(find.textContaining('Local Preview Mode'), findsOneWidget);

      await tester.tap(find.text('Continue with Google'));
      await tester.pumpAndSettle();

      expect(find.text('Projects (0/5)'), findsOneWidget);
      await tester.tap(find.text('Projects (0/5)'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Free Plan Quota: 0 of 5 Projects Used'), findsOneWidget);
    });
  });
}
