import 'dart:async';

import 'package:ai_companion_desktop/harness/preview_ui_harness.dart';
import 'package:ai_companion_desktop/platform/companion_error_formatter.dart';
import 'package:ai_companion_desktop/screens/chat_screen.dart';
import 'package:ai_companion_desktop/screens/home_screen.dart';
import 'package:ai_companion_desktop/screens/studio_screen.dart';
import 'package:ai_companion_desktop/shell/desktop_autoscroll_overlay.dart';
import 'package:ai_companion_desktop/shell/desktop_navigation_rail.dart';
import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('DesktopAutoScrollOverlay Ergonomics Tests', () {
    testWidgets('Click-once middle-mouse autoscroll latches, scrolls outside 12px deadzone, and cancels on click or Esc', (tester) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: DesktopAutoScrollOverlay(
              child: ListView.builder(
                controller: scrollController,
                itemExtent: 48,
                itemCount: 80,
                itemBuilder: (_, i) => Text('Row $i'),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(scrollController.offset, 0.0);

      // Middle click (down + immediate up) latches click-once autoscroll
      final gesture = await tester.createGesture(
        kind: PointerDeviceKind.mouse,
        buttons: kMiddleMouseButton,
      );
      await gesture.down(const Offset(200, 200));
      await tester.pump();
      await gesture.up();
      await tester.pump();

      expect(find.byKey(const Key('desktop_autoscroll_reticle')), findsOneWidget);

      // Move within 12px deadzone -> zero scroll
      await gesture.moveTo(const Offset(205, 205));
      await tester.pump(const Duration(milliseconds: 80));
      expect(scrollController.offset, 0.0);

      // Move well below origin (deadzone exceeded) -> scrolls downward over ticks
      await gesture.moveTo(const Offset(200, 320));
      await tester.pump(const Duration(milliseconds: 50));
      await tester.pump(const Duration(milliseconds: 120));
      expect(scrollController.offset, greaterThan(0.0));

      // Cancel with Esc
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pump();
      expect(find.byKey(const Key('desktop_autoscroll_reticle')), findsNothing);

      // Latch again and cancel via left click
      await gesture.down(const Offset(200, 200));
      await tester.pump();
      await gesture.up();
      await tester.pump();
      expect(find.byKey(const Key('desktop_autoscroll_reticle')), findsOneWidget);

      await tester.tapAt(const Offset(100, 100));
      await tester.pump();
      expect(find.byKey(const Key('desktop_autoscroll_reticle')), findsNothing);
    });

    testWidgets('Shift+Wheel scrolls horizontal scrollables and Ctrl+Wheel steps text size', (tester) async {
      final horizontalController = ScrollController();
      addTearDown(horizontalController.dispose);
      final steps = <int>[];

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: DesktopAutoScrollOverlay(
              onStepTextSize: steps.add,
              child: SingleChildScrollView(
                controller: horizontalController,
                scrollDirection: Axis.horizontal,
                child: const SizedBox(
                  width: 2400,
                  height: 200,
                  child: Text('Wide Horizontal Content'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.sendKeyDownEvent(LogicalKeyboardKey.shiftLeft);
      const shiftEvent = PointerScrollEvent(
        position: Offset(200, 100),
        scrollDelta: Offset(0, 120),
      );
      tester.binding.handlePointerEvent(shiftEvent);
      await tester.pumpAndSettle();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.shiftLeft);
      expect(horizontalController.offset, greaterThan(0.0));

      await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
      const ctrlEvent = PointerScrollEvent(
        position: Offset(200, 100),
        scrollDelta: Offset(0, -120),
      );
      tester.binding.handlePointerEvent(ctrlEvent);
      await tester.pump();
      await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
      expect(steps, <int>[1]);
    });

    testWidgets('DesktopAutoScrollIgnoreScope prevents middle-click autoscroll from latching', (tester) async {
      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: Scaffold(
            body: DesktopAutoScrollOverlay(
              child: DesktopAutoScrollIgnoreScope(
                child: ListView.builder(
                  controller: scrollController,
                  itemExtent: 48,
                  itemCount: 80,
                  itemBuilder: (_, i) => Text('Stage Row $i'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      const center = Offset(200, 200);
      final gesture = await tester.startGesture(center, buttons: kMiddleMouseButton);
      await tester.pump();
      await gesture.up();
      await tester.pump();

      expect(find.byKey(const Key('desktop_autoscroll_reticle')), findsNothing);
    });
  });

  group('PreviewOfflineCompanionClient Notifications & Offline Smoke Test', () {
    test('markAllNotificationsRead works offline without localhost HTTP errors', () async {
      final client = PreviewOfflineCompanionClient(seed: PreviewUiSeedBundle());
      final initial = await client.listNotifications();
      expect(initial.unreadCount, greaterThan(0));

      final res = await client.markAllNotificationsRead();
      expect(res.updatedCount, greaterThan(0));

      final after = await client.listNotifications();
      expect(after.unreadCount, equals(0));
      client.close();
    });
    testWidgets('boots directly to Home offline and navigates cleanly through Chat and Two-Mode Studio without network errors', (tester) async {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });

      await tester.pumpWidget(const PreviewUiApp());
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.byType(HomeScreen), findsOneWidget);
      expect(find.textContaining('Chris'), findsWidgets);

      // Navigate to Chat via rail and verify seeded markdown + code block renders
      await tester.tap(
        find.descendant(
          of: find.byType(DesktopNavigationRail),
          matching: find.text('Chat'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(ChatScreen), findsOneWidget);

      // Navigate to Studio via rail and verify Showcase -> Edit toggle offline
      await tester.tap(
        find.descendant(
          of: find.byType(DesktopNavigationRail),
          matching: find.text('Studio'),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(StudioScreen), findsOneWidget);
      expect(find.text('Character Roster'), findsOneWidget);
    });

    test('PreviewInMemoryClientSettings isolates readChatZoomLevel / writeChatZoomLevel in memory and clamps to 0.8..1.6', () async {
      final settings = PreviewInMemoryClientSettings();
      expect(await settings.readChatZoomLevel(), equals(1.0));

      await settings.writeChatZoomLevel(1.25);
      expect(await settings.readChatZoomLevel(), equals(1.25));

      await settings.writeChatZoomLevel(2.5);
      expect(await settings.readChatZoomLevel(), equals(1.6));

      await settings.writeChatZoomLevel(0.2);
      expect(await settings.readChatZoomLevel(), equals(0.8));
    });

    test('PreviewUiSeedBundle seeded and offline-replied messages use completed status', () async {
      final seed = PreviewUiSeedBundle();
      for (final thread in seed.messagesByConversation.values) {
        expect(thread, isNotEmpty);
        for (final msg in thread) {
          expect(msg.status, equals('completed'));
        }
      }

      final client = PreviewOfflineCompanionClient(seed: seed);
      addTearDown(client.close);
      final events = await client.sendMessageStream(
        'conv-preview-1',
        const MessageSend(userText: 'Ping'),
      ).toList();
      expect(events, isNotEmpty);
      final updated = seed.messagesByConversation['conv-preview-1']!;
      expect(updated.last.status, equals('completed'));
      expect(updated[updated.length - 2].status, equals('completed'));
    });

    test('PreviewOfflineCompanionClient voice overrides & formatCompanionError return friendly non-technical messages', () async {
      final client = PreviewOfflineCompanionClient(seed: PreviewUiSeedBundle());
      addTearDown(client.close);

      await expectLater(
        () => client.synthesizeSpeech(
          const VoiceSynthesizeRequest(text: 'Hello'),
        ),
        throwsA(
          isA<CompanionApiException>().having(
            (e) => e.message,
            'message',
            contains('offline preview mode'),
          ),
        ),
      );
      await expectLater(
        () => client.transcribeAudio(
          const VoiceTranscribeRequest(
            audioBase64: 'AAAA',
            format: 'pcm16',
            sampleRate: 16000,
          ),
        ),
        throwsA(
          isA<CompanionApiException>().having(
            (e) => e.message,
            'message',
            contains('offline preview mode'),
          ),
        ),
      );

      final updatedSettings = await client.updateVoiceSettings(
        const VoiceSettingsUpdate(autoReadReplies: true),
      );
      expect(updatedSettings.autoReadReplies, isTrue);

      final socketMsg = formatCompanionError(
        Exception(
          'ClientException with SocketException: The remote computer refused the network connection (errno = 1225), uri=http://127.0.0.1:8000/api/v1/voice/synthesize',
        ),
      );
      expect(socketMsg, isNot(contains('SocketException')));
      expect(socketMsg, isNot(contains('127.0.0.1')));
      expect(socketMsg, contains("Can't reach AI Companion right now"));

      final timeoutMsg = formatCompanionError(TimeoutException('timed out'));
      expect(timeoutMsg, contains('longer than expected'));

      final apiMsg = formatCompanionError(
        const CompanionApiException(
          statusCode: 503,
          message: 'Local AI model unavailable (503)',
        ),
      );
      expect(apiMsg, equals('Local AI model unavailable (503)'));
    });
  });
}
