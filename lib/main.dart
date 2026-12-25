import 'package:flutter/material.dart';
import 'package:flutter_web_plugins/url_strategy.dart';
import 'package:provider/provider.dart';

import 'core/config/firebase_bootstrap.dart';
import 'core/theme/clay_motion.dart';
import 'core/theme/clay_theme.dart';
import 'viewmodels/generator_viewmodel.dart';
import 'viewmodels/viewer_viewmodel.dart';
import 'views/generator/generator_screen.dart';
import 'views/legal/privacly_legal_screen.dart';
import 'views/viewer/policy_viewer_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  usePathUrlStrategy();
  await FirebaseBootstrap.initialize();
  runApp(const PrivaclyApp());
}

/// Root Flutter Web application with clean path routing:
/// - `/` (Developer Claymorphism Studio with Google/GitHub Auth & 5-Project Manager)
/// - `/p/<slug-id>` (Natural HTML-like public hosted policy page with zero Privacly branding)
/// - `/view?d=` (Read-only natural document reader for encoded links)
/// - `/legal` (Privacly Open-Source Liability Shield, Terms of Service & Zero-Tracking Notice)
class PrivaclyApp extends StatelessWidget {
  final String? initialRoute;

  const PrivaclyApp({super.key, this.initialRoute});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Privacly — App Privacy Policy & Terms Generator & Host',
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

    // 1. Public Hosted Policy Route: `/p/<slug-id>`
    if (normalizedPath.startsWith('/p/')) {
      final slugId = normalizedPath.substring(3).trim();
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => ChangeNotifierProvider<ViewerViewModel>(
          create: (_) => ViewerViewModel(slugId: slugId),
          child: const PolicyViewerScreen(),
        ),
      );
    }

    // 2. Read-only Encoded Document Route: `/view?d=...`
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

    // 3. Privacly Platform Legal Shield & Terms Route: `/legal`
    if (normalizedPath == '/legal') {
      return MaterialPageRoute<void>(
        settings: settings,
        builder: (_) => const PrivaclyLegalScreen(),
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
