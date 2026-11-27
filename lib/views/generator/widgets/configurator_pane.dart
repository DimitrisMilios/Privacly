import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/constants/legal_clauses.dart';
import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_theme.dart';
import '../../../models/policy_config.dart';
import '../../../models/policy_template_style.dart';
import '../../../models/sdk_item.dart';
import '../../../viewmodels/generator_viewmodel.dart';
import '../../viewer/policy_viewer_screen.dart';
import 'clay_card.dart';
import 'clay_chip.dart';

/// Left-hand scrollable clay configurator form.
///
/// Strictly declarative UI: delegates every state change to [GeneratorViewModel].
class ConfiguratorPane extends StatefulWidget {
  const ConfiguratorPane({super.key});

  @override
  State<ConfiguratorPane> createState() => _ConfiguratorPaneState();
}

class _ConfiguratorPaneState extends State<ConfiguratorPane> {
  late final TextEditingController _appNameCtrl;
  late final TextEditingController _devNameCtrl;
  late final TextEditingController _emailCtrl;
  late final TextEditingController _supportUrlCtrl;
  late final TextEditingController _effectiveDateCtrl;
  late final TextEditingController _customClauseCtrl;
  late final TextEditingController _sdkSearchCtrl;
  late final TextEditingController _logoUrlCtrl;
  late final TextEditingController _headerTaglineCtrl;
  late final TextEditingController _footerNoteCtrl;

  // Inline "Add Custom SDK" form controllers.
  bool _showCustomSdkForm = false;
  SdkCategory _customSdkCategory = SdkCategory.other;
  late final TextEditingController _customSdkNameCtrl;
  late final TextEditingController _customSdkUrlCtrl;
  late final TextEditingController _customSdkSnippetCtrl;

  int _lastSyncedRevision = -1;

  @override
  void initState() {
    super.initState();
    final vm = context.read<GeneratorViewModel>();
    _appNameCtrl = TextEditingController(text: vm.config.appName);
    _devNameCtrl = TextEditingController(text: vm.config.devName);
    _emailCtrl = TextEditingController(text: vm.config.email);
    _supportUrlCtrl = TextEditingController(text: vm.config.supportUrl);
    _effectiveDateCtrl = TextEditingController(text: vm.config.effectiveDate);
    _customClauseCtrl = TextEditingController(text: vm.config.customClause);
    _sdkSearchCtrl = TextEditingController(text: vm.sdkSearchQuery);
    _logoUrlCtrl = TextEditingController(text: vm.templateStyle.logoUrl);
    _headerTaglineCtrl = TextEditingController(text: vm.templateStyle.headerTagline);
    _footerNoteCtrl = TextEditingController(text: vm.templateStyle.footerNote);
    _customSdkNameCtrl = TextEditingController();
    _customSdkUrlCtrl = TextEditingController();
    _customSdkSnippetCtrl = TextEditingController();
    _lastSyncedRevision = vm.formRevision;
  }

  void _syncControllersIfRevisionChanged(GeneratorViewModel vm) {
    if (_lastSyncedRevision == vm.formRevision) return;
    _lastSyncedRevision = vm.formRevision;
    _appNameCtrl.text = vm.config.appName;
    _devNameCtrl.text = vm.config.devName;
    _emailCtrl.text = vm.config.email;
    _supportUrlCtrl.text = vm.config.supportUrl;
    _effectiveDateCtrl.text = vm.config.effectiveDate;
    _customClauseCtrl.text = vm.config.customClause;
    _sdkSearchCtrl.text = vm.sdkSearchQuery;
    _logoUrlCtrl.text = vm.templateStyle.logoUrl;
    _headerTaglineCtrl.text = vm.templateStyle.headerTagline;
    _footerNoteCtrl.text = vm.templateStyle.footerNote;
  }

  @override
  void dispose() {
    _appNameCtrl.dispose();
    _devNameCtrl.dispose();
    _emailCtrl.dispose();
    _supportUrlCtrl.dispose();
    _effectiveDateCtrl.dispose();
    _customClauseCtrl.dispose();
    _sdkSearchCtrl.dispose();
    _logoUrlCtrl.dispose();
    _headerTaglineCtrl.dispose();
    _footerNoteCtrl.dispose();
    _customSdkNameCtrl.dispose();
    _customSdkUrlCtrl.dispose();
    _customSdkSnippetCtrl.dispose();
    super.dispose();
  }

