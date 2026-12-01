# Walkthrough: Flutter UI Daily Companion Experience — Home, Ask Pill, Chat & Two-Mode Game Studio (Pass 2 of 3)

- **Branch:** `feature/flutter-ui-daily-experience-pass-2`
- **Base Commit:** `develop` @ `bb69fad`
- **Delivery Level:** Level B — Planned Autonomous
- **Related Plan:** [`plan-flutter-ui-daily-experience-pass-2.md`](../02_Planning/01_Plans/plan-flutter-ui-daily-experience-pass-2.md)
- **Archived Branch Tracker:** [`task-feature-flutter-ui-daily-experience-pass-2.md`](../01_Tracking/archive/task-feature-flutter-ui-daily-experience-pass-2.md)

---

## 1. Summary

Implemented Pass 2 of 3 of the Web-to-Flutter Desktop UI/UX overhaul without modifying backend Python runtime code, database schemas, OpenAPI/Dart SDK contracts (`companion_api`), Android files, or `frontend/web/`. Pass 2 introduced the live `Home` dashboard as the default landing tab (preserving active workspace tabs across minimize/hide-to-tray cycles), the sticky `Ask <Character> [/]` bottom pill, preset-only global `TextSizePreset` scaling (`0.95×..1.46×`, `Medium = 1.05×` default), global desktop shortcuts paired with browser-style click-once middle-mouse autoscroll, the Chat workspace overhaul, the Two-Mode Game Character Studio with custom 2D/GIF avatars and independent backdrops, and an offline-safe `PreviewOfflineCompanionClient` `--preview-ui` harness.

---

## 2. Implemented Scope

1. **Slice 2A — `Home` Default, Tray Continuity, Global `TextSizePreset`, Shortcuts, Autoscroll & `GlobalAskPill`:**
   - Added `DesktopNavDestination.home` at rail index `0` (`Home`, `Chat`, `Schedule`, `Memory`, `Studio`, `Settings`) with `LucideIcons.home`. Cold launch, full restart, and Windows boot open on `Home`, while hiding to tray and restoring keeps the user's open tab (`DesktopShell._lastDestination`).
   - Added `TextSizePreset` (`small: 0.95`, `medium: 1.05`, `large: 1.18`, `xl: 1.32`, `xxl: 1.46`) in `companion_design`, persisted via `AppearanceConfig.textSize` in `client_settings.json`, configurable through the 5-pill *Text Size* selector in `SettingsAppearanceSection` + `LiveAppearancePreview`, and applied globally via `MediaQuery` `TextScaler` while clamping `56px` `DesktopTopHeader` scaling at `maxScaleFactor: 1.15`.
   - Added global `HardwareKeyboard` shortcuts (`Ctrl+1..6`, `Ctrl+B` rail toggle, `Ctrl+N` Chat + new thread, `Ctrl++`/`-`/`0` text size step/reset, modifier-free `/` jump to Chat & focus composer) and `DesktopAutoScrollOverlay` (browser click-once & hold-drag middle-mouse autoscroll using AOT-safe `Element` traversal, `12px` deadzone, `26px` compass reticle, on-demand `Ticker`, `Shift+Wheel`, `Ctrl+Wheel`).
   - Added `GlobalAskPill` (`Ask <Character> [/]` with `'Companion'` offline fallback, hidden on Chat and Studio Edit Mode, clearing Right Roster at `1024×640`) and `kGlobalAskPillBottomInset = 76.0` across scrollable non-Chat views.

2. **Slice 2B — `HomeScreen` Live Dashboard:**
   - Implemented `HomeScreen` and `home_dashboard_cards.dart` wired to `DesktopChatController`, `DesktopScheduleController`, `DesktopMemoryController` (including connected-only shell hydration and `isConnected` guard on `updateProfileScope`), `DesktopStudioController` (matching Studio custom avatar overrides), and `resourcePolicyListenable`.
   - Built Hero Greeting banner, responsive 2×2 summary grid (*Next Up*, *AI Companion*, *Today*, modular `HomeHighlightSlot` -> `HomeMemoryHighlightsCard`), and *Quick Actions* strip (`Ask <Name>`, `Schedule Workspace`, `Memory Center`, `Character Studio`) using responsive `Wrap` footers verified down to `XXL (1.46×)` at `1024×640`.

3. **Slice 2C — `ChatScreen` & `_CodeBlockWidget` Overhaul:**
   - Upgraded Chat header & composer to Lucide icons/Keys, cleaned `'Planned M2'` strings (`Preview unavailable`, `Attachments coming soon`), added Welcome starter prompt chips, kept scrolling assistant bubbles lightweight without live `BackdropFilter` (`NeumorphicSurfaceType.raised`), added mounted/hittable `AnimatedOpacity` hover/focus `Copy` (immediate checkmark feedback with timer cleanup on dispose) and `Bookmark` actions, added floating `chat_scroll_to_bottom_button`, added disposed horizontal `ScrollController` + `Scrollbar(thumbVisibility: true)` to `_CodeBlockWidget`, and wired composer focus callbacks from `DesktopShell`.

