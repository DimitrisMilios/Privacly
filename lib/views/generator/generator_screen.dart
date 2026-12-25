import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/clay_theme.dart';
import '../../viewmodels/generator_viewmodel.dart';
import '../shared/clay/clay.dart';
import 'widgets/auth_projects_modal.dart';
import 'widgets/configurator_pane.dart';
import 'widgets/export_dock.dart';
import 'widgets/preview_pane.dart';

/// Main responsive split-screen Generator Studio (`/`).
class GeneratorScreen extends StatefulWidget {
  const GeneratorScreen({super.key});

  @override
  State<GeneratorScreen> createState() => _GeneratorScreenState();
}

class _GeneratorScreenState extends State<GeneratorScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final msg = context.read<GeneratorViewModel>().consumeInitialBannerMessage();
      if (msg != null) {
        ClayToast.show(context, msg);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GeneratorViewModel>();

    return Scaffold(
      backgroundColor: ClayColors.canvas,
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                // Floating clay top navbar
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: ClayDimensions.maxContentWidth),
                      child: ClayPanel(
                        height: ClayDimensions.navbarHeight,
                        radius: ClayDimensions.radiusClayXl,
                        padding: const EdgeInsets.symmetric(horizontal: 20),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final showTagline = constraints.maxWidth >= 760;
                            final showFullLabels = constraints.maxWidth >= 560;
                            final isUltraCompact = constraints.maxWidth < 380;

                            return Row(
                              children: [
                                PrivaclyLogoMark(size: isUltraCompact ? 34 : 40),
                                SizedBox(width: isUltraCompact ? 8 : 12),
                                const Text(
                                  'Privacly',
                                  style: TextStyle(
                                    color: ClayColors.textPrimary,
                                    fontSize: ClayDimensions.fontXl,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -0.6,
                                  ),
                                ),
                                if (showTagline) ...[
                                  const SizedBox(width: 12),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: ClayColors.primarySoft,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                    child: const Text(
                                      'Free Open-Source Policy Host',
                                      style: TextStyle(
                                        color: ClayColors.primaryDeep,
                                        fontSize: ClayDimensions.fontSm,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ),
                                ],
                                const Spacer(),
                                if (showTagline) ...[
                                  ClayButton.neutral(
                                    label: 'Legal Shield',
                                    icon: Icons.gavel_rounded,
                                    size: ClayButtonSize.compact,
                                    onPressed: () => Navigator.of(context).pushNamed('/legal'),
                                  ),
                                  const SizedBox(width: 8),
                                ] else if (!isUltraCompact) ...[
                                  Tooltip(
                                    message: 'Platform Terms & Liability Shield (/legal)',
                                    child: IconButton(
                                      padding: EdgeInsets.zero,
                                      constraints: const BoxConstraints.tightFor(width: 34, height: 34),
                                      icon: const Icon(Icons.gavel_rounded, size: 18, color: ClayColors.olive),
                                      onPressed: () => Navigator.of(context).pushNamed('/legal'),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                ],
                                ClayButton(
                                  variant: vm.isSignedIn ? ClayButtonVariant.olive : ClayButtonVariant.primary,
                                  label: vm.isSignedIn
                                      ? (showFullLabels
                                          ? 'Projects (${vm.hostedProjectCount}/${vm.maxProjects})'
                                          : '${vm.hostedProjectCount}/${vm.maxProjects}')
                                      : (showFullLabels ? 'Sign In (Google / GitHub)' : 'Login'),
                                  icon: vm.isSignedIn ? Icons.folder_copy_rounded : Icons.login_rounded,
                                  size: ClayButtonSize.compact,
                                  onPressed: () => AuthProjectsDialogs.showAccountOrProjectsModal(context),
                                ),
                                if (!isUltraCompact) ...[
                                  const SizedBox(width: 8),
                                  ClayButton.neutral(
                                    label: showFullLabels ? 'Reset Draft' : 'Reset',
                                    icon: Icons.refresh_rounded,
                                    size: ClayButtonSize.compact,
                                    onPressed: () {
                                      vm.resetDraft();
                                      ClayToast.show(context, 'Reset to a fresh draft.');
                                    },
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),

                // Main responsive studio workspace
                Expanded(
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: ClayDimensions.maxContentWidth),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 16),
                        child: LayoutBuilder(
                          builder: (context, constraints) {
                            final isDesktop = constraints.maxWidth >= ClayDimensions.desktopBreakpoint;

                            if (isDesktop) {
                              return const Row(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Expanded(flex: 46, child: ConfiguratorPane()),
                                  SizedBox(width: 22),
                                  Expanded(flex: 54, child: PreviewPane()),
                                ],
                              );
                            }

                            return Column(
                              children: [
                                Padding(
                                  padding: const EdgeInsets.only(bottom: 12),
                                  child: ClaySegmented<int>(
                                    expand: true,
                                    puckColor: ClayColors.primary,
                                    selected: vm.mobilePaneIndex,
                                    onChanged: vm.setMobilePaneIndex,
                                    segments: const [
                                      ClaySegment(value: 0, label: 'Configure', icon: Icons.tune_rounded),
                                      ClaySegment(value: 1, label: 'Live Preview', icon: Icons.description_rounded),
                                    ],
                                  ),
                                ),
                                Expanded(
                                  child: vm.mobilePaneIndex == 0
                                      ? const ConfiguratorPane()
                                      : const PreviewPane(),
                                ),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),

            // Floating bottom clay export dock
            const Positioned(
              left: 0,
              right: 0,
              bottom: 0,
              child: ExportDock(),
            ),
          ],
        ),
      ),
    );
  }
}
