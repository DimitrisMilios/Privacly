import 'package:flutter/foundation.dart';

import '../core/services/cloud_hosting_service.dart';
import '../models/hosted_project.dart';
import '../models/policy_config.dart';
import '../models/studio_types.dart';

/// Pure-Dart MVVM ViewModel owning Publisher authentication, Liability Shield
/// consent, the five Hosting Slots (`slot_1` .. `slot_5`), active Policy Slug,
/// publication/updates, and irreversible account Erasure (ADR-0005).
class PublisherHostingViewModel extends ChangeNotifier {
  final CloudHostingService _hostingService;

  AuthUser? _currentUser;
  List<HostedProject> _hostedProjects = const [];
  String? _activeProjectSlugId;
  bool _isPublishing = false;
  bool _isAuthBusy = false;
  bool _disposed = false;

  PublisherHostingViewModel({
    CloudHostingService? hostingService,
    bool autoRestoreSession = true,
  }) : _hostingService = hostingService ?? CloudHostingService() {
    _currentUser = _hostingService.loadCurrentUser();
    if (autoRestoreSession) {
      restoreSession();
    }
  }

  AuthUser? get currentUser => _currentUser;
  bool get isLiveCloudMode => _hostingService.isLiveCloud;
  bool get isSignedIn => _currentUser != null;
  bool get hasAcceptedLegalConsent => _currentUser?.legalConsentAccepted == true;
  List<HostedProject> get hostedProjects => _hostedProjects;
  int get hostedProjectCount => _hostedProjects.length;
  int get maxProjects => HostedProject.maxProjectsPerUser;
  bool get hasReachedProjectLimit =>
      _activeProjectSlugId == null && _hostedProjects.length >= HostedProject.maxProjectsPerUser;
  String? get activeProjectSlugId => _activeProjectSlugId;
  bool get isPublishing => _isPublishing;
  bool get isAuthBusy => _isAuthBusy;

  HostedProject? get activeHostedProject {
    if (_activeProjectSlugId == null) return null;
    for (final p in _hostedProjects) {
      if (p.slugId == _activeProjectSlugId) return p;
    }
    return null;
  }

  /// True when an already-published `/p/<Policy Slug>` slot has local edits not yet synced.
  bool hasUnsavedChanges(PolicyConfig currentConfig) {
    final active = activeHostedProject;
    if (active == null) return false;
    return active.config != currentConfig;
  }

  /// Permanent public `/p/<Policy Slug>` URL for the active slot, or null if draft-only.
  String? activePublicUrl(String origin) {
    final slug = _activeProjectSlugId;
    if (slug == null || slug.isEmpty) return null;
    final cleanOrigin = origin.endsWith('/') ? origin.substring(0, origin.length - 1) : origin;
    return '$cleanOrigin/p/$slug';
  }

  void setActiveProjectSlug(String? slugId) {
    if (_activeProjectSlugId == slugId) return;
    _activeProjectSlugId = slugId;
    _safeNotify();
  }

  Future<void> restoreSession() async {
    try {
      final restored = await _hostingService.restoreCurrentUser();
      if (_disposed) return;
      _currentUser = restored;
      if (restored != null) {
        await _refreshHostedProjects();
      } else {
        _safeNotify();
      }
    } catch (_) {
      // Non-fatal on startup; Publisher can sign in explicitly.
    }
  }

  Future<void> _refreshHostedProjects() async {
    final user = _currentUser;
    if (user == null) {
      _hostedProjects = const [];
      _activeProjectSlugId = null;
      _safeNotify();
      return;
    }
    final projects = await _hostingService.listUserProjects(user.uid);
    if (_disposed) return;
    _hostedProjects = projects;
    if (_activeProjectSlugId != null && !_hostedProjects.any((p) => p.slugId == _activeProjectSlugId)) {
      _activeProjectSlugId = null;
    }
    _safeNotify();
  }

  Future<ActionResult> signIn({
    required AuthProviderType provider,
    String? email,
    String? displayName,
    bool acceptLegalConsent = false,
  }) async {
    _isAuthBusy = true;
    _safeNotify();
    try {
      var user = await _hostingService.signInWithProvider(
        provider: provider,
        customEmail: email,
        customDisplayName: displayName,
      );
      if (_disposed) return const ActionResult(success: false, message: 'Cancelled.');
      _currentUser = user;
      await _refreshHostedProjects();
      if (acceptLegalConsent && !user.legalConsentAccepted) {
        user = await _hostingService.recordLegalConsent(
          user,
          currentProjectCount: _hostedProjects.length,
        );
        if (_disposed) return const ActionResult(success: false, message: 'Cancelled.');
        _currentUser = user;
        _safeNotify();
      }
      return ActionResult(
        success: true,
        message: 'Signed in with ${provider.label} as ${user.email}. (${_hostedProjects.length}/$maxProjects slots used)',
      );
    } on CloudHostingException catch (e) {
      return ActionResult(success: false, message: e.message);
    } catch (e) {
      return ActionResult(success: false, message: 'Sign-in failed: $e');
    } finally {
      _isAuthBusy = false;
      _safeNotify();
    }
  }

