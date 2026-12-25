import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/clay_theme.dart';
import '../../../models/policy_template_style.dart';
import '../../../viewmodels/policy_editor_viewmodel.dart';
import '../../shared/clay/clay.dart';
import '../../shared/document/natural_document_palette.dart';

/// Public Hosted Policy Template Style customizer (non-Claymorphism HTML page styling).
class TemplateBrandingSection extends StatefulWidget {
  const TemplateBrandingSection({super.key});

  @override
  State<TemplateBrandingSection> createState() => _TemplateBrandingSectionState();
}

class _TemplateBrandingSectionState extends State<TemplateBrandingSection>
    with AutomaticKeepAliveClientMixin {
  late final PolicyEditorViewModel _editor;
  late final TextEditingController _logoUrlCtrl;
  late final TextEditingController _headerTaglineCtrl;
  late final TextEditingController _footerNoteCtrl;
  int _lastSyncedRevision = -1;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    _editor = context.read<PolicyEditorViewModel>();
    _logoUrlCtrl = TextEditingController(text: _editor.templateStyle.logoUrl);
    _headerTaglineCtrl = TextEditingController(text: _editor.templateStyle.headerTagline);
    _footerNoteCtrl = TextEditingController(text: _editor.templateStyle.footerNote);
    _lastSyncedRevision = _editor.formRevision;
    _editor.addListener(_onEditorRevisionChanged);
  }

  void _onEditorRevisionChanged() {
    if (_lastSyncedRevision == _editor.formRevision) return;
    _lastSyncedRevision = _editor.formRevision;
    _logoUrlCtrl.text = _editor.templateStyle.logoUrl;
    _headerTaglineCtrl.text = _editor.templateStyle.headerTagline;
    _footerNoteCtrl.text = _editor.templateStyle.footerNote;
  }

  @override
  void dispose() {
    _editor.removeListener(_onEditorRevisionChanged);
    _logoUrlCtrl.dispose();
    _headerTaglineCtrl.dispose();
    _footerNoteCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final editor = _editor;

    return Selector<
        PolicyEditorViewModel,
        ({
          PolicyThemeMode themeMode,
          PolicyFontFamily fontFamily,
          PolicyLayoutStyle layoutStyle,
          String accentHex,
          bool showToc,
        })>(
      selector: (_, vm) => (
        themeMode: vm.templateStyle.themeMode,
        fontFamily: vm.templateStyle.fontFamily,
        layoutStyle: vm.templateStyle.layoutStyle,
        accentHex: vm.templateStyle.accentHex,
        showToc: vm.templateStyle.showTableOfContents,
      ),
      builder: (context, slice, _) {
        final normalizedHex = PolicyTemplateStyle.normalizeHex(slice.accentHex);

        return ClayCard(
          title: 'Hosted Page Template Style',
          subtitle: 'Clean, natural HTML style for /p/<slug> (zero Claymorphism, zero Privacly branding)',
          icon: Icons.palette_outlined,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const ClayLabel('Page Theme Mode'),
              ClaySegmented<PolicyThemeMode>(
                expand: true,
                puckColor: ClayColors.primary,
                selected: slice.themeMode,
                onChanged: editor.setTemplateThemeMode,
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
                selected: slice.fontFamily,
                onChanged: editor.setTemplateFontFamily,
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
                selected: slice.layoutStyle,
                onChanged: editor.setTemplateLayoutStyle,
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
                      selected: normalizedHex == preset.hex,
                      leadingDotColor: NaturalDocumentPalette.parseHexColor(preset.hex),
                      onTap: () => editor.setTemplateAccentHex(preset.hex),
                    ),
                ],
              ),
              const SizedBox(height: ClayDimensions.spacingLg),
              ClayToggle(
                value: slice.showToc,
                label: 'Show Table of Contents',
                subtitle: 'Adds quick-jump section links at the top of your public policy page',
                onChanged: editor.setTemplateShowToc,
              ),
              const SizedBox(height: 12),
              ClayField(
                controller: _logoUrlCtrl,
                label: 'App Icon / Logo URL (Optional)',
                hint: 'https://myapp.com/icon.png',
                keyboardType: TextInputType.url,
                onChanged: editor.setTemplateLogoUrl,
              ),
              const SizedBox(height: 12),
              ClayField(
                controller: _headerTaglineCtrl,
                label: 'Header Subtitle / Tagline (Optional)',
                hint: 'Official Legal Documentation & Privacy Center',
                onChanged: editor.setTemplateHeaderTagline,
              ),
              const SizedBox(height: 12),
              ClayField(
                controller: _footerNoteCtrl,
                label: 'Custom Footer / Copyright Line (Optional)',
                hint: '© 2026 Indie Studio LLC · Registered in Delaware, USA',
                onChanged: editor.setTemplateFooterNote,
              ),
            ],
          ),
        );
      },
    );
  }
}
