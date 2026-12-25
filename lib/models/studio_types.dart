/// Preview rendering modes available in the Studio preview pane.
enum PreviewFormat {
  rendered('Rendered'),
  markdown('Markdown'),
  html('HTML');

  final String label;
  const PreviewFormat(this.label);
}

/// Active legal document tab when both Privacy Policy and Terms & Conditions
/// are enabled for a Policy Configuration.
enum ActiveDocTab {
  privacy('Privacy Policy'),
  terms('Terms & Conditions');

  final String label;
  const ActiveDocTab(this.label);
}

/// Curated indie app Presets for quickly seeding a Policy Configuration.
enum PolicyPreset {
  zeroData('Zero-Data Utility'),
  firebaseAdMob('Firebase + AdMob'),
  saasSubscription('SaaS / Subscription');

  final String label;
  const PolicyPreset(this.label);
}

/// Outcome returned by Studio ViewModel actions (export, hosting, custom SDKs).
class ActionResult {
  final bool success;
  final String message;
  final bool requiresAuth;
  final bool requiresLegalConsent;

  const ActionResult({
    required this.success,
    required this.message,
    this.requiresAuth = false,
    this.requiresLegalConsent = false,
  });
}
