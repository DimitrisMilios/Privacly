import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/cloud_hosting_service.dart';
import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_theme.dart';
import '../../../models/hosted_project.dart';
import '../../../viewmodels/publisher_hosting_viewmodel.dart';
import '../../../viewmodels/studio_shell_viewmodel.dart';
import '../../shared/clay/clay.dart';

/// 5-Slot Hosted Policy Manager (`slot_1` .. `slot_5`) & one-click Erasure modal.
class ProjectsDashboardDialog extends StatelessWidget {
  const ProjectsDashboardDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final hosting = context.read<PublisherHostingViewModel>();
    final shell = context.read<StudioShellViewModel>();

    return Selector<
        PublisherHostingViewModel,
        ({
          AuthUser? user,
          List<HostedProject> projects,
          String? activeSlug,
          bool busy,
          int maxProjects,
        })>(
      selector: (_, vm) => (
        user: vm.currentUser,
        projects: vm.hostedProjects,
        activeSlug: vm.activeProjectSlugId,
        busy: vm.isAuthBusy,
        maxProjects: vm.maxProjects,
      ),
      shouldRebuild: (prev, next) =>
          prev.user?.uid != next.user?.uid ||
          prev.user?.email != next.user?.email ||
          prev.activeSlug != next.activeSlug ||
          prev.busy != next.busy ||
          prev.maxProjects != next.maxProjects ||
          !listEquals(prev.projects, next.projects),
      builder: (context, slice, _) {
        final user = slice.user;
        if (user == null) return const SizedBox.shrink();
        final count = slice.projects.length;

        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ClayCard(
              title: 'My Hosted Policies ($count/${slice.maxProjects} Slots)',
              subtitle: 'Signed in via ${user.provider.label} as ${user.email}',
              icon: Icons.cloud_done_rounded,
              trailing: IconButton(
                icon: const Icon(Icons.close_rounded, color: ClayColors.textMuted),
                onPressed: () => Navigator.of(context).pop(),
              ),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(14),
                      decoration: const ClayDecoration.well(
                        color: ClayColors.claySoft,
                        radius: ClayDimensions.radiusClaySm,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              Text(
                                'Free Plan Quota: $count of ${slice.maxProjects} Projects Used',
                                style: const TextStyle(
                                  color: ClayColors.textPrimary,
                                  fontWeight: FontWeight.w800,
                                  fontSize: ClayDimensions.fontSm,
                                ),
                              ),
                              ClayButton.primary(
                                label: 'New Project Draft',
                                icon: Icons.add_rounded,
                                size: ClayButtonSize.compact,
                                onPressed: count >= slice.maxProjects
                                    ? null
                                    : () {
                                        shell.startNewProjectDraft();
                                        Navigator.of(context).pop();
                                        ClayToast.show(
                                          context,
                                          'Started a fresh project draft. Click "Publish /p/ Link" when ready.',
                                        );
                                      },
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Row(
                            children: [
                              for (var slot = 1; slot <= HostedProject.maxProjectsPerUser; slot++)
                                Expanded(
                                  child: Container(
                                    height: 8,
                                    margin: EdgeInsets.only(
                                      right: slot < HostedProject.maxProjectsPerUser ? 6 : 0,
                                    ),
                                    decoration: BoxDecoration(
                                      color: slice.projects.any((p) => p.slotIndex == slot)
                                          ? ClayColors.primary
                                          : ClayColors.canvasDeep,
                                      borderRadius: BorderRadius.circular(99),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (slice.projects.isEmpty)
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: ClayColors.claySoft,
                          borderRadius: BorderRadius.circular(ClayDimensions.radiusClaySm),
                        ),
                        child: const Text(
                          'You have not published any hosted policies yet. Configure your policy in the Studio and click "Publish /p/ Link" in the bottom dock to claim Slot 1/5.',
                          style: TextStyle(
                            color: ClayColors.textSecondary,
                            fontSize: ClayDimensions.fontSm,
                            height: 1.5,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      )
                    else
                      for (final proj in slice.projects)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                            decoration: BoxDecoration(
                              color: slice.activeSlug == proj.slugId
                                  ? ClayColors.primarySoft
                                  : ClayColors.claySoft,
                              borderRadius: BorderRadius.circular(ClayDimensions.radiusClaySm),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: ClayColors.primary,
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Text(
                                    'Slot ${proj.slotIndex}',
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: ClayDimensions.fontXs,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        proj.config.appName,
                                        style: const TextStyle(
                                          color: ClayColors.textPrimary,
                                          fontWeight: FontWeight.w800,
                                          fontSize: ClayDimensions.fontMd,
                                        ),
                                      ),
                                      Text(
                                        '/p/${proj.slugId} · ${proj.config.docType.label}',
                                        style: const TextStyle(
                                          color: ClayColors.textMuted,
                                          fontSize: ClayDimensions.fontXs,
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                ClayButton.neutral(
                                  label: slice.activeSlug == proj.slugId ? 'Editing' : 'Edit',
                                  icon: Icons.edit_rounded,
                                  size: ClayButtonSize.compact,
                                  onPressed: () {
                                    shell.selectHostedProject(proj);
                                    Navigator.of(context).pop();
                                    ClayToast.show(context, 'Loaded "${proj.config.appName}" (/p/${proj.slugId}).');
                                  },
                                ),
                                const SizedBox(width: 8),
                                IconButton(
                                  tooltip: 'Delete Slot ${proj.slotIndex}',
                                  icon: const Icon(Icons.delete_outline_rounded, color: ClayColors.coralDeep),
                                  onPressed: () async {
                                    final res = await hosting.deleteHostedProject(proj.slugId);
                                    if (!context.mounted) return;
                                    ClayToast.show(context, res.message, error: !res.success);
                                  },
                                ),
                              ],
                            ),
                          ),
                        ),
                    const SizedBox(height: 16),
                    Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        ClayButton.danger(
                          label: slice.busy ? 'Deleting…' : 'Delete Account & All Policies',
                          icon: Icons.delete_forever_rounded,
                          size: ClayButtonSize.compact,
                          onPressed: slice.busy
                              ? null
                              : () async {
                                  final confirmed = await ClayDialog.show<bool>(
                                    context: context,
                                    builder: (ctx) => AlertDialog(
                                      backgroundColor: ClayColors.clay,
                                      title: const Text(
                                        'Permanently Erase Account?',
                                        style: TextStyle(fontWeight: FontWeight.w900, color: ClayColors.textPrimary),
                                      ),
                                      content: const Text(
                                        'This immediately deletes your account and breaks all live /p/ URLs you published. This cannot be undone.',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () => Navigator.of(ctx).pop(false),
                                          child: const Text('Cancel'),
                                        ),
                                        TextButton(
                                          onPressed: () => Navigator.of(ctx).pop(true),
                                          style: TextButton.styleFrom(foregroundColor: ClayColors.coralDeep),
                                          child: const Text('Erase Everything', style: TextStyle(fontWeight: FontWeight.w800)),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirmed != true || !context.mounted) return;
                                  final res = await hosting.deleteAccountAndAllHostedPolicies();
                                  if (!context.mounted) return;
                                  Navigator.of(context).pop();
                                  ClayToast.show(context, res.message, error: !res.success);
                                },
                        ),
                        ClayButton.neutral(
                          label: 'Sign Out',
                          icon: Icons.logout_rounded,
                          size: ClayButtonSize.compact,
                          onPressed: () async {
                            final res = await hosting.signOut();
                            if (!context.mounted) return;
                            Navigator.of(context).pop();
                            ClayToast.show(context, res.message);
                          },
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
