# Implementation Plan: Flutter UI Daily Companion Experience — Home, Ask Pill, Chat & Two-Mode Game Studio (Pass 2 of 3)

Template Version: Docs_ProjectWorkflowStarterKit_v2.0

- **Status:** Implemented & Automated-Verified
- **Delivery Level:** Level B — Planned Autonomous
- **Scope Mode:** New Feature — Pass 2 of 3 Web-to-Flutter Desktop UI/UX Overhaul (`Home` Dashboard, Sticky `Ask <Character> [/]` Pill, Global `TextSizePreset` (`Medium = 1.05×`), Desktop Shortcuts + Browser-Style Click-Once Middle-Mouse Autoscroll, Chat Workspace Overhaul & Code-Block Scrollbar, Two-Mode Game Character Studio with Custom 2D/GIF Avatar & Independent Studio Backdrop, and Offline-Safe `--preview-ui` Harness Upgrade). Zero backend, DB, OpenAPI, Android, or Pass 3 edits.
- **Target Files:** `frontend/flutter/packages/companion_design/lib/tokens/appearance_tokens.dart`, `frontend/flutter/packages/companion_design/test/*`, `frontend/flutter/apps/desktop/lib/main.dart`, `frontend/flutter/apps/desktop/lib/controllers/desktop_settings_controller.dart`, `frontend/flutter/apps/desktop/lib/platform/desktop_client_settings.dart`, `frontend/flutter/apps/desktop/lib/platform/windows_shell_adapter.dart`, `frontend/flutter/apps/desktop/windows/runner/windows_shell_channel.cpp`, `frontend/flutter/apps/desktop/lib/shell/desktop_shell.dart`, `frontend/flutter/apps/desktop/lib/shell/desktop_navigation_rail.dart`, `frontend/flutter/apps/desktop/lib/shell/desktop_autoscroll_overlay.dart`, `frontend/flutter/apps/desktop/lib/shell/global_ask_pill.dart`, `frontend/flutter/apps/desktop/lib/screens/home_screen.dart`, `frontend/flutter/apps/desktop/lib/features/home/home_dashboard_cards.dart`, `frontend/flutter/apps/desktop/lib/features/memory/desktop_memory_controller.dart`, `frontend/flutter/apps/desktop/lib/screens/chat_screen.dart`, `frontend/flutter/apps/desktop/lib/features/chat/assistant_markdown_view.dart`, `frontend/flutter/apps/desktop/lib/screens/studio_screen.dart`, `frontend/flutter/apps/desktop/lib/features/studio/character_stage_presenter.dart`, `frontend/flutter/apps/desktop/lib/features/studio/character_showcase_stage.dart`, `frontend/flutter/apps/desktop/lib/features/studio/studio_backdrop_layer.dart`, `frontend/flutter/apps/desktop/lib/features/studio/studio_inspector_panel.dart`, `frontend/flutter/apps/desktop/lib/features/studio/studio_library_panel.dart`, `frontend/flutter/apps/desktop/lib/features/studio/desktop_studio_controller.dart`, `frontend/flutter/apps/desktop/lib/screens/schedule_screen.dart`, `frontend/flutter/apps/desktop/lib/screens/memory_screen.dart`, `frontend/flutter/apps/desktop/lib/screens/settings_screen.dart`, `frontend/flutter/apps/desktop/lib/features/settings/sections/settings_appearance_section.dart`, `frontend/flutter/apps/desktop/lib/features/settings/sections/live_appearance_preview.dart`, `frontend/flutter/apps/desktop/lib/harness/preview_ui_harness.dart`, `frontend/flutter/apps/desktop/lib/harness/visual_evidence_runner.dart`, `frontend/flutter/apps/desktop/test/*`, and Phase 3 closure docs.
- **Branch:** `feature/flutter-ui-daily-experience-pass-2`
- **Active Branch Tracker:** `docs/01_Tracking/active/task-feature-flutter-ui-daily-experience-pass-2.md`
- **Base Commit:** `develop` @ `bb69fad` (post-merge CI Run #46555091383 `SUCCESS` across all 7 jobs).

> Notice: Update this plan in place during planning. After Phase 1 approval, track execution in `docs/01_Tracking/active/task-feature-flutter-ui-daily-experience-pass-2.md` and reopen this plan only when revising scope or architecture.

---

## 1. Request Understanding & Goals

- **Primary Objective:** Deliver **Pass 2 of 3** of the consumer-craft Web-to-Flutter Desktop UI/UX overhaul on Windows Desktop: introduce the live-wired **`Home`** workspace as the default startup screen (preserving active tab state across tray minimize/restore), add the floating **`Ask <Character> [/]`** quick-jump pill across non-Chat tabs without overlapping scrolled content, add app-wide **Text Size Presets (`Small`–`XXL`, `Medium = 1.05×` default)**, familiar desktop keyboard shortcuts (`Ctrl+1..6`, `Ctrl+B`, `Ctrl+N`, `Ctrl+`/`-`/`0`, `/`) and **browser-style click-once middle-mouse autoscroll + `Shift+Wheel` / `Ctrl+Wheel`**, elevate the **`Chat`** workspace (floating Cached-Mica chrome, clean Welcome stage, hover/focus-reveal message actions with Copy feedback, Scroll-to-Bottom pill, horizontal `_CodeBlockWidget` scrollbar, and lightweight zero-blur scrolling bubbles), transform **Character Studio** into a spacious **Two-Mode Game Studio** (Showcase/Roster mode → Edit/Create mode with smooth camera zoom-in, Custom 2D/GIF Avatar, Independent Studio Backdrop + Dim control, `CompanionSlider` traits, Lucide icons, and `04_Emotion_and_Visual_Presence.md` ambient mood halo while preserving the 3D-ready `CharacterStagePresenter` boundary), and upgrade **`--preview-ui`** with an offline typed `CompanionClient` mock so all workspaces run interactively without Python/LLM.
- **Relevant Canonical Requirements:**
  - [`docs/04_Architecture/SYSTEM_BASELINE.md`](../../04_Architecture/SYSTEM_BASELINE.md) & [`ADR-0012`](../../04_Architecture/decisions/ADR-0012-d11-persona-and-state-separation.md)
  - [`docs/05_Design/01_PC_Desktop_Shell_and_Tray.md`](../../05_Design/01_PC_Desktop_Shell_and_Tray.md) — Cached-Mica desktop shell layout, tray restore continuity, responsive breakpoints (`1024×640` min, `1280×800` default, `1600×900` & `1920×1080` adaptable), keyboard navigation
  - [`docs/05_Design/03_Character_Studio_and_Personality.md`](../../05_Design/03_Character_Studio_and_Personality.md) — Character Studio UX, D11 separation, and `CharacterStagePresenter` 3D-ready boundary (updated in Phase 3 to reflect Two-Mode Game Studio layout)
  - [`docs/05_Design/04_Emotion_and_Visual_Presence.md`](../../05_Design/04_Emotion_and_Visual_Presence.md) (§2, §4) — Ambient mood glow capped at `<= 25%` opacity, low-impact visual yield
  - [`docs/05_Design/07_Low_Impact_and_Gaming_Controls.md`](../../05_Design/07_Low_Impact_and_Gaming_Controls.md) — Instant yield of non-essential visual motion under Low-Impact / Gaming Mode
- **Concrete Deliverables (Slices 2A–2E):**
  1. **Slice 2A — `Home` Destination, Global Text Size Presets (`Medium = 1.05×`), Desktop Shortcuts, Browser-Style Middle-Mouse Autoscroll & `Ask <Character> [/]` Pill:**
     - Add `DesktopNavDestination.home` at rail index `0` (`Home`, `Chat`, `Schedule`, `Memory`, `Studio`, `Settings`) using `LucideIcons.home` (alias of `LucideIcons.house`), and update `main.dart:36`, `preview_ui_harness.dart:62`, `DesktopSettingsController`, and `DesktopShell._lastDestination` to default to `DesktopNavDestination.home`.
     - **Startup vs Tray Invariant:** Fresh app launch, full restart, and Windows boot start on `DesktopNavDestination.home`; minimizing/hiding to tray (`Esc`, close-to-tray, or tray action) and restoring the window preserves whichever tab the user had open.
     - **Global Text Size Presets (`TextSizePreset`, Preset-Only — No Raw Font Value Input):**
       - Define `enum TextSizePreset` in `packages/companion_design/lib/tokens/appearance_tokens.dart` with 5 named presets anchored on **`Medium = 1.05×`**:
         - `small` (`'Small'`, `0.95×` — `~13.3px` body / `10.5px` caption)
         - `medium` (`'Medium'`, `1.05×`, **default** — `~14.7px` body / `11.6px` caption)
         - `large` (`'Large'`, `1.18×` — `~16.5px` body / `13.0px` caption)
         - `xl` (`'XL'`, `1.32×` — `~18.5px` body / `14.5px` caption)
         - `xxl` (`'XXL'`, `1.46×` — `~20.4px` body / `16.1px` caption)
       - Persist via `AppearanceConfig.textSize` in `client_settings.json` (`DesktopClientSettings`) alongside a 5-pill selector in `SettingsAppearanceSection` (right beside Interface Density) and live preview in `LiveAppearancePreview`. Keep legacy `DesktopClientSettings.readChatZoomLevel`/`writeChatZoomLevel` untouched for backwards compatibility with existing unit tests (`desktop_client_settings_test.dart`, `desktop_appearance_parity_test.dart`, `desktop_voice_test.dart`).
       - Apply `MediaQuery.copyWith(textScaler: TextScaler.linear(cfg.textSize.scaleFactor))` at the `MaterialApp.builder` level (`main.dart` & `preview_ui_harness.dart`) across all workspaces, while softly clamping only the fixed-height `56px` `DesktopTopHeader` (`MediaQuery.withClampedTextScaling(maxScaleFactor: 1.15)`) so **`XXL` (`1.46×`) never overflows the header** even at `1024×640`.
     - **App-Focused Desktop Keyboard Shortcuts (`desktop_shell.dart`):**
       - `Ctrl+1`..`Ctrl+6` (`isCtrlOnly`, `!KeyRepeatEvent`, `ModalRoute.of(context)?.isCurrent == true`) route through `requestDestination(...)` so Studio's unsaved-draft guard runs.
       - **`Ctrl+B`** toggles collapse/expand of the left Navigation Rail (`isCtrlOnly`, `!KeyRepeatEvent`, `ModalRoute.of(context)?.isCurrent == true`).
       - **`Ctrl+N`** jumps to `Chat` and creates a new conversation (honoring Studio dirty-draft, offline, and busy guards, then focuses the composer).
       - **`Ctrl+Plus` / `Ctrl+Minus` / `Ctrl+0`** (`equal`, `add`, `numpadAdd`, `minus`, `numpadSubtract`, `digit0`, `numpad0`) step the global `TextSizePreset` up/down (`Small` ↔ `XXL`; `Ctrl+0` resets to `Medium` `1.05×`), unifying text scaling app-wide and removing the redundant competing Chat-only `Ctrl+=`/`-`/`0` handler in `chat_screen.dart:122-137`.
       - `/` (`KeyDownEvent`, `!KeyRepeatEvent`, `LogicalKeyboardKey.slash`, **no modifiers** including `!isShiftPressed` so `?` never triggers, `!_isEditableTextFocused()`, `!VoiceShortcutKeyMapper.isCaptureModalOpen`, `ModalRoute.of(context)?.isCurrent == true`) jumps to `Chat` and focuses the composer — and when **already on `Chat`**, `/` focuses the composer too.
     - **Browser-Style Click-Once Middle-Mouse Autoscroll & Wheel Ergonomics (`desktop_autoscroll_overlay.dart`):**
       - Clicking the middle mouse button (`kMiddleMouseButton`) over any scrollable region (`ScrollableState` with `maxScrollExtent > 0`, supporting both vertical and horizontal scrollables such as wide code blocks/tables) drops a compact `26px` circular origin compass overlay at the pointer.
       - Moving outside a `12px` deadzone drives smooth velocity-scaled scrolling via an on-demand `Ticker` (running **only** while autoscroll is active — zero idle GPU/CPU cost!). Supports both **click-once latch** (release inside `12px` deadzone → stays active until next click or `Esc`) and **hold-and-drag** (release outside `12px` deadzone → stops on mouse-up). Cancels cleanly on any click, `Esc`, pointer cancel, or disposal.
       - **`Shift + Mouse Wheel`** converts vertical wheel delta to horizontal scroll over horizontal scrollables (`_CodeBlockWidget`, `_MarkdownTableWidget`).
       - **`Ctrl + Mouse Wheel`** steps the global `TextSizePreset` up/down (`Small` ↔ `XXL`).
     - **Safe Character Label & Non-Overlap Clearance (`GlobalAskPill`):**
       - Use a safe display-name helper for `GlobalAskPill` and Chat composer hint that falls back to `'Companion'` when offline/disconnected (never `'Ask Disconnected [/]'`).
       - Apply `kGlobalAskPillBottomInset = 76.0` across `HomeScreen`, **all 6** `ListView.separated` lists in `ScheduleScreen`, `MemoryScreen`'s `ListView.builder`, and `SettingsScreen`'s `SingleChildScrollView`.
       - On `StudioScreen`, hide `GlobalAskPill` while `isEditing == true` (keeping `/` active) and align the pill cleanly clear of the Right Roster footer at `1024×640` (verified with `tester.getRect`).
  2. **Slice 2B — Live-Wired `HomeScreen` Dashboard:**
     - Implement `HomeScreen` (`screens/home_screen.dart`) + modular cards (`features/home/home_dashboard_cards.dart`) wired to live desktop controllers (eliminating Web `HomeView.tsx`'s static `"Planned"` placeholders):
       - **Startup Hydration Fix:** Hydrate `_memoryController.loadMemories()` once in `DesktopShell` when `isConnected && activeProfile != null` (on mount and first transition to connected), and guard `DesktopMemoryController.updateProfileScope` so offline scope updates never fire live HTTP requests.
       - **Hero Greeting Card:** Time-of-day greeting + active Profile name, active Character portrait (resolved via `DesktopStudioController.resolveAvatarImageProvider` so Custom 2D/GIF avatars set in Studio appear consistently on Home too!) + live mood badge, truthful Local AI Runtime & loaded Model badge.
       - **2×2 Responsive Dashboard Grid** (2 columns on wide/standard windows, 1 column on narrow compact widths):
         1. `Next Up` — live next upcoming reminder (`ReminderOut.title`/`scheduledAt`), alarm (`AlarmOut.label`/`timeOfDay`), or routine (`RoutineOut.title`/`nextRunAt`) from `DesktopScheduleController`.
         2. `AI Companion` — live active character, mood summary, active model, provider, and live Performance Mode from `DesktopShell._resourcePolicyNotifier` (`resourcePolicyListenable` passed into `HomeScreen`).
         3. `Today` — live due/pending schedule summary (`TaskResponse.dueDate`/`status`), `QuietHoursOut` status, and unread notifications count from `DesktopScheduleController`.
         4. `HomeHighlightSlot` (modular swappable slot) — renders `HomeMemoryHighlightsCard` (`DesktopMemoryController` 3-tier memory counts & conflict notice) in PC V1, isolated behind a clean slot interface so `Wellness` drops in cleanly when Health Connect/wearables arrive.
       - **Quick Navigation Strip:** Consumer-friendly jump buttons into Chat, Schedule, Memory, and Studio (scoped cleanly in widget tests so labels don't collide with `DesktopNavigationRail`).
  3. **Slice 2C — Chat Workspace Overhaul, Scroll-to-Bottom Pill & Code-Block Scrollbar:**
     - Polish `ChatScreen` (`screens/chat_screen.dart`): Cached-Mica floating header & composer bar using `LucideIcons.*`, remove **both** stale `'Planned M2'` strings (`lines 1621` & `2757`), set `'Ask <Character>...'` composer hint (safe fallback `'Ask Companion...'` when offline), and register `onRegisterFocusComposer` so `GlobalAskPill` / `/` focuses `_focusNode`.
     - Clean **Empty Welcome Stage** with character identity, warm greeting, and clickable starter prompt chips that prefill/focus the composer.
     - **Vega-8-Friendly Message Bubbles & Accessible Hover/Focus Actions:** Switch scrolling assistant bubbles (`chat_screen.dart:1741`) from `NeumorphicSurfaceType.glass` to lightweight `NeumorphicSurfaceType.raised` (zero `BackdropFilter` and zero per-frame `CompanionMicaBackdrop` blits in scrolling feeds). Implement hover/focus-reveal quick actions (`Copy` with brief `1.5s` `LucideIcons.check` / `'Copied'` feedback, `Read Aloud` when voice connected, `Bookmark`) using `AnimatedOpacity` **without** removing widgets from the tree or blocking hit-testing (`IgnorePointer` omitted) so keyboard `Tab` focus, screen readers, and existing direct-tap widget tests remain intact.
     - **QoL Scroll-to-Bottom Pill:** Add a compact floating pill (`Key('chat_scroll_to_bottom_button')`) anchored above the composer whenever `!_isNearBottom && messages.isNotEmpty` (reusing existing `_isNearBottom` + `_scrollToBottom()`).
     - Upgrade `_CodeBlockWidget` (`features/chat/assistant_markdown_view.dart`) with a visible horizontal `Scrollbar` backed by a disposed `ScrollController`.
  4. **Slice 2D — Two-Mode Game Character Studio (Showcase/Roster → Edit/Create + Custom 2D/GIF Avatar & Independent Studio Backdrop):**
     - **Zero Left Inner Sidebar:** Remove the left inner Studio dock completely so the Center Character Stage expands (`~68%+` width) beside the main app nav rail.
     - **Controller-Owned Mode & Media State (`DesktopStudioController`):**
       - Pass `clientSettings` into `DesktopStudioController` in `main.dart:243` and `desktop_shell.dart:113` (plus `shellAdapter` from `DesktopShell` into `StudioScreen`), and add `bool isEditing` + `String? _stagedNewDraftAvatarPath` on `DesktopStudioController` (auto-resetting `isEditing = false` and clearing staged avatar on `_handleAuthorizationLoss()`, profile switch, or archiving the active edited character).
       - **Preview-First Template Browsing:** Clicking a Starter Template in Roster previews it on Stage in Showcase mode with `"Create from Template"` CTA rather than jumping abruptly into Edit mode.
     - **Mode 1 — Showcase / Roster Mode (Default on Opening Studio):**
       - Open center stage with unobstructed portrait + `<= 25%` opacity **Ambient Mood Halo** (`04_Emotion_and_Visual_Presence.md` §4: mood-family hue mapping — calm azure/cyan, cheerful/playful amber/gold, thoughtful/curious indigo/violet, empathetic/concerned coral/emerald — proportional to `moodIntensity`, yielding cleanly to Low-Impact / Reduced Motion).
       - **Top-Left Read-Only Status HUD:** `Flexible` + `ConstrainedBox(maxWidth: 260)` hiding secondary voice/vibe lines on narrow stages (`< 460px`) so `1024×640` + `1.25×` text scale (and `XXL` text preset) never overflows.
       - **Top-Right Stage Utility Pill:** Compact Zoom (`- 100% +`) + quick Stage Backdrop trigger.
       - **Right Dock — Character Roster & Quick Actions (`~320px–340px`):** Browse `My Characters`, `Starter Templates`, `System Fallback (Neutral)`, and `Archived / Legacy`, with `Set Active in Chat`, `Edit Character`, and `+ New Character` actions.
     - **Mode 2 — Character Editor / Creation Mode (Triggered ONLY by `Edit` or `+ Create`):**
       - Right Roster swaps into `StudioInspectorPanel` (`~360px–384px`) with `← Back to Roster` guarded by the Unsaved Customizations dialog (`draft.isDirty || hasPendingLocalAvatar`).
       - **Smooth Camera Zoom-In Cue:** `effectiveScale = (spec.zoomLevel * editZoomMultiplier).clamp(1.0, 2.2)` animating `1.0 → 1.18` in Edit mode (yielding under `lowImpactVisualYield` / `disableAnimations`, pan enabled whenever `effectiveScale > 1.0`, routed through `CharacterStagePresenter` for future 3D cameras).
       - **Inspector Tabs (`Traits` | `Identity & Lore` | `Visual & Stage`):**
         - `Traits`: All 8 traits upgraded from stock `Slider` to `CompanionSlider`, 7 presets + `custom`, Illustrative Style Summary, Autonomy Guard.
         - `Identity & Lore`: Name, summary, system prompt, persona lore, Voice override & preview.
         - `Visual & Stage` (persisted locally in `client_settings.json`, zero backend/DB migrations):
           - **Avatar Media:** `WindowsShellAdapter.pickStudioMediaFiles` (`filterPreset: 'studio_media'` camelCase in `windows_shell_channel.cpp:613`, updating all 3 `DesktopShellAdapter` test doubles). Supports `.png`, `.jpg`, `.jpeg`, `.webp`, `.bmp`, `.gif` validated `<= 20 MiB`, no UNC/relative paths; static avatars decode via `ResizeImage(FileImage(file), width: 1400)`, animated `.gif` decodes via raw `FileImage(file)` (preserving animation frames!), and every `Image` includes `errorBuilder` fallback. Staged new-draft avatars commit to `characterAvatarOverrides[saved.id]` on `saveDraft()` success. Post-V1 `Live2D` & `3D VRM` slots stay cleanly behind `CharacterStageRenderMode`.
           - **Independent Studio Backdrop + Nested `CompanionMicaScope`:** `Built-in Preset` | `Custom Image...` (`filterPreset: 'images'`, `ResizeImage(..., width: 1920)`) | `Match App Wallpaper` + `Backdrop Dim` slider (`0%`–`75%`, default `30%`, replacing heavy `70–75%` side scrims). When `studioBackdropMode` is `preset` or `custom`, wrap `StudioScreen`'s `Stack` in a nested `CompanionMicaScope(settings: BackgroundType.custom, customImageProvider: activeStudioBackdropProvider, lowImpactYield: ...)` so Studio's `SoftGlassPanel` docks frost the **Studio** backdrop instead of the app wallpaper; skip nested scope when `matchApp`.
     - **Neutral Assistant Guard Preserved:** Immutable Neutral Assistant remains read-only (`ADR-0012`).
  5. **Slice 2E — Offline-Safe `--preview-ui` Harness, Visual Evidence & Closure:**
     - Implement a typed `_PreviewOfflineCompanionClient extends CompanionClient` (zero `package:http` dependency) + shared `PreviewUiSeedBundle` inside `preview_ui_harness.dart` so `PreviewUiApp` and `VisualEvidenceCaptureApp` serve realistic stateful mock responses for Home, Chat (Markdown + wide code block), Memory, Schedule, and Studio (including interactive Save/Edit/Activate) without real HTTP `SocketException`s clobbering seeded data.
     - Override `readStudioMediaConfig`/`writeStudioMediaConfig` in `PreviewInMemoryClientSettings` (`preview_ui_harness.dart`), size `VisualEvidenceCaptureApp` via `OverflowBox` so `1600×900` captures aren't clamped, fold in `_SelectionTile` `Semantics(button: true, selected: ...)` (`settings_appearance_section.dart`), update affected existing widget tests for the `.chat -> .home` default + Lucide/key selectors, and complete Phase 3 docs/walkthrough/archival/draft PR.
- **Asset Policy:** Per Human Owner decision (`2026-12-01`), **skip generated binary wallpaper packs for Pass 2** and defer them to the V1 finishing package (`assets/studio/` already bundles 4 Studio backdrops + 4 transparent RGBA portraits with `ASSET_PROVENANCE.md`).
- **Deliberately Deferred (Anti-Over-Engineering Guardrails):**
  - Zero `backend/` edits, zero SQLite/Alembic migrations, zero `companion_api` changes, zero `package:http` dependency added to `apps/desktop/pubspec.yaml`.
  - No raw numeric font-size input field (5 clean presets only: `Small` · `Medium` · `Large` · `XL` · `XXL`).
  - No multi-step Character Creation Wizard modal (the Two-Mode Roster → Inspector swap already handles creation cleanly).
  - No custom image cropper/resizer modal UI (validated picker + bounded decode + `BoxFit.contain`/`cover`).
  - No rewrite of `ChatScreen`'s voice/D9/compaction/history-drawer internals, no Pass 3 Schedule/Memory/Settings revamps, no automatic visual-tier quality presets, and no C++ Skia/Impeller switcher (`windows/runner/main.cpp` tracked separately in Synapse `b06361be`).
  - Zero commits to the 3 pre-existing unstaged CRLF Windows generated registrant files.

---

## 2. Architecture & Technical Approach

- **Current Findings & Technical Baseline (Verified in Codebase):**
  | Observation / Evidence | Verified Interpretation |
  | --- | --- |
  | [`typography.dart:1-75`](../../../frontend/flutter/packages/companion_design/lib/tokens/typography.dart) uses small `11px` caption/label and `14px` body scales; [`appearance_tokens.dart:847`](../../../frontend/flutter/packages/companion_design/lib/tokens/appearance_tokens.dart#L847) lacks a text-scale field. | Adding `TextSizePreset` (`0.95×`..`1.46×`, `Medium = 1.05×` default) to `AppearanceConfig` + `MaterialApp.builder` `TextScaler` scales every workspace cleanly while clamping the `56px` `DesktopTopHeader` (`maxScaleFactor: 1.15`). |
  | [`main.dart:36, 118, 128`](../../../frontend/flutter/apps/desktop/lib/main.dart#L36) & [`preview_ui_harness.dart:62`](../../../frontend/flutter/apps/desktop/lib/harness/preview_ui_harness.dart#L62) hardcode `DesktopNavDestination.chat`. | Must update `main.dart:36`, `preview_ui_harness.dart:62`, `DesktopSettingsController`, and `DesktopShell._lastDestination` together so production and `--preview-ui` open on `Home`. |
  | [`windows_shell_adapter.dart:6-40, 118`](../../../frontend/flutter/apps/desktop/lib/platform/windows_shell_adapter.dart#L6-L40) has no `pickStudioMediaFiles`; [`windows_shell_channel.cpp:613`](../../../frontend/flutter/apps/desktop/windows/runner/windows_shell_channel.cpp#L613) reads camelCase `"filterPreset"`. | Add `pickStudioMediaFiles` (`filterPreset: 'studio_media'`) to `DesktopShellAdapter` / `WindowsShellAdapter` + the 3 test doubles, and pass `shellAdapter` into `StudioScreen`. |
  | [`desktop_shell.dart:125-130, 440-441`](../../../frontend/flutter/apps/desktop/lib/shell/desktop_shell.dart#L125-L130) only loads memories on entering `Memory`; [`desktop_memory_controller.dart:86-89`](../../../frontend/flutter/apps/desktop/lib/features/memory/desktop_memory_controller.dart#L86-L89) calls `loadMemories()` without checking `isConnected`. | Hydrate `_memoryController` once on connected startup/reconnect and gate offline scope updates so `HomeMemoryHighlightsCard` shows live counts without offline HTTP leaks. |
  | [`desktop_chat_controller.dart:361-362`](../../../frontend/flutter/apps/desktop/lib/features/chat/desktop_chat_controller.dart#L361-L362) returns `'Disconnected'` when offline; [`desktop_shell.dart:103`](../../../frontend/flutter/apps/desktop/lib/shell/desktop_shell.dart#L103) owns `_resourcePolicyNotifier`. | Guard pill/composer text with `'Companion'` fallback offline, and pass `resourcePolicyListenable` into `HomeScreen` for live Performance Mode display. |
  | [`preview_ui_harness.dart:96`](../../../frontend/flutter/apps/desktop/lib/harness/preview_ui_harness.dart#L96) uses a real `CompanionClient`; [`visual_evidence_runner.dart:206-214`](../../../frontend/flutter/apps/desktop/lib/harness/visual_evidence_runner.dart#L206-L214) mounts `DesktopShell` with null controllers. | Typed `_PreviewOfflineCompanionClient extends CompanionClient` + shared `PreviewUiSeedBundle` keeps `--preview-ui` and visual captures 100% offline-safe and interactive. |
  | [`desktop_chat_test.dart:1465-3118`](../../../frontend/flutter/apps/desktop/test/desktop_chat_test.dart#L3113) & [`desktop_voice_ui_test.dart:493`](../../../frontend/flutter/apps/desktop/test/desktop_voice_ui_test.dart#L493) tap message actions without hovering and assert 13 `Icons.*` icons. | `AnimatedOpacity` hover/focus-reveal preserves tree presence/focusability/taps; migrate `desktop_chat_test.dart` assertions cleanly alongside Lucide icons + stable `Key`s. |
  | [`chat_screen.dart:1741`](../../../frontend/flutter/apps/desktop/lib/screens/chat_screen.dart#L1741) sets `NeumorphicSurfaceType.glass` on scrolling bubbles; [`assistant_markdown_view.dart:967`](../../../frontend/flutter/apps/desktop/lib/features/chat/assistant_markdown_view.dart#L967) lacks `Scrollbar`. | Switch scrolling bubbles to `NeumorphicSurfaceType.raised` (zero live blur or per-frame backdrop blits) and wrap `_CodeBlockWidget` scroll view in `Scrollbar`. |
  | [`soft_glass_panel.dart:106-111`](../../../frontend/flutter/packages/companion_design/lib/widgets/soft_glass_panel.dart#L106-L111) samples nearest `CompanionMicaScope`; [`schedule_screen.dart`](../../../frontend/flutter/apps/desktop/lib/screens/schedule_screen.dart#L443) has 6 separate `ListView.separated`s. | Wrap `StudioScreen` in a nested `CompanionMicaScope` when using Studio presets/custom backdrops, and add `kGlobalAskPillBottomInset` to all 6 Schedule lists + Memory/Settings/Home. |

- **Contract & Schema Impact:** None (`0` OpenAPI route/schema changes, `0` Alembic migrations, `0` `companion_api` changes).

---

## 3. Proposed File Changes & In-Place Logic

### [MODIFY] `frontend/flutter/packages/companion_design/lib/tokens/appearance_tokens.dart` & `companion_design/test/*`
- **Planned Change:** Add `enum TextSizePreset` (`small` `0.95`, `medium` `1.05`, `large` `1.18`, `xl` `1.32`, `xxl` `1.46`) + `textSize` field (default `TextSizePreset.medium`) on `AppearanceConfig` (`fromJson`, `toJson`, `copyWith`, `==`, `hashCode`), plus unit tests.
- **Invariants to Preserve:** Missing `textSize` keys in existing `client_settings.json` deserialize safely to `TextSizePreset.medium`.

### [MODIFY] `frontend/flutter/apps/desktop/lib/main.dart`, `controllers/desktop_settings_controller.dart`, & `platform/desktop_client_settings.dart`
- **Planned Change:** Set default `initialDestination = DesktopNavDestination.home` in `main.dart:36` and `DesktopSettingsController`; add `DesktopNavDestination.home` (`LucideIcons.home`) at index `0`; apply `MediaQuery` `TextScaler.linear(cfg.textSize.scaleFactor)` in `MaterialApp.builder` + `stepTextSize(int delta)` / `resetTextSize()` methods on `DesktopSettingsController`; pass `clientSettings` into `DesktopStudioController` (`main.dart:243`); add `StudioMediaConfig` (`studioBackdropPreset`, `studioBackdropMode`, `studioCustomBackdropPath`, `studioBackdropDim`, `characterAvatarOverrides`) JSON read/write in `DesktopClientSettings`.
- **Invariants to Preserve:** Explicit `initialDestination:` overrides work for CLI flags and tests; legacy `readChatZoomLevel` / `writeChatZoomLevel` APIs remain intact.

### [ADD] `frontend/flutter/apps/desktop/lib/shell/desktop_autoscroll_overlay.dart`
- **Planned Change:** Implement app-wide `DesktopAutoScrollOverlay` supporting browser-style **click-once middle-mouse autoscroll** (as well as hold-and-drag, `12px` deadzone, `26px` compass reticle, on-demand `Ticker` only while active, clean cancel on click/`Esc`/dispose), **`Shift + Mouse Wheel`** horizontal scroll translation, and **`Ctrl + Mouse Wheel`** `TextSizePreset` stepping.
- **Invariants to Preserve:** Zero idle GPU/CPU cost when inactive; zero interference with normal text selection, right-click menus, or primary drag gestures.

### [MODIFY] `frontend/flutter/apps/desktop/lib/platform/windows_shell_adapter.dart` & `windows/runner/windows_shell_channel.cpp`
- **Planned Change:** Add `pickStudioMediaFiles` (`filterPreset: 'studio_media'`) to `DesktopShellAdapter` / `WindowsShellAdapter` (and the 3 test doubles in `desktop_appearance_parity_test.dart`, `desktop_m2_models_storage_autostart_test.dart`, `desktop_m5_resource_governance_test.dart`), plus the 6-line `"studio_media"` `COMDLG_FILTERSPEC` (`*.png;*.jpg;*.jpeg;*.webp;*.bmp;*.gif`) in `windows_shell_channel.cpp:613-628`.
- **Invariants to Preserve:** Existing `"images"` filter and all model/exe filters remain unchanged.

### [ADD] `frontend/flutter/apps/desktop/lib/shell/global_ask_pill.dart`, `features/home/home_dashboard_cards.dart`, & `screens/home_screen.dart`
- **Planned Change:**
  - `GlobalAskPill` (`kGlobalAskPillBottomInset = 76.0`) with safe `'Companion'` offline fallback, `FocusableActionDetector`, `Semantics`, and `IgnorePointer` outside pill bounds.
  - `HomeScreen` + `HomeDashboardCards`: Hero Greeting (with `DesktopStudioController.resolveAvatarImageProvider` consistency), responsive 2×2 grid (`Next Up`, `AI Companion` w/ `resourcePolicyListenable`, `Today`, modular `HomeHighlightSlot` → `HomeMemoryHighlightsCard`), Quick Navigation strip, and `kGlobalAskPillBottomInset` scroll clearance.
- **Invariants to Preserve:** Graceful offline/empty states with zero invented telemetry when controllers have empty data.

### [MODIFY] `frontend/flutter/apps/desktop/lib/shell/desktop_shell.dart`, `desktop_navigation_rail.dart`, `desktop_top_header.dart`, & `features/memory/desktop_memory_controller.dart`
- **Planned Change:** Wire `DesktopNavDestination.home -> HomeScreen(...)`, wrap shell workspace in `DesktopAutoScrollOverlay`, softly clamp `DesktopTopHeader` (`maxScaleFactor: 1.15`) so `XXL` text never overflows the `56px` strip, initialize `_lastDestination` from `widget.controller.currentDestination`, hydrate `_memoryController` once when connected with active profile (and guard offline `updateProfileScope`), pass `clientSettings` into `_studioController`, pass `shellAdapter` into `StudioScreen`, implement `Ctrl+1..6`, `Ctrl+B`, `Ctrl+N`, `Ctrl+`/`-`/`0`, and strict modifier-free `/` (focusing composer even when already on `Chat`), and mount `GlobalAskPill` on non-Chat tabs (hidden when Studio `isEditing == true`).
- **Invariants to Preserve:** Tray hide/restore preserves active tab; all existing shortcuts (`Ctrl+,`, `Ctrl+H`, `Ctrl+Shift+V`, `Ctrl+Shift+M`, `F8`, `Esc`) preserved.

### [MODIFY] `frontend/flutter/apps/desktop/lib/screens/chat_screen.dart` & `frontend/flutter/apps/desktop/lib/features/chat/assistant_markdown_view.dart`
- **Planned Change:** Register `onRegisterFocusComposer`; apply Cached-Mica header/composer with `LucideIcons.*`; remove both `'Planned M2'` strings (`lines 1621`, `2757`) and the redundant Chat-only `Ctrl+=`/`-`/`0` handler (`lines 122-137`, replaced by global `TextSizePreset` stepping); add Empty Welcome starter prompt chips; switch scrolling assistant bubbles to `NeumorphicSurfaceType.raised`; add `AnimatedOpacity` hover/focus message actions (`Copy` w/ `1.5s` check feedback, `Read Aloud`, `Bookmark`) keeping widgets mounted & hittable; add `Key('chat_scroll_to_bottom_button')` floating pill when `!_isNearBottom`; add disposed `ScrollController` + horizontal `Scrollbar` in `_CodeBlockWidget`.
- **Invariants to Preserve:** All M3/M4 streaming, voice stage, D9 confirmations/sources, weather cards, compaction, PTT, and existing `Ctrl+H` shortcuts.

### [MODIFY] `frontend/flutter/apps/desktop/lib/screens/studio_screen.dart`, `features/studio/*`
- **Planned Change:**
  - `DesktopStudioController`: own `isEditing` + `_stagedNewDraftAvatarPath` + `StudioMediaConfig` persistence + `resolveAvatarImageProvider(...)`, resetting `isEditing`/`_stagedNewDraftAvatarPath` on auth loss, profile switch, or archiving the active character; `updatePan` allows panning whenever `effectiveScale > 1.0`.
  - `StudioScreen` & `StudioLibraryPanel`: remove left inner dock; single Right Dock switches between Roster mode (preview-first template selection, `Set Active`, `Edit`, `+ New`) and Inspector mode (`← Back to Roster` guarded by `isDirty || hasPendingLocalAvatar`). Wrap `StudioScreen` in a nested `CompanionMicaScope` when using Studio presets/custom backdrops (`matchApp` inherits `DesktopShell`).
  - `CharacterShowcaseStage`, `StudioBackdropLayer`, `StudioInspectorPanel`, `CharacterStagePresenter`: responsive Top-Left Read-Only Status HUD (`ConstrainedBox(maxWidth: 260)`), Top-Right Zoom/Backdrop pill, `<= 25%` opacity mood-family Ambient Halo yielding to Low-Impact, smooth `1.0 → 1.18` camera zoom-in on Edit/Create, `CompanionSlider` x8 + `LucideIcons.*`, and `Visual & Stage` tab (Custom 2D/GIF Avatar + Independent Studio Backdrop `Preset`/`Custom`/`Match App` + `Backdrop Dim` slider replacing heavy `70–75%` side scrims).
- **Invariants to Preserve:** `CharacterStagePresenter` 3D-ready boundary + Post-V1 `Live2D`/`3D VRM` slots; Neutral Assistant read-only protection (`ADR-0012`).

### [MODIFY] `frontend/flutter/apps/desktop/lib/screens/schedule_screen.dart`, `memory_screen.dart`, `settings_screen.dart`, `settings_appearance_section.dart`, & `live_appearance_preview.dart`
- **Planned Change:** Add `kGlobalAskPillBottomInset` bottom padding to all 6 `ListView.separated` lists in `ScheduleScreen`, `MemoryScreen`'s `ListView.builder`, and `SettingsScreen`'s `SingleChildScrollView`; add `Semantics(button: true, selected: widget.selected)` on `_SelectionTile` and add the 5-pill **Text Size** (`Small`–`XXL`) selector in `SettingsAppearanceSection` + preview in `LiveAppearancePreview`.

### [MODIFY / ADD] `frontend/flutter/apps/desktop/lib/harness/preview_ui_harness.dart`, `visual_evidence_runner.dart`, & `test/*`
- **Planned Change:** Add `_PreviewOfflineCompanionClient extends CompanionClient` + `PreviewUiSeedBundle` + `PreviewInMemoryClientSettings` `StudioMediaConfig` overrides + `MediaQuery` `TextScaler` in `PreviewUiApp`; fix `OverflowBox` sizing in `visual_evidence_runner.dart`; add comprehensive Pass 2 tests (`home_screen_test.dart`, `desktop_autoscroll_overlay_test.dart`, `TextSizePreset` scaling & `XXL` `1024×640` header safety, shell startup/tray/`Ctrl+1..6`/`Ctrl+B`/`Ctrl+N`/`Ctrl+`/`-`/`0`/`/`/`GlobalAskPill`, `_CodeBlockWidget` scrollbar, Scroll-to-Bottom pill, Two-Mode Studio + GIF/backdrop tests); update impacted existing tests (`desktop_shell_test.dart` w/ scoped rail finders, `desktop_layout_responsive_test.dart`, `desktop_chat_test.dart` 13 icon/welcome checks, `desktop_voice_ui_test.dart`, `studio_screen_test.dart`, plus 3 `DesktopShellAdapter` fakes).

---

## 4. Step-by-Step Implementation Sequence (TDD)

1. **Phase 2 Implementation Steps (Sequential Vertical Slices):**
   - **Slice 2A (`TextSizePreset` `Medium = 1.05×`, `Home` slot, `main.dart` startup, `Ctrl+1..6`/`Ctrl+B`/`Ctrl+N`/`Ctrl+`/`-`/`0`/`/`, `DesktopAutoScrollOverlay`, `GlobalAskPill` & bottom insets):** RED -> GREEN -> REFACTOR.
   - **Slice 2B (`HomeScreen` live dashboard, memory startup hydration, `resourcePolicyListenable`, modular `HomeHighlightSlot`):** RED -> GREEN -> REFACTOR.
   - **Slice 2C (`ChatScreen` header/composer/welcome/Copy-feedback/Scroll-to-Bottom/zero-blur bubbles + `_CodeBlockWidget` horizontal `Scrollbar`):** RED -> GREEN -> REFACTOR.
   - **Slice 2D (Two-Mode Game Studio, `StudioMediaConfig`, `"studio_media"` Win32 filter, nested `CompanionMicaScope`, `CompanionSlider` x8, Ambient Mood Halo):** RED -> GREEN -> REFACTOR.
   - **Slice 2E (`_PreviewOfflineCompanionClient` + `PreviewUiSeedBundle`, `visual_evidence_runner.dart`, `_SelectionTile` `Semantics`, existing test alignment, full suite + visual screenshot inspection):** RED -> GREEN -> REFACTOR.
2. **Phase 3 Documentation & Packaging (after all automated checks pass):**
   - Sync `docs/05_Design/01_PC_Desktop_Shell_and_Tray.md`, `03_Character_Studio_and_Personality.md` (Two-Mode Game Studio), `04_Emotion_and_Visual_Presence.md`, `DELIVERY_INDEX.md`, `task.md`, `CHANGELOG.md`, Pass 1 minor doc nits (`180ms` rail / `20 MiB` cap), author `walkthrough-flutter-ui-daily-experience-pass-2.md`, archive branch tracker, push, and open Draft PR targeting `develop`.

---

## 5. Acceptance Criteria & Verification Strategy

### Automated Repository Checks (from `frontend/flutter/` unless noted)
- [ ] `dart analyze .` (`No issues found!`)
- [ ] `flutter test --no-pub packages/companion_core/test`, `packages/companion_api/test`, `packages/companion_design/test`
- [ ] `flutter test --no-pub -r expanded --concurrency=1 apps/desktop/test` *(Explicitly separating the 2 pre-existing clean-PC `develop` baseline failures in `windows_runtime_supervision_acceptance_test.dart` and `desktop_m2_models_storage_autostart_test.dart:938`; zero Pass 2 regressions.)*
- [ ] `flutter build windows --debug`
- [ ] Headless Windows visual evidence capture (`1024×640`, `1280×800`, `1600×900` — `Home`, `Chat`, `Studio Showcase`, `Studio Edit`, `XXL` text size, Light & Dark) visually inspected.
- [ ] `git diff --check`

### Manual & Host-Level Checks (`flutter run -d windows --profile --no-enable-impeller -a --preview-ui` on `1600×900`)
- [ ] Opens on **Home** with realistic offline-seeded cards (no `"Planned"` spam, zero HTTP errors); minimizing/hiding to tray on Chat/Studio preserves active tab on restore.
- [ ] **Text Size Presets (`Small`–`XXL`, `Medium = 1.05×` default)** in Settings → Appearance + **`Ctrl+Plus` / `Ctrl+Minus` / `Ctrl+0` / `Ctrl+Wheel`**: scales all workspace text smoothly with zero Top Header overflow even at `XXL` (`1.46×`).
- [ ] **`Ctrl+1..6`**, **`Ctrl+B`** (rail collapse), **`Ctrl+N`** (new chat), and **`/`** / **`Ask <Character> [/]`** pill jump cleanly without obstructing bottom scroll content on Home, Schedule (all sections), Memory, Settings, and Studio.
- [ ] **Browser-style click-once middle-mouse autoscroll** works across Chat, Home, Settings, and horizontal code blocks (both click-once latch + hold-drag, cancels cleanly on click/`Esc`); **`Shift+Wheel`** scrolls wide code blocks horizontally.
- [ ] Chat welcome starter chips, wide code block horizontal scrollbar, message hover actions + Copy checkmark, and Scroll-to-Bottom pill work smoothly on Vega 8.
- [ ] Two-Mode Game Studio opens in Showcase/Roster mode with read-only Top-Left HUD + Ambient Mood Halo; `Edit`/`+ New` transitions to Inspector + `1.18×` zoom-in; `Visual & Stage` tests Custom 2D/GIF Avatar + Independent Studio Backdrop + Dim slider; `← Back to Roster` guards unsaved edits.

---

## 6. Risks, Dependencies, Assumptions & Safeguards

- **Risks & Mitigations:** Default `.chat -> .home` test inventory explicitly mapped; offline HTTP clobbering prevented by `_PreviewOfflineCompanionClient`; `56px` `DesktopTopHeader` text scale softly clamped (`<= 1.15×`) so `XXL` never overflows the utility bar; animated GIFs decoded via raw `FileImage` (`<= 20 MiB`) while static images use `ResizeImage`; nested `CompanionMicaScope` keeps Studio glass frosting truthful to Studio backdrops with zero live `BackdropFilter`s; middle-click autoscroll `Ticker` only runs while active.
- **Dependencies & Assumptions:** Uses existing workspace packages only — zero new dependencies or binary assets.
- **Required Permissions:** Task-bounded feature branch (`feature/flutter-ui-daily-experience-pass-2`), Conventional Commits, pushes, and one Phase 3 Draft PR against `develop`. Protected-branch merges remain Human-Owner-only.
- **Genuine Stop Conditions:** Material scope expansion into backend/API/Pass 3 screens, unapproved dependencies, or failing automated verification twice without clear in-scope resolution.

---

## 7. Live QA Polish Addendum (Approved 2026-12-01 — Items 1–6)

Following manual Windows live QA on `--preview-ui`, six localized refinements are folded into Pass 2 on `feature/flutter-ui-daily-experience-pass-2` while deferring **Item 7 (`Settings > Appearance` 4-category sub-tabs)** cleanly to **Pass 3**:

1. **Context-Aware Zoom & Studio Camera (Item 1):**
   - Preserve global `TextSizePreset` scaling (`Ctrl + + / - / 0`) in `DesktopShell`.
   - Route `Ctrl + Scroll Wheel` inside `ChatScreen` solely to local conversation transcript scaling (`0.85..1.50`, showing a compact reset pill when != `1.0`) without resizing chrome or scrolling the message list simultaneously.
   - Add `DesktopAutoScrollIgnoreScope` on `CharacterShowcaseStage` so Studio claims Scroll Wheel (no `Ctrl`) for stage zoom and Left/Middle/Right-click drag for camera pan without latching `DesktopAutoScrollOverlay`.
2. **Option 1A Rail Footer & Chat Header Dedup (Item 2):**
   - Remove the duplicate `connectionStatusLabel` pill from `ChatScreen` header (`DesktopTopHeader` remains single source of truth).
   - Replace the bottom-left `DesktopNavigationRail` `"Runtime Connected"` card with **Option 1A**: when expanded, render a split glass pill containing `Shortcuts [?]` (`Key('rail_shortcuts_button')`) + the Power button; when collapsed, render **ONLY** the Power button.
   - Add `showDesktopShortcutsDialog` (`Key('desktop_shortcuts_dialog')`) bound to `rail_shortcuts_button` and `Ctrl + /`.
3. **Preview Notification Fixes, Error Sanitization & Floating Glass Toast Overlay (Item 3):**
   - Override `markNotificationRead`, `acknowledgeNotification`, `snoozeNotification`, `dismissNotification`, `markAllNotificationsRead`, `clearAllNotifications`, and `updateQuietHours` on `PreviewOfflineCompanionClient` (starting seeded preview alert `unread` so offline Mark All Read clears cleanly without localhost calls).
   - Sanitize raw `SocketException` / `ClientException` strings in `DesktopScheduleController._formatError` and add `clearError()`.
   - Add `CompanionToastController` + `CompanionToastScope` + bottom-right `CompanionToastOverlay` (Info/Success/Warning/Error, 4–7s auto-dismiss, pause-on-hover, manual `×` close, optional `Retry` button, capped at 3 toasts, offset above `GlobalAskPill` when visible) for transient Schedule & Studio validation errors.
4. **Fix Studio `Match App` Tab Jump & Clipped Labels (Item 4):**
   - Persist `activeInspectorTab` on `DesktopStudioController` and keep `StudioScreen`'s inner `Stack` identity stable across `CompanionMicaScope` wrapper switches so `Match App` -> `Preset`/`Custom` never resets back to `Personality`.
   - Shorten inspector segmented labels to `'Personality'`, `'Identity'`, `'Visual'` and backdrop segments to `'Preset'`, `'Custom'`, `'Match App'`.
5. **Rename Built-In Portraits & Add Optional Character Icon (Item 5):**
   - Rename built-in visual selector to `'Built-In Portrait Art'` with visual-first labels + thumbnails (`Serene`, `Lively`, `Sage`, `Minimal`, backed by the same `avatarAsset` IDs).
   - Add `characterIconOverrides` to `StudioMediaConfig` and `DesktopStudioController.resolveCharacterIconProvider(...)` (fallback: custom icon -> custom stage portrait -> built-in asset) surfaced in Home, Studio Roster, and Chat assistant messages.
6. **Flexible Independent Media Slots (Item 6):**
   - Restructure Studio Visual tab into independent **Stage Visual (Main Canvas)**, **Chat & Notification Icon (Optional)**, and **Studio Stage Backdrop** sections so 2D/GIF/Post-V1 renderers, icons, and backdrops compose freely.
7. **Deferred to Pass 3:** `Settings > Appearance` 4-category sub-tabs (`Theme`, `Backdrop & Glass`, `Text & Layout`, `Motion & Effects`) saved to Synapse for Pass 3.

---

## 8. Final Live QA Polish Addendum (Approved 2026-12-01 — Studio 1-Click Cancel & Top-Center Unified Toast)

1. **Studio 1-Click `<- Back to Roster` on Creation (`studio_screen.dart`):**
   - Exiting `+ New` or `Create from Template` restores the Showcase stage to the active character (or Neutral) **and** unconditionally calls `ctrl.exitEditMode()` so the right dock returns directly to Character Roster / Library in a single click instead of dropping into Edit mode on the active character.
2. **Top-Center `CompanionToastOverlay` with Sliding Progress Bar & Short Timers (`companion_toast_overlay.dart`, `desktop_shell.dart`, `chat_screen.dart`):**
   - Anchor `CompanionToastOverlay` at **Top-Center** (`topOffset: 16.0`) with shortened timeouts (**3s** for Info/Success, **4s** for Warning/Error), a smooth **2.5px bottom sliding progress bar** that pauses on hover (with **no numeric seconds countdown text**), and `onDismissed` callback support.
   - Route transient Chat and Voice errors into Top-Center `CompanionToastOverlay` inside `DesktopShell`, hiding the sticky inline Chat composer error banners when hosted inside `CompanionToastScope` (preserving isolated inline banners in standalone widget tests).
3. **Shared Plain-English Error Humanizer & Offline Preview Voice Handlers (`companion_error_formatter.dart`, `preview_ui_harness.dart`):**
   - Extract `formatCompanionError(...)` to translate raw transport/socket exceptions (`SocketException`, `ClientException`, `errno = 1225`, `TimeoutException`) into plain, non-technical consumer English across Voice, Schedule, Studio, Memory, and Chat UI notices without altering backend logs or runtime behavior.
   - Override `updateVoiceSettings`, `synthesizeSpeech`, and `transcribeAudio` in `PreviewOfflineCompanionClient` so `--preview-ui` Read Aloud / Dictate clicks surface a clean `"Voice playback/dictation isn't available in offline preview mode."` info toast instead of hitting `127.0.0.1:8000`.
4. **Consumer-Standard `Esc` Dismiss/Cancel Chain (`desktop_shell.dart`, `companion_toast_overlay.dart`, `studio_screen.dart`, `desktop_shortcuts_dialog.dart`):**
   - Remove legacy `coordinator.hideToTray()` on `Esc`; yield to open modal routes (`ModalRoute.of(context)?.isCurrent != true`) and editable text fields, then dismiss in order: Backlog drawer -> Chat History drawer -> latest floating toast (`dismissLatest()`) -> Studio Edit/Create mode (`onRegisterBackToRoster` with unsaved-changes guard) -> otherwise no-op when idle.
