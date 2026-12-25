import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/theme/clay_theme.dart';
import '../../viewmodels/publisher_hosting_viewmodel.dart';
import '../../viewmodels/studio_shell_viewmodel.dart';
import '../shared/clay/clay.dart';
import 'modals/auth_projects_dialogs.dart';
import 'widgets/configurator_pane.dart';
import 'widgets/export_dock.dart';
import 'widgets/preview_pane.dart';

/// Main responsive split-screen Generator Studio (`/`).
///
/// Contains zero root `context.watch` calls; every dynamic control binds via
/// narrow [Selector] slices inside isolated [RepaintBoundary] subtrees.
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
      final msg = context.read<StudioShellViewModel>().consumeInitialBannerMessage();
      if (msg != null) {
        ClayToast.show(context, msg);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final shell = context.read<StudioShellViewModel>();

    return Scaffold(
      backgroundColor: ClayColors.canvas,
      body: SafeArea(
        child: RepaintBoundary(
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
                                  _NavbarAuthButton(showFullLabels: showFullLabels),
                                  if (!isUltraCompact) ...[
                                    const SizedBox(width: 8),
                                    ClayButton.neutral(
                                      label: showFullLabels ? 'Reset Draft' : 'Reset',
                                      icon: Icons.refresh_rounded,
                                      size: ClayButtonSize.compact,
                                      onPressed: () {
                                        shell.resetDraft();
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

                              return const _MobileStudioWorkspace();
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
      ),
    );
  }
}

class _NavbarAuthButton extends StatelessWidget {
  final bool showFullLabels;

  const _NavbarAuthButton({required this.showFullLabels});

  @override
  Widget build(BuildContext context) {
    return Selector<PublisherHostingViewModel, ({bool signedIn, int count, int max})>(
      selector: (_, vm) => (
        signedIn: vm.isSignedIn,
        count: vm.hostedProjectCount,
        max: vm.maxProjects,
      ),
      builder: (context, slice, _) {
        return ClayButton(
          variant: slice.signedIn ? ClayButtonVariant.olive : ClayButtonVariant.primary,
          label: slice.signedIn
              ? (showFullLabels ? 'Projects (${slice.count}/${slice.max})' : '${slice.count}/${slice.max}')
              : (showFullLabels ? 'Sign In (Google / GitHub)' : 'Login'),
          icon: slice.signedIn ? Icons.folder_copy_rounded : Icons.login_rounded,
          size: ClayButtonSize.compact,
          onPressed: () => AuthProjectsDialogs.showAccountOrProjectsModal(context),
        );
      },
    );
  }
}

class _MobileStudioWorkspace extends StatelessWidget {
  const _MobileStudioWorkspace();

  @override
  Widget build(BuildContext context) {
    final shell = context.read<StudioShellViewModel>();

    return Selector<StudioShellViewModel, int>(
      selector: (_, vm) => vm.mobilePaneIndex,
      builder: (context, paneIndex, _) {
        return Column(
          children: [
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: ClaySegmented<int>(
                expand: true,
                puckColor: ClayColors.primary,
                selected: paneIndex,
                onChanged: shell.setMobilePaneIndex,
                segments: const [
                  ClaySegment(value: 0, label: 'Configure', icon: Icons.tune_rounded),
                  ClaySegment(value: 1, label: 'Live Preview', icon: Icons.description_rounded),
                ],
              ),
            ),
            Expanded(
              child: paneIndex == 0 ? const ConfiguratorPane() : const PreviewPane(),
            ),
          ],
        );
      },
    );
  }
}
