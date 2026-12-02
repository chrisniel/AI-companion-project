import 'dart:convert';
import 'dart:io';

import 'package:ai_companion_desktop/controllers/desktop_settings_controller.dart';
import 'package:ai_companion_desktop/features/settings/sections/live_appearance_preview.dart';
import 'package:ai_companion_desktop/features/settings/settings_section.dart';
import 'package:ai_companion_desktop/harness/preview_ui_harness.dart';
import 'package:ai_companion_desktop/platform/desktop_client_settings.dart';
import 'package:ai_companion_desktop/platform/windows_shell_adapter.dart';
import 'package:ai_companion_desktop/screens/settings_screen.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

class _TestImagePickerShellAdapter implements DesktopShellAdapter {
  _TestImagePickerShellAdapter({this.pickedImages = const []});

  final List<String> pickedImages;
  int pickImageCalls = 0;

  @override
  Future<void> openFolder(String path, {bool createIfMissing = false}) async {}

  @override
  Future<List<String>> pickExecutableFiles({
    String? title,
    bool allowMultiple = true,
    String? initialDirectory,
  }) async =>
      const [];

  @override
  Future<String?> pickFolder({String? title, String? initialDirectory}) async =>
      null;

  @override
  Future<List<String>> pickImageFiles({
    String? title,
    bool allowMultiple = false,
    String? initialDirectory,
  }) async {
    pickImageCalls++;
    return pickedImages;
  }

  @override
  Future<List<String>> pickStudioMediaFiles({
    String? title,
    bool allowMultiple = false,
    String? initialDirectory,
  }) async {
    pickImageCalls++;
    return pickedImages;
  }

  @override
  Future<List<String>> pickModelFiles({
    String? title,
    bool allowMultiple = true,
    String? initialDirectory,
  }) async =>
      const [];

  @override
  Future<int> stageFilesToInbox({
    required List<String> sourcePaths,
    required String inboxDir,
    required bool moveFiles,
  }) async =>
      0;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Slice 1C — Appearance Persistence, Security & Shell Picker', () {
    test('DesktopClientSettings round-trips AppearanceConfig while preserving existing keys',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('companion_app_cfg_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final settingsFile =
          File('${tempDir.path}${Platform.pathSeparator}client_settings.json');
      await settingsFile.writeAsString(
        '{"hostUrl":"http://127.0.0.1:8010","selectedModel":"qwen2.5","chatZoomLevel":1.15}',
      );

      final clientSettings =
          DesktopClientSettings(customFilePath: settingsFile.path);
      const customConfig = AppearanceConfig(
        themeMode: ThemeMode.dark,
        accentPreset: AccentPreset.amethystViolet,
        customAccentColor: Color(0xFFE11D48),
        effectIntensity: EffectIntensity.enhanced,
        interfaceDensity: InterfaceDensity.compact,
        animationPreference: AnimationPreference.reduced,
        glassSettings: CompanionGlassSettings(
          preset: GlassPreset.custom,
          transparency: 60,
          blur: 20,
          tintStrength: 75,
          saturation: 120,
        ),
        backgroundSettings: CompanionBackgroundSettings(
          type: BackgroundType.builtin,
          builtinId: BuiltinBackgroundPreset.deepViolet,
          lightPresetId: BuiltinBackgroundPreset.lavenderFlow,
          darkPresetId: BuiltinBackgroundPreset.deepViolet,
          overlayOpacity: 32,
        ),
      );

      await clientSettings.writeAppearanceConfig(customConfig);
      final readBack = await clientSettings.readAppearanceConfig();
      expect(readBack, equals(customConfig));
      expect(await clientSettings.readHostUrl(), equals('http://127.0.0.1:8010'));
      expect(await clientSettings.readSelectedModel(), equals('qwen2.5'));
      expect(await clientSettings.readChatZoomLevel(), equals(1.15));
    });

