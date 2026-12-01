import 'dart:convert';

import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

// 1x1 transparent PNG bytes
final _testPngBytes = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=',
);

void main() {
  group('CompanionBackgroundLayer', () {
    testWidgets('renders builtin light and dark mesh presets cleanly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.light(),
          home: const Scaffold(
            body: CompanionBackgroundLayer(
              settings: CompanionBackgroundSettings(
                type: BackgroundType.builtin,
                lightPresetId: BuiltinBackgroundPreset.pearlBloom,
                darkPresetId: BuiltinBackgroundPreset.deepViolet,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CompanionBackgroundLayer), findsOneWidget);
      expect(find.byType(CustomPaint), findsWidgets);

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: const Scaffold(
            body: CompanionBackgroundLayer(
              settings: CompanionBackgroundSettings(
                type: BackgroundType.builtin,
                lightPresetId: BuiltinBackgroundPreset.pearlBloom,
                darkPresetId: BuiltinBackgroundPreset.deepViolet,
              ),
            ),
          ),
        ),
      );

      expect(find.byType(CompanionBackgroundLayer), findsOneWidget);
    });

    testWidgets('renders procedural sample, custom ImageProvider, gradient, and solid modes',
        (tester) async {
      for (final sample in SampleBackgroundPreset.values) {
        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: Scaffold(
              body: CompanionBackgroundLayer(
                settings: CompanionBackgroundSettings(
                  type: BackgroundType.custom,
                  customSampleId: sample,
                ),
              ),
            ),
          ),
        );
        expect(find.byType(CompanionBackgroundLayer), findsOneWidget);
      }

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: CompanionBackgroundLayer(
              settings: const CompanionBackgroundSettings(
                type: BackgroundType.custom,
                blur: 6,
                brightness: 90,
                saturation: 120,
                overlayOpacity: 35,
              ),
              customImageProvider: MemoryImage(_testPngBytes),
            ),
          ),
        ),
      );
      expect(find.byType(Image), findsOneWidget);
      expect(find.byType(ImageFiltered), findsWidgets);

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.light(),
          home: const Scaffold(
            body: CompanionBackgroundLayer(
              settings: CompanionBackgroundSettings(
                type: BackgroundType.gradient,
                hasTertiaryGradient: true,
                gradientDirection: GradientDirection.radial,
              ),
            ),
          ),
        ),
      );
      expect(find.byType(CompanionBackgroundLayer), findsOneWidget);

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: const Scaffold(
            body: CompanionBackgroundLayer(
              settings: CompanionBackgroundSettings(
                type: BackgroundType.solid,
                solidColor: Color(0xFF131E33),
              ),
            ),
          ),
        ),
      );
      expect(find.byType(CompanionBackgroundLayer), findsOneWidget);
    });
  });
}