4. **Slice 2D — Two-Mode Game Character Studio:**
   - Removed the left inner dock in favor of a spacious Showcase/Roster default mode (`StudioLibraryPanel` right dock, preview-first templates, Top-Left Read-Only Status HUD `ConstrainedBox(maxWidth: 260)`, `<= 25%` opacity Ambient Mood Halo yielding `0.0` under Low-Impact Mode).
   - Mode 2 (`StudioInspectorPanel`) enters via `Edit`, `+ New`, `Create from Template`, or `Inspect Details (Read-Only)` with `← Back to Roster` unsaved-changes guard (extending `DesktopShell._handleNavigationGuard` to track `hasPendingLocalMedia`), `1.0× -> 1.18×` smooth camera zoom, `CompanionSlider` x8, and *Visual & Stage* custom 2D/GIF avatar (`"studio_media"` Win32 COM filter in `windows_shell_channel.cpp` + `ResizeImage`/raw-GIF loader in `desktop_client_settings.dart`), *Preset* / *Custom* / *Match App* backdrop selector, *Backdrop Dim* slider, nested `CompanionMicaScope`, and explicit *Post-V1* `Live2D` / `3D VRM` indicators.

5. **Slice 2E — Offline-Safe `--preview-ui` & Visual Capture Harness:**
   - Implemented pure-DTO `PreviewOfflineCompanionClient extends CompanionClient`, `PreviewUiSeedBundle`, `StudioMediaConfig` in-memory overrides on `PreviewInMemoryClientSettings`, and `.home` default + `TextScaler` in `PreviewUiApp`.
   - Updated `VisualEvidenceCaptureApp` (`visual_evidence_runner.dart`) with `OverflowBox` multi-viewport Pass 2 captures (`1024×640`, `1280×800`, `1600×900`, Light/Dark, `Home`, `Chat`, `Studio Showcase`, `Studio Edit`, `XXL`, `Settings`).

6. **Live QA Polish Updates (Items 1–6; Item 7 Deferred to Pass 3):**
   - **Zoom & Studio Stage Mouse Controls:** Kept `Ctrl + + / - / 0` as global `TextSizePreset` stepping, routed `Ctrl + Wheel` inside `ChatScreen` solely to local conversation transcript scaling (`0.85×..1.50×` + reset pill), removed global wheel text resizing from `DesktopShell`, and added `DesktopAutoScrollIgnoreScope` + wheel zoom (no `Ctrl`) + L/M/R drag pan on `CharacterShowcaseStage`.
   - **Option 1A Rail Footer, `Ctrl+/` Modal & Header Dedup:** Replaced bottom-left `Runtime Connected` card with `Shortcuts [?]` + Power pill when expanded (Power-only when collapsed), added `showDesktopShortcutsDialog` (`desktop_shortcuts_dialog.dart`), and removed the duplicate `Runtime: Connected` pill from `ChatScreen` header.
   - **Preview Notifications, Sanitized Errors & `CompanionToastOverlay`:** Overrode offline notification mutations (`markNotificationRead`, `acknowledgeNotification`, `snoozeNotification`, `dismissNotification`, `markAllNotificationsRead`, `clearAllNotifications`, `updateQuietHours`) in `PreviewOfflineCompanionClient`, humanized raw `SocketException`/`ClientException` messages in `DesktopScheduleController`, and added bottom-right `CompanionToastOverlay` (`companion_toast_overlay.dart`, 4–7s auto-dismiss, pause-on-hover, `×` + Retry).
   - **Studio `Match App` Stability, Portrait Art & Optional Icon Slot:** Added `enabled` pass-through on `CompanionMicaScope` + persisted `activeInspectorTab` on `DesktopStudioController` so `Match App` switches stay on the **Visual** tab (`Personality` / `Identity` / `Visual`), renamed Built-In Portrait Art (`Serene`, `Lively`, `Sage`, `Minimal`), and added independent `characterIconOverrides` (`StudioMediaConfig`) surfaced across Home, Roster cards, and Chat assistant bubbles.
   - **Phase 4 Review Remediation Fixes:** Moved `ChatScreen`'s `chat_message_zoom_listener` to a `Positioned.fill` translucent child inside `_buildMessageList`'s `Stack` after `ListView.builder` so `Ctrl+Wheel` zooms scrollable conversations without scrolling; wrapped `DesktopShortcutsDialog` body in `Flexible` for `1024×640` `XXL` resilience; isolated `readChatZoomLevel`/`writeChatZoomLevel` in `PreviewInMemoryClientSettings` and fixed preview message `status: 'completed'`; updated `DesktopShell` guard to `hasPendingLocalMedia` and reset `_panOffset` on `DesktopStudioController.exitEditMode()` when `zoomLevel <= 1.0`.
   - **Final Live QA Polish Batch:** Fixed `StudioScreen`'s `<- Back to Roster` during `+ New` / `Create from Template` so it unconditionally calls `exitEditMode()` and returns directly to Roster in 1 click; added shared `formatCompanionError` (`companion_error_formatter.dart`) across Voice, Schedule, Studio, Memory, and Chat; added offline preview voice overrides (`synthesizeSpeech`, `transcribeAudio`, `updateVoiceSettings`) in `PreviewOfflineCompanionClient`; unified transient Chat/Voice/Schedule errors into Top-Center `CompanionToastOverlay` (`3s` info/success, `4s` warning/error, smooth `2.5px` bottom sliding progress bar with hover-pause and zero numeric seconds text) while hiding redundant inline Chat banners inside `CompanionToastScope`; and replaced legacy `Esc -> hideToTray` in `DesktopShell` with a consumer-standard dismiss/cancel chain (open dialogs -> Backlog/History drawers -> active toast -> active Chat generation -> Studio Edit mode, never hiding to tray when idle).
   - **Deferred to Pass 3:** Item 7 (*Settings -> Appearance* 4-category sub-tabs) saved in Synapse (`edc820b1-b211-4994-b5d4-71e5d7bf65cc`).