  Future<ActionResult> acceptLegalDisclaimer() async {
    final user = _currentUser;
    if (user == null) {
      return const ActionResult(
        success: false,
        message: 'Sign in with Google or GitHub first.',
        requiresAuth: true,
      );
    }
    _isAuthBusy = true;
    _safeNotify();
    try {
      _currentUser = await _hostingService.recordLegalConsent(
        user,
        currentProjectCount: _hostedProjects.length,
      );
      return const ActionResult(
        success: true,
        message: 'Legal disclaimer accepted. You can now publish up to 5 hosted policies.',
      );
    } on CloudHostingException catch (e) {
      return ActionResult(success: false, message: e.message);
    } finally {
      _isAuthBusy = false;
      _safeNotify();
    }
  }

  Future<ActionResult> signOut() async {
    _isAuthBusy = true;
    _safeNotify();
    try {
      await _hostingService.signOut();
      _currentUser = null;
      _hostedProjects = const [];
      _activeProjectSlugId = null;
      return const ActionResult(success: true, message: 'Signed out of your developer account.');
    } catch (e) {
      return ActionResult(success: false, message: 'Sign-out failed: $e');
    } finally {
      _isAuthBusy = false;
      _safeNotify();
    }
  }

  Future<ActionResult> deleteAccountAndAllHostedPolicies() async {
    final user = _currentUser;
    if (user == null) {
      return const ActionResult(success: false, message: 'No active account.');
    }
    _isAuthBusy = true;
    _safeNotify();
    try {
      await _hostingService.deleteAccountAndAllPolicies(user);
      _currentUser = null;
      _hostedProjects = const [];
      _activeProjectSlugId = null;
      return const ActionResult(
        success: true,
        message: 'Account and all hosted privacy policy links permanently deleted.',
      );
    } on CloudHostingException catch (e) {
      return ActionResult(success: false, message: e.message);
    } finally {
      _isAuthBusy = false;
      _safeNotify();
    }
  }

  Future<({ActionResult result, HostedProject? savedProject})> publishOrUpdate(
    PolicyConfig config, {
    required bool isValid,
  }) async {
    if (!isValid) {
      return (
        result: const ActionResult(
          success: false,
          message: 'Fill in App Name, Developer, and a valid Email before publishing.',
        ),
        savedProject: null,
      );
    }
    final user = _currentUser;
    if (user == null) {
      return (
        result: const ActionResult(
          success: false,
          message: 'Sign in with Google or GitHub to publish & host your policy link (up to 5 free projects).',
          requiresAuth: true,
        ),
        savedProject: null,
      );
    }
    if (!user.legalConsentAccepted) {
      return (
        result: const ActionResult(
          success: false,
          message: 'Please accept the mandatory Non-Liability & Hosting Terms before publishing.',
          requiresLegalConsent: true,
        ),
        savedProject: null,
      );
    }

    _isPublishing = true;
    _safeNotify();
    try {
      final isUpdate = _activeProjectSlugId != null;
      final saved = await _hostingService.saveOrPublishProject(
        user: user,
        config: config,
        existingSlugId: _activeProjectSlugId,
      );
      if (_disposed) {
        return (result: const ActionResult(success: false, message: 'Cancelled.'), savedProject: null);
      }
      _activeProjectSlugId = saved.slugId;
      _hostedProjects = await _hostingService.listUserProjects(user.uid);
      return (
        result: ActionResult(
          success: true,
          message: isUpdate
              ? 'Updated /p/${saved.slugId} (Slot ${saved.slotIndex}/$maxProjects) & copied link!'
              : 'Published /p/${saved.slugId} (Slot ${saved.slotIndex}/$maxProjects) & copied link!',
        ),
        savedProject: saved,
      );
    } on CloudHostingException catch (e) {
      return (result: ActionResult(success: false, message: e.message), savedProject: null);
    } finally {
      _isPublishing = false;
      _safeNotify();
    }
  }

  Future<ActionResult> deleteHostedProject(String slugId) async {
    final user = _currentUser;
    if (user == null) {
      return const ActionResult(success: false, message: 'Sign in required.');
    }
    try {
      await _hostingService.deleteProject(user: user, slugId: slugId);
      if (_activeProjectSlugId == slugId) {
        _activeProjectSlugId = null;
      }
      _hostedProjects = await _hostingService.listUserProjects(user.uid);
      _safeNotify();
      return ActionResult(
        success: true,
        message: 'Deleted /p/$slugId (${_hostedProjects.length}/$maxProjects slots used).',
      );
    } on CloudHostingException catch (e) {
      return ActionResult(success: false, message: e.message);
    }
  }

  void _safeNotify() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}
