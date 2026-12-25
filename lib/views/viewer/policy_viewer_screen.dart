import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/policy_template_style.dart';
import '../../models/studio_types.dart';
import '../../viewmodels/viewer_viewmodel.dart';
import '../shared/document/natural_document_palette.dart';
import '../shared/document/natural_document_surface.dart';

/// Pure, natural HTML-like public reader screen (`/p/<slugId>` and `/view?d=...`).
///
/// Designed for end-users, Apple App Store Review, and Google Play Console:
/// - Uses ZERO Claymorphism (completely separate from the Privacly app studio UI).
/// - Contains ZERO Privacly branding, edit buttons, or toolbars.
class PolicyViewerScreen extends StatefulWidget {
  const PolicyViewerScreen({super.key});

  @override
  State<PolicyViewerScreen> createState() => _PolicyViewerScreenState();
}

class _PolicyViewerScreenState extends State<PolicyViewerScreen> {
  final Map<String, GlobalKey> _sectionKeys = {};

  GlobalKey _keyFor(String sectionId) => _sectionKeys.putIfAbsent(sectionId, GlobalKey.new);

  void _scrollToSection(String sectionId) {
    final targetContext = _sectionKeys[sectionId]?.currentContext;
    if (targetContext == null) return;
    Scrollable.ensureVisible(
      targetContext,
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      alignment: 0.05,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ViewerViewModel>();

    if (vm.isLoading) {
      return const Scaffold(
        backgroundColor: Color(0xFFF8FAFC),
        body: Center(
          child: SizedBox(
            width: 28,
            height: 28,
            child: CircularProgressIndicator(strokeWidth: 2.5, color: Color(0xFF2563EB)),
          ),
        ),
      );
    }

    if (vm.hasError) {
      return Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: Container(
                  padding: const EdgeInsets.all(32),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: const Color(0xFFE2E8F0)),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.description_outlined, color: Color(0xFF64748B), size: 36),
                      const SizedBox(height: 16),
                      const Text(
                        'Document Not Found',
                        style: TextStyle(
                          color: Color(0xFF0F172A),
                          fontSize: 20,
                          fontWeight: FontWeight.w700,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        vm.errorMessage ?? 'The requested legal document is unavailable.',
                        style: const TextStyle(
                          color: Color(0xFF475569),
                          fontSize: 14,
                          height: 1.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
    }

    final config = vm.config!;
    final doc = vm.activeDocument!;
    final style = config.templateStyle;
    final palette = NaturalDocumentPalette.resolve(context, style);
    final sectionKeyMap = {for (final s in doc.sections) s.id: _keyFor(s.id)};

    return Scaffold(
      backgroundColor: palette.pageBackground,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.symmetric(
            horizontal: 16,
            vertical: style.layoutStyle == PolicyLayoutStyle.minimalFlat ? 24 : 40,
          ),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 780),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (vm.canSwitchTabs)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 18),
                      child: Align(
                        alignment: Alignment.centerLeft,
                        child: Container(
                          padding: const EdgeInsets.all(4),
                          decoration: BoxDecoration(
                            color: palette.surfaceBackground,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: palette.borderColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              _NaturalTabButton(
                                label: 'Privacy Policy',
                                selected: vm.activeTab == ActiveDocTab.privacy,
                                palette: palette,
                                fontFamily: style.fontFamily,
                                onTap: () => vm.setActiveTab(ActiveDocTab.privacy),
                              ),
                              const SizedBox(width: 4),
                              _NaturalTabButton(
                                label: 'Terms & Conditions',
                                selected: vm.activeTab == ActiveDocTab.terms,
                                palette: palette,
                                fontFamily: style.fontFamily,
                                onTap: () => vm.setActiveTab(ActiveDocTab.terms),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  NaturalLegalDocumentSurface(
                    config: config,
                    document: doc,
                    palette: palette,
                    sectionKeys: sectionKeyMap,
                    onJumpToSection: _scrollToSection,
                    onOpenLink: vm.openExternalUrl,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NaturalTabButton extends StatelessWidget {
  final String label;
  final bool selected;
  final NaturalDocumentPalette palette;
  final PolicyFontFamily fontFamily;
  final VoidCallback onTap;

  const _NaturalTabButton({
    required this.label,
    required this.selected,
    required this.palette,
    required this.fontFamily,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: selected ? palette.accentColor : Colors.transparent,
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            label,
            style: NaturalDocumentPalette.textStyle(
              fontFamily,
              fontSize: 13.5,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? Colors.white : palette.mutedTextColor,
            ),
          ),
        ),
      ),
    );
  }
}