---

## 3. Architecture & UX Decisions Validated

- Preserved 3D-ready renderer abstraction inside `CharacterStagePresenter` with Post-V1 badges for Live2D/VRM while keeping all V1 rendering 2D/GIF-based.
- Avoided live `BackdropFilter` stacking during message scrolling (`NeumorphicSurfaceType.raised`) and inside `DesktopAutoScrollOverlay` (AOT-safe `Element` traversal rather than `debugCreator`).
- Kept `CompanionClient` mock strictly pure-DTO inside `preview_ui_harness.dart` (contravariant `Object? customClient` override on `sendMessageStream`) with zero new `pubspec.yaml` dependencies.
- Removed redundant `Flexible` wrapper around `CompanionBadge` in `StudioLibraryPanel` and converted `HomeScreen` footer rows to `Wrap` after automated responsive tests surfaced tight-width `RenderFlex` overflows.

---

## 4. Verification Evidence

All commands ran from `frontend/flutter` (except `git diff --check` at repo root) after all code and visual-harness edits:

| Check Scope | Command | Outcome | Notes |
| :--- | :--- | :--- | :--- |
| Static Analysis | `dart analyze .` | **Passed** (`No issues found!`) | Zero errors, warnings, or infos |
| `companion_core`, `companion_api`, `companion_design` | `flutter test --no-pub packages/companion_core/test packages/companion_api/test packages/companion_design/test` | **175/175 Passed** | Includes `TextSizePreset` & `CompanionMicaScope` tests |
| Desktop Full Suite | `flutter test --no-pub -r expanded --concurrency=1 apps/desktop/test` | **481 Passed / 2 Pre-Existing Baseline Failures** | Only pre-existing `develop` clean-PC failures (`desktop_m2_models_storage_autostart_test.dart:947` `"Vision Paired: mmproj-gemma3.gguf"` and `windows_runtime_supervision_acceptance_test.dart` absent `backend/.venv`); **0** Pass 2 regressions |
| Updated/New Targeted Suites | `flutter test --no-pub -r expanded apps/desktop/test/desktop_shortcuts_test.dart` (+ `desktop_shell_test`, `desktop_chat_test`, `desktop_autoscroll_overlay_test`, `studio_screen_test`, `desktop_voice_ui_test`) | **Passed** (`20/20` Shell; `19/19` Studio; included in `481` full pass) | Covers consumer-standard `Esc` dismiss chain (dialogs, drawers, toast, Studio Edit), 1-click `+ New` Back to Roster, Top-Center 3s/4s `CompanionToastOverlay` w/ sliding progress bar, `formatCompanionError`, offline preview voice, `1024×640` `XXL` shortcuts modal, and 30-msg scrollable Chat zoom |
| Windows Debug Build | `flutter build windows --debug` | **Passed** (`29.1s` at `4b86345`) | Built `ai_companion_desktop.exe` cleanly after live-QA polish edits (CI re-verifies full Windows build on remediation push) |
| Headless Visual Capture | `ai_companion_desktop.exe --capture-visual-evidence --output-dir=...\flutter_screenshots_pass2` | **Passed** (`ExitCode=0`, 9 PNGs at `4b86345`) | Inspected `01_dark_home_1280x800.png`, `05_dark_chat_1280x800.png`, `08_dark_studio_edit_1600x900.png` |
| Diff Hygiene | `git diff --check` | **Passed** | Zero conflict markers or trailing whitespace issues |

