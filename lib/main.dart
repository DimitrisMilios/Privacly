import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';

import 'core/theme/clay_motion.dart';
import 'core/theme/clay_theme.dart';
import 'viewmodels/generator_viewmodel.dart';
import 'viewmodels/viewer_viewmodel.dart';
import 'views/generator/generator_screen.dart';
import 'views/viewer/policy_viewer_screen.dart';

void main() {
  usePathUrlStrategy();
  runApp(const PrivaclyApp());
}

/// Root Flutter Web application with clean path routing:
/// - `/` (supports `?appName=` prefill and `?d=` duplication)
/// - `/view?d=` (standalone zero-backend legal document reader)
class PrivaclyApp extends StatelessWidget {
  final String? initialRoute;

  const PrivaclyApp({super.key, this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Privacly — Instant App Privacy Policy & Terms Generator',
      debugShowCheckedModeBanner: false,
      theme: ClayTheme.light(),
      initialRoute: initialRoute,
      builder: (context, child) => ClayMotionScope.fromMediaQuery(
        child: child ?? const SizedBox.shrink(),
      ),
      onGenerateRoute: _onGenerateRoute,
      onUnknownRoute: (settings) => _buildGeneratorRoute(settings, Uri.base),
    );
  }

  static Route<dynamic> _onGenerateRoute(RouteSettings settings) {
    final uri = Uri.tryParse(settings.name ?? '/') ?? Uri(path: '/');
    final normalizedPath = uri.path.endsWith('/') && uri.path.length > 1
        ? uri.path.substring(0, uri.path.length - 1)
        : uri.path;

    if (normalizedPath == '/view') {
      final payload = uri.queryParameters['d'];
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => ChangeNotifierProvider<ViewerViewModel>(
          create: (_) => ViewerViewModel(rawPayload: payload),
          child: const PolicyViewerScreen(),
        ),
      );
    }

    return _buildGeneratorRoute(settings, uri);
  }

  static Route<dynamic> _buildGeneratorRoute(RouteSettings settings, Uri uri) {
    final initialAppName = uri.queryParameters['appName'];
    final initialPayload = uri.queryParameters['d'];
    return MaterialPageRoute<void>(
      settings: settings,
      builder: (_) => ChangeNotifierProvider<GeneratorViewModel>(
        create: (_) => GeneratorViewModel(
          initialAppName: initialAppName,
          initialEncodedPayload: initialPayload,
        ),
        child: const GeneratorScreen(),
      ),
    );
  }
}