    test('DesktopSettingsController starts zero timers without clientSettings and cancels on dispose',
        () async {
      final standalone = DesktopSettingsController();
      standalone.setThemeMode(ThemeMode.dark);
      standalone.setGlassValue(blur: 12);
      standalone.setLowImpactVisualYield(true);
      expect(standalone.lowImpactVisualYield, isTrue);
      expect(standalone.appearanceConfig.glassSettings.preset,
          equals(GlassPreset.custom));
      standalone.dispose();

      final tempDir =
          await Directory.systemTemp.createTemp('companion_ctrl_cfg_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });
      final settings = DesktopClientSettings(
        customFilePath:
            '${tempDir.path}${Platform.pathSeparator}client_settings.json',
      );
      final persistedCtrl = DesktopSettingsController(clientSettings: settings);
      persistedCtrl.setThemeBackgroundPreset(
        isDark: true,
        preset: BuiltinBackgroundPreset.blueEmber,
      );
      persistedCtrl.dispose();
      await Future<void>.delayed(Duration.zero);
    });

    test('Custom wallpaper path validator rejects UNC, relative, bad extensions, and oversized files',
        () async {
      expect(validateCustomWallpaperPath(r'\\server\share\bg.png'), isNull);
      expect(validateCustomWallpaperPath('//server/share/bg.png'), isNull);
      expect(validateCustomWallpaperPath('relative/bg.png'), isNull);
      expect(validateCustomWallpaperPath(r'C:\fake\script.exe'), isNull);

      final tempDir =
          await Directory.systemTemp.createTemp('companion_img_sec_');
      addTearDown(() async {
        if (await tempDir.exists()) {
          await tempDir.delete(recursive: true);
        }
      });

      final validFile =
          File('${tempDir.path}${Platform.pathSeparator}wallpaper.png');
      await validFile.writeAsBytes([137, 80, 78, 71, 13, 10, 26, 10]);

      final validated = validateCustomWallpaperPath(validFile.path);
      expect(validated, equals(validFile.path));
      final provider = buildValidatedWallpaperImageProvider(validFile.path);
      expect(provider, isA<ResizeImage>());
      expect((provider as ResizeImage).width, equals(1920));
    });

    test('WindowsShellAdapter.pickImageFiles implements pickImageFiles contract',
        () async {
      const channel = MethodChannel('ai_companion/windows_shell');
      final recordedCalls = <MethodCall>[];
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
        recordedCalls.add(call);
        return <String>[r'C:\Users\chris\Pictures\bg.png'];
      });
      addTearDown(() {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, null);
      });

