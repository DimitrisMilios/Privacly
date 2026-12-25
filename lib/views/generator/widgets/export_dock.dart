import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/clay_theme.dart';
import '../../../models/studio_types.dart';
import '../../../viewmodels/document_preview_viewmodel.dart';
import '../../../viewmodels/publisher_hosting_viewmodel.dart';
import '../../../viewmodels/studio_shell_viewmodel.dart';
import '../../shared/clay/clay.dart';
import '../modals/auth_projects_dialogs.dart';

/// Floating clay action dock at the bottom of the Generator Studio.
///
/// Subscribes only to hosting/dirty/publishing slices via [Selector] so typing
/// in editor fields never rebuilds static export controls.
class ExportDock extends StatelessWidget {
  const ExportDock({super.key});

  Future<void> _handlePublishOrCopyLink(BuildContext context) async {
    final shell = context.read<StudioShellViewModel>();
    final result = await shell.publishUpdateOrCopyPrimaryAction();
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

  Future<void> _runAsync(BuildContext context, Future<ActionResult> Function() action) async {
    final result = await action();
    if (!context.mounted) return;
    ClayToast.show(context, result.message, error: !result.success);
  }

  void _runSync(BuildContext context, ActionResult Function() action) {
    final result = action();
    ClayToast.show(context, result.message, error: !result.success);
  }

  @override
  Widget build(BuildContext context) {
    final preview = context.read<DocumentPreviewViewModel>();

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
                final buttonSize = isCompact ? ClayButtonSize.compact : ClayButtonSize.regular;

                return Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (!isCompact) const _DockStatusBadge(),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        _PrimaryPublishButton(
                          isCompact: isCompact,
                          size: buttonSize,
                          onPressed: () => _handlePublishOrCopyLink(context),
                        ),
                        ClayButton.olive(
                          label: isCompact ? 'Preview' : 'Open Public Page',
                          icon: Icons.open_in_new_rounded,
                          size: buttonSize,
                          onPressed: () => _runSync(context, preview.openHostedPreview),
                        ),
                        ClayButton.neutral(
                          label: 'Copy MD',
                          icon: Icons.article_outlined,
                          size: buttonSize,
                          onPressed: () => _runAsync(context, preview.copyMarkdown),
                        ),
                        ClayButton.neutral(
                          label: 'Copy HTML',
                          icon: Icons.code_rounded,
                          size: buttonSize,
                          onPressed: () => _runAsync(context, preview.copyHtml),
                        ),
                        ClayButton.neutral(
                          label: isCompact ? '.html' : 'Download .html',
                          icon: Icons.download_rounded,
                          size: buttonSize,
                          onPressed: () => _runSync(context, preview.downloadHtml),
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

class _DockStatusBadge extends StatelessWidget {
  const _DockStatusBadge();

  @override
  Widget build(BuildContext context) {
    return Selector2<
        PublisherHostingViewModel,
        StudioShellViewModel,
        ({
          String? activeSlug,
          int? activeSlotIndex,
          bool isSignedIn,
          int projectCount,
          int maxProjects,
          bool isLiveCloud,
          bool isDirty,
        })>(
      selector: (_, hosting, shell) {
        final active = hosting.activeHostedProject;
        return (
          activeSlug: active?.slugId,
          activeSlotIndex: active?.slotIndex,
          isSignedIn: hosting.isSignedIn,
          projectCount: hosting.hostedProjectCount,
          maxProjects: hosting.maxProjects,
          isLiveCloud: hosting.isLiveCloudMode,
          isDirty: shell.hasUnsavedChanges,
        );
      },
      builder: (context, slice, _) {
        final activeSlug = slice.activeSlug;
        final isDirty = slice.isDirty;
        final badgeBg = activeSlug != null
            ? (isDirty ? ClayColors.amberSoft : ClayColors.sageSoft)
            : ClayColors.primarySoft;
        final badgeFg = activeSlug != null
            ? (isDirty ? ClayColors.olive : ClayColors.sageDeep)
            : ClayColors.primaryDeep;

        return MouseRegion(
          cursor: SystemMouseCursors.click,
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
                    activeSlug != null
                        ? (isDirty ? Icons.edit_notifications_rounded : Icons.cloud_done_rounded)
                        : Icons.lock_outline_rounded,
                    size: 15,
                    color: badgeFg,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    activeSlug != null
                        ? '/p/$activeSlug${isDirty ? ' · Unsaved' : ' · Synced'} (Slot ${slice.activeSlotIndex}/${slice.maxProjects})'
                        : (slice.isSignedIn
                            ? '${slice.projectCount}/${slice.maxProjects} Hosted Slots Used'
                            : (slice.isLiveCloud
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
      },
    );
  }
}

class _PrimaryPublishButton extends StatelessWidget {
  final bool isCompact;
  final ClayButtonSize size;
  final VoidCallback onPressed;

  const _PrimaryPublishButton({
    required this.isCompact,
    required this.size,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return Selector2<
        PublisherHostingViewModel,
        StudioShellViewModel,
        ({bool isPublishing, bool hasActiveProject, bool isDirty})>(
      selector: (_, hosting, shell) => (
        isPublishing: hosting.isPublishing,
        hasActiveProject: hosting.activeHostedProject != null,
        isDirty: shell.hasUnsavedChanges,
      ),
      builder: (context, slice, _) {
        final primaryLabel = slice.isPublishing
            ? 'Publishing…'
            : (slice.hasActiveProject
                ? (slice.isDirty
                    ? (isCompact ? 'Update •' : 'Update /p/ Link •')
                    : (isCompact ? 'Copy /p/' : 'Copy /p/ Link'))
                : (isCompact ? 'Host /p/ Link' : 'Publish & Copy /p/ Link'));

        return ClayButton.primary(
          label: primaryLabel,
          icon: slice.hasActiveProject ? Icons.cloud_upload_rounded : Icons.link_rounded,
          busy: slice.isPublishing,
          size: size,
          onPressed: onPressed,
        );
      },
    );
  }
}
