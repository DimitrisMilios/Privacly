import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../viewmodels/document_preview_viewmodel.dart';
import '../../../viewmodels/policy_editor_viewmodel.dart';
import '../../../viewmodels/publisher_hosting_viewmodel.dart';
import '../../../viewmodels/studio_shell_viewmodel.dart';
import '../../shared/clay/clay.dart';
import 'legal_consent_dialog.dart';
import 'projects_dashboard_dialog.dart';
import 'sign_in_dialog.dart';

/// Modal launcher for Publisher sign-in, mandatory Liability Shield consent,
/// and the 5-Slot Hosted Policy dashboard.
///
/// Opens every dialog via the lightweight 90ms fade-only [ClayDialog.show].
class AuthProjectsDialogs {
  const AuthProjectsDialogs._();

  static Future<void> showAccountOrProjectsModal(BuildContext context) async {
    final hosting = context.read<PublisherHostingViewModel>();
    if (!hosting.isSignedIn) {
      await showSignInModal(context);
    } else if (!hosting.hasAcceptedLegalConsent) {
      await showLegalConsentModal(context);
    } else {
      await showProjectsDashboardModal(context);
    }
  }

  static Future<void> showSignInModal(BuildContext context) {
    return _showWithStudioProviders(context, const SignInDialog());
  }

  static Future<void> showLegalConsentModal(BuildContext context) {
    return _showWithStudioProviders(context, const LegalConsentDialog());
  }

  static Future<void> showProjectsDashboardModal(BuildContext context) {
    return _showWithStudioProviders(context, const ProjectsDashboardDialog());
  }

  static Future<void> _showWithStudioProviders(BuildContext context, Widget dialog) {
    final editor = context.read<PolicyEditorViewModel>();
    final hosting = context.read<PublisherHostingViewModel>();
    final preview = context.read<DocumentPreviewViewModel>();
    final shell = context.read<StudioShellViewModel>();

    return ClayDialog.show<void>(
      context: context,
      builder: (_) => MultiProvider(
        providers: [
          ChangeNotifierProvider<PolicyEditorViewModel>.value(value: editor),
          ChangeNotifierProvider<PublisherHostingViewModel>.value(value: hosting),
          ChangeNotifierProvider<DocumentPreviewViewModel>.value(value: preview),
          ChangeNotifierProvider<StudioShellViewModel>.value(value: shell),
        ],
        child: dialog,
      ),
    );
  }
}
