import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/clay_decorations.dart';
import '../../core/theme/clay_theme.dart';
import '../../viewmodels/generator_viewmodel.dart';
import '../../viewmodels/viewer_viewmodel.dart';
import '../generator/widgets/clay_card.dart';
import '../generator/widgets/clay_chip.dart';
import '../generator/widgets/preview_pane.dart';

/// Distraction-free, mobile-friendly public reader screen (`/view?d=...`)
/// tailored for Apple App Store Review, Google Play Console, and end-users.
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
      duration: const Duration(milliseconds: 340),
      curve: Curves.easeOutCubic,
      alignment: 0.06,
    );
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ViewerViewModel>();

    if (vm.hasError) {
      return Scaffold(
        backgroundColor: ClayColors.canvas,
        body: SafeArea(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: ClayCard(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 56,
                        height: 56,
                        alignment: Alignment.center,
                        decoration: const ClayDecoration.danger(radius: 18, depth: 4, lift: 8),
                        child: const Icon(Icons.link_off_rounded, color: Colors.white, size: 28),
                      ),
                      const SizedBox(height: 18),
                      Text(
                        'Policy Link Unavailable',
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                              color: ClayColors.textPrimary,
                              fontWeight: FontWeight.w900,
                            ),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 8),
                      Text(
                        vm.errorMessage ?? 'Unable to read this policy link.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: ClayColors.textMuted),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 22),
                      ClayButton.primary(
                        label: 'Create a New Policy',
                        icon: Icons.add_rounded,
                        onPressed: () => Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false),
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

    final doc = vm.activeDocument!;
    final sectionKeyMap = {for (final s in doc.sections) s.id: _keyFor(s.id)};

    return Scaffold(
      backgroundColor: ClayColors.canvas,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 24, 16, 48),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: ClayDimensions.viewerMaxWidth),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Top document bar: Privacy/Terms tabs (when Both) + Print & Copy Link
                  Padding(
                    padding: const EdgeInsets.only(bottom: 16),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 12,
                      runSpacing: 12,
                      children: [
                        if (vm.canSwitchTabs)
                          ClaySegmented<ActiveDocTab>(
                            height: 40,
                            puckColor: ClayColors.primary,
                            selected: vm.activeTab,
                            onChanged: vm.setActiveTab,
                            segments: const [
                              ClaySegment(value: ActiveDocTab.privacy, label: 'Privacy Policy'),
                              ClaySegment(value: ActiveDocTab.terms, label: 'Terms & Conditions'),
                            ],
                          )
                        else
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            decoration: BoxDecoration(
                              color: ClayColors.clay,
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              vm.activeTab.label,
                              style: const TextStyle(
                                color: ClayColors.primary,
                                fontWeight: FontWeight.w800,
                                fontSize: ClayDimensions.fontSm,
                              ),
                            ),
                          ),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            ClayButton.neutral(
                              label: 'Copy Link',
                              icon: Icons.link_rounded,
                              size: ClayButtonSize.compact,
                              onPressed: () async {
                                final res = await vm.copyShareLink();
                                if (!context.mounted) return;
                                ClayToast.show(context, res.message, error: !res.success);
                              },
                            ),
                            ClayButton.neutral(
                              label: 'Print / PDF',
                              icon: Icons.print_rounded,
                              size: ClayButtonSize.compact,
                              onPressed: vm.printDocument,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),

                  // Clean distraction-free paper card
                  Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: MediaQuery.sizeOf(context).width < 600 ? 20 : 40,
                      vertical: 34,
                    ),
                    decoration: const ClayDecoration(
                      color: ClayColors.clay,
                      radius: ClayDimensions.radiusClayLg,
                      depth: ClayDimensions.clayDepth,
                      lift: ClayDimensions.clayLift,
                      shadowOpacity: 0.14,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Mobile-friendly quick-jump Table of Contents
                        if (doc.sections.length > 3) ...[
                          const ClayLabel('Jump to section'),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (var i = 0; i < doc.sections.length; i++)
                                ClayChip(
                                  label: '${i + 1}. ${doc.sections[i].title}',
                                  onTap: () => _scrollToSection(doc.sections[i].id),
                                ),
                            ],
                          ),
                          const SizedBox(height: 24),
                        ],
                        LegalDocumentView(
                          document: doc,
                          onOpenLink: vm.openExternalUrl,
                          sectionKeys: sectionKeyMap,
                        ),
                      ],
                    ),
                  ),

                  // Unobtrusive footer with "Duplicate in Privacly"
                  const SizedBox(height: 22),
                  Center(
                    child: Wrap(
                      alignment: WrapAlignment.center,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 14,
                      runSpacing: 8,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const PrivaclyLogoMark(size: 22),
                            const SizedBox(width: 8),
                            Text(
                              'Hosted zero-backend with Privacly',
                              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                                    color: ClayColors.textMuted,
                                    fontWeight: FontWeight.w700,
                                  ),
                            ),
                          ],
                        ),
                        ClayButton.neutral(
                          label: 'Duplicate in Privacly',
                          icon: Icons.edit_note_rounded,
                          size: ClayButtonSize.compact,
                          onPressed: () {
                            Navigator.of(context).pushNamedAndRemoveUntil(
                              vm.duplicatePath,
                              (_) => false,
                            );
                          },
                        ),
                      ],
                    ),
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
