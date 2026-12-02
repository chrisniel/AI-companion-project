import 'dart:async';
import 'dart:convert';
import 'package:ai_companion_desktop/controllers/desktop_settings_controller.dart';
import 'package:ai_companion_desktop/features/chat/desktop_chat_controller.dart';
import 'package:ai_companion_desktop/features/profiles/desktop_profile_controller.dart';
import 'package:ai_companion_desktop/features/profiles/profile_selector_header.dart';
import 'package:ai_companion_desktop/features/schedule/desktop_schedule_controller.dart';
import 'package:ai_companion_desktop/features/studio/desktop_studio_controller.dart';
import 'package:ai_companion_desktop/features/studio/studio_library_panel.dart';
import 'package:ai_companion_desktop/features/voice/desktop_voice_controller.dart';
import 'package:ai_companion_desktop/harness/preview_ui_harness.dart';
import 'package:ai_companion_desktop/lifecycle/desktop_lifecycle_coordinator.dart';
import 'package:ai_companion_desktop/platform/windows_toast_adapter.dart';
import 'package:ai_companion_desktop/screens/home_screen.dart';
import 'package:ai_companion_desktop/shell/companion_toast_overlay.dart';
import 'package:ai_companion_desktop/shell/desktop_navigation_rail.dart';
import 'package:ai_companion_desktop/shell/desktop_shell.dart';
import 'package:ai_companion_desktop/shell/desktop_shortcuts_dialog.dart';
import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

