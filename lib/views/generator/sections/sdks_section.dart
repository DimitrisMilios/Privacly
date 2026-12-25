import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/theme/clay_decorations.dart';
import '../../../core/theme/clay_theme.dart';
import '../../../models/sdk_item.dart';
import '../../../viewmodels/policy_editor_viewmodel.dart';
import '../../shared/clay/clay.dart';

/// Third-party SDK catalog filter and instant 1-frame Custom SDK adder.
///
/// Subscribes only to SDK selection/search state so filtering SDKs never
/// rebuilds the preview pane, navbar, or export dock.
class SdksSection extends StatefulWidget {
  const SdksSection({super.key});

  @override
  State<SdksSection> createState() => _SdksSectionState();
}

class _SdksSectionState extends State<SdksSection> with AutomaticKeepAliveClientMixin {
  late final TextEditingController _sdkSearchCtrl;
  late final TextEditingController _customSdkNameCtrl;
  late final TextEditingController _customSdkUrlCtrl;
  late final TextEditingController _customSdkSnippetCtrl;
  bool _showCustomSdkForm = false;
  SdkCategory _customSdkCategory = SdkCategory.other;
  int _lastSyncedRevision = -1;

  @override
  bool get wantKeepAlive => true;

  @override
  void initState() {
    super.initState();
    final vm = context.read<PolicyEditorViewModel>();
    _sdkSearchCtrl = TextEditingController(text: vm.sdkSearchQuery);
    _customSdkNameCtrl = TextEditingController();
    _customSdkUrlCtrl = TextEditingController();
    _customSdkSnippetCtrl = TextEditingController();
    _lastSyncedRevision = vm.formRevision;
  }

  void _syncIfRevisionChanged(PolicyEditorViewModel vm) {
    if (_lastSyncedRevision == vm.formRevision) return;
    _lastSyncedRevision = vm.formRevision;
    _sdkSearchCtrl.text = vm.sdkSearchQuery;
  }

  @override
  void dispose() {
    _sdkSearchCtrl.dispose();
    _customSdkNameCtrl.dispose();
    _customSdkUrlCtrl.dispose();
    _customSdkSnippetCtrl.dispose();
    super.dispose();
  }

  void _handleAddCustomSdk(PolicyEditorViewModel vm) {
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
    super.build(context);
    final editor = context.read<PolicyEditorViewModel>();

    return Selector<
        PolicyEditorViewModel,
        ({
          Set<String> selectedIds,
          List<SdkItem> customSdks,
          String searchQuery,
          List<SdkItem> filteredSdks,
          int rev,
        })>(
      selector: (_, vm) => (
        selectedIds: vm.config.selectedSdkIds,
        customSdks: vm.config.customSdks,
        searchQuery: vm.sdkSearchQuery,
        filteredSdks: vm.filteredBuiltInSdks,
        rev: vm.formRevision,
      ),
      builder: (context, slice, _) {
        _syncIfRevisionChanged(editor);
        final totalSelected = slice.selectedIds.length + slice.customSdks.length;

        return ClayCard(
          title: 'Third-Party SDKs & Services',
          subtitle: totalSelected > 0
              ? '$totalSelected selected — official privacy links auto-included'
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
                          onPressed: () => _handleAddCustomSdk(editor),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
              if (slice.customSdks.isNotEmpty) ...[
                const ClayLabel('Custom SDKs'),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final custom in slice.customSdks)
                      ClayChip(
                        label: custom.name,
                        tag: custom.category.label,
                        selected: true,
                        useOliveAccent: true,
                        onDelete: () => editor.removeCustomSdk(custom.id),
                      ),
                  ],
                ),
                const SizedBox(height: 14),
              ],
              ClayField(
                controller: _sdkSearchCtrl,
                hint: 'Filter SDKs (Firebase, AdMob, RevenueCat, Sentry...)',
                prefix: const Icon(Icons.search_rounded, size: 18, color: ClayColors.textMuted),
                suffix: slice.searchQuery.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.close_rounded, size: 16, color: ClayColors.textMuted),
                        onPressed: () {
                          _sdkSearchCtrl.clear();
                          editor.setSdkSearchQuery('');
                        },
                      )
                    : null,
                onChanged: editor.setSdkSearchQuery,
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final sdk in slice.filteredSdks)
                    ClayChip(
                      label: sdk.name,
                      tag: sdk.category.label,
                      selected: slice.selectedIds.contains(sdk.id),
                      onTap: () => editor.toggleSdk(sdk.id),
                    ),
                ],
              ),
            ],
          ),
        );
      },
    );
  }
}