  void _handleAddCustomSdk(GeneratorViewModel vm) {
    final result = vm.addCustomSdk(
      name: _customSdkNameCtrl.text,
      category: _customSdkCategory,
      privacyUrl: _customSdkUrlCtrl.text,
      legalSnippet: _customSdkSnippetCtrl.text,
    );
    ClayToast.show(context, result.message, error: !result.success);
    if (result.success) {
      _customSdkNameCtrl.clear();
      _customSdkUrlCtrl.clear();
      _customSdkSnippetCtrl.clear();
      setState(() {
        _customSdkCategory = SdkCategory.other;
        _showCustomSdkForm = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GeneratorViewModel>();
    _syncControllersIfRevisionChanged(vm);
    final config = vm.config;

    return ListView(
      padding: const EdgeInsets.only(bottom: 130),
      children: [
        // 1. Quick-start presets strip
        ClayCard(
          title: 'Quick-Start Presets',
          subtitle: 'Pick a common indie stack, then fine-tune below',
          icon: Icons.auto_awesome_rounded,
          padding: const EdgeInsets.all(ClayDimensions.spacingLg),
          child: Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              for (final preset in PolicyPreset.values)
                ClayChip(
                  label: preset.label,
                  icon: switch (preset) {
                    PolicyPreset.zeroData => Icons.shield_outlined,
                    PolicyPreset.firebaseAdMob => Icons.campaign_rounded,
                    PolicyPreset.saasSubscription => Icons.workspace_premium_rounded,
                  },
                  onTap: () {
                    vm.applyPreset(preset);
                    ClayToast.show(context, 'Applied "${preset.label}" preset.');
                  },
                ),
            ],
          ),
        ),
        const SizedBox(height: ClayDimensions.spacingXl),

        // 2. Document Type & App Identity
        ClayCard(
          title: 'App Identity & Document Scope',
          subtitle: 'Required details for App Store Connect & Google Play Console',
          icon: Icons.badge_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ClayLabel('Documents to Generate & Host'),
              ClaySegmented<PolicyDocType>(
                expand: true,
                puckColor: ClayColors.primary,
                selected: config.docType,
                onChanged: vm.setDocType,
                segments: const [
                  ClaySegment(value: PolicyDocType.privacyPolicy, label: 'Privacy'),
                  ClaySegment(value: PolicyDocType.termsAndConditions, label: 'Terms'),
                  ClaySegment(value: PolicyDocType.both, label: 'Both (Tabbed)'),
                ],
              ),
              const SizedBox(height: ClayDimensions.spacingLg),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 460;
                  final appField = ClayField(
                    controller: _appNameCtrl,
                    label: 'App Name *',
                    hint: 'e.g. Mockuply',
                    errorText: vm.appNameError,
                    onChanged: vm.setAppName,
                  );
                  final devField = ClayField(
                    controller: _devNameCtrl,
                    label: 'Developer / Studio *',
                    hint: 'e.g. Dimitris Milios',
                    errorText: vm.devNameError,
                    onChanged: vm.setDevName,
                  );
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(child: appField),
                        const SizedBox(width: 14),
                        Expanded(child: devField),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      appField,
                      const SizedBox(height: 14),
                      devField,
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              LayoutBuilder(
                builder: (context, constraints) {
                  final wide = constraints.maxWidth >= 460;
                  final emailField = ClayField(
                    controller: _emailCtrl,
                    label: 'Contact / Support Email *',
                    hint: 'support@myapp.com',
                    keyboardType: TextInputType.emailAddress,
                    errorText: vm.emailError,
                    onChanged: vm.setEmail,
                  );
                  final dateField = ClayField(
                    controller: _effectiveDateCtrl,
                    label: 'Effective Date',
                    hint: 'YYYY-MM-DD',
                    onChanged: vm.setEffectiveDate,
                  );
                  if (wide) {
                    return Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(flex: 3, child: emailField),
                        const SizedBox(width: 14),
                        Expanded(flex: 2, child: dateField),
                      ],
                    );
                  }
                  return Column(
                    children: [
                      emailField,
                      const SizedBox(height: 14),
                      dateField,
                    ],
                  );
                },
              ),
              const SizedBox(height: 14),
              ClayField(
                controller: _supportUrlCtrl,
                label: 'Support Website URL (Optional)',
                hint: 'https://myapp.com/support',
                keyboardType: TextInputType.url,
                errorText: vm.supportUrlError,
                onChanged: vm.setSupportUrl,
              ),
            ],
          ),
        ),
        const SizedBox(height: ClayDimensions.spacingXl),

