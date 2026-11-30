import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('CompanionMicaScope & CompanionMicaBackdrop', () {
    testWidgets(
      'SoftGlassPanel and NeumorphicSurface(glass) inside CompanionMicaScope use cached Mica with zero live BackdropFilter widgets',
      (tester) async {
        const bgSettings = CompanionBackgroundSettings(
          type: BackgroundType.builtin,
          darkPresetId: BuiltinBackgroundPreset.blueEmber,
          overlayOpacity: 25,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: const Scaffold(
              body: CompanionMicaScope(
                settings: bgSettings,
                child: Column(
                  children: [
                    SoftGlassPanel(
                      width: 240,
                      height: 60,
                      child: Text('Mica Header'),
                    ),
                    NeumorphicSurface(
                      surfaceType: NeumorphicSurfaceType.glass,
                      width: 240,
                      height: 120,
                      child: Text('Mica Card'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Mica Header'), findsOneWidget);
        expect(find.text('Mica Card'), findsOneWidget);
        expect(find.byType(CompanionMicaBackdrop), findsNWidgets(2));
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    testWidgets(
      'SoftGlassPanel(useLiveBackdropFilter: true) mounts live BackdropFilter even inside CompanionMicaScope',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: const Scaffold(
              body: CompanionMicaScope(
                settings: CompanionBackgroundSettings(),
                child: SoftGlassPanel(
                  useLiveBackdropFilter: true,
                  width: 240,
                  height: 80,
                  child: Text('Floating Overlay'),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Floating Overlay'), findsOneWidget);
        expect(find.byType(CompanionMicaBackdrop), findsNothing);
        expect(find.byType(BackdropFilter), findsOneWidget);
      },
    );

    testWidgets(
      'CompanionMicaScope handles Low-Impact yield, preset/blur updates, and disposal cleanly',
      (tester) async {
        bool lowImpact = false;
        ThemeMode mode = ThemeMode.dark;
        int glassBlur = 16;

        late StateSetter outerSetState;
        await tester.pumpWidget(
          StatefulBuilder(
            builder: (context, setState) {
              outerSetState = setState;
              final cfg = AppearanceConfig(
                themeMode: mode,
                glassSettings: CompanionGlassSettings(
                  preset: GlassPreset.custom,
                  transparency: 75,
                  blur: glassBlur,
                  saturation: 115,
                ),
              );
              return MaterialApp(
                theme: CompanionTheme.light(config: cfg),
                darkTheme: CompanionTheme.dark(config: cfg),
                themeMode: mode,
                themeAnimationDuration: Duration.zero,
                home: Scaffold(
                  body: CompanionMicaScope(
                    settings: cfg.backgroundSettings,
                    lowImpactYield: lowImpact,
                    child: SoftGlassPanel(
                      lowImpactYield: lowImpact,
                      width: 300,
                      height: 140,
                      child: const Text('Dynamic Mica'),
                    ),
                  ),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();
        expect(find.byType(CompanionMicaBackdrop), findsOneWidget);

        outerSetState(() {
          mode = ThemeMode.light;
          glassBlur = 24;
        });
        await tester.pumpAndSettle();
        expect(find.byType(CompanionMicaBackdrop), findsOneWidget);

        outerSetState(() {
          lowImpact = true;
        });
        await tester.pumpAndSettle();
        expect(find.byType(CompanionMicaBackdrop), findsNothing);
        expect(find.byType(BackdropFilter), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );
  });
}
