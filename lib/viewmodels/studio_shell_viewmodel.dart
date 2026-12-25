import 'package:flutter/foundation.dart';

import '../core/services/web_export_service.dart';
import '../models/hosted_project.dart';
import '../models/studio_types.dart';
import 'document_preview_viewmodel.dart';
import 'policy_editor_viewmodel.dart';
import 'publisher_hosting_viewmodel.dart';

/// Pure-Dart MVVM ViewModel owning Studio shell UI state (mobile pane switch,
/// reactive unsaved-change state) and multi-ViewModel user workflows (ADR-0005).
class StudioShellViewModel extends ChangeNotifier {
  final PolicyEditorViewModel _editor;
  final PublisherHostingViewModel _hosting;
  final DocumentPreviewViewModel _preview;
  final WebExportService _exportService;

  int _mobilePaneIndex = 0;
  bool _hasUnsavedChanges = false;
  bool _disposed = false;

  StudioShellViewModel({
    required PolicyEditorViewModel editor,
    required PublisherHostingViewModel hosting,
    required DocumentPreviewViewModel preview,
    WebExportService exportService = const WebExportService(),
  })  : _editor = editor,
        _hosting = hosting,
        _preview = preview,
        _exportService = exportService {
    _hasUnsavedChanges = _hosting.hasUnsavedChanges(_editor.config);
    _editor.addListener(_syncUnsavedState);
    _hosting.addListener(_syncUnsavedState);
  }

  int get mobilePaneIndex => _mobilePaneIndex;
  bool get hasUnsavedChanges => _hasUnsavedChanges;

  String? consumeInitialBannerMessage() => _editor.consumeInitialBannerMessage();

  void setMobilePaneIndex(int index) {
    if (_mobilePaneIndex == index) return;
    _mobilePaneIndex = index;
    notifyListeners();
  }

  void startNewProjectDraft() {
    _hosting.setActiveProjectSlug(null);
    _editor.startNewDraftKeepingProfile();
  }

  void selectHostedProject(HostedProject project) {
    _hosting.setActiveProjectSlug(project.slugId);
    _editor.loadConfig(project.config);
  }

  void resetDraft() {
    _hosting.setActiveProjectSlug(null);
    _editor.resetDraft();
  }

  /// Smart primary dock action: copies the existing synced `/p/<Policy Slug>` URL
  /// immediately without redundant writes, or publishes/updates when new or dirty.
  Future<ActionResult> publishUpdateOrCopyPrimaryAction() {
    if (_hosting.activeHostedProject != null && !_hasUnsavedChanges) {
      return copyHostedLink();
    }
    return publishOrUpdateHostedPolicy();
  }

  Future<ActionResult> publishOrUpdateHostedPolicy() async {
    final outcome = await _hosting.publishOrUpdate(
      _editor.config,
      isValid: _editor.isValid,
    );
    if (outcome.result.success && outcome.savedProject != null) {
      await _exportService.copyToClipboard(_preview.hostedUrl);
    }
    return outcome.result;
  }

  Future<ActionResult> copyHostedLink() async {
    if (!_editor.isValid) {
      return const ActionResult(
        success: false,
        message: 'Fill in App Name, Developer, and a valid Email before copying your hosted link.',
      );
    }
    if (!_hosting.isSignedIn) {
      return const ActionResult(
        success: false,
        message: 'Sign in with Google or GitHub to publish & copy your hosted policy link.',
        requiresAuth: true,
      );
    }
    if (_hosting.activeProjectSlugId == null) {
      return publishOrUpdateHostedPolicy();
    }
    final url = _preview.hostedUrl;
    await _exportService.copyToClipboard(url);
    return ActionResult(
      success: true,
      message: 'Copied $url — ready for App Store Connect & Google Play!',
    );
  }

  void _syncUnsavedState() {
    if (_disposed) return;
    final next = _hosting.hasUnsavedChanges(_editor.config);
    if (next == _hasUnsavedChanges) return;
    _hasUnsavedChanges = next;
    notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _editor.removeListener(_syncUnsavedState);
    _hosting.removeListener(_syncUnsavedState);
    super.dispose();
  }
}