        // 3. Platforms & Monetization
        ClayCard(
          title: 'Platforms & Monetization',
          subtitle: 'Tailors Apple App Store, Google Play & subscription disclosures',
          icon: Icons.devices_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ClayLabel('Distribution Platforms'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final platform in AppPlatform.values)
                    ClayChip(
                      label: platform.label,
                      selected: config.platforms.contains(platform),
                      onTap: () => vm.togglePlatform(platform),
                    ),
                ],
              ),
              const SizedBox(height: ClayDimensions.spacingLg),
              const ClayLabel('Pricing & Billing Model'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final model in MonetizationModel.values)
                    ClayChip(
                      label: model.label,
                      selected: config.monetization == model,
                      useOliveAccent: true,
                      onTap: () => vm.setMonetization(model),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: ClayDimensions.spacingXl),

        // 4. Third-Party SDKs & Custom SDK Adder
        ClayCard(
          title: 'Third-Party SDKs & Services',
          subtitle: config.hasThirdPartySdks
              ? '${config.selectedSdkIds.length + config.customSdks.length} selected — official privacy links auto-included'
              : 'None selected — generates a Zero-Data privacy declaration',
          icon: Icons.extension_rounded,
          trailing: ClayButton.neutral(
            label: _showCustomSdkForm ? 'Cancel' : 'Custom SDK',
            icon: _showCustomSdkForm ? Icons.close_rounded : Icons.add_rounded,
            size: ClayButtonSize.compact,
            onPressed: () => setState(() => _showCustomSdkForm = !_showCustomSdkForm),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (_showCustomSdkForm) ...[
                Container(
                  padding: const EdgeInsets.all(16),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: const ClayDecoration.well(
                    color: ClayColors.claySoft,
                    radius: ClayDimensions.radiusClay,
                    depth: 4,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Add Custom Third-Party SDK',
                        style: TextStyle(
                          color: ClayColors.textPrimary,
                          fontWeight: FontWeight.w800,
                          fontSize: ClayDimensions.fontMd,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ClayField(
                        controller: _customSdkNameCtrl,
                        label: 'SDK / Service Name *',
                        hint: 'e.g. Algolia, Clerk, Adapty',
                      ),
                      const SizedBox(height: 12),
                      ClayField(
                        controller: _customSdkUrlCtrl,
                        label: 'Official Privacy Policy URL',
                        hint: 'https://provider.com/privacy',
                        keyboardType: TextInputType.url,
                      ),
                      const SizedBox(height: 12),
                      ClayField(
                        controller: _customSdkSnippetCtrl,
                        label: 'Data Usage Summary (Optional)',
                        hint: 'Briefly describe what data this service processes',
                        maxLines: 2,
                      ),
                      const SizedBox(height: 12),
                      const ClayLabel('Category'),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final cat in SdkCategory.values)
                            ClayChip(
                              label: cat.label,
                              selected: _customSdkCategory == cat,
                              useOliveAccent: true,
                              onTap: () => setState(() => _customSdkCategory = cat),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Align(
                        alignment: Alignment.centerRight,
                        child: ClayButton.primary(
                          label: 'Add SDK to Policy',
                          icon: Icons.add_circle_outline_rounded,
                          size: ClayButtonSize.compact,
                          onPressed: () => _handleAddCustomSdk(vm),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (config.customSdks.isNotEmpty) ...[
                const ClayLabel('Custom SDKs'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final custom in config.customSdks)
                      ClayChip(
                        label: custom.name,
                        tag: custom.category.label,
                        selected: true,
                        useOliveAccent: true,
                        onDelete: () => vm.removeCustomSdk(custom.id),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              ClayField(
                controller: _sdkSearchCtrl,
                hint: 'Filter SDKs (Firebase, AdMob, RevenueCat, Sentry...)',
                prefix: const Icon(Icons.search_rounded, size: 18, color: ClayColors.textMuted),
                suffix: vm.sdkSearchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 16, color: ClayColors.textMuted),
                        onPressed: () {
                          _sdkSearchCtrl.clear();
                          vm.setSdkSearchQuery('');
                        },
                      )
                    : null,
                onChanged: vm.setSdkSearchQuery,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final sdk in vm.filteredBuiltInSdks)
                    ClayChip(
                      label: sdk.name,
                      tag: sdk.category.label,
                      selected: config.selectedSdkIds.contains(sdk.id),
                      onTap: () => vm.toggleSdk(sdk.id),
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: ClayDimensions.spacingXl),

        // 5. Device Permissions
        ClayCard(
          title: 'Device Permissions',
          subtitle: 'Only toggle OS permissions your app actually prompts for',
          icon: Icons.perm_device_information_rounded,
          child: Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final perm in LegalClauses.builtInPermissions)
                ClayChip(
                  label: perm.label,
                  selected: config.permissions.contains(perm.id),
                  onTap: () => vm.togglePermission(perm.id),
                ),
            ],
          ),
        ),
        const SizedBox(height: ClayDimensions.spacingXl),

        // 6. Regional Compliance & Custom Clauses
        ClayCard(
          title: 'Compliance & Custom Clauses',
          subtitle: 'Regional legal blocks and App Store / Google Play mandates',
          icon: Icons.gavel_rounded,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClayToggle(
                value: config.gdpr,
                label: 'GDPR Compliance',
                badge: 'EU / UK',
                subtitle: 'Includes EEA/UK data subject rights, lawful basis & supervisory authority notice',
                onChanged: vm.setGdpr,
              ),
              const SizedBox(height: 6),
              ClayToggle(
                value: config.ccpa,
                label: 'CCPA / CPRA Compliance',
                badge: 'California',
                subtitle: 'Includes California right to know, delete, no-sale notice & non-discrimination',
                onChanged: vm.setCcpa,
              ),
              const SizedBox(height: 6),
              ClayToggle(
                value: config.coppa,
                label: 'Children\'s Privacy (COPPA)',
                badge: 'Under 13',
                subtitle: 'Declares the app is not directed to children under 13 and provides parental contact',
                onChanged: vm.setCoppa,
              ),
              const SizedBox(height: 6),
              ClayToggle(
                value: config.accountDeletion,
                label: 'Account & Data Deletion',
                badge: 'Apple & Play',
                subtitle: 'Required by Apple Guideline 5.1.1(v) & Google Play Data Safety if accounts exist',
                onChanged: vm.setAccountDeletion,
              ),
              const SizedBox(height: ClayDimensions.spacingLg),
              ClayField(
                controller: _customClauseCtrl,
                label: 'Custom Additional Clauses (Optional)',
                hint: 'Add extra disclosures, refund notes, open-source licenses, or jurisdiction terms...',
                minLines: 3,
                maxLines: 6,
                onChanged: vm.setCustomClause,
              ),
            ],
          ),
        ),
        const SizedBox(height: ClayDimensions.spacingXl),

        // 7. Hosted Public Page Template Design (Natural Non-Claymorphism Styling)
        ClayCard(
          title: 'Hosted Page Template & Branding',
          subtitle: 'Clean, natural HTML style for /p/<slug> (zero Claymorphism, zero Privacly branding)',
          icon: Icons.palette_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ClayLabel('Page Theme Mode'),
              ClaySegmented<PolicyThemeMode>(
                expand: true,
                puckColor: ClayColors.primary,
                selected: vm.templateStyle.themeMode,
                onChanged: vm.setTemplateThemeMode,
                segments: [
                  for (final mode in PolicyThemeMode.values)
                    ClaySegment(value: mode, label: mode.label),
                ],
              ),
              const SizedBox(height: ClayDimensions.spacingLg),
              const ClayLabel('Typography Style'),
              ClaySegmented<PolicyFontFamily>(
                expand: true,
                puckColor: ClayColors.primary,
                selected: vm.templateStyle.fontFamily,
                onChanged: vm.setTemplateFontFamily,
                segments: [
                  for (final f in PolicyFontFamily.values)
                    ClaySegment(value: f, label: f.label),
                ],
              ),
              const SizedBox(height: ClayDimensions.spacingLg),
              const ClayLabel('Document Container Layout'),
              ClaySegmented<PolicyLayoutStyle>(
                expand: true,
                puckColor: ClayColors.primary,
                selected: vm.templateStyle.layoutStyle,
                onChanged: vm.setTemplateLayoutStyle,
                segments: [
                  for (final l in PolicyLayoutStyle.values)
                    ClaySegment(value: l, label: l.label),
                ],
              ),
              const SizedBox(height: ClayDimensions.spacingLg),
              const ClayLabel('Brand Accent Color'),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final preset in PolicyTemplateStyle.accentPresets)
                    ClayChip(
                      label: preset.label,
                      selected: PolicyTemplateStyle.normalizeHex(vm.templateStyle.accentHex) == preset.hex,
                      leadingDotColor: NaturalDocumentPalette.parseHexColor(preset.hex),
                      onTap: () => vm.setTemplateAccentHex(preset.hex),
                    ),
                ],
              ),
              const SizedBox(height: ClayDimensions.spacingLg),
              ClayToggle(
                value: vm.templateStyle.showTableOfContents,
                label: 'Show Table of Contents',
                subtitle: 'Adds quick-jump section links at the top of your public policy page',
                onChanged: vm.setTemplateShowToc,
              ),
              const SizedBox(height: 12),
              ClayField(
                controller: _logoUrlCtrl,
                label: 'App Icon / Logo URL (Optional)',
                hint: 'https://myapp.com/icon.png',
                keyboardType: TextInputType.url,
                onChanged: vm.setTemplateLogoUrl,
              ),
              const SizedBox(height: 12),
              ClayField(
                controller: _headerTaglineCtrl,
                label: 'Header Subtitle / Tagline (Optional)',
                hint: 'Official Legal Documentation & Privacy Center',
                onChanged: vm.setTemplateHeaderTagline,
              ),
              const SizedBox(height: 12),
              ClayField(
                controller: _footerNoteCtrl,
                label: 'Custom Footer / Copyright Line (Optional)',
                hint: '© 2026 Indie Studio LLC · Registered in Delaware, USA',
                onChanged: vm.setTemplateFooterNote,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