---

## 5. Key Files Added or Updated

- **Design Tokens & Shared Primitives (`companion_design`):** `packages/companion_design/lib/tokens/appearance_tokens.dart`, `packages/companion_design/lib/widgets/companion_mica_scope.dart`, `packages/companion_design/test/appearance_tokens_test.dart`
- **Shell, Navigation, Ergonomics & Platform (`apps/desktop`):** `lib/main.dart`, `lib/controllers/desktop_settings_controller.dart`, `lib/shell/desktop_shell.dart`, `lib/shell/desktop_navigation_rail.dart`, `lib/shell/desktop_top_header.dart`, `lib/shell/desktop_autoscroll_overlay.dart`, `lib/shell/desktop_shortcuts_dialog.dart`, `lib/shell/companion_toast_overlay.dart`, `lib/shell/global_ask_pill.dart`, `lib/platform/companion_error_formatter.dart`, `lib/platform/desktop_client_settings.dart`, `lib/platform/windows_shell_adapter.dart`, `windows/runner/windows_shell_channel.cpp`
- **Home, Chat, Studio, Memory, Schedule, Settings:** `lib/screens/home_screen.dart`, `lib/features/home/home_dashboard_cards.dart`, `lib/features/memory/desktop_memory_controller.dart`, `lib/features/schedule/desktop_schedule_controller.dart`, `lib/screens/chat_screen.dart`, `lib/features/chat/assistant_markdown_view.dart`, `lib/screens/studio_screen.dart`, `lib/features/studio/character_showcase_stage.dart`, `lib/features/studio/character_stage_presenter.dart`, `lib/features/studio/desktop_studio_controller.dart`, `lib/features/studio/studio_backdrop_layer.dart`, `lib/features/studio/studio_inspector_panel.dart`, `lib/features/studio/studio_library_panel.dart`, `lib/screens/schedule_screen.dart`, `lib/screens/memory_screen.dart`, `lib/screens/settings_screen.dart`, `lib/features/settings/sections/settings_appearance_section.dart`, `lib/features/settings/sections/live_appearance_preview.dart`
- **Offline Preview & Visual Capture:** `lib/harness/preview_ui_harness.dart`, `lib/harness/visual_evidence_runner.dart`
- **Tests:** `test/desktop_shell_test.dart`, `test/desktop_layout_responsive_test.dart`, `test/desktop_chat_test.dart`, `test/desktop_voice_ui_test.dart`, `test/studio_screen_test.dart`, `test/home_screen_test.dart`, `test/desktop_autoscroll_overlay_test.dart`, and `"studio_media"` fake stubs in `desktop_appearance_parity_test.dart`, `desktop_m2_models_storage_autostart_test.dart`, `desktop_m5_resource_governance_test.dart`
- **Docs & Governance:** `docs/05_Design/01_PC_Desktop_Shell_and_Tray.md`, `docs/05_Design/03_Character_Studio_and_Personality.md`, `docs/05_Design/04_Emotion_and_Visual_Presence.md`, `docs/02_Planning/00_Master/DELIVERY_INDEX.md`, `docs/01_Tracking/task.md`, `CHANGELOG.md`, `docs/02_Planning/01_Plans/plan-flutter-ui-daily-experience-pass-2.md`, `docs/01_Tracking/archive/task-feature-flutter-ui-daily-experience-pass-2.md`, `docs/03_Walkthroughs/walkthrough-flutter-ui-daily-experience-pass-2.md`

---

## 6. Known Boundaries & Remaining Manual Checks

- **Manual Windows Live QA (`--profile --no-enable-impeller -a --preview-ui` at `1600×900`):** Visual capture and headless tests ran against automated runners; interactive click-once middle-mouse autoscroll feel, real Win32 COM `"studio_media"` file dialog filtering with custom PNG/GIF portraits & backdrops, live Tray minimize/restore tab persistence, and Task Manager GPU stability remain for manual human QA during Phase 4.
- **Bundled 2D Character Art & Pass 3 Polish:** Pass 2 uses existing `assets/studio/` assets plus custom user-picked 2D/GIF portraits; upgraded illustration assets and Schedule/Memory/Settings visual polish remain targeted for Pass 3 / final packaging.

---

## 7. Follow-On Next Steps

- Phase 4 Independent PR Review on `feature/flutter-ui-daily-experience-pass-2` -> `develop`.
- Human Owner execution of the Windows `--profile --no-enable-impeller -a --preview-ui` checklist and squash merge to `develop`.
- Pass 3 of 3 polish (Schedule, Memory & Settings cards/polish and upgraded bundled visual assets).
