import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:privacly/core/theme/clay_decorations.dart';
import 'package:privacly/core/theme/clay_motion.dart';
import 'package:privacly/views/shared/clay/clay.dart';

void main() {
  group('ADR-0004 Lightweight Claymorphism & Bounded Motion', () {
    test('repeating control decorations never invoke blur shaders', () {
      expect(const ClayDecoration().usesBlurShader, isFalse);
      expect(const ClayDecoration.primary().usesBlurShader, isFalse);
      expect(const ClayDecoration.olive().usesBlurShader, isFalse);
      expect(const ClayDecoration.success().usesBlurShader, isFalse);
      expect(const ClayDecoration.danger().usesBlurShader, isFalse);
      expect(const ClayDecoration.well().usesBlurShader, isFalse);

      // Only elevated top-level surfaces opt into a single lightweight shadow.
      expect(const ClayDecoration.surface().usesBlurShader, isTrue);
    });

    test('ClayMotion enforces <=100ms micro-feedback and collapses to zero under reduced motion', () {
      const normal = ClayMotion(enabled: true);
      expect(normal.press.inMilliseconds, lessThanOrEqualTo(100));
      expect(normal.hover.inMilliseconds, lessThanOrEqualTo(100));
      expect(normal.toggle.inMilliseconds, lessThanOrEqualTo(100));
      expect(normal.dialog.inMilliseconds, lessThanOrEqualTo(100));
      expect(normal.toastTransition.inMilliseconds, lessThanOrEqualTo(100));

      const reduced = ClayMotion(enabled: false);
      expect(reduced.press, equals(Duration.zero));
      expect(reduced.hover, equals(Duration.zero));
      expect(reduced.toggle, equals(Duration.zero));
      expect(reduced.dialog, equals(Duration.zero));
      expect(reduced.toastTransition, equals(Duration.zero));
    });

    testWidgets('ClaySegmented switches values cleanly in both expanded and intrinsic modes', (tester) async {
      var selected = 'a';

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder: (context, setState) => Column(
                children: [
                  ClaySegmented<String>(
                    expand: true,
                    selected: selected,
                    onChanged: (v) => setState(() => selected = v),
                    segments: const [
                      ClaySegment(value: 'a', label: 'Alpha'),
                      ClaySegment(value: 'b', label: 'Beta'),
                    ],
                  ),
                  ClaySegmented<String>(
                    expand: false,
                    selected: selected,
                    onChanged: (v) => setState(() => selected = v),
                    segments: const [
                      ClaySegment(value: 'a', label: 'Rendered'),
                      ClaySegment(value: 'b', label: 'Markdown'),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Beta'));
      await tester.pumpAndSettle();
      expect(selected, equals('b'));

      await tester.tap(find.text('Rendered'));
      await tester.pumpAndSettle();
      expect(selected, equals('a'));
    });

    testWidgets('ClayDialog opens and closes cleanly with reduced-motion support', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => ClayMotionScope(
            motion: const ClayMotion(enabled: false),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) => ClayButton.primary(
                label: 'Open Modal',
                onPressed: () {
                  ClayDialog.show<void>(
                    context: context,
                    builder: (ctx) => Dialog(
                      backgroundColor: Colors.transparent,
                      child: ClayCard(
                        title: 'Quick Modal',
                        child: ClayButton.neutral(
                          label: 'Close Modal',
                          onPressed: () => Navigator.of(ctx).pop(),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.text('Open Modal'));
      await tester.pumpAndSettle();
      expect(find.text('Quick Modal'), findsOneWidget);

      await tester.tap(find.text('Close Modal'));
      await tester.pumpAndSettle();
      expect(find.text('Quick Modal'), findsNothing);
    });
  });
}
