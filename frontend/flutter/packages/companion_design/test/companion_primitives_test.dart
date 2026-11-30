import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('SoftGlassPanel & Surface Optical Upgrades', () {
    testWidgets('uses ImageFilter.compose for saturation and bypasses BackdropFilter under Low-Impact',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(
            config: const AppearanceConfig(
              themeMode: ThemeMode.dark,
              glassSettings: CompanionGlassSettings(
                preset: GlassPreset.custom,
                transparency: 65,
                blur: 18,
                saturation: 125,
              ),
            ),
          ),
          home: const Scaffold(
            body: SoftGlassPanel(
              child: Text('Composed Glass'),
            ),
          ),
        ),
      );

      final filterWidget = tester.widget<BackdropFilter>(find.byType(BackdropFilter));
      expect(filterWidget.filter.runtimeType.toString(), contains('Compose'));

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: const Scaffold(
            body: SoftGlassPanel(
              lowImpactYield: true,
              child: Text('Yielded Glass'),
            ),
          ),
        ),
      );

      expect(find.byType(BackdropFilter), findsNothing);
      expect(find.text('Yielded Glass'), findsOneWidget);
    });

    testWidgets('NeumorphicButton & SegmentedControl support keyboard FocusableActionDetector without hanging pumpAndSettle',
        (tester) async {
      ThemeMode selected = ThemeMode.system;
      var pressed = 0;

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.light(
            config: const AppearanceConfig(
              themeMode: ThemeMode.light,
              animationPreference: AnimationPreference.fluid,
            ),
          ),
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Column(
                  children: [
                    NeumorphicButton(
                      onPressed: () => pressed++,
                      child: const Text('Focus Action'),
                    ),
                    NeumorphicSegmentedControl<ThemeMode>(
                      selected: selected,
                      onChanged: (value) => setState(() => selected = value),
                      segments: const [
                        NeumorphicSegment(value: ThemeMode.system, label: 'System'),
                        NeumorphicSegment(value: ThemeMode.dark, label: 'Dark'),
                      ],
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      expect(find.byType(FocusableActionDetector), findsWidgets);
      await tester.sendKeyEvent(LogicalKeyboardKey.tab);
      await tester.pumpAndSettle();
      await tester.sendKeyEvent(LogicalKeyboardKey.enter);
      await tester.pumpAndSettle();
      expect(pressed, equals(1));
    });
  });

  group('New Shared Primitives', () {
    testWidgets('CompanionButton ensures crisp contrast on Light & Dark primary variants and handles states',
        (tester) async {
      var tapped = false;
      for (final theme in [CompanionTheme.light(), CompanionTheme.dark()]) {
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              body: Column(
                children: [
                  CompanionButton(
                    variant: CompanionButtonVariant.primary,
                    leftIcon: const Icon(Icons.add),
                    onPressed: () => tapped = true,
                    child: const Text('New Chat'),
                  ),
                  CompanionButton(
                    variant: CompanionButtonVariant.secondary,
                    onPressed: () {},
                    child: const Text('Secondary'),
                  ),
                  const CompanionButton(
                    variant: CompanionButtonVariant.danger,
                    onPressed: null,
                    child: Text('Disabled'),
                  ),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final textWidget = tester.widget<DefaultTextStyle>(
          find.ancestor(
            of: find.text('New Chat'),
            matching: find.byType(DefaultTextStyle),
          ).first,
        );
        expect(textWidget.style.color, equals(theme.colorScheme.onPrimary));
      }

      await tester.tap(find.text('New Chat'));
      await tester.pumpAndSettle();
      expect(tapped, isTrue);
    });

    testWidgets('CompanionCard, CompanionBadge, CompanionSectionHeader, and CompanionEmptyState render cleanly and settle',
        (tester) async {
      var ctaCalled = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Column(
                children: [
                  const CompanionSectionHeader(
                    title: 'Section Title',
                    description: 'Section subtitle',
                    badge: CompanionBadge(
                      label: 'Connected',
                      variant: CompanionBadgeVariant.success,
                      dot: true,
                    ),
                  ),
                  const CompanionCard(
                    variant: CompanionCardVariant.elevated,
                    hoverable: true,
                    child: Text('Card Body'),
                  ),
                  CompanionEmptyState(
                    icon: const Icon(Icons.auto_awesome),
                    title: 'Nothing Here',
                    description: 'Create your first entry.',
                    actionLabel: 'Create Now',
                    onAction: () => ctaCalled = true,
                  ),
                ],
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();
      expect(find.text('Section Title'), findsOneWidget);
      expect(find.text('Connected'), findsOneWidget);
      expect(find.text('Card Body'), findsOneWidget);
      expect(find.text('Nothing Here'), findsOneWidget);

      await tester.tap(find.text('Create Now'));
      await tester.pumpAndSettle();
      expect(ctaCalled, isTrue);
    });

    testWidgets('CompanionToggle, CompanionSlider, CompanionSearchField, and CompanionTextField update values',
        (tester) async {
      var toggled = false;
      var sliderVal = 16.0;
      final searchCtrl = TextEditingController();
      final textCtrl = TextEditingController();
      addTearDown(() {
        searchCtrl.dispose();
        textCtrl.dispose();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.light(),
          home: StatefulBuilder(
            builder: (context, setState) {
              return Scaffold(
                body: Column(
                  children: [
                    CompanionToggle(
                      label: 'Enable Blur',
                      description: 'Frosted panel backdrop',
                      value: toggled,
                      onChanged: (v) => setState(() => toggled = v),
                    ),
                    CompanionSlider(
                      label: 'Backdrop Blur',
                      unit: 'px',
                      min: 0,
                      max: 32,
                      step: 2,
                      value: sliderVal,
                      onChanged: (v) => setState(() => sliderVal = v),
                    ),
                    CompanionSearchField(
                      controller: searchCtrl,
                      hintText: 'Search appearance...',
                      shortcutHint: 'Ctrl+K',
                      onChanged: (_) => setState(() {}),
                      onClear: () => setState(() => searchCtrl.clear()),
                    ),
                    CompanionTextField(
                      controller: textCtrl,
                      labelText: 'Custom Hex',
                      hintText: '#0284C7',
                    ),
                  ],
                ),
              );
            },
          ),
        ),
      );

      await tester.tap(find.text('Enable Blur'));
      await tester.pumpAndSettle();
      expect(toggled, isTrue);
      expect(find.text('16px'), findsOneWidget);

      await tester.enterText(find.byType(CompanionSearchField), 'blur');
      await tester.pumpAndSettle();
      expect(searchCtrl.text, equals('blur'));
      await tester.tap(find.byTooltip('Clear search'));
      await tester.pumpAndSettle();
      expect(searchCtrl.text, isEmpty);

      await tester.enterText(find.byType(CompanionTextField), '#1E40AF');
      await tester.pumpAndSettle();
      expect(textCtrl.text, equals('#1E40AF'));
    });
  });
}
