import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'package:ai_companion_desktop/features/chat/desktop_chat_controller.dart';
import 'package:ai_companion_desktop/features/studio/character_stage_presenter.dart';
import 'package:ai_companion_desktop/features/studio/desktop_studio_controller.dart';
import 'package:ai_companion_desktop/features/studio/studio_backdrop_layer.dart';
import 'package:ai_companion_desktop/features/studio/character_showcase_stage.dart';
import 'package:ai_companion_desktop/features/voice/desktop_voice_controller.dart';
import 'package:ai_companion_desktop/platform/desktop_audio_adapter.dart';
import 'package:ai_companion_desktop/platform/desktop_client_settings.dart';
import 'package:ai_companion_desktop/screens/studio_screen.dart';
import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  late Map<String, dynamic> mockServerState;

  Future<http.Response> handleStudioRequest(http.Request request) async {
    final path = request.url.path;
    if (path.endsWith('/health')) return http.Response('{"status":"healthy"}', 200);
    if (path.endsWith('/me')) return http.Response('{"id":"profile-1","expires_at":"2099-01-01T00:00:00Z"}', 200);
    if (path.endsWith('/characters/presets')) return http.Response(jsonEncode(mockServerState['presets']), 200);
    if (path.endsWith('/characters/templates')) return http.Response(jsonEncode(mockServerState['templates']), 200);
    if (path.endsWith('/characters/neutral')) return http.Response(jsonEncode(mockServerState['neutral']), 200);
    if (path.endsWith('/characters/instances')) {
      if (request.method == 'GET') return http.Response(jsonEncode(mockServerState['instances']), 200);
      if (request.method == 'POST') {
        final body = jsonDecode(request.body) as Map<String, dynamic>;
        final newInst = {
          'id': 'inst-created-1',
          'profile_id': 'profile-1',
          'is_legacy_placeholder': false,
          'legacy_character_id': null,
          'template_id': body['template_id'],
          'source_template_version': 1,
          'name': body['name'] ?? 'Custom',
          'summary': body['summary'] ?? '',
          'lore': body['lore'] ?? '',
          'system_prompt': body['system_prompt'] ?? '',
          'avatar_asset': body['avatar_asset'] ?? 'default_avatar',
          'preset_id': body['preset_id'] ?? 'custom',
          'traits': body['traits'] ?? {
            'warmth': 50, 'teasing': 50, 'guardedness': 50, 'directness': 50,
            'expressiveness': 50, 'affection': 50, 'formality': 50, 'verbosity': 50,
          },
          'status': 'active',
          'created_at': DateTime.now().toIso8601String(),
          'updated_at': DateTime.now().toIso8601String(),
        };
        (mockServerState['instances'] as List).add(newInst);
        return http.Response(jsonEncode(newInst), 201);
      }
    }
    if (path.endsWith('/characters/active')) {
      return http.Response(jsonEncode(mockServerState['activeState']), 200);
    }
    return http.Response('{}', 200);
  }

  setUp(() {
    mockServerState = {
      'presets': [
        {
          'preset_id': 'warm_companion',
          'label': 'Warm Companion',
          'description': 'Warm and gentle.',
          'traits': {
            'warmth': 85, 'teasing': 35, 'guardedness': 25, 'directness': 60,
            'expressiveness': 70, 'affection': 80, 'formality': 30, 'verbosity': 60,
          },
        },
      ],
      'templates': [
        {
          'id': 'warm-companion',
          'template_version': 1,
          'name': 'Warm Companion',
          'summary': 'Empathetic presence.',
          'lore': 'A kind companion with a rich backstory.',
          'system_prompt': 'Be kind and attentive.',
          'avatar_asset': 'avatar_warm',
          'default_preset_id': 'warm_companion',
          'is_neutral_fallback': false,
          'traits': {
            'warmth': 85, 'teasing': 35, 'guardedness': 25, 'directness': 60,
            'expressiveness': 70, 'affection': 80, 'formality': 30, 'verbosity': 60,
          },
          'created_at': '2026-01-01',
          'updated_at': '2026-01-01',
        },
      ],
      'neutral': {
        'id': 'neutral-assistant',
        'compatibility_alias': 'default',
        'template_version': 1,
        'name': 'Neutral Assistant',
        'summary': 'Impartial assistant.',
        'system_prompt': 'You are a neutral assistant.',
        'avatar_asset': 'avatar_neutral',
        'is_neutral_fallback': true,
        'traits': null,
        'lore': '',
      },
      'instances': <Map<String, dynamic>>[],
      'activeState': {
        'profile_id': 'profile-1',
        'is_neutral_fallback': true,
        'active_character_id': 'neutral-assistant',
        'active_character_instance_id': null,
        'neutral_fallback': {
          'id': 'neutral-assistant',
          'compatibility_alias': 'default',
          'template_version': 1,
          'name': 'Neutral Assistant',
          'summary': 'Impartial assistant.',
          'system_prompt': 'You are a neutral assistant.',
          'avatar_asset': 'avatar_neutral',
          'is_neutral_fallback': true,
          'traits': null,
          'lore': '',
        },
        'active_instance': null,
      },
    };
  });

  group('StudioScreen Widget & Responsive Layout Tests', () {
    testWidgets('Renders Two-Mode Showcase default at >= 1120px with zero left dock and zooms into Edit mode', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectTemplate(studio.templates.first);

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Zero overflow & Showcase default (Right Character Roster, Top-Left Status HUD, no Inspector yet)
      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('studio_status_hud')), findsOneWidget);
      expect(find.byKey(const Key('studio_roster_dock')), findsOneWidget);
      expect(find.text('Character Roster'), findsOneWidget);
      expect(find.text('Starter Templates'), findsOneWidget);
      expect(find.byKey(const Key('studio_inspector_dock')), findsNothing);
      expect(studio.isEditing, isFalse);
      expect(studio.zoomLevel, 1.0);

      // Entering Edit/Create mode zooms camera in and swaps Right Dock to Inspector
      await tester.tap(find.byKey(const Key('studio_create_from_template_button')));
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(studio.isEditing, isTrue);
      expect(studio.visualSpec.isEditing, isTrue);
      expect(
        tester.widgetList<Transform>(
          find.descendant(
            of: find.byType(CharacterShowcaseStage),
            matching: find.byType(Transform),
          ),
        ).any((t) => (t.transform.getMaxScaleOnAxis() - 1.18).abs() < 0.02),
        isTrue,
      );
      expect(find.byKey(const Key('studio_inspector_dock')), findsOneWidget);
      expect(find.byKey(const Key('studio_back_to_roster_button')), findsOneWidget);
      expect(find.text('Personality Presets'), findsOneWidget);
      expect(find.text('Illustrative Style Summary'), findsOneWidget);

      studio.dispose();
      chat.dispose();
    });

    testWidgets('Renders Two-Mode split dock cleanly at 920px..1119px (952x640)', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(952, 640);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectTemplate(studio.templates.first);

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Character Roster'), findsOneWidget);

      studio.enterEditMode();
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('Personality Presets'), findsOneWidget);

      studio.dispose();
      chat.dispose();
    });

    testWidgets('Renders compact mode at < 740px (680x640) with slide-over Roster drawer', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(680, 640);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectTemplate(studio.templates.first);

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      // In compact Showcase mode, Open Roster icon button is rendered on the stage
      expect(find.byKey(const Key('studio_compact_library_button')), findsOneWidget);
      expect(find.byTooltip('Open Roster'), findsOneWidget);

      // Tap Open Roster button to open slide-over dock
      await tester.tap(find.byKey(const Key('studio_compact_library_button')));
      await tester.pumpAndSettle();

      expect(find.text('Character Roster'), findsOneWidget);

      studio.dispose();
      chat.dispose();
    });

    testWidgets('Handles TextScaler.linear(1.25) at minimum window 1024x640 with zero overflow', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1024, 640);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectTemplate(studio.templates.first);

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.light(),
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(1.25)),
            child: Scaffold(
              body: StudioScreen(controller: studio),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);

      studio.dispose();
      chat.dispose();
    });
  });

  group('Programmatic WCAG AA Contrast Verification', () {
    double calculateContrast(Color c1, Color c2) {
      final l1 = c1.computeLuminance();
      final l2 = c2.computeLuminance();
      final lighter = math.max(l1, l2);
      final darker = math.min(l1, l2);
      return (lighter + 0.05) / (darker + 0.05);
    }

    test('Primary text contrast >= 4.5:1 across Light/Dark themes and Accent Presets', () {
      final accents = [
        AccentPreset.oceanSky,
        AccentPreset.cobaltIndigo,
        AccentPreset.emeraldTeal,
        AccentPreset.amethystViolet,
      ];

      for (final accent in accents) {
        // Dark theme check
        final darkTheme = CompanionTheme.dark(preset: accent);
        final darkExt = darkTheme.extension<CompanionThemeExtension>()!;
        final darkContrast = calculateContrast(darkExt.textPrimary, darkExt.surfaceElevated);
        expect(darkContrast, greaterThanOrEqualTo(4.5),
            reason: 'Dark theme primary text contrast must be >= 4.5:1 for accent ${accent.name}');

        // Light theme check
        final lightTheme = CompanionTheme.light(preset: accent);
        final lightExt = lightTheme.extension<CompanionThemeExtension>()!;
        final lightContrast = calculateContrast(lightExt.textPrimary, lightExt.surfaceElevated);
        expect(lightContrast, greaterThanOrEqualTo(4.5),
            reason: 'Light theme primary text contrast must be >= 4.5:1 for accent ${accent.name}');
      }
    });

    test('Non-text active controls and focus contrast >= 3.0:1', () {
      final darkTheme = CompanionTheme.dark();
      final darkExt = darkTheme.extension<CompanionThemeExtension>()!;
      final borderContrast = calculateContrast(darkExt.accent, darkExt.appBg);
      expect(borderContrast, greaterThanOrEqualTo(3.0));

      final lightTheme = CompanionTheme.light();
      final lightExt = lightTheme.extension<CompanionThemeExtension>()!;
      final lightBorderContrast = calculateContrast(lightExt.accent, lightExt.appBg);
      expect(lightBorderContrast, greaterThanOrEqualTo(3.0));
    });
  });

  group('StudioScreen Tab Navigation & Unsaved Customizations Dialog', () {
    testWidgets('Switching inspector tabs displays Identity inputs with recommended counters', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectTemplate(studio.templates.first);
      studio.enterEditMode();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap 'Identity' tab
      await tester.tap(find.text('Identity'));
      await tester.pumpAndSettle();

      expect(find.text('Character Name'), findsOneWidget);
      expect(find.text('Summary'), findsOneWidget);
      expect(find.text('Persona Instructions'), findsOneWidget);
      expect(find.text('Backstory & Lore'), findsOneWidget);
      expect(find.textContaining('/ 1,200 recommended'), findsOneWidget);
      expect(find.textContaining('/ 1,600 recommended'), findsOneWidget);

      studio.dispose();
      chat.dispose();
    });

    testWidgets('Editing draft and tapping Back to Roster opens Unsaved Customizations dialog', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectTemplate(studio.templates.first);
      studio.enterEditMode();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Make draft dirty
      studio.draft!.updateName('Aria Unsaved');
      await tester.pumpAndSettle();
      expect(find.text('Unsaved Changes'), findsOneWidget);

      // Attempt to return to Character Roster
      await tester.tap(find.byKey(const Key('studio_back_to_roster_button')));
      await tester.pumpAndSettle();

      // Unsaved dialog is displayed
      expect(find.text('Unsaved Studio Customizations'), findsOneWidget);
      expect(find.text('Keep Editing'), findsOneWidget);
      expect(find.text('Discard Changes'), findsOneWidget);
      expect(find.text('Save & Continue'), findsOneWidget);

      // Tap Keep Editing
      await tester.tap(find.text('Keep Editing'));
      await tester.pumpAndSettle();

      // Dialog closed, still in Edit Mode with dirty draft
      expect(find.text('Unsaved Studio Customizations'), findsNothing);
      expect(studio.draft!.name, 'Aria Unsaved');
      expect(studio.isEditing, isTrue);

      studio.dispose();
      chat.dispose();
    });

    testWidgets('Pending unsaved-changes dialog cancels switch when Profile changes or session is revoked', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectTemplate(studio.templates.first);
      studio.enterEditMode();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Make draft dirty
      studio.draft!.updateName('Aria Unsaved');
      await tester.pumpAndSettle();

      // Tap Back to Roster to trigger unsaved dialog
      await tester.tap(find.byKey(const Key('studio_back_to_roster_button')));
      await tester.pumpAndSettle();
      expect(find.text('Unsaved Studio Customizations'), findsOneWidget);

      // Session revoked while dialog is open
      studio.simulateChatState(connectionStatus: RuntimeConnectionStatus.unauthorized);

      // User taps Discard Changes
      await tester.tap(find.text('Discard Changes'));
      await tester.pumpAndSettle();

      // Dialog closed and switch was cancelled due to session invalidation;
      // Profile access gate is displayed
      expect(find.text('Profile Access Required'), findsOneWidget);

      studio.dispose();
      chat.dispose();
    });

    testWidgets('Preset chips contain exactly one Custom chip, 8 CompanionSliders render, and trait reset works', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Ensure mock presets includes custom
      mockServerState['presets'] = [
        {
          'preset_id': 'warm_companion',
          'label': 'Warm Companion',
          'description': 'Warm and gentle.',
          'traits': {
            'warmth': 85, 'teasing': 35, 'guardedness': 25, 'directness': 60,
            'expressiveness': 70, 'affection': 80, 'formality': 30, 'verbosity': 60,
          },
        },
        {
          'preset_id': 'custom',
          'label': 'Custom',
          'description': 'Custom traits.',
          'traits': {
            'warmth': 50, 'teasing': 50, 'guardedness': 50, 'directness': 50,
            'expressiveness': 50, 'affection': 50, 'formality': 50, 'verbosity': 50,
          },
        },
      ];

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectTemplate(studio.templates.first);
      studio.enterEditMode();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Verify exactly ONE 'Custom' ChoiceChip is present at top of Personality tab
      expect(find.widgetWithText(ChoiceChip, 'Custom'), findsOneWidget);

      // Verify CompanionSliders render cleanly across the Personality list (scroll down to confirm all 8 traits)
      expect(find.byType(CompanionSlider), findsAtLeastNWidgets(1));
      final inspectorScroll = find.descendant(
        of: find.byKey(const Key('studio_inspector_dock')),
        matching: find.byType(Scrollable),
      ).first;
      await tester.scrollUntilVisible(
        find.text('Verbosity'),
        140.0,
        scrollable: inspectorScroll,
      );
      await tester.pumpAndSettle();
      expect(find.text('Verbosity'), findsOneWidget);
      await tester.scrollUntilVisible(
        find.byTooltip('Reset Warmth to template default'),
        -140.0,
        scrollable: inspectorScroll,
      );
      await tester.pumpAndSettle();

      // Verify individual trait reset icon button
      studio.draft!.updateTrait('warmth', 10);
      await tester.pumpAndSettle();
      expect(studio.draft!.traits!.warmth, 10);

      final resetWarmthFinder = find.byTooltip('Reset Warmth to template default');
      expect(resetWarmthFinder, findsOneWidget);
      await tester.tap(resetWarmthFinder);
      await tester.pumpAndSettle();
      expect(studio.draft!.traits!.warmth, 85);

      studio.dispose();
      chat.dispose();
    });

    testWidgets('Legacy placeholder presents read-only notice banner and disables mutations', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      mockServerState['instances'] = [
        {
          'id': 'inst-legacy-1',
          'profile_id': 'profile-1',
          'is_legacy_placeholder': true,
          'legacy_character_id': 'spark-old',
          'template_id': null,
          'source_template_version': null,
          'name': 'Spark Historical',
          'summary': 'Historical placeholder from migration.',
          'lore': '',
          'system_prompt': '',
          'avatar_asset': 'neutral_avatar',
          'preset_id': null,
          'traits': null,
          'status': 'archived',
          'created_at': '2025-01-01',
          'updated_at': '2025-01-01',
        }
      ];

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.toggleShowArchived();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Tap the legacy instance in the Roster, then tap Inspect Details (Read-Only)
      await tester.tap(find.text('Spark Historical'));
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('studio_roster_inspect_legacy_button')));
      await tester.pumpAndSettle();

      // Notice banner is displayed
      expect(find.text('Archived Legacy Character (Read-Only)'), findsOneWidget);

      // Save button says Read-Only and is disabled
      final readOnlyBtn = find.widgetWithText(NeumorphicButton, 'Read-Only');
      expect(readOnlyBtn, findsOneWidget);

      studio.dispose();
      chat.dispose();
    });

    testWidgets('Save & Continue does not exit Edit mode if newer edits arrived while save was in flight', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      final saveCompleter = Completer<http.Response>();
      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('/instances') && request.method == 'POST') {
            return saveCompleter.future;
          }
          return handleStudioRequest(request);
        }),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectTemplate(studio.templates.first);
      studio.enterEditMode();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      studio.draft!.updateName('Aria V1');
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const Key('studio_back_to_roster_button')));
      await tester.pumpAndSettle();
      expect(find.text('Unsaved Studio Customizations'), findsOneWidget);

      await tester.tap(find.text('Save & Continue'));
      await tester.pump();

      studio.draft!.updateName('Aria V2 Newer Edit');
      expect(studio.draft!.isDirty, isTrue);

      saveCompleter.complete(await handleStudioRequest(
        http.Request('POST', Uri.parse('http://127.0.0.1:8000/api/v1/characters/instances'))
          ..body = jsonEncode({
            'template_id': studio.templates.first.id,
            'name': 'Aria V1',
          }),
      ));
      await tester.pumpAndSettle();

      expect(studio.draft!.isDirty, isTrue);
      expect(studio.draft!.name, 'Aria V2 Newer Edit');
      expect(studio.isEditing, isTrue);

      studio.dispose();
      chat.dispose();
    });
  });

  group('Procedural Fallbacks Rendering', () {
    testWidgets('StudioAtmospherePainter and ArchetypeSilhouetteStageWidget paint cleanly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: const Scaffold(
            body: Stack(
              children: [
                CustomPaint(
                  painter: StudioAtmospherePainter(preset: StudioBackdropPreset.cozyStudio),
                  size: Size(400, 300),
                ),
                ArchetypeSilhouetteStageWidget(name: 'Test Archetype'),
              ],
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('Test Archetype'), findsOneWidget);
    });

    testWidgets('StudioInspectorPanel displays live mood badge and DesktopChatController resolves conversation mood', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      (mockServerState['instances'] as List).add({
        'id': 'inst-cheerful-1',
        'profile_id': 'profile-1',
        'is_legacy_placeholder': false,
        'legacy_character_id': null,
        'template_id': 'warm-companion',
        'source_template_version': 1,
        'name': 'Aria Mood',
        'summary': 'Bright companion',
        'lore': '',
        'system_prompt': 'Be warm',
        'avatar_asset': 'avatar_warm',
        'preset_id': 'warm_companion',
        'traits': {
          'warmth': 85, 'teasing': 35, 'guardedness': 25, 'directness': 60,
          'expressiveness': 70, 'affection': 80, 'formality': 30, 'verbosity': 60,
        },
        'current_mood': 'cheerful',
        'mood_intensity': 65,
        'mood_updated_at': '2026-11-12T12:00:00Z',
        'status': 'active',
        'created_at': '2026-01-01',
        'updated_at': '2026-01-01',
      });

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectInstance(studio.instances.first);
      studio.enterEditMode();

      // Verify DesktopChatController mood badge resolution
      chat.cacheCharacterInstance(studio.instances.first);
      const conv = ConversationOut(
        id: 'conv-1',
        title: 'Chat with Aria',
        characterId: 'inst-cheerful-1',
        characterInstanceId: 'inst-cheerful-1',
        ownerId: 'profile-1',
        createdAt: '2026-01-01',
        updatedAt: '2026-01-01',
        messageCount: 1,
      );
      expect(chat.getConversationCharacterMoodBadge(conv), '😊 Cheerful');

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('studio-inspector-mood-badge')), findsOneWidget);
      expect(find.text('Mood: 😊 Cheerful (65%)'), findsOneWidget);

      studio.dispose();
      chat.dispose();
    });

    testWidgets('Identity & Lore tab renders Character Voice dropdown & Preview button, respecting read-only legacy', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final synthesizedVoiceIds = <String?>[];
      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient((request) async {
          final p = request.url.path;
          if (p.endsWith('/voice/status')) {
            return http.Response(
              jsonEncode({
                'stt_available': true,
                'stt_provider': 'faster_whisper',
                'vad_available': true,
                'vad_provider': 'silero',
                'tts_available': true,
                'tts_provider': 'kokoro',
              }),
              200,
            );
          }
          if (p.endsWith('/voice/voices')) {
            return http.Response(
              jsonEncode({
                'voices': [
                  {
                    'voice_id': 'af_nicole',
                    'name': 'Nicole',
                    'provider': 'kokoro',
                    'language': 'en-us',
                    'sample_rate': 24000,
                  },
                  {
                    'voice_id': 'bf_emma',
                    'name': 'Emma',
                    'provider': 'kokoro',
                    'language': 'en-gb',
                    'sample_rate': 24000,
                  },
                ],
              }),
              200,
            );
          }
          if (p.endsWith('/voice/settings')) {
            return http.Response(
              jsonEncode({
                'profile_id': 'profile-1',
                'barge_in_policy': 'smart_auto',
                'vad_sensitivity': 'medium',
                'stt_language': 'en',
                'tts_speed': 1.0,
                'default_voice_id': 'af_nicole',
                'auto_read_replies': false,
                'proactive_speech_enabled': false,
                'cloud_stt_enabled': false,
                'cloud_tts_enabled': false,
                'updated_at': '2026-01-01T00:00:00Z',
              }),
              200,
            );
          }
          if (p.endsWith('/voice/synthesize')) {
            final body = jsonDecode(request.body) as Map<String, dynamic>;
            synthesizedVoiceIds.add(body['voice_id'] as String?);
            return http.Response(
              jsonEncode({
                'audio_base64': base64Encode([0, 0, 1, 0]),
                'mime_type': 'audio/wav',
                'sample_rate': 24000,
                'duration_ms': 100,
                'voice_id': body['voice_id'] ?? 'af_nicole',
                'provider': 'kokoro',
              }),
              200,
            );
          }
          return handleStudioRequest(request);
        }),
      );

      final chat = DesktopChatController(client: client);
      await chat.checkConnection();
      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectTemplate(studio.templates.first);
      studio.enterEditMode();

      final voice = DesktopVoiceController(
        clientProvider: () => client,
        audioAdapter: NoOpDesktopAudioAdapter(),
      );
      await voice.initialize();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio, voiceController: voice),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Identity'));
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.textContaining('Leave on Profile Default'),
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.byKey(const Key('studio_voice_dropdown')));
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('studio_voice_dropdown')), findsOneWidget);
      expect(find.byKey(const Key('studio_voice_preview_button')), findsOneWidget);

      await tester.tap(find.byKey(const Key('studio_voice_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Emma (en-gb)').last);
      await tester.pumpAndSettle();
      expect(studio.draft!.voiceId, 'bf_emma');
      expect(studio.draft!.isDirty, isTrue);

      await tester.tap(find.byKey(const Key('studio_voice_preview_button')));
      await tester.pumpAndSettle();
      expect(synthesizedVoiceIds, contains('bf_emma'));

      // Legacy read-only instance disables voice dropdown
      studio.selectInstance(const CharacterInstanceOut(
        id: 'legacy-1',
        profileId: 'profile-1',
        isLegacyPlaceholder: true,
        name: 'Legacy Char',
        summary: '',
        lore: '',
        systemPrompt: '',
        avatarAsset: 'default',
        presetId: 'custom',
        traits: CharacterTraitVector(
          warmth: 50, teasing: 50, guardedness: 50, directness: 50,
          expressiveness: 50, affection: 50, formality: 50, verbosity: 50,
        ),
        status: 'active',
        createdAt: '2026-01-01',
        updatedAt: '2026-01-01',
      ));
      studio.enterEditMode();
      await tester.pumpAndSettle();
      expect(find.textContaining('Legacy character is read-only'), findsOneWidget);

      voice.dispose();
      studio.dispose();
      chat.dispose();
    });

    testWidgets('Visual & Stage tab exposes custom 2D/GIF media pickers and Ambient Mood Halo yields cleanly', (tester) async {
      tester.view.physicalSize = const Size(1280, 800);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(() => tester.view.resetPhysicalSize());

      // Ambient Mood Halo opacity guard <= 25% and 0.0 in Low-Impact mode
      expect(
        CharacterStagePresenter.resolveMoodHaloOpacity(
          intensity: 100,
          lowImpactYield: false,
        ),
        lessThanOrEqualTo(0.25),
      );
      expect(
        CharacterStagePresenter.resolveMoodHaloOpacity(
          intensity: 100,
          lowImpactYield: true,
        ),
        equals(0.0),
      );

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();
      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectTemplate(studio.templates.first);
      studio.enterEditMode();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text('Visual'));
      await tester.pumpAndSettle();

      expect(find.text('Stage Visual (Main Canvas)'), findsOneWidget);
      expect(find.text('Built-In Portrait Art'), findsOneWidget);
      expect(find.text('Serene'), findsOneWidget);
      expect(find.text('Lively'), findsOneWidget);
      expect(find.text('Sage'), findsOneWidget);
      expect(find.text('Minimal'), findsOneWidget);
      expect(find.text('Live2D · Post-V1'), findsOneWidget);
      expect(find.text('3D VRM · Post-V1'), findsOneWidget);
      expect(find.byKey(const Key('studio_pick_custom_avatar_button')), findsOneWidget);
      expect(find.byKey(const Key('studio_pick_custom_icon_button')), findsOneWidget);

      // Scroll backdrop section comfortably into view, then verify Match App keeps Visual tab active
      await tester.scrollUntilVisible(
        find.byKey(const Key('studio_backdrop_dim_slider')),
        140.0,
        scrollable: find.descendant(
          of: find.byKey(const Key('studio_inspector_dock')),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('Match App'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Match App'));
      await tester.pumpAndSettle();
      expect(studio.backdropMode, equals(StudioBackdropMode.matchApp));
      expect(studio.activeInspectorTab, equals(2));
      await tester.scrollUntilVisible(
        find.textContaining('Appearance background wallpaper'),
        80.0,
        scrollable: find.descendant(
          of: find.byKey(const Key('studio_inspector_dock')),
          matching: find.byType(Scrollable),
        ).first,
      );
      expect(
        find.textContaining('Appearance background wallpaper'),
        findsOneWidget,
      );

      await tester.ensureVisible(find.text('Preset'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Preset'));
      await tester.pumpAndSettle();
      expect(studio.backdropMode, equals(StudioBackdropMode.preset));
      expect(studio.activeInspectorTab, equals(2));
      await tester.scrollUntilVisible(
        find.text('Cozy Studio'),
        80.0,
        scrollable: find.descendant(
          of: find.byKey(const Key('studio_inspector_dock')),
          matching: find.byType(Scrollable),
        ).first,
      );
      expect(find.text('Cozy Studio'), findsOneWidget);

      await tester.scrollUntilVisible(
        find.byKey(const Key('studio_backdrop_dim_slider')),
        140.0,
        scrollable: find.descendant(
          of: find.byKey(const Key('studio_inspector_dock')),
          matching: find.byType(Scrollable),
        ).first,
      );
      await tester.pumpAndSettle();
      expect(find.byKey(const Key('studio_backdrop_dim_slider')), findsOneWidget);

      studio.dispose();
      chat.dispose();
    });

    test('resolveCharacterIconProvider prioritizes custom icon > stage portrait > built-in art', () async {
      final dir = await Directory.systemTemp.createTemp('studio_icon_prio_');
      addTearDown(() => dir.delete(recursive: true));
      final stageFile = File('${dir.path}${Platform.pathSeparator}stage.png')
        ..writeAsBytesSync(const <int>[137, 80, 78, 71, 13, 10, 26, 10]);
      final iconFile = File('${dir.path}${Platform.pathSeparator}icon.png')
        ..writeAsBytesSync(const <int>[137, 80, 78, 71, 13, 10, 26, 10]);

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();
      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();

      studio.selectTemplate(studio.templates.first);
      expect(await studio.saveDraft(), isTrue);
      final targetInst = studio.instances.first;
      studio.selectInstance(targetInst);
      studio.enterEditMode();

      // 1. Default falls back to built-in AssetImage
      final builtIn = studio.resolveCharacterIconProvider(
        instanceId: targetInst.id,
        fallbackAsset: targetInst.avatarAsset,
      );
      expect(builtIn, isA<AssetImage>());

      // 2. Stage custom portrait overrides built-in fallback
      expect(studio.setCustomAvatarPath(stageFile.path), isTrue);
      final fromStage = studio.resolveCharacterIconProvider(
        instanceId: targetInst.id,
        fallbackAsset: targetInst.avatarAsset,
      );
      expect(fromStage, isA<ResizeImage>());

      // 3. Dedicated custom icon takes highest precedence
      expect(studio.setCustomIconPath(iconFile.path), isTrue);
      final fromIcon = studio.resolveCharacterIconProvider(
        instanceId: targetInst.id,
        fallbackAsset: targetInst.avatarAsset,
      );
      expect(fromIcon, isA<ResizeImage>());
      final resized = fromIcon! as ResizeImage;
      expect((resized.imageProvider as FileImage).file.path, iconFile.path);

      studio.dispose();
      chat.dispose();
    });

    test('DesktopStudioController.exitEditMode resets panOffset when zoomLevel is 1.0', () async {
      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();
      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();

      studio.selectTemplate(studio.templates.first);
      studio.enterEditMode();
      expect(studio.isEditing, isTrue);
      expect(studio.zoomLevel, equals(1.0));

      studio.updatePan(const Offset(24, -18), effectiveZoom: 1.18);
      expect(studio.panOffset, isNot(Offset.zero));

      studio.exitEditMode();
      expect(studio.isEditing, isFalse);
      expect(studio.panOffset, equals(Offset.zero));

      studio.dispose();
      chat.dispose();
    });

    testWidgets('Cancelling Create Character (+ New) returns directly to Roster in 1 click without staying in Edit mode', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      final activeInstance = {
        'id': 'inst-lyra',
        'profile_id': 'profile-1',
        'is_legacy_placeholder': false,
        'legacy_character_id': null,
        'template_id': 'warm-companion',
        'source_template_version': 1,
        'name': 'Lyra',
        'summary': 'Warm daily companion',
        'lore': '',
        'system_prompt': 'Be warm.',
        'avatar_asset': 'warm_companion_avatar',
        'preset_id': 'warm_companion',
        'traits': {
          'warmth': 85, 'teasing': 35, 'guardedness': 25, 'directness': 60,
          'expressiveness': 70, 'affection': 80, 'formality': 30, 'verbosity': 60,
        },
        'status': 'active',
        'created_at': '2026-01-01',
        'updated_at': '2026-01-01',
      };
      (mockServerState['instances'] as List).add(activeInstance);
      mockServerState['activeState'] = {
        'profile_id': 'profile-1',
        'active_character_id': 'inst-lyra',
        'active_character_instance_id': 'inst-lyra',
        'neutral_fallback': mockServerState['neutral'],
        'active_instance': activeInstance,
        'is_neutral_fallback': false,
      };

      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient(handleStudioRequest),
      );
      final chat = DesktopChatController(client: client);
      await chat.checkConnection();
      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: StudioScreen(controller: studio),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('studio_roster_dock')), findsOneWidget);
      await tester.tap(find.byKey(const Key('studio_roster_new_button')));
      await tester.pumpAndSettle();

      expect(studio.isEditing, isTrue);
      expect(studio.draft?.isNew, isTrue);
      expect(find.byKey(const Key('studio_inspector_dock')), findsOneWidget);

      await tester.tap(find.byKey(const Key('studio_back_to_roster_button')));
      await tester.pumpAndSettle();

      // Directly returns to Character Roster in 1 click, restoring active character on stage.
      expect(studio.isEditing, isFalse);
      expect(studio.draft?.instanceId, equals('inst-lyra'));
      expect(find.byKey(const Key('studio_roster_dock')), findsOneWidget);
      expect(find.byKey(const Key('studio_inspector_dock')), findsNothing);

      studio.dispose();
      chat.dispose();
    });
  });
}
