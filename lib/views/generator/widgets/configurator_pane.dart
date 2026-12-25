import 'package:flutter/material.dart';

import '../../../core/theme/clay_theme.dart';
import '../sections/compliance_section.dart';
import '../sections/identity_section.dart';
import '../sections/permissions_section.dart';
import '../sections/platforms_monetization_section.dart';
import '../sections/presets_section.dart';
import '../sections/sdks_section.dart';
import '../sections/template_branding_section.dart';

/// Left-hand lazy virtualized Policy Configuration pane.
///
/// Uses [ListView.builder] over 7 self-subscribing section cards so off-screen
/// sections are constructed lazily and edits inside one card never rebuild siblings.
class ConfiguratorPane extends StatelessWidget {
  const ConfiguratorPane({super.key});

  static const List<Widget> _sections = [
    PresetsSection(),
    IdentitySection(),
    PlatformsMonetizationSection(),
    SdksSection(),
    PermissionsSection(),
    ComplianceSection(),
    TemplateBrandingSection(),
  ];

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: ListView.separated(
        padding: const EdgeInsets.only(bottom: 130),
        itemCount: _sections.length,
        separatorBuilder: (_, _) => const SizedBox(height: ClayDimensions.spacingXl),
        itemBuilder: (_, index) => _sections[index],
      ),
    );
  }
}
