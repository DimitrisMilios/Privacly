import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/clay_theme.dart';
import '../../../viewmodels/generator_viewmodel.dart';
import 'auth_projects_modal.dart';
import 'clay_card.dart';

/// Floating clay action dock at the bottom of the Generator Studio.
class ExportDock extends StatelessWidget {
  const ExportDock({super.key});

  Future<void> _handlePublishOrCopyLink(BuildContext context) async {
    final vm = context.read<GeneratorViewModel>();
    final result = await vm.publishUpdateOrCopyPrimaryAction();
    if (!context.mounted) return;

    if (result.requiresAuth) {
      ClayToast.show(context, result.message);
      await AuthProjectsDialogs.showSignInModal(context);
      return;
    }
    if (result.requiresLegalConsent) {
      ClayToast.show(context, result.message);
      await AuthProjectsDialogs.showLegalConsentModal(context);
      return;
    }
    ClayToast.show(context, result.message, error: !result.success);
  }

  Future<void> _runAsync(BuildContext context, Future<ExportActionResult> Function() action) async {
    final result = await action();
    if (!context.mounted) return;
    ClayToast.show(context, result.message, error: !result.success);
  }

  void _runSync(BuildContext context, ExportActionResult Function() action) {
    final result = action();
    ClayToast.show(context, result.message, error: !result.success);
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GeneratorViewModel>();
    final activeProject = vm.activeHostedProject;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ClayDimensions.maxContentWidth),
          child: ClayPanel(
            radius: ClayDimensions.radiusClayXl,
            padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            child: LayoutBuilder(
              builder: (context, constraints) {
                final isCompact = constraints.maxWidth < 760;

                final isDirty = vm.hasUnsavedChanges;
                final badgeBg = activeProject != null
                    ? (isDirty ? ClayColors.amberSoft : ClayColors.sageSoft)
                    : ClayColors.primarySoft;
                final badgeFg = activeProject != null
                    ? (isDirty ? ClayColors.olive : ClayColors.sageDeep)
                    : ClayColors.primaryDeep;

                final statusBadge = Tooltip(
                  message: vm.hostedUrl,
                  child: GestureDetector(
                    onTap: () => AuthProjectsDialogs.showAccountOrProjectsModal(context),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(99),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            activeProject != null
                                ? (isDirty ? Icons.edit_notifications_rounded : Icons.cloud_done_rounded)
                                : Icons.lock_outline_rounded,
                            size: 15,
                            color: badgeFg,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            activeProject != null
                                ? '/p/${activeProject.slugId}${isDirty ? ' · Unsaved' : ' · Synced'} (Slot ${activeProject.slotIndex}/${vm.maxProjects})'
                                : (vm.isSignedIn
                                    ? '${vm.hostedProjectCount}/${vm.maxProjects} Hosted Slots Used'
                                    : (vm.isLiveCloudMode
                                        ? 'Sign In to Host (Max 5 Free)'
                                        : 'Local Preview · Login for 5 Free Slots')),
                            style: TextStyle(
                              color: badgeFg,
                              fontSize: ClayDimensions.fontSm,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );

                final primaryLabel = vm.isPublishing
                    ? 'Publishing…'
                    : (activeProject != null
                        ? (isDirty
                            ? (isCompact ? 'Update •' : 'Update /p/ Link •')
                            : (isCompact ? 'Copy /p/' : 'Copy /p/ Link'))
                        : (isCompact ? 'Host /p/ Link' : 'Publish & Copy /p/ Link'));

                return Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (!isCompact) statusBadge,
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        ClayButton.primary(
                          label: primaryLabel,
                          icon: activeProject != null ? Icons.cloud_upload_rounded : Icons.link_rounded,
                          ripple: true,
                          busy: vm.isPublishing,
                          size: isCompact ? ClayButtonSize.compact : ClayButtonSize.regular,
                          onPressed: () => _handlePublishOrCopyLink(context),
                        ),
                        ClayButton.olive(
                          label: isCompact ? 'Preview' : 'Open Public Page',
                          icon: Icons.open_in_new_rounded,
                          size: isCompact ? ClayButtonSize.compact : ClayButtonSize.regular,
                          onPressed: () => _runSync(context, vm.openHostedPreview),
                        ),
                        ClayButton.neutral(
                          label: 'Copy MD',
                          icon: Icons.article_outlined,
                          size: isCompact ? ClayButtonSize.compact : ClayButtonSize.regular,
                          onPressed: () => _runAsync(context, vm.copyMarkdown),
                        ),
                        ClayButton.neutral(
                          label: 'Copy HTML',
                          icon: Icons.code_rounded,
                          size: isCompact ? ClayButtonSize.compact : ClayButtonSize.regular,
                          onPressed: () => _runAsync(context, vm.copyHtml),
                        ),
                        ClayButton.neutral(
                          label: isCompact ? '.html' : 'Download .html',
                          icon: Icons.download_rounded,
                          size: isCompact ? ClayButtonSize.compact : ClayButtonSize.regular,
                          onPressed: () => _runSync(context, vm.downloadHtml),
                        ),
                      ],
                    ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
