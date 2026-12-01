import 'dart:convert';
import 'dart:io';

import 'package:ai_companion_desktop/features/chat/desktop_chat_controller.dart';
import 'package:ai_companion_desktop/features/memory/desktop_memory_controller.dart';
import 'package:ai_companion_desktop/features/profiles/desktop_profile_controller.dart';
import 'package:ai_companion_desktop/features/schedule/desktop_schedule_controller.dart';
import 'package:ai_companion_desktop/features/studio/desktop_studio_controller.dart';
import 'package:ai_companion_desktop/harness/preview_ui_harness.dart';
import 'package:ai_companion_desktop/platform/desktop_client_settings.dart';
import 'package:ai_companion_desktop/platform/windows_toast_adapter.dart';
import 'package:ai_companion_desktop/screens/home_screen.dart';
import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('HomeScreen Live Dashboard & Modular Slot Tests', () {
    void setupViewport(WidgetTester tester, {Size size = const Size(1280, 800)}) {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = size;
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    }

    testWidgets('renders Hero banner, 2x2 summary cards, live ResourcePolicy, and Quick Actions strip', (tester) async {
      setupViewport(tester);

      final settingsSink = PreviewInMemoryClientSettings();
      final client = PreviewOfflineCompanionClient();
      final chat = DesktopChatController(client: client);
      chat.updateModelStatus(client.seed.modelStatus);
      chat.updateActiveCharacterState(client.seed.buildActiveCharacterState());

      final profile = DesktopProfileController(
        chat: chat,
        clientSettings: settingsSink,
      );
      profile.profiles = <Map<String, dynamic>>[
        <String, dynamic>{'id': 'preview-default', 'name': 'Chris', 'status': 'active'},
      ];
      profile.activeProfileId = 'preview-default';

      final studio = DesktopStudioController(chat: chat, clientSettings: settingsSink);
      final memory = DesktopMemoryController(
        client: client,
        profileId: 'preview-default',
        activeCharacterInstanceId: 'char-lyra',
      );
      final schedule = DesktopScheduleController(
        client: client,
        toastAdapter: NoOpDesktopToastAdapter(),
        profileId: 'preview-default',
        isConnected: true,
      );
      final policyNotifier = ValueNotifier<ResourcePolicyStatusOut?>(
        client.seed.resourcePolicy,
      );

      await chat.checkConnection();
      await Future.wait(<Future<void>>[
        studio.loadStudioCatalog(),
        memory.loadMemories(),
        schedule.refreshAll(),
      ]);

      String? tappedRoute;

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: HomeScreen(
              chatController: chat,
              scheduleController: schedule,
              memoryController: memory,
              studioController: studio,
              profileController: profile,
              resourcePolicyListenable: policyNotifier,
              now: DateTime(2026, 12, 1, 9, 30),
              onNavigateToChat: () => tappedRoute = 'chat',
              onNavigateToSchedule: () => tappedRoute = 'schedule',
              onNavigateToMemory: () => tappedRoute = 'memory',
              onNavigateToStudio: () => tappedRoute = 'studio',
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('home_hero_banner_card')), findsOneWidget);
      expect(find.textContaining('Good morning, Chris'), findsOneWidget);
      expect(find.byKey(const Key('home_next_up_card')), findsOneWidget);
      expect(find.byKey(const Key('home_ai_companion_card')), findsOneWidget);
      expect(find.byKey(const Key('home_today_card')), findsOneWidget);
      expect(find.byKey(const Key('home_memory_highlights_card')), findsOneWidget);
      expect(find.byKey(const Key('home_quick_actions_strip')), findsOneWidget);

      // Quick Actions Strip labels avoid bare nav-rail duplicates and route cleanly
      expect(find.text('Ask Lyra'), findsWidgets);
      expect(find.text('Schedule Workspace'), findsOneWidget);
      expect(find.text('Memory Center'), findsOneWidget);
      expect(find.text('Character Studio'), findsOneWidget);

      await tester.tap(find.text('Character Studio'));
      await tester.pumpAndSettle();
      expect(tappedRoute, 'studio');

      await tester.tap(find.text('Schedule Workspace'));
      await tester.pumpAndSettle();
      expect(tappedRoute, 'schedule');

      await tester.tap(find.text('Memory Center'));
      await tester.pumpAndSettle();
      expect(tappedRoute, 'memory');

      // Live resourcePolicyListenable updates card badge dynamically
      policyNotifier.value = const ResourcePolicyStatusOut(
        requestedMode: 'low_impact',
        effectiveMode: 'low_impact',
        lowImpactActive: true,
        lowImpactStrategy: 'cpu_eco',
        cooldownSeconds: 45,
        deferredBackgroundWork: true,
        requestedProfile: 'eco',
        telemetrySource: 'preview',
      );
      await tester.pumpAndSettle();
      expect(find.text('Low-Impact'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      policyNotifier.dispose();
      schedule.dispose();
      memory.dispose();
      studio.dispose();
      profile.dispose();
      chat.dispose();
      client.close();
    });

    testWidgets('HomeHighlightSlot builder swaps Card #4 cleanly and handles disconnected offline fallback', (tester) async {
      setupViewport(tester, size: const Size(1024, 640));

      final disconnectedClient = CompanionClient(baseUrl: 'http://127.0.0.1:8000');
      final chat = DesktopChatController(client: disconnectedClient);
      addTearDown(() {
        chat.dispose();
        disconnectedClient.close();
      });

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.light(),
          home: Scaffold(
            body: HomeScreen(
              chatController: chat,
              highlightSlotBuilder: (context, ext, accent) => const Card(
                key: Key('custom_health_slot_card'),
                child: Text('Wellness Telemetry Slot'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byKey(const Key('custom_health_slot_card')), findsOneWidget);
      expect(find.byKey(const Key('home_memory_highlights_card')), findsNothing);
      expect(find.text('Local AI Runtime Offline'), findsOneWidget);
      expect(find.text('Runtime offline'), findsOneWidget);
      expect(find.text('Provider: Not connected'), findsOneWidget);
      expect(find.text('Ask Companion'), findsWidgets);
    });

    testWidgets('Home Hero Banner renders validated custom Studio avatar override consistently', (tester) async {
      setupViewport(tester);

      // Minimal valid 1x1 PNG file for offline FileImage consistency check
      final tempDir = Directory.systemTemp.createTempSync('home_avatar_test');
      addTearDown(() {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      });
      final avatarFile = File('${tempDir.path}\\lyra_custom.png');
      final tinyPngBytes = base64Decode(
        'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=',
      );
      avatarFile.writeAsBytesSync(tinyPngBytes);

      final settingsSink = PreviewInMemoryClientSettings(
        initialStudioMediaConfig: StudioMediaConfig(
          characterAvatarOverrides: <String, String>{'char-lyra': avatarFile.path},
        ),
      );
      final client = PreviewOfflineCompanionClient();
      final chat = DesktopChatController(client: client);
      chat.updateActiveCharacterState(client.seed.buildActiveCharacterState());
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat, clientSettings: settingsSink);
      await studio.loadStudioCatalog();
      // Wait microtask for initial _hydrateMediaConfig readStudioMediaConfig
      await tester.pump(const Duration(milliseconds: 50));

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: HomeScreen(
              chatController: chat,
              studioController: studio,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(
        find.byWidgetPredicate(
          (w) => w is Image && w.image is ResizeImage,
        ),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      studio.dispose();
      chat.dispose();
      client.close();
    });
  });
}