void main() {
  group('DesktopShell', () {
    void setupDesktopViewport(WidgetTester tester) {
      tester.view.devicePixelRatio = 1.0;
      tester.view.physicalSize = const Size(1280, 800);
      addTearDown(() {
        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      });
    }

    testWidgets('renders navigation rail, brand title, and default Home destination', (tester) async {
      setupDesktopViewport(tester);

      final controller = DesktopSettingsController();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: DesktopShell(controller: controller),
        ),
      );

      expect(controller.currentDestination, DesktopNavDestination.home);
      expect(find.byType(HomeScreen), findsOneWidget);

      final railFinder = find.byType(DesktopNavigationRail);
      expect(railFinder, findsOneWidget);

      // Verify brand title and 6 Pass 2 rail items (no standalone Voice tab)
      expect(find.text('AI Companion'), findsWidgets);
      expect(find.descendant(of: railFinder, matching: find.text('Home')), findsOneWidget);
      expect(find.descendant(of: railFinder, matching: find.text('Chat')), findsOneWidget);
      expect(find.text('Voice'), findsNothing);
      expect(find.descendant(of: railFinder, matching: find.text('Schedule')), findsOneWidget);
      expect(find.descendant(of: railFinder, matching: find.text('Memory')), findsOneWidget);
      expect(find.descendant(of: railFinder, matching: find.text('Studio')), findsOneWidget);
      expect(find.descendant(of: railFinder, matching: find.text('Settings')), findsOneWidget);

      // Verify truthful runtime status & clean consumer nav without milestone clutter
      expect(find.byKey(const Key('shell_top_utility_strip')), findsOneWidget);
      expect(find.byKey(const Key('shell_theme_toggle_button')), findsOneWidget);
      expect(find.text('Runtime Offline'), findsWidgets);

      expect(find.text('M4'), findsNothing);
      expect(find.text('M3'), findsNothing);
    });

    testWidgets('header theme toggle flips resolved brightness cleanly', (tester) async {
      setupDesktopViewport(tester);

      final controller = DesktopSettingsController(
        initialThemeMode: ThemeMode.dark,
      );

      await tester.pumpWidget(
        ListenableBuilder(
          listenable: controller,
          builder: (context, _) {
            return MaterialApp(
              theme: CompanionTheme.light(),
              darkTheme: CompanionTheme.dark(),
              themeMode: controller.themeMode,
              home: DesktopShell(controller: controller),
            );
          },
        ),
      );
      await tester.pumpAndSettle();

      expect(controller.themeMode, equals(ThemeMode.dark));
      await tester.tap(find.byKey(const Key('shell_theme_toggle_button')));
      await tester.pumpAndSettle();
      expect(controller.themeMode, equals(ThemeMode.light));

      await tester.tap(find.byKey(const Key('shell_theme_toggle_button')));
      await tester.pumpAndSettle();
      expect(controller.themeMode, equals(ThemeMode.dark));
    });

    testWidgets('navigates between destinations when clicking rail items', (tester) async {
      setupDesktopViewport(tester);

      final controller = DesktopSettingsController();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: DesktopShell(controller: controller),
        ),
      );

      // Navigate to Schedule
      await tester.tap(find.text('Schedule'));
      await tester.pumpAndSettle();
      expect(find.text('Schedule & Routines'), findsOneWidget);
      expect(find.text('Schedule workspace unavailable'), findsOneWidget);

      // Navigate to Settings
      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();
      expect(find.text('Settings'), findsWidgets);
      expect(find.byKey(const Key('appearance_tab_theme')), findsOneWidget);
    });

    testWidgets('collapses and expands navigation rail with toggle button', (tester) async {
      setupDesktopViewport(tester);

      final controller = DesktopSettingsController();

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: DesktopShell(controller: controller),
        ),
      );

      expect(controller.isRailCollapsed, isFalse);

      // Tap collapse button
      await tester.tap(find.byTooltip('Collapse Navigation'));
      await tester.pumpAndSettle();
      expect(controller.isRailCollapsed, isTrue);

      // In collapsed state, 'Collapse Navigation' becomes 'Expand Navigation'
      await tester.tap(find.byTooltip('Expand Navigation'));
      await tester.pumpAndSettle();
      expect(controller.isRailCollapsed, isFalse);
    });

    testWidgets('Leaving Studio through navigation guard blocks navigation if newer edits remain unsaved after saveDraft', (tester) async {
      setupDesktopViewport(tester);

      final saveCompleter = Completer<http.Response>();
      final client = CompanionClient(
        sessionStore: InMemoryCredentialStore('psk_test'),
        httpClient: MockClient((request) async {
          if (request.url.path.endsWith('/health')) return http.Response('{"status":"healthy"}', 200);
          if (request.url.path.endsWith('/me')) return http.Response('{"id":"p1","expires_at":"2099-01-01T00:00:00Z"}', 200);
          if (request.url.path.endsWith('/models')) return http.Response('{}', 200);
          if (request.url.path.endsWith('/characters/presets')) return http.Response('[]', 200);
          if (request.url.path.endsWith('/characters/templates')) {
            return http.Response(jsonEncode([
              {
                'id': 'warm-companion',
                'template_version': 1,
                'name': 'Warm Companion',
                'summary': 'Empathetic presence.',
                'lore': '',
                'system_prompt': '',
                'avatar_asset': 'avatar_warm',
                'default_preset_id': 'custom',
                'is_neutral_fallback': false,
                'traits': null,
                'created_at': '2026-01-01',
                'updated_at': '2026-01-01',
              }
            ]), 200);
          }
          if (request.url.path.endsWith('/characters/neutral')) {
            return http.Response('{"id":"neutral-assistant","name":"Neutral Assistant","system_prompt":"Be neutral.","avatar_asset":"avatar_neutral","is_neutral_fallback":true,"summary":""}', 200);
          }
          if (request.url.path.endsWith('/characters/instances') && request.method == 'GET') {
            return http.Response('[]', 200);
          }
          if (request.url.path.endsWith('/characters/instances') && request.method == 'POST') {
            return saveCompleter.future;
          }
          if (request.url.path.endsWith('/characters/active')) {
            return http.Response('{"profile_id":"p1","is_neutral_fallback":true,"active_character_id":"neutral-assistant","active_character_instance_id":null,"neutral_fallback":{"id":"neutral-assistant","name":"Neutral Assistant","system_prompt":"Be neutral.","avatar_asset":"avatar_neutral","is_neutral_fallback":true,"summary":""}}', 200);
          }
          return http.Response('{"error":"not_found"}', 404);
        }),
      );

      final chat = DesktopChatController(client: client);
      await chat.checkConnection();

      final studio = DesktopStudioController(chat: chat);
      await studio.loadStudioCatalog();
      studio.selectTemplate(studio.templates.first);

      final settingsController = DesktopSettingsController();
      settingsController.requestDestination(DesktopNavDestination.studio);

      await tester.pumpWidget(
        MaterialApp(
          theme: CompanionTheme.dark(),
          home: DesktopShell(
            controller: settingsController,
            chatController: chat,
            studioController: studio,
          ),
        ),
      );
      await tester.pumpAndSettle();

      studio.draft!.updateName('Aria Draft V1');
      await tester.pumpAndSettle();

      await tester.tap(find.text('Settings'));
      await tester.pumpAndSettle();

      expect(find.text('Unsaved Studio Customizations'), findsOneWidget);
      expect(find.text('Save & Leave'), findsOneWidget);

      await tester.tap(find.text('Save & Leave'));
      await tester.pump();

      studio.draft!.updateName('Aria Draft V2 Newer');
      expect(studio.draft!.isDirty, isTrue);

      saveCompleter.complete(http.Response(
        jsonEncode({
          'id': 'inst-1',
          'profile_id': 'p1',
          'template_id': 'warm-companion',
          'name': 'Aria Draft V1',
          'summary': '',
          'lore': '',
          'system_prompt': '',
          'avatar_asset': 'avatar_warm',
          'preset_id': 'custom',
          'traits': null,
          'status': 'active',
          'created_at': '2026-01-01',
          'updated_at': '2026-01-01',
        }),
        201,
      ));
      await tester.pumpAndSettle();

      expect(settingsController.currentDestination, DesktopNavDestination.studio);
      expect(studio.draft!.isDirty, isTrue);
      expect(studio.draft!.name, 'Aria Draft V2 Newer');

      studio.dispose();
      chat.dispose();
    });

    testWidgets(
      'surfaces unread Active Alert Banner (excluding suppressed events) and opens NotificationBacklogDrawer from bell button',
      (tester) async {
        setupDesktopViewport(tester);

        var acknowledged = false;
        final mockClient = MockClient((req) async {
          if (req.url.path == '/api/v1/notifications') {
            final items = <Map<String, dynamic>>[
              if (!acknowledged)
                {
                  'id': 'evt-alarm',
                  'profile_id': 'prof-1',
                  'source_type': 'alarm',
                  'source_id': 'a1',
                  'urgency': 'high',
                  'title': 'Wake Up Now',
                  'body': 'Morning alarm firing',
                  'status': 'unread',
                  'delivery_policy': 'immediate',
                  'is_missed_catchup': false,
                  'triggered_at': '2026-11-15T07:00:00Z',
                  'read_at': null,
                  'resolved_at': null,
                  'created_at': '2026-11-15T07:00:00Z',
                  'updated_at': '2026-11-15T07:00:00Z',
                },
              {
                'id': 'evt-suppressed',
                'profile_id': 'prof-1',
                'source_type': 'routine',
                'source_id': 'r1',
                'urgency': 'informational',
                'title': 'Suppressed Check-in',
                'body': 'Suppressed during quiet hours',
                'status': 'suppressed_quiet_hours',
                'delivery_policy': 'quiet_hours_suppressed',
                'is_missed_catchup': false,
                'triggered_at': '2026-11-15T01:00:00Z',
                'read_at': null,
                'resolved_at': null,
                'created_at': '2026-11-15T01:00:00Z',
                'updated_at': '2026-11-15T01:00:00Z',
              },
            ];
            return http.Response(
              jsonEncode({
                'items': items,
                'total': items.length,
                'unread_count': acknowledged ? 0 : 1,
                'missed_count': 0,
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/notifications/evt-alarm/acknowledge') {
            acknowledged = true;
            return http.Response(
              jsonEncode({
                'id': 'evt-alarm',
                'profile_id': 'prof-1',
                'source_type': 'alarm',
                'source_id': 'a1',
                'urgency': 'high',
                'title': 'Wake Up Now',
                'body': 'Morning alarm firing',
                'status': 'acknowledged',
                'delivery_policy': 'immediate',
                'is_missed_catchup': false,
                'triggered_at': '2026-11-15T07:00:00Z',
                'read_at': '2026-11-15T07:01:00Z',
                'resolved_at': '2026-11-15T07:01:00Z',
                'created_at': '2026-11-15T07:00:00Z',
                'updated_at': '2026-11-15T07:01:00Z',
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/profiles/me/quiet-hours') {
            return http.Response(
              jsonEncode({
                'quiet_hours_enabled': true,
                'quiet_hours_start': '22:00',
                'quiet_hours_end': '07:00',
                'quiet_hours_timezone': 'UTC',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'items': <dynamic>[], 'total': 0}),
            200,
          );
        });

        final client = CompanionClient(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: mockClient,
        );
        final schedCtrl = DesktopScheduleController(
          client: client,
          toastAdapter: NoOpDesktopToastAdapter(),
          profileId: 'prof-1',
        );
        addTearDown(schedCtrl.dispose);
        addTearDown(client.close);
        await schedCtrl.refreshAll();

        final settingsController = DesktopSettingsController();
        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(
              controller: settingsController,
              scheduleController: schedCtrl,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Alarms always surface in centered modal with crisp 'Stop' primary action;
        // quiet-hours suppressed check-ins never show in floating or center cards.
        expect(find.byKey(const Key('shell_center_alert_modal')), findsOneWidget);
        expect(find.byKey(const Key('shell_active_alert_banner')), findsNothing);
        expect(find.text('Wake Up Now'), findsOneWidget);
        expect(find.text('Stop'), findsOneWidget);
        expect(find.text('Suppressed Check-in'), findsNothing);

        // Tapping Stop clears the centered modal cleanly
        await tester.tap(find.byKey(const Key('center_alert_primary_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('shell_center_alert_modal')), findsNothing);

        // Bell button toggles NotificationBacklogDrawer showing history including suppressed event
        await tester.tap(find.byKey(const Key('shell_notification_bell_button')));
        await tester.pumpAndSettle();
        expect(find.text('Notification Center'), findsOneWidget);
        expect(find.text('Suppressed Check-in'), findsOneWidget);

        await tester.tap(find.byKey(const Key('backlog_drawer_close_button')));
        await tester.pumpAndSettle();
        expect(find.text('Notification Center'), findsNothing);
      },
    );

    testWidgets(
      'routes routines to floating top card and supports selectable center popup toggle for reminders',
      (tester) async {
        await tester.binding.setSurfaceSize(const Size(1280, 820));
        addTearDown(() => tester.binding.setSurfaceSize(null));

        var resolvedRoutine = false;
        var resolvedReminder = false;

        final mockClient = MockClient((req) async {
          if (req.url.path == '/api/v1/notifications') {
            final items = <Map<String, dynamic>>[
              {
                'id': 'evt-rem',
                'profile_id': 'prof-1',
                'source_type': 'reminder',
                'source_id': 'r1',
                'urgency': 'high',
                'title': 'Drink Water',
                'body': 'Hydration check',
                'status': resolvedReminder ? 'acknowledged' : 'unread',
                'delivery_policy': 'immediate',
                'is_missed_catchup': false,
                'triggered_at': '2026-11-15T09:00:00Z',
                'created_at': '2026-11-15T09:00:00Z',
                'updated_at': '2026-11-15T09:00:00Z',
              },
              {
                'id': 'evt-rout',
                'profile_id': 'prof-1',
                'source_type': 'routine',
                'source_id': 'rt1',
                'urgency': 'informational',
                'title': 'Morning Brief',
                'body': 'Daily standup summary',
                'status': resolvedRoutine ? 'acknowledged' : 'unread',
                'delivery_policy': 'immediate',
                'is_missed_catchup': false,
                'triggered_at': '2026-11-15T08:00:00Z',
                'created_at': '2026-11-15T08:00:00Z',
                'updated_at': '2026-11-15T08:00:00Z',
              },
            ];
            final unreadCount = (resolvedReminder ? 0 : 1) + (resolvedRoutine ? 0 : 1);
            return http.Response(
              jsonEncode({
                'items': items,
                'total': items.length,
                'unread_count': unreadCount,
                'missed_count': 0,
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/notifications/evt-rout/acknowledge') {
            resolvedRoutine = true;
            return http.Response(
              jsonEncode({
                'id': 'evt-rout',
                'profile_id': 'prof-1',
                'source_type': 'routine',
                'source_id': 'rt1',
                'urgency': 'informational',
                'title': 'Morning Brief',
                'status': 'acknowledged',
                'delivery_policy': 'immediate',
                'is_missed_catchup': false,
                'triggered_at': '2026-11-15T08:00:00Z',
                'created_at': '2026-11-15T08:00:00Z',
                'updated_at': '2026-11-15T08:01:00Z',
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/notifications/evt-rem/acknowledge') {
            resolvedReminder = true;
            return http.Response(
              jsonEncode({
                'id': 'evt-rem',
                'profile_id': 'prof-1',
                'source_type': 'reminder',
                'source_id': 'r1',
                'urgency': 'high',
                'title': 'Drink Water',
                'status': 'acknowledged',
                'delivery_policy': 'immediate',
                'is_missed_catchup': false,
                'triggered_at': '2026-11-15T09:00:00Z',
                'created_at': '2026-11-15T09:00:00Z',
                'updated_at': '2026-11-15T09:01:00Z',
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/profiles/me/quiet-hours') {
            return http.Response(
              jsonEncode({
                'quiet_hours_enabled': false,
                'quiet_hours_start': '22:00',
                'quiet_hours_end': '07:00',
                'quiet_hours_timezone': 'UTC',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'items': <dynamic>[], 'total': 0}),
            200,
          );
        });

        final client = CompanionClient(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: mockClient,
        );
        final schedCtrl = DesktopScheduleController(
          client: client,
          toastAdapter: NoOpDesktopToastAdapter(),
          profileId: 'prof-1',
        );
        addTearDown(schedCtrl.dispose);
        addTearDown(client.close);
        await schedCtrl.refreshAll();

        final settingsController = DesktopSettingsController();
        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(
              controller: settingsController,
              scheduleController: schedCtrl,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Default: high-urgency reminder in center modal, routine simultaneously in floating top card
        expect(find.byKey(const Key('shell_center_alert_modal')), findsOneWidget);
        expect(find.text('Drink Water'), findsOneWidget);
        expect(find.byKey(const Key('shell_active_alert_banner')), findsOneWidget);
        expect(find.text('Morning Brief'), findsOneWidget);

        // Dismiss routine and high-urgency reminder
        await tester.tap(find.byKey(const Key('banner_acknowledge_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('shell_active_alert_banner')), findsNothing);

        await tester.tap(find.byKey(const Key('center_alert_primary_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('shell_center_alert_modal')), findsNothing);
      },
    );

    testWidgets(
      'Notification drawer closes on click-outside barrier or Escape, and History opens Schedule Notifications',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(1280, 800);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final mockClient = MockClient((req) async {
          if (req.url.path == '/api/v1/notifications') {
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': 'evt-1',
                    'profile_id': 'prof-1',
                    'source_type': 'reminder',
                    'source_id': 'r1',
                    'urgency': 'high',
                    'title': 'Take Medication',
                    'status': 'read',
                    'delivery_policy': 'immediate',
                    'is_missed_catchup': false,
                    'triggered_at': '2026-11-15T09:00:00Z',
                    'read_at': '2026-11-15T09:01:00Z',
                    'created_at': '2026-11-15T09:00:00Z',
                    'updated_at': '2026-11-15T09:01:00Z',
                  },
                ],
                'total': 1,
                'unread_count': 0,
                'missed_count': 0,
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/profiles/me/quiet-hours') {
            return http.Response(
              jsonEncode({
                'quiet_hours_enabled': false,
                'quiet_hours_start': '22:00',
                'quiet_hours_end': '07:00',
                'quiet_hours_timezone': 'UTC',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'items': <dynamic>[], 'total': 0}),
            200,
          );
        });

        final client = CompanionClient(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: mockClient,
        );
        final schedCtrl = DesktopScheduleController(
          client: client,
          toastAdapter: NoOpDesktopToastAdapter(),
          profileId: 'prof-1',
        );
        addTearDown(schedCtrl.dispose);
        addTearDown(client.close);
        await schedCtrl.refreshAll();

        final settingsController = DesktopSettingsController();
        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(
              controller: settingsController,
              scheduleController: schedCtrl,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Open Notification Center drawer via bell button
        await tester.tap(find.byKey(const Key('shell_notification_bell_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('backlog_drawer_close_button')), findsOneWidget);

        // Tap outside on the click-outside barrier -> drawer closes
        await tester.tap(find.byKey(const Key('backlog_drawer_dismiss_barrier')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('backlog_drawer_close_button')), findsNothing);

        // Open again and tap History -> closes drawer and opens Schedule -> Notifications
        await tester.tap(find.byKey(const Key('shell_notification_bell_button')));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('backlog_open_history_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('backlog_drawer_close_button')), findsNothing);
        expect(settingsController.currentDestination, DesktopNavDestination.schedule);
        expect(schedCtrl.selectedSection, ScheduleSection.notifications);
      },
    );

    testWidgets(
      'displays (+1 more) on top banner when two non-modal alerts are active and restores coordinator on toast navigation',
      (tester) async {
        setupDesktopViewport(tester);

        final mockClient = MockClient((req) async {
          if (req.url.path == '/api/v1/notifications') {
            return http.Response(
              jsonEncode({
                'items': [
                  {
                    'id': 'evt-routine-1',
                    'profile_id': 'prof-1',
                    'source_type': 'routine',
                    'source_id': 'rt-1',
                    'urgency': 'standard',
                    'title': 'Hydration Check',
                    'body': 'Drink water',
                    'status': 'unread',
                    'delivery_policy': 'immediate',
                    'is_missed_catchup': false,
                    'triggered_at': '2026-11-15T10:00:00Z',
                    'read_at': null,
                    'resolved_at': null,
                    'created_at': '2026-11-15T10:00:00Z',
                    'updated_at': '2026-11-15T10:00:00Z',
                  },
                  {
                    'id': 'evt-routine-2',
                    'profile_id': 'prof-1',
                    'source_type': 'routine',
                    'source_id': 'rt-2',
                    'urgency': 'standard',
                    'title': 'Posture Check',
                    'body': 'Stretch shoulders',
                    'status': 'unread',
                    'delivery_policy': 'immediate',
                    'is_missed_catchup': false,
                    'triggered_at': '2026-11-15T09:55:00Z',
                    'read_at': null,
                    'resolved_at': null,
                    'created_at': '2026-11-15T09:55:00Z',
                    'updated_at': '2026-11-15T09:55:00Z',
                  },
                ],
                'total': 2,
                'unread_count': 2,
                'missed_count': 0,
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/profiles/me/quiet-hours') {
            return http.Response(
              jsonEncode({
                'quiet_hours_enabled': false,
                'quiet_hours_start': '22:00',
                'quiet_hours_end': '07:00',
                'quiet_hours_timezone': 'UTC',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'items': <dynamic>[], 'total': 0}),
            200,
          );
        });

        final client = CompanionClient(
          baseUrl: 'http://127.0.0.1:8000',
          httpClient: mockClient,
        );
        final schedCtrl = DesktopScheduleController(
          client: client,
          toastAdapter: NoOpDesktopToastAdapter(),
          profileId: 'prof-1',
        );
        final recordingCoordinator = _RecordingCoordinator();
        addTearDown(schedCtrl.dispose);
        addTearDown(client.close);
        await schedCtrl.refreshAll();

        final settingsController = DesktopSettingsController(
          initialDestination: DesktopNavDestination.settings,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(
              controller: settingsController,
              scheduleController: schedCtrl,
              coordinator: recordingCoordinator,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('(+1 more)'), findsOneWidget);
        expect(find.text('(+2)'), findsNothing);

        schedCtrl.onNavigateRequested?.call(ToastNavigationTarget.chat);
        await tester.pumpAndSettle();

        expect(recordingCoordinator.restoreCalls, 1);
        expect(
          settingsController.currentDestination,
          DesktopNavDestination.chat,
        );
      },
    );

    testWidgets(
      'rail collapse/expand animates smoothly frame-by-frame with zero overflow and deduplicates profile switcher',
      (tester) async {
        setupDesktopViewport(tester);

        final client = CompanionClient(baseUrl: 'http://127.0.0.1:8000');
        final chat = DesktopChatController(client: client);
        final profileCtrl = DesktopProfileController(chat: chat);
        profileCtrl.profiles = <Map<String, dynamic>>[
          <String, dynamic>{
            'id': 'prof-1',
            'name': 'Chris',
            'is_default': true,
          },
        ];
        profileCtrl.activeProfileId = 'prof-1';
        final settingsController = DesktopSettingsController();
        addTearDown(() {
          settingsController.dispose();
          profileCtrl.dispose();
          chat.dispose();
          client.close();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(
              controller: settingsController,
              chatController: chat,
              profileController: profileCtrl,
              enableSchedulePolling: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Top-left duplicate rail ProfileSelectorHeader is removed; top-right header chip owns switching.
        expect(find.byType(ProfileSelectorHeader), findsNothing);
        expect(find.byKey(const Key('shell_profile_chip')), findsOneWidget);

        // Collapse frame-by-frame
        await tester.tap(find.byTooltip('Collapse Navigation'));
        for (int i = 0; i < 24; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.takeException(), isNull);
        }
        await tester.pumpAndSettle();
        expect(settingsController.isRailCollapsed, isTrue);

        // Expand frame-by-frame (previously threw 0.0000x RenderFlex overflow mid-transition)
        await tester.tap(find.byTooltip('Expand Navigation'));
        for (int i = 0; i < 24; i++) {
          await tester.pump(const Duration(milliseconds: 16));
          expect(tester.takeException(), isNull);
        }
        await tester.pumpAndSettle();
        expect(settingsController.isRailCollapsed, isFalse);

        // Top-right profile chip opens switcher popup when profileController is attached.
        await tester.tap(find.byKey(const Key('shell_profile_chip')));
        await tester.pumpAndSettle();
        expect(find.text('PROFILES'), findsOneWidget);
        expect(find.text('Chris (Personal / Default)'), findsOneWidget);
        expect(find.text('Create New Profile...'), findsOneWidget);
      },
    );

    testWidgets(
      'hovering nav rail items preserves vertical geometry without shifting sibling items',
      (tester) async {
        setupDesktopViewport(tester);

        final settingsController = DesktopSettingsController();
        addTearDown(settingsController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(
              controller: settingsController,
              enableSchedulePolling: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        final initialMemoryTop = tester.getTopLeft(find.text('Memory')).dy;
        final initialSettingsTop = tester.getTopLeft(find.text('Settings')).dy;

        final gesture = await tester.createGesture(
          kind: PointerDeviceKind.mouse,
        );
        addTearDown(gesture.removePointer);
        await gesture.addPointer(location: Offset.zero);
        await tester.pump();
        await gesture.moveTo(tester.getCenter(find.text('Schedule')));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(tester.getTopLeft(find.text('Memory')).dy, initialMemoryTop);
        expect(tester.getTopLeft(find.text('Settings')).dy, initialSettingsTop);

        await gesture.moveTo(tester.getCenter(find.text('Memory')));
        await tester.pump(const Duration(milliseconds: 50));
        await tester.pumpAndSettle();

        expect(tester.getTopLeft(find.text('Schedule')).dy, isNotNull);
        expect(tester.getTopLeft(find.text('Settings')).dy, initialSettingsTop);
      },
    );

    testWidgets(
      'DesktopShell mounts CompanionMicaScope and uses zero live BackdropFilter widgets across Chat and Settings',
      (tester) async {
        setupDesktopViewport(tester);

        final settingsController = DesktopSettingsController();
        addTearDown(settingsController.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(
              controller: settingsController,
              enableSchedulePolling: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(CompanionMicaScope), findsOneWidget);
        expect(find.byType(CompanionMicaBackdrop), findsWidgets);
        expect(find.byType(BackdropFilter), findsNothing);

        await tester.tap(find.text('Settings'));
        await tester.pumpAndSettle();

        expect(find.byType(CompanionMicaScope), findsWidgets);
        expect(find.byType(BackdropFilter), findsNothing);
      },
    );

    testWidgets(
      'Tray hide & restore preserves active non-Home tab while cold launch defaults to Home',
      (tester) async {
        setupDesktopViewport(tester);

        final coordinator = _TrayPersistenceRecordingCoordinator();
        final settings = DesktopSettingsController();
        expect(settings.currentDestination, DesktopNavDestination.home);

        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(
              controller: settings,
              coordinator: coordinator,
              enableSchedulePolling: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(
          find.descendant(
            of: find.byType(DesktopNavigationRail),
            matching: find.text('Schedule'),
          ),
        );
        await tester.pumpAndSettle();
        expect(settings.currentDestination, DesktopNavDestination.schedule);

        // Hide to tray and restore: must keep active Schedule tab
        await coordinator.hideToTray();
        await coordinator.restoreAndFocusWindow();
        await tester.pumpAndSettle();

        expect(coordinator.hideCalls, 1);
        expect(coordinator.restoreCalls, 1);
        expect(settings.currentDestination, DesktopNavDestination.schedule);

        // Fresh launch/restart instance always opens on Home by default
        final restartedSettings = DesktopSettingsController();
        expect(restartedSettings.currentDestination, DesktopNavDestination.home);

        settings.dispose();
        restartedSettings.dispose();
      },
    );

    testWidgets(
      'Global shortcuts Ctrl+1..6, Ctrl+B, Ctrl++/-/0, and slash (/) route and adjust state cleanly',
      (tester) async {
        setupDesktopViewport(tester);

        final settings = DesktopSettingsController();
        addTearDown(settings.dispose);

        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(
              controller: settings,
              enableSchedulePolling: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Ctrl+3 -> Schedule (index 2)
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.digit3);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(settings.currentDestination, DesktopNavDestination.schedule);

        // Ctrl+B -> toggles navigation rail collapsed state
        expect(settings.isRailCollapsed, isFalse);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.keyB);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(settings.isRailCollapsed, isTrue);

        // Ctrl+= / Ctrl+- / Ctrl+0 adjust TextSizePreset globally
        expect(settings.textSize, TextSizePreset.medium);
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.equal);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(settings.textSize, TextSizePreset.large);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.minus);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(settings.textSize, TextSizePreset.medium);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.equal);
        await tester.sendKeyEvent(LogicalKeyboardKey.digit0);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(settings.textSize, TextSizePreset.medium);

        // Slash (/) when no TextField is focused jumps to Chat
        await tester.sendKeyEvent(LogicalKeyboardKey.slash);
        await tester.pumpAndSettle();
        expect(settings.currentDestination, DesktopNavDestination.chat);

        // Ctrl+1 jumps back to Home
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.digit1);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(settings.currentDestination, DesktopNavDestination.home);
      },
    );

    testWidgets(
      'GlobalAskPill renders on Home & Studio Showcase without overlapping Right Roster at 1024x640 and hides on Chat/Studio Edit',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(1024, 640);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        final client = CompanionClient(
          sessionStore: InMemoryCredentialStore('psk_test'),
          httpClient: MockClient((req) async {
            if (req.url.path.endsWith('/health')) {
              return http.Response('{"status":"healthy"}', 200);
            }
            if (req.url.path.endsWith('/me')) {
              return http.Response('{"id":"p1","expires_at":"2099-01-01T00:00:00Z"}', 200);
            }
            if (req.url.path.endsWith('/models')) {
              return http.Response('{"provider":"llama.cpp","runtime_state":"MODEL_READY"}', 200);
            }
            if (req.url.path.endsWith('/characters/presets')) {
              return http.Response('[]', 200);
            }
            if (req.url.path.endsWith('/characters/templates')) {
              return http.Response(
                jsonEncode([
                  {
                    'id': 'warm-companion',
                    'template_version': 1,
                    'name': 'Warm Companion',
                    'summary': 'Helpful desktop companion.',
                    'lore': '',
                    'system_prompt': 'Be warm.',
                    'avatar_asset': 'warm_companion_avatar',
                    'default_preset_id': 'warm_companion',
                    'is_neutral_fallback': false,
                    'traits': {
                      'warmth': 80,
                      'teasing': 30,
                      'guardedness': 20,
                      'directness': 70,
                      'expressiveness': 75,
                      'affection': 75,
                      'formality': 25,
                      'verbosity': 50,
                    },
                    'created_at': '2026-01-01',
                    'updated_at': '2026-01-01',
                  }
                ]),
                200,
              );
            }
            if (req.url.path.endsWith('/characters/neutral')) {
              return http.Response('{"id":"neutral-assistant","name":"Neutral Assistant","system_prompt":"Be neutral.","avatar_asset":"neutral_avatar","is_neutral_fallback":true,"summary":""}', 200);
            }
            if (req.url.path.endsWith('/characters/instances')) {
              return http.Response('[]', 200);
            }
            if (req.url.path.endsWith('/characters/active')) {
              return http.Response('{"profile_id":"p1","is_neutral_fallback":true,"active_character_id":"neutral-assistant","active_character_instance_id":null,"neutral_fallback":{"id":"neutral-assistant","name":"Neutral Assistant","system_prompt":"Be neutral.","avatar_asset":"neutral_avatar","is_neutral_fallback":true,"summary":""}}', 200);
            }
            return http.Response('{}', 200);
          }),
        );
        final chat = DesktopChatController(client: client);
        await chat.checkConnection();
        final studio = DesktopStudioController(chat: chat);
        await studio.loadStudioCatalog();

        final settings = DesktopSettingsController(
          initialRailCollapsed: true,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(
              controller: settings,
              chatController: chat,
              studioController: studio,
              enableSchedulePolling: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Visible on Home
        expect(find.byKey(const Key('global_ask_pill')), findsOneWidget);

        // Visible on Studio Showcase at 1024x640 (collapsed rail -> wide split with Right Roster)
        settings.requestDestination(DesktopNavDestination.studio);
        await tester.pumpAndSettle();
        final pillFinder = find.byKey(const Key('global_ask_pill'));
        final rosterFinder = find.byType(StudioLibraryPanel);
        expect(pillFinder, findsOneWidget);
        expect(rosterFinder, findsOneWidget);
        final pillRect = tester.getRect(pillFinder);
        final rosterRect = tester.getRect(rosterFinder);
        expect(pillRect.right, lessThanOrEqualTo(rosterRect.left + 1.0));

        // Hidden when entering Studio Edit mode
        studio.selectTemplate(studio.templates.first);
        studio.enterEditMode();
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('global_ask_pill')), findsNothing);

        // Hidden on Chat tab
        studio.exitEditMode();
        settings.requestDestination(DesktopNavDestination.chat);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('global_ask_pill')), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        studio.dispose();
        chat.dispose();
        settings.dispose();
      },
    );

    testWidgets(
      'Option 1A rail footer shows Shortcuts when expanded, Power-only when collapsed, and opens Shortcuts modal',
      (tester) async {
        setupDesktopViewport(tester);
        final settings = DesktopSettingsController();

        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(controller: settings),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('rail_shortcuts_button')), findsOneWidget);
        expect(find.byKey(const Key('rail_power_menu_button')), findsOneWidget);
        expect(find.text('Runtime Connected'), findsNothing);

        await tester.tap(find.byKey(const Key('rail_shortcuts_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('desktop_shortcuts_dialog')), findsOneWidget);

        await tester.tap(find.byKey(const Key('desktop_shortcuts_close_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('desktop_shortcuts_dialog')), findsNothing);

        // Ctrl+/ toggles Shortcuts dialog open and closed
        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.slash);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('desktop_shortcuts_dialog')), findsOneWidget);

        await tester.sendKeyDownEvent(LogicalKeyboardKey.controlLeft);
        await tester.sendKeyEvent(LogicalKeyboardKey.slash);
        await tester.sendKeyUpEvent(LogicalKeyboardKey.controlLeft);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('desktop_shortcuts_dialog')), findsNothing);

        // Collapse navigation rail -> Shortcuts button hides, Power button remains
        settings.setRailCollapsed(true);
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('rail_shortcuts_button')), findsNothing);
        expect(find.byKey(const Key('rail_power_menu_button')), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        settings.dispose();
      },
    );

    testWidgets(
      'CompanionToastOverlay renders top-center with sliding progress bar (no seconds label), manual close and 3s/4s auto-dismiss',
      (tester) async {
        setupDesktopViewport(tester);
        final toastCtrl = CompanionToastController();
        addTearDown(toastCtrl.dispose);

        expect(
          CompanionToastController.defaultDurationFor(CompanionToastSeverity.info),
          equals(const Duration(seconds: 3)),
        );
        expect(
          CompanionToastController.defaultDurationFor(CompanionToastSeverity.error),
          equals(const Duration(seconds: 4)),
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: Scaffold(
              body: Stack(
                children: [
                  const SizedBox.expand(),
                  CompanionToastOverlay(controller: toastCtrl),
                ],
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final firstId = toastCtrl.show(
          severity: CompanionToastSeverity.error,
          title: 'Sync Failed',
          message: 'Could not reach the local runtime.',
          duration: const Duration(seconds: 4),
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Sync Failed'), findsOneWidget);
        expect(find.byKey(Key('companion_toast_close_$firstId')), findsOneWidget);
        expect(find.byKey(Key('companion_toast_progress_$firstId')), findsOneWidget);
        expect(find.textContaining('4.0s'), findsNothing);
        expect(find.textContaining('3.8s'), findsNothing);

        final toastPos = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.byKey(Key('companion_toast_$firstId')),
                matching: find.byType(Positioned),
              )
              .first,
        );
        expect(toastPos.top, equals(16.0));
        expect(toastPos.bottom, isNull);

        await tester.tap(find.byKey(Key('companion_toast_close_$firstId')));
        await tester.pumpAndSettle();
        expect(find.text('Sync Failed'), findsNothing);

        // Second toast auto-dismisses when shortened 3s duration elapses
        toastCtrl.show(
          severity: CompanionToastSeverity.info,
          title: 'Saved',
          message: 'Preferences updated.',
        );
        await tester.pump(const Duration(milliseconds: 200));
        expect(find.text('Saved'), findsOneWidget);
        await tester.pump(const Duration(seconds: 3));
        await tester.pumpAndSettle();
        expect(find.text('Saved'), findsNothing);
      },
    );

    testWidgets(
      'showDesktopShortcutsDialog fits 1024x640 at XXL text scale without overflow',
      (tester) async {
        tester.view.devicePixelRatio = 1.0;
        tester.view.physicalSize = const Size(1024, 640);
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(
                textScaler: TextScaler.linear(TextSizePreset.xxl.scaleFactor),
              ),
              child: child!,
            ),
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    key: const Key('open_shortcuts_test_button'),
                    onPressed: () => unawaited(showDesktopShortcutsDialog(ctx)),
                    child: const Text('Open Shortcuts'),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('open_shortcuts_test_button')));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('desktop_shortcuts_dialog')), findsOneWidget);
        expect(tester.takeException(), isNull);

        await tester.tap(find.byKey(const Key('desktop_shortcuts_close_button')));
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('desktop_shortcuts_dialog')), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'DesktopScheduleController error shows sanitized Top-Center CompanionToastOverlay with Retry and clears inline',
      (tester) async {
        setupDesktopViewport(tester);

        var failReminders = true;
        var reminderCalls = 0;
        final mockClient = MockClient((req) async {
          if (req.url.path == '/api/v1/health') {
            return http.Response(
              jsonEncode({
                'status': 'ok',
                'model_loaded': true,
                'loaded_model': 'Qwen3-VL 4B Instruct',
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/reminders') {
            reminderCalls++;
            if (failReminders) {
              throw http.ClientException(
                'SocketException: The remote computer refused the network connection, uri=http://127.0.0.1:8000/api/v1/reminders',
              );
            }
            return http.Response(
              jsonEncode({'items': <dynamic>[], 'total': 0}),
              200,
            );
          }
          if (req.url.path == '/api/v1/notifications') {
            return http.Response(
              jsonEncode({
                'items': <dynamic>[],
                'total': 0,
                'unread_count': 0,
                'missed_count': 0,
              }),
              200,
            );
          }
          if (req.url.path == '/api/v1/profiles/me/quiet-hours') {
            return http.Response(
              jsonEncode({
                'quiet_hours_enabled': false,
                'quiet_hours_start': '22:00',
                'quiet_hours_end': '07:00',
                'quiet_hours_timezone': 'UTC',
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({'items': <dynamic>[], 'total': 0}),
            200,
          );
        });

        final apiClient = CompanionClient(
          baseUrl: 'http://127.0.0.1:8000',
          sessionStore: InMemoryCredentialStore('psk_test'),
          httpClient: mockClient,
        );
        addTearDown(apiClient.close);

        final chatCtrl = DesktopChatController(client: apiClient);
        addTearDown(chatCtrl.dispose);
        await chatCtrl.checkConnection();

        final studioCtrl = DesktopStudioController(chat: chatCtrl);
        addTearDown(studioCtrl.dispose);

        final schedCtrl = DesktopScheduleController(
          client: apiClient,
          toastAdapter: NoOpDesktopToastAdapter(),
          profileId: 'prof-1',
        );
        addTearDown(schedCtrl.dispose);

        final settingsCtrl = DesktopSettingsController();
        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(
              controller: settingsCtrl,
              chatController: chatCtrl,
              studioController: studioCtrl,
              scheduleController: schedCtrl,
            ),
          ),
        );
        await tester.pumpAndSettle();

        // Trigger a raw ClientException / SocketException during schedule refresh.
        await schedCtrl.refreshAll();
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Schedule & Notification Sync'), findsOneWidget);
        expect(find.textContaining('SocketException'), findsNothing);
        expect(find.textContaining('127.0.0.1'), findsNothing);
        expect(
          find.text(
            "Can't reach AI Companion right now. Make sure the local service is running and try again.",
          ),
          findsOneWidget,
        );
        expect(find.text('Retry'), findsOneWidget);
        expect(tester.takeException(), isNull);

        final toastPos = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.text('Schedule & Notification Sync'),
                matching: find.byType(Positioned),
              )
              .first,
        );
        expect(toastPos.top, equals(16.0));
        expect(toastPos.bottom, isNull);

        // Tapping Retry clears error and re-fetches cleanly.
        failReminders = false;
        final callsBeforeRetry = reminderCalls;
        await tester.tap(find.text('Retry'));
        await tester.pumpAndSettle();
        expect(reminderCalls, greaterThan(callsBeforeRetry));
        expect(schedCtrl.errorMessage, isNull);
        expect(find.text('Schedule & Notification Sync'), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'Voice offline preview notice in ChatScreen routes to Top-Center CompanionToastOverlay without inline error banner',
      (tester) async {
        setupDesktopViewport(tester);

        final seed = PreviewUiSeedBundle();
        final previewClient = PreviewOfflineCompanionClient(seed: seed);
        addTearDown(previewClient.close);

        final chatCtrl = DesktopChatController(client: previewClient);
        await chatCtrl.checkConnection();
        await chatCtrl.loadConversations();

        final voiceCtrl = DesktopVoiceController(clientProvider: () => previewClient);

        final settingsCtrl = DesktopSettingsController(
          initialDestination: DesktopNavDestination.chat,
        );
        await tester.pumpWidget(
          MaterialApp(
            theme: CompanionTheme.dark(),
            home: DesktopShell(
              controller: settingsCtrl,
              chatController: chatCtrl,
              voiceController: voiceCtrl,
              enableSchedulePolling: false,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await voiceCtrl.speakMessage(messageId: 'msg-2', text: 'Hello Lyra');
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.byKey(const Key('chat_voice_error_banner')), findsNothing);
        expect(find.text('Offline Preview'), findsOneWidget);
        expect(
          find.text("Voice playback isn't available in offline preview mode."),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        await tester.pump(const Duration(seconds: 4));
        await tester.pumpAndSettle();
        expect(find.text('Offline Preview'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        voiceCtrl.dispose();
        chatCtrl.dispose();
      },
    );
  });
}

class _TrayPersistenceRecordingCoordinator extends _RecordingCoordinator {
  int hideCalls = 0;

  @override
  bool get isTrayAvailable => true;

  @override
  Future<bool> hideToTray() async {
    hideCalls++;
    return true;
  }
}

class _RecordingCoordinator extends Fake implements DesktopLifecycleCoordinator {
  int restoreCalls = 0;

  @override
  bool get isTrayAvailable => false;

  @override
  set onExitMenuTriggered(Future<void> Function()? callback) {}

  @override
  Future<void> restoreAndFocusWindow() async {
    restoreCalls++;
  }
}