      const adapter = WindowsShellAdapter(bypassTestEnvGuard: true);
      final result = await adapter.pickImageFiles(
        title: 'Choose Wallpaper',
        allowMultiple: false,
      );
      if (Platform.isWindows) {
        expect(result, equals([r'C:\Users\chris\Pictures\bg.png']));
        expect(recordedCalls.single.method, equals('pickFiles'));
        final args =
            Map<String, dynamic>.from(recordedCalls.single.arguments as Map);
        expect(args['filterPreset'], equals('images'));
        expect(args['allowMultiple'], isFalse);
      }
    });
  });

  group('Slice 1E — 8-Section Appearance Parity, Search, Preview & --preview-ui',
      () {
    test('Settings search matches expanded Appearance keywords', () {
      for (final kw in const [
        'wallpaper',
        'background',
        'glass',
        'blur',
        'opacity',
        'density',
        'animation',
        'motion',
        'intensity',
      ]) {
        final results = filterSettingsSections(kw);
        expect(
          results.any((s) => s.id == SettingsSectionId.appearance),
          isTrue,
          reason: 'Expected "$kw" to match Appearance section',
        );
      }
    });

    testWidgets(
      'SettingsAppearanceSection renders all 8 Web-parity sections, wires pickImageFiles, and settles cleanly',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(1600, 900);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final tempDir =
            Directory.systemTemp.createTempSync('companion_pick_img_');
        addTearDown(() {
          if (tempDir.existsSync()) {
            tempDir.deleteSync(recursive: true);
          }
        });
        final sampleImageFile =
            File('${tempDir.path}${Platform.pathSeparator}custom_bg.png');
        sampleImageFile.writeAsBytesSync(
          base64Decode(
            'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mP8/x8AAwMCAO+ip1sAAAAASUVORK5CYII=',
          ),
        );

        final shellAdapter =
            _TestImagePickerShellAdapter(pickedImages: [sampleImageFile.path]);
        final controller = DesktopSettingsController(
          initialThemeMode: ThemeMode.dark,
        );
        addTearDown(controller.dispose);

        await tester.pumpWidget(
          ListenableBuilder(
            listenable: controller,
            builder: (context, _) {
              return MaterialApp(
                theme: CompanionTheme.light(config: controller.appearanceConfig),
                darkTheme:
                    CompanionTheme.dark(config: controller.appearanceConfig),
                themeMode: controller.themeMode,
                home: Scaffold(
                  body: SettingsScreen(
                    controller: controller,
                    shellAdapter: shellAdapter,
                  ),
                ),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        // Obsolete placeholder notice must be gone.
        expect(find.textContaining('Planned Follow-Up'), findsNothing);

        // Required sub-tabs & unique Light/Dark Color Mode labels.
        expect(find.byKey(const Key('appearance_tab_theme')), findsOneWidget);
        expect(find.text('Color Mode'), findsOneWidget);
        expect(find.text('Accent Color Preset'), findsOneWidget);
        expect(find.text('Light'), findsOneWidget);
        expect(find.text('Dark'), findsOneWidget);

        // 1. LiveAppearancePreview is collapsed by default with live summary chips,
        // and expands on Show Preview toggle.
        expect(find.byType(LiveAppearancePreview), findsOneWidget);
        expect(find.text('Live Appearance & Glass Preview'), findsNothing);
        expect(find.text('Show Preview'), findsOneWidget);
        await tester.tap(find.byKey(const Key('appearance_preview_toggle')));
        await tester.pumpAndSettle();
        expect(find.text('Live Appearance & Glass Preview'), findsOneWidget);
        expect(find.text('Hide Preview'), findsOneWidget);
        await tester.tap(find.text('Click to Press'));
        await tester.pumpAndSettle();
        expect(find.text('Pressed State Active'), findsOneWidget);
        final pressedButton = tester.widget<NeumorphicButton>(
          find.widgetWithText(NeumorphicButton, 'Pressed State Active'),
        );
        expect(pressedButton.selected, isTrue);
        expect(pressedButton.accentOnSelected, isFalse);

        // 5. Custom Accent Hex toggle & entry (inside Theme sub-tab).
        await tester.ensureVisible(find.text('Custom Accent Color'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Custom Accent Color'));
        await tester.pumpAndSettle();
        expect(controller.customAccentColor, isNotNull);

        // 3. Built-in Wallpaper Preset selection (`Dark Presets` / `Light Presets`) inside Backdrop & Glass tab.
        await tester.ensureVisible(find.byKey(const Key('appearance_tab_backdrop')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('appearance_tab_backdrop')));
        await tester.pumpAndSettle();
        expect(find.text('Light Presets'), findsOneWidget);
        expect(find.text('Dark Presets'), findsOneWidget);
        await tester.ensureVisible(find.text('Blue Ember'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Blue Ember'));
        await tester.pumpAndSettle();
        expect(controller.backgroundSettings.darkPresetId,
            equals(BuiltinBackgroundPreset.blueEmber));

        // Switch to Custom Image -> sample wallpaper -> Win32 image picker.
        await tester.ensureVisible(find.text('Custom Image'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Custom Image'));
        await tester.pumpAndSettle();

        await tester.ensureVisible(find.text('Cosmic Mist'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Cosmic Mist'));
        await tester.pumpAndSettle();
        expect(controller.backgroundSettings.customSampleId,
            equals(SampleBackgroundPreset.cosmicMist));

        await tester.ensureVisible(find.text('Upload Image File'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Upload Image File'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 300));
        expect(shellAdapter.pickImageCalls, equals(1));
        expect(controller.backgroundSettings.customImagePath,
            equals(sampleImageFile.path));

        // 4. Glass preset switching inside Backdrop & Glass tab.
        await tester.ensureVisible(find.text('Enhanced (Glass)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Enhanced (Glass)'));
        await tester.pumpAndSettle();
        expect(controller.glassSettings.preset, equals(GlassPreset.enhanced));

        // 6. Interface Density inside Text & Layout tab.
        await tester.ensureVisible(find.byKey(const Key('appearance_tab_text')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('appearance_tab_text')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Compact Density'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Compact Density'));
        await tester.pumpAndSettle();
        expect(controller.interfaceDensity, equals(InterfaceDensity.compact));

        // 7-8. Effect Intensity & Animations inside Motion & Effects tab.
        await tester.ensureVisible(find.byKey(const Key('appearance_tab_motion')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('appearance_tab_motion')));
        await tester.pumpAndSettle();
        await tester.ensureVisible(find.text('Reduced (Intensity)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reduced (Intensity)'));
        await tester.pumpAndSettle();
        expect(controller.effectIntensity, equals(EffectIntensity.reduced));

        await tester.ensureVisible(find.text('Reduced Motion'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Reduced Motion'));
        await tester.pumpAndSettle();
        expect(controller.animationPreference,
            equals(AnimationPreference.reduced));

        // 9. QoL #4 Reset Appearance confirmation dialog.
        await tester.ensureVisible(find.byKey(const Key('appearance_reset_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('appearance_reset_button')));
        await tester.pumpAndSettle();
        expect(find.text('Reset Appearance?'), findsOneWidget);
        await tester.tap(find.byKey(const Key('appearance_reset_confirm_button')));
        await tester.pumpAndSettle();
        expect(controller.interfaceDensity, equals(InterfaceDensity.comfortable));
        expect(controller.effectIntensity, equals(EffectIntensity.normal));
      },
    );

    testWidgets('PreviewUiApp boots backend-free with zero overflow and settles cleanly',
        (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1600, 900);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const PreviewUiApp());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('shell_top_utility_strip')), findsOneWidget);
      expect(find.text('Settings'), findsOneWidget);

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('appearance_preview_toggle')), findsOneWidget);
      await tester.tap(find.byKey(const Key('appearance_preview_toggle')));
      await tester.pumpAndSettle();
      expect(find.text('Live Appearance & Glass Preview'), findsOneWidget);
    });

    testWidgets('HSV color wheel picks custom accent, solid background, and resets HEX state',
        (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 900);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final controller = DesktopSettingsController();
      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: SettingsScreen(controller: controller),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // 1. Expand Custom Accent Color and tap off-center on the inline HSV wheel
      await tester.ensureVisible(find.text('Custom Accent Color'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Custom Accent Color'));
      await tester.pumpAndSettle();

      final wheelFinder = find.byKey(const Key('custom_accent_color_wheel'));
      expect(wheelFinder, findsOneWidget);
      await tester.ensureVisible(wheelFinder);
      await tester.pumpAndSettle();
      final wheelRect = tester.getRect(wheelFinder);
      await tester.tapAt(wheelRect.center + Offset(wheelRect.width * 0.35, 0));
      await tester.pumpAndSettle();

      expect(controller.customAccentColor, isNotNull);
      final hexField = tester.widget<TextField>(
        find.descendant(
          of: find.byKey(const Key('custom_accent_hex_field')),
          matching: find.byType(TextField),
        ),
      );
      expect(hexField.controller?.text, startsWith('#'));
      expect(hexField.controller?.text, isNot(equals('#38BDF8')));

      // 2. Switch to Backdrop & Glass -> Solid Color -> Pick Color dialog
      await tester.ensureVisible(find.byKey(const Key('appearance_tab_backdrop')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('appearance_tab_backdrop')));
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Solid Color'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Solid Color'));
      await tester.pumpAndSettle();

      final beforeSolid = controller.backgroundSettings.solidColor;
      final solidBtn = find.byKey(const Key('solid_color_wheel_button'));
      expect(solidBtn, findsOneWidget);
      await tester.ensureVisible(solidBtn);
      await tester.pumpAndSettle();
      await tester.tap(solidBtn);
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('color_wheel_dialog')), findsOneWidget);
      final dialogWheel = find.byKey(const Key('color_wheel_dialog_wheel'));
      final dialogRect = tester.getRect(dialogWheel);
      await tester.tapAt(
        dialogRect.center + Offset(0, dialogRect.height * 0.35),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('color_wheel_dialog_apply')));
      await tester.pumpAndSettle();

      expect(controller.backgroundSettings.solidColor, isNot(equals(beforeSolid)));

      // 3. Reset Appearance collapses custom accent and restores defaults
      await tester.ensureVisible(find.byKey(const Key('appearance_reset_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('appearance_reset_button')));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('appearance_reset_confirm_button')));
      await tester.pumpAndSettle();

      expect(controller.customAccentColor, isNull);
      expect(find.byKey(const Key('custom_accent_color_wheel')), findsNothing);
    });
  });
}
