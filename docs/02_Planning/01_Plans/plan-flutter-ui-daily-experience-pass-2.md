# Implementation Plan: Flutter UI Daily Companion Experience — Home, Ask Pill, Chat & Studio Polish (Pass 2 of 3)

Template Version: Docs_ProjectWorkflowStarterKit_v2.0

- **Status:** Awaiting Approval
- **Delivery Level:** Level B — Planned Autonomous
- **Scope Mode:** New Feature — Pass 2 of 3 Web-to-Flutter Desktop UI/UX Overhaul (`Home` Dashboard, Sticky `Ask <Character> [/]` Pill, Chat Workspace Overhaul & Code-Block Scrollbar, 3D-Ready Character Studio Polish with Ambient Mood Halo & `CompanionSlider`, and `--preview-ui` Harness Upgrade). Zero backend, DB, OpenAPI, Android, or Pass 3 edits.
- **Target Files:** `frontend/flutter/apps/desktop/lib/controllers/desktop_settings_controller.dart`, `frontend/flutter/apps/desktop/lib/shell/desktop_shell.dart`, `frontend/flutter/apps/desktop/lib/shell/desktop_navigation_rail.dart`, `frontend/flutter/apps/desktop/lib/shell/global_ask_pill.dart`, `frontend/flutter/apps/desktop/lib/screens/home_screen.dart`, `frontend/flutter/apps/desktop/lib/features/home/home_dashboard_cards.dart`, `frontend/flutter/apps/desktop/lib/screens/chat_screen.dart`, `frontend/flutter/apps/desktop/lib/features/chat/assistant_markdown_view.dart`, `frontend/flutter/apps/desktop/lib/screens/studio_screen.dart`, `frontend/flutter/apps/desktop/lib/features/studio/character_stage_presenter.dart`, `frontend/flutter/apps/desktop/lib/features/studio/character_showcase_stage.dart`, `frontend/flutter/apps/desktop/lib/features/studio/studio_inspector_panel.dart`, `frontend/flutter/apps/desktop/lib/features/studio/studio_library_panel.dart`, `frontend/flutter/apps/desktop/lib/features/settings/sections/settings_appearance_section.dart`, `frontend/flutter/apps/desktop/lib/harness/preview_ui_harness.dart`, `frontend/flutter/apps/desktop/lib/harness/visual_evidence_runner.dart`, `frontend/flutter/apps/desktop/test/*`, and Phase 3 closure docs.
- **Branch:** `feature/flutter-ui-daily-experience-pass-2`
- **Active Branch Tracker:** `docs/01_Tracking/active/task-feature-flutter-ui-daily-experience-pass-2.md`
- **Base Commit:** `develop` @ `bb69fad` (post-merge CI Run #46555091383 `SUCCESS` across all 7 jobs).

> Notice: Update this plan in place during planning. After Phase 1 approval, track execution in `docs/01_Tracking/active/task-feature-flutter-ui-daily-experience-pass-2.md` and reopen this plan only when revising scope or architecture.

---

## 1. Request Understanding & Goals

- **Primary Objective:** Deliver **Pass 2 of 3** of the consumer-craft Web-to-Flutter Desktop UI/UX overhaul on Windows Desktop: introduce the live-wired **`Home`** workspace as the default startup screen (preserving active tab state across tray minimize/restore), add the floating **`Ask <Character> [/]`** quick-jump pill across non-Chat tabs without overlapping scrolled content, elevate the **`Chat`** workspace (floating Cached-Mica chrome, clean Welcome stage, hover-reveal message actions, horizontal `_CodeBlockWidget` scrollbar), polish **Character Studio** with Pass 1 `CompanionSlider` controls, Lucide icons, and the `04_Emotion_and_Visual_Presence.md` ambient mood halo while preserving the 3D-ready stage boundary, and seed **`--preview-ui`** for backend-free visual QA across all updated workspaces.
- **Relevant Canonical Requirements:**
  - [`docs/04_Architecture/SYSTEM_BASELINE.md`](../../04_Architecture/SYSTEM_BASELINE.md) & [`ADR-0012`](../../04_Architecture/decisions/ADR-0012-d11-persona-and-state-separation.md)
  - [`docs/05_Design/01_PC_Desktop_Shell_and_Tray.md`](../../05_Design/01_PC_Desktop_Shell_and_Tray.md) — Cached-Mica desktop shell layout, tray restore continuity, responsive breakpoints (`1024×640` min, `1280×800` default, `1600×900` & `1920×1080` adaptable), keyboard navigation
  - [`docs/05_Design/03_Character_Studio_and_Personality.md`](../../05_Design/03_Character_Studio_and_Personality.md) — 3-zone 3D-ready Studio architecture and `CharacterStagePresenter` boundary
  - [`docs/05_Design/04_Emotion_and_Visual_Presence.md`](../../05_Design/04_Emotion_and_Visual_Presence.md) (§2, §4) — Ambient mood glow capped at `<= 25%` opacity, low-impact visual yield
  - [`docs/05_Design/07_Low_Impact_and_Gaming_Controls.md`](../../05_Design/07_Low_Impact_and_Gaming_Controls.md) — Instant yield of non-essential visual motion under Low-Impact / Gaming Mode
- **Concrete Deliverables (Slices 2A–2E):**
  1. **Slice 2A — `Home` Destination, Startup-vs-Tray Continuity & Floating `Ask <Character> [/]` Pill:**
     - Add `DesktopNavDestination.home` at rail index `0` (`Home`, `Chat`, `Schedule`, `Memory`, `Studio`, `Settings`) with `Ctrl+1`..`Ctrl+6` navigation shortcuts.
     - **Startup vs Tray Invariant:** Fresh app launch, full restart, and Windows boot start on `DesktopNavDestination.home`; minimizing/hiding to tray (`Esc`, close-to-tray, or tray action) and restoring the window preserves whichever tab the user had open.
     - Add floating Cached-Mica `GlobalAskPill` (`Ask <Character> [/]`) anchored at the bottom of non-Chat tabs with `kGlobalAskPillBottomInset = 76.0` bottom scroll clearance (fixing Web's overlap bug) and global `/` shortcut (suppressed inside any `EditableText` or active modal dialog) that switches to `Chat` and focuses the composer input.
  2. **Slice 2B — Live-Wired `HomeScreen` Dashboard:**
     - Implement `HomeScreen` (`screens/home_screen.dart`) + modular dashboard card widgets (`features/home/home_dashboard_cards.dart`) backed by existing desktop controllers (eliminating Web `HomeView.tsx`'s static `"Planned"` placeholders):
       - **Hero Greeting Card:** Time-of-day greeting + active Profile name, active Character portrait (`CharacterStagePresenter.resolveAvatarPath`) + live mood badge, truthful Local AI Runtime & loaded Model badge.
       - **2×2 Responsive Dashboard Grid** (2 columns on wide/standard windows, 1 column on narrow compact widths):
         1. `Next Up` — live next upcoming reminder, alarm, or routine from `DesktopScheduleController` + quick open to Schedule.
         2. `AI Companion` — live active character, mood summary, active model, provider, and performance mode from `DesktopChatController` / `DesktopStudioController`.
         3. `Today` — live due/pending schedule summary, Quiet Hours status, and unread notifications count from `DesktopScheduleController`.
         4. `HomeHighlightSlot` (modular swappable slot) — renders `HomeMemoryHighlightsCard` (`DesktopMemoryController` 3-tier memory counts & conflict notice) in PC V1, isolated behind a clean slot interface so `Wellness` drops in cleanly when Health Connect/wearables arrive.
       - **Quick Navigation Strip:** Tactile consumer shortcuts into Chat, Schedule, Memory, and Studio (zero dev jargon).
  3. **Slice 2C — Chat Workspace Overhaul & Code-Block Scrollbar:**
     - Polish `ChatScreen` (`screens/chat_screen.dart`): Cached-Mica floating header & composer bar using `LucideIcons.*`, clean consumer tooltips (remove stale `'Attach images or files (Planned M2)'` engineering label), `'Ask <Character>...'` composer hint, and registered focus callback so clicking `Ask <Character> [/]` or pressing `/` focuses the message box cleanly.
     - Clean **Empty Welcome Stage** with character identity, warm greeting, and clickable starter prompt chips that prefill or start a conversation.
     - **Vega-8-Friendly Message Bubbles & Hover Actions:** Scrolling user/assistant bubbles avoid per-bubble live blur (`blur: 0` / zero `BackdropFilter` inside `ListView.builder`), surfacing compact hover/focus-reveal quick actions (Copy, Read Aloud when voice connected, Bookmark to Long-Term Memory / Fixed Knowledge). Preserve 100% of M3/M4 features (streaming, compaction + episode digest, voice stage, D9 tool confirmations/receipts/sources, 7-day weather cards, conversation history drawer, zoom & PTT shortcuts).
     - Upgrade `_CodeBlockWidget` (`features/chat/assistant_markdown_view.dart`) with a visible horizontal `Scrollbar` backed by a properly disposed `ScrollController` (matching `_MarkdownTableWidget`).
  4. **Slice 2D — Character Studio Polish (3D-Ready Layout Preserved):**
     - Preserve the 3-zone Studio layout (`StudioLibraryPanel` | `CharacterShowcaseStage` | `StudioInspectorPanel`) and the `CharacterStagePresenter` future 3D/VRM/Live2D boundary.
     - Extend `CharacterStageVisualSpec` (`character_stage_presenter.dart`) with `moodLabel`, `moodIntensity`, `lowImpactYield`, and `animationPreference`.
     - Render a subtle radial **Ambient Mood Halo** behind the portrait in `CharacterShowcaseStage` matching `04_Emotion_and_Visual_Presence.md` §4: opacity strictly capped at `<= 0.25`, mood-family hue mapping (calm azure/cyan, excited amber/gold, reflective indigo/violet, attentive emerald/coral), intensity decay toward theme accent, and instant yield under reduced motion / Low-Impact.
     - Replace all 8 stock Material `Slider` controls in `StudioInspectorPanel` with `CompanionSlider` (preserving `Semantics` labels, reset-to-template buttons, and read-only guard for Neutral Assistant) and align panel icons to `LucideIcons.*`.
  5. **Slice 2E — `--preview-ui` Harness Upgrade, Pass 1 Non-Blocking Polish & Phase 3 Closure:**
     - Seed `PreviewUiApp` (`harness/preview_ui_harness.dart`) with realistic offline mock data across **Home**, **Chat** (sample conversation with Markdown + wide horizontally scrollable code block), and **Studio** (active mock character + mood) without mutating `%LOCALAPPDATA%\AI Companion\client_settings.json`.
     - Extend `visual_evidence_runner.dart` for Pass 2 captures (`Home`, `Chat`, `Studio` across Light/Dark themes and `1024×640` / `1280×800` / `1600×900`).
     - Fold in Pass 1's minor non-blocking review items (`Semantics(button: true, selected: ...)` on `_SelectionTile` in `settings_appearance_section.dart` + doc wording sync in Phase 3 for `180ms` rail duration and `20 MiB` wallpaper cap).
     - Complete Phase 3 canonical doc sync, walkthrough, tracking archival, `CHANGELOG.md` update, and draft PR targeting `develop`.
- **Asset Policy:** Pass 2 requires **zero mandatory new binary image assets**. `frontend/flutter/apps/desktop/assets/studio/` already bundles 4 Studio backdrops (`cozy_studio`, `cyber_lounge`, `twilight_balcony`, `minimalist_vault`) and 4 transparent RGBA character portraits (`neutral`, `warm_companion`, `playful`, `formal_advisor`) documented in `ASSET_PROVENANCE.md`, and Pass 1's `CompanionBackgroundLayer` provides 8 atmospheric meshes + 3 procedural sample presets. Optional generated sample wallpapers (e.g., via Google Flow or image generation) may be added in a future/optional step only with `ResizeImage(..., width: 1920)` capping and `ASSET_PROVENANCE.md` provenance entries.
- **Explicit Out-of-Scope:**
  - Zero edits under `backend/` (Python runtime, FastAPI routes, SQLAlchemy models, Alembic migrations, `openapi.json`).
  - Zero edits to `frontend/flutter/packages/companion_api/`, `android/`, or `frontend/web/`.
  - Zero Pass 3 consumer overhaul of `ScheduleScreen`, `MemoryScreen`, or remaining `Settings` sections (aside from bottom scroll clearance for the `Ask <Character> [/]` pill and the small `_SelectionTile` Semantics nit).
  - Zero automatic visual-quality preset downgrades based on PC hardware specs or Gaming Mode (strict Human Owner policy recorded in Synapse `b06361be`: let users choose their exact look and optimize rendering instead).
  - Zero C++ Windows runner Skia/Impeller renderer switch work (`windows/runner/main.cpp` optimization remains tracked separately in Synapse `b06361be`).
  - Zero commits to the 3 pre-existing unstaged CRLF Windows generated registrant files (`generated_plugin_registrant.cc`, `generated_plugin_registrant.h`, `generated_plugins.cmake`).

---

## 2. Architecture & Technical Approach

- **Current Findings & Technical Baseline:**
  | Observation / Evidence | Verified Interpretation |
  | --- | --- |
  | [`desktop_settings_controller.dart:72-85`](../../../frontend/flutter/apps/desktop/lib/controllers/desktop_settings_controller.dart#L72-L85) defines 5 destinations (`chat`, `schedule`, `memory`, `studio`, `settings`) with no `home`. | Adding `DesktopNavDestination.home` at index `0` requires updating rail index 0, `Ctrl+1`..`Ctrl+6`, and test fixtures constructing `DesktopSettingsController()` without `initialDestination:` when testing `ChatScreen` directly. |
  | [`desktop_shell.dart:80-110, 904-1030`](../../../frontend/flutter/apps/desktop/lib/shell/desktop_shell.dart#L80-L110) preserves `_visitedDestinations` in an `Offstage` `Stack` across tab switches and tray hide/show. | Opening on `Home` by default naturally persists whichever tab the user switches to across tray minimize/restore (`Win32Window::Hide`/`Show` does not destroy widget state), while fresh launches/restarts re-initialize `DesktopSettingsController` to `Home`. |
  | [`frontend/web/src/components/workspace/HomeView.tsx`](../../../frontend/web/src/components/workspace/HomeView.tsx) shows static `"Planned"` cards (`Next Up`, `Today`, `Wellness`) while `DesktopShell` already mounts live `DesktopScheduleController`, `DesktopMemoryController`, `DesktopChatController`, and `DesktopStudioController`. | Pass 2 `HomeScreen` delivers real live companion telemetry cleanly without inventing new backend endpoints, keeping Card #4 behind a modular `HomeHighlightSlot` for future Wellness parity. |
  | [`frontend/flutter/apps/desktop/lib/screens/chat_screen.dart:1690-1760, 2734-2850`](../../../frontend/flutter/apps/desktop/lib/screens/chat_screen.dart#L1690-L1760) uses `NeumorphicSurfaceType.glass` inside message lists and `Icons.*` + stale `"Planned M2"` tooltip on composer attach. | Keeping scrolling message bubbles free of live per-frame blur preserves Vega 8 smoothness (`0` live `BackdropFilter` inside scrolling lists), while Cached-Mica chrome wraps the fixed composer & floating header. |
  | [`assistant_markdown_view.dart:967`](../../../frontend/flutter/apps/desktop/lib/features/chat/assistant_markdown_view.dart#L967) uses bare horizontal `SingleChildScrollView` in `_CodeBlockWidget`, whereas `_MarkdownTableWidget` (`line 1043`) wraps `SingleChildScrollView` in `Scrollbar`. | Mirroring `_MarkdownTableWidget`'s `ScrollController` + `Scrollbar` fixes horizontal code-block usability on desktop. |
  | [`studio_inspector_panel.dart:555`](../../../frontend/flutter/apps/desktop/lib/features/studio/studio_inspector_panel.dart#L555) uses stock `Slider(...)`; [`character_showcase_stage.dart`](../../../frontend/flutter/apps/desktop/lib/features/studio/character_showcase_stage.dart) has zoom/pan/identity pills but no mood halo. | Upgrading to `CompanionSlider` + Lucide icons and adding a `<= 25%` opacity mood halo in `CharacterShowcaseStage` completes Studio visual parity while preserving 3D-ready boundaries. |
  | Synapse `b06361be` + Pass 1 PR #49 (`c62a635`) proved Vega 8 performance relies on avoiding live stacked `BackdropFilter`s and eager off-screen work. | All Pass 2 glass pills/headers/cards reuse Cached Mica (`CompanionMicaScope` / `SoftGlassPanel`) or lightweight raised/recessed surfaces, never adding live `BackdropFilter` inside scrolling views. |

- **Architectural Approach:**
  1. **Shell Navigation & Overlay Composition (`DesktopShell`):**
     - `DesktopNavDestination` order becomes: `home` (`LucideIcons.home`, `'Home'`), `chat` (`LucideIcons.messageSquare`, `'Chat'`), `schedule`, `memory`, `studio`, `settings`.
     - `DesktopSettingsController` defaults `initialDestination` to `DesktopNavDestination.home`. Existing callers/tests needing an explicit starting tab continue passing `initialDestination: DesktopNavDestination.*`.
     - `DesktopShell` exposes `Ctrl+1`..`Ctrl+6` shortcuts in `_handleShellHardwareKey` matching rail order, plus global `/` (only when `_isEditableTextFocused()` is false and no modal dialog route is on top) calling `_jumpToAskChat()`.
     - `_jumpToAskChat()` calls `widget.controller.requestDestination(DesktopNavDestination.chat)` (respecting Studio dirty-draft guard), marks `_pendingFocusComposer = true` or invokes the registered `_chatComposerFocusRequester` post-frame.
     - `GlobalAskPill` overlays only when `currentDestination != DesktopNavDestination.chat`, `_visitedDestinations` workspace Stack stays unobstructed via `bottomPadding` / `MediaQuery` or explicit bottom padding `kGlobalAskPillBottomInset = 76.0` on non-Chat screens (`HomeScreen`, `ScheduleScreen`, `MemoryScreen`, `SettingsScreen`; and Studio bottom inset coordination so dock footers/stage toolbar never collide with the pill).
  2. **Modular Home Highlight Slot (`HomeHighlightSlot`):**
     - `HomeScreen` receives read-only view data / callbacks from `HomeScreen` wrapping `AnimatedBuilder` / `Listenable.merge` on `chatController`, `scheduleController`, `memoryController`, `studioController`, and `profileController` (gracefully handling nullable controllers so standalone `HomeScreen()` widget tests work cleanly!).
     - Card #4 (`HomeHighlightSlot`) accepts a pluggable `WidgetBuilder` (defaulting to `HomeMemoryHighlightsCard` when `memoryController != null`, keeping a clean modular swap point for `Wellness` in a future health milestone).
  3. **Renderer & Vega 8 Performance Guardrail:**
     - **Zero live `BackdropFilter` in scrolling feeds:** `HomeScreen`, `ChatScreen` message `ListView.builder`, and `SettingsScreen` rely on outer Cached Mica (`CompanionMicaScope`) or non-blur `NeumorphicSurfaceType.raised`/`recessed`, keeping frame raster work minimal even on integrated GPUs.
     - **Single-controller disposals:** Every added `ScrollController`, `FocusNode`, or `AnimationController` (e.g., `_CodeBlockWidget`, `HomeScreen`, optional subtle mood pulse) is deterministically disposed and yields immediately to `lowImpactVisualYield` / `MediaQuery.disableAnimations`.

- **Contract & Schema Impact:** None (`0` OpenAPI route/schema changes, `0` Alembic migrations, `0` `companion_api` changes).

---

## 3. Proposed File Changes & In-Place Logic

### [MODIFY] `frontend/flutter/apps/desktop/lib/controllers/desktop_settings_controller.dart`
- **Primary Responsibility:** Navigation destinations & default startup route.
- **Planned Change:** Add `DesktopNavDestination.home` at index `0` (`label: 'Home'`, `icon: LucideIcons.home`, `activeIcon: LucideIcons.home`); change `DesktopSettingsController({..., this.initialDestination = DesktopNavDestination.home})` default from `.chat` to `.home`; keep all appearance/persistence logic untouched.
- **Invariants to Preserve:** Explicit `initialDestination:` overrides work for tests and `--preview-ui` captures; appearance `client_settings.json` schema unchanged.

### [ADD] `frontend/flutter/apps/desktop/lib/shell/global_ask_pill.dart`
- **Primary Responsibility:** Floating Cached-Mica `Ask <Character> [/]` bottom pill (`GlobalAskPill`) + exported `kGlobalAskPillBottomInset = 76.0`.
- **Planned Change:** Centered rounded pill (`SoftGlassPanel` / `borderFull`, `LucideIcons.sparkles`, `'Ask $characterName'`, monospace `'/'` keycap badge, `LucideIcons.chevronUp`, hover/focus ring via `FocusableActionDetector`, `Semantics(button: true, label: 'Ask $characterName (Shortcut /)')`), suppressed on `Chat` tab.
- **Invariants to Preserve:** `IgnorePointer` outside pill bounds so surrounding workspace clicks/scrolls pass through freely; zero overlap when non-Chat scroll views apply `kGlobalAskPillBottomInset`.

### [ADD] `frontend/flutter/apps/desktop/lib/features/home/home_dashboard_cards.dart` & `frontend/flutter/apps/desktop/lib/screens/home_screen.dart`
- **Primary Responsibility:** Live consumer **Home Dashboard** workspace mirroring Web `HomeView.tsx` layout while surfacing real local runtime, schedule, character, and memory state.
- **Planned Change:**
  - Hero greeting banner (`Good morning/afternoon/evening, <ProfileName>` + runtime chip + active Character portrait avatar + mood pill).
  - Responsive 2×2 grid (`>= 840px` 2 columns, `< 840px` 1 column): `Next Up` card, `AI Companion` card, `Today` card, and modular `HomeHighlightSlot` (`HomeMemoryHighlightsCard`).
  - Quick Navigation row (`Ask <Character>`, `Open Schedule`, `Browse Memory`, `Character Studio`) + `bottomPadding: kGlobalAskPillBottomInset` so the `GlobalAskPill` never covers bottom buttons.
- **Invariants to Preserve:** Null-safe graceful offline/unconnected states with zero invented mock telemetry when controllers have empty lists (real data only in normal mode; seeded data only inside `--preview-ui` harness).

### [MODIFY] `frontend/flutter/apps/desktop/lib/shell/desktop_shell.dart` & `desktop_navigation_rail.dart`
- **Primary Responsibility:** Shell tab wiring, `Ctrl+1`..`Ctrl+6` & `/` keyboard shortcuts, tray state continuity, `GlobalAskPill` overlay, and composer focus jump.
- **Planned Change:**
  - Wire `DesktopNavDestination.home -> HomeScreen(...)` inside `_buildActiveScreen`.
  - Support `Ctrl+1`..`Ctrl+6` (`LogicalKeyboardKey.digit1`..`digit6`) mapped to `DesktopNavDestination.values` (guarding Studio dirty-draft check).
  - Support `/` (`LogicalKeyboardKey.slash`) global jump to `Chat` when `!_isEditableTextFocused()` and `ModalRoute.of(context)?.isCurrent != false`.
  - Register `onRegisterFocusComposer` callback from `ChatScreen` (matching existing `_chatHistoryDrawerToggler` pattern with pending post-frame fallback) so `GlobalAskPill` / `/` opens Chat **and** focuses `_focusNode`.
  - Mount `GlobalAskPill` cleanly in the workspace `Stack` whenever `currentDest != DesktopNavDestination.chat`, below notification banners/backlog drawer in z-order.
  - Ensure `DesktopNavigationRail` tooltips/keyboard shortcuts reflect index `0..5`.
- **Invariants to Preserve:** Tray hide/show keeps `DesktopSettingsController.currentDestination` unchanged; existing shortcuts (`Ctrl+,`, `Ctrl+H`, `Ctrl+Shift+V`, `Ctrl+Shift+M`, `F8`, `Esc`) preserve exact priority and behavior.

### [MODIFY] `frontend/flutter/apps/desktop/lib/screens/chat_screen.dart` & `frontend/flutter/apps/desktop/lib/features/chat/assistant_markdown_view.dart`
- **Primary Responsibility:** Consumer Chat polish, Empty Welcome stage starter prompts, hover-reveal message actions, composer focus hook, and horizontal code-block scrollbar.
- **Planned Change:**
  - Add `onRegisterFocusComposer` prop on `ChatScreen`; focus `_focusNode` on trigger.
  - Polish `_buildHeader` and `_buildComposerBar` styling (Cached-Mica container chrome via `SoftGlassPanel` / `NeumorphicSurfaceType.glassElevated`, Lucide icons, replace `'Attach images or files (Planned M2)'` with consumer-truthful `'Image attachments coming soon'` or clean disabled state, `'Message $characterName... (Shift+Enter for newline)'` placeholder).
  - Add clean Welcome starter prompt chips on the empty conversation state (tapping populates & optionally focuses composer).
  - Ensure scrolling message bubbles stay light (`blur: 0` / no per-bubble `BackdropFilter`) and show sleek hover/focus action row (Copy message text, Read Aloud via voice controller if available, Bookmark menu) without permanently cluttering every bubble.
  - Add disposed `ScrollController` + horizontal `Scrollbar` around `SingleChildScrollView` in `_CodeBlockWidget` (`assistant_markdown_view.dart`).
- **Invariants to Preserve:** All existing `Key(...)` selectors (`compact_context_button`, `chat_dictate_button`, streaming indicators, D9 confirmations/sources, weather cards, PTT, zoom `Ctrl+=`/`-`/`0`).

### [MODIFY] `frontend/flutter/apps/desktop/lib/features/studio/*` & `frontend/flutter/apps/desktop/lib/screens/studio_screen.dart`
- **Primary Responsibility:** Studio consumer polish, Ambient Mood Halo, `CompanionSlider` adoption, Lucide icons, and bottom pill clearance.
- **Planned Change:**
  - Extend `CharacterStageVisualSpec` with `moodLabel`, `moodIntensity`, `lowImpactYield`, `animationPreference`.
  - Render `04_Emotion_and_Visual_Presence.md` §4 radial **Ambient Mood Halo** (`<= 0.25` max alpha, mood-family tint decaying toward theme accent as intensity decreases, yielding to `lowImpactYield` / reduced motion).
  - Swap the 8 Material `Slider(...)` widgets in `StudioInspectorPanel` to `CompanionSlider` while preserving existing `Semantics` labels, reset buttons, and read-only guard on Neutral Assistant.
  - Ensure compact/standard/wide Studio layouts account cleanly for `GlobalAskPill` clearance (e.g., lift bottom center stage zoom/backdrop toolbar or coordinate inset cleanly so toolbar & pill never collide).
- **Invariants to Preserve:** `CharacterStagePresenter` 3D-ready separation, zoom/pan gestures, dirty-draft switch guard, voice override controls.

### [MODIFY] `frontend/flutter/apps/desktop/lib/screens/schedule_screen.dart`, `memory_screen.dart`, `settings_screen.dart`, & `settings_appearance_section.dart`
- **Primary Responsibility:** Non-Chat workspace bottom clearance for `GlobalAskPill` + Pass 1 non-blocking `_SelectionTile` accessibility nit.
- **Planned Change:** Add `kGlobalAskPillBottomInset` bottom padding to scrollable bodies in `ScheduleScreen`, `MemoryScreen`, and `SettingsScreen` so bottom controls/buttons scroll cleanly above the floating `Ask <Character> [/]` pill. Wrap `_SelectionTile` in `settings_appearance_section.dart` with `Semantics(button: true, selected: widget.selected)`.
- **Invariants to Preserve:** Zero functional changes to Schedule/Memory/Settings logic (full Pass 3 overhaul stays deferred).

### [MODIFY] `frontend/flutter/apps/desktop/lib/harness/preview_ui_harness.dart` & `visual_evidence_runner.dart`
- **Primary Responsibility:** Backend-free `--preview-ui` live QA seed data & Pass 2 screenshot verification.
- **Planned Change:** Seed `PreviewUiApp` with realistic non-empty sample items for `DesktopScheduleController` (reminder + alarm), `DesktopMemoryController` (sample tier counts + highlights), `DesktopChatController` (sample conversation featuring Markdown, bullet list, and wide scrollable code block), and `DesktopStudioController` (character + live mood). Extend `visual_evidence_runner.dart` captures to include `Home`, `Chat`, and `Studio` across `1024×640`, `1280×800`, and `1600×900`.
- **Invariants to Preserve:** Strictly guarded with `assert(!kReleaseMode)`; zero writes to `%LOCALAPPDATA%\AI Companion\client_settings.json`.

### [MODIFY / ADD] `frontend/flutter/apps/desktop/test/*`
- **Primary Responsibility:** TDD coverage for Pass 2 & test-default alignment.
- **Planned Change:**
  - Add new tests covering: `HomeScreen` live controller rendering + empty/offline fallbacks + `HomeHighlightSlot`; `DesktopShell` default startup on `Home`, tab preservation across tray hide/show simulation, `Ctrl+1`..`Ctrl+6` navigation, `/` pill shortcut & `EditableText` suppression, `GlobalAskPill` visibility on non-Chat vs hidden on Chat & Studio bottom clearance; `_CodeBlockWidget` horizontal `Scrollbar`; `Studio` `CompanionSlider` interaction + Ambient Mood Halo `<= 25%` opacity & Low-Impact yield; `PreviewUiApp` Home/Chat/Studio rendering.
  - Audit and pass explicit `initialDestination: DesktopNavDestination.chat` (or navigate explicitly) in existing tests that previously assumed `DesktopSettingsController()` started on `chat` (verified candidates from baseline grep: `desktop_shell_test.dart`, `desktop_shortcuts_test.dart`, `desktop_settings_revamp_test.dart`, `desktop_chat_test.dart`, `widget_test.dart`).

---

## 4. Step-by-Step Implementation Sequence (TDD)

1. **Phase 2 Implementation Steps (Sequential Vertical Slices):**
   - **Slice 2A (Navigation + `Home` slot + `GlobalAskPill` + Shortcuts):**
     - RED: Write shell/shortcut tests for default `.home` startup, tray hide/restore tab persistence, `Ctrl+1`..`Ctrl+6`, and `GlobalAskPill` + `/` jump-and-focus behavior.
     - GREEN: Update `DesktopNavDestination`, implement `global_ask_pill.dart`, wire `DesktopShell` shortcuts/overlay/focus callback, and add bottom inset padding on non-Chat workspaces.
     - REFACTOR: Extract clean key-to-destination mapping without duplicate guard code.
   - **Slice 2B (`HomeScreen` Live Dashboard):**
     - RED: Write `home_screen_test.dart` covering Hero greeting/model/character, 2×2 cards (`Next Up`, `AI Companion`, `Today`, `HomeMemoryHighlightsCard`), custom `HomeHighlightSlot` swap, empty/offline states, and `1024×640` / `1600×900` responsive layouts.
     - GREEN: Implement `home_dashboard_cards.dart` + `home_screen.dart` and wire controllers in `DesktopShell`.
     - REFACTOR: Consolidate card chrome via `CompanionCard` / `CompanionBadge` with zero nested border clutter.
   - **Slice 2C (`ChatScreen` & `_CodeBlockWidget` Polish):**
     - RED: Write widget tests verifying empty welcome starter chips, composer focus hook, hover/focus message actions, `"Planned M2"` removal, and `_CodeBlockWidget` horizontal `Scrollbar`.
     - GREEN: Polish `ChatScreen` header/composer/welcome/bubbles and update `_CodeBlockWidget` in `assistant_markdown_view.dart`.
     - REFACTOR: Verify zero `BackdropFilter` inside scrolling chat messages and clean `ScrollController` disposal.
   - **Slice 2D (`Character Studio` Mood Halo + `CompanionSlider`):**
     - RED: Write tests verifying Studio renders Ambient Mood Halo (capped `<= 0.25` alpha, Low-Impact yield), uses `CompanionSlider` for all 8 traits, and avoids `GlobalAskPill` collision with the bottom stage toolbar.
     - GREEN: Update `character_stage_presenter.dart`, `character_showcase_stage.dart`, `studio_inspector_panel.dart`, `studio_library_panel.dart`, and `studio_screen.dart`.
     - REFACTOR: Ensure `Semantics` coverage on sliders and `_SelectionTile` (`settings_appearance_section.dart`).
   - **Slice 2E (`--preview-ui` & Visual Verification Harness + Existing Test Alignment):**
     - Seed `preview_ui_harness.dart` & extend `visual_evidence_runner.dart`; align any existing tests relying on implicit `.chat` default; run full verification suite + Windows visual screenshot capture & inspection.
2. **Phase 3 Documentation & Packaging (after all automated checks pass):**
   - Sync [`docs/05_Design/01_PC_Desktop_Shell_and_Tray.md`](../../05_Design/01_PC_Desktop_Shell_and_Tray.md), [`docs/05_Design/03_Character_Studio_and_Personality.md`](../../05_Design/03_Character_Studio_and_Personality.md), [`docs/05_Design/04_Emotion_and_Visual_Presence.md`](../../05_Design/04_Emotion_and_Visual_Presence.md), [`docs/02_Planning/00_Master/DELIVERY_INDEX.md`](../00_Master/DELIVERY_INDEX.md), [`docs/01_Tracking/task.md`](../../01_Tracking/task.md), top of `CHANGELOG.md`, and this plan.
   - Reconcile and fold Pass 1 minor doc wording nits (`180ms` rail transition duration, `20 MiB` wallpaper cap).
   - Author `docs/03_Walkthroughs/walkthrough-flutter-ui-daily-experience-pass-2.md` following the 7-section template in `DELIVERY_WORKFLOW.md`.
   - Archive `docs/01_Tracking/active/task-feature-flutter-ui-daily-experience-pass-2.md` to `docs/01_Tracking/archive/` on the same branch, push, and open one Draft PR against `develop`.

---

## 5. Acceptance Criteria & Verification Strategy

### Automated Repository Checks (from `frontend/flutter/` unless noted)
- [ ] Static analysis cleanly passes: `dart analyze .` (`No issues found!`)
- [ ] Package suites pass:
  - `flutter test --no-pub packages/companion_core/test`
  - `flutter test --no-pub packages/companion_api/test`
  - `flutter test --no-pub packages/companion_design/test`
- [ ] Desktop suite passes with zero Pass 2 regressions: `flutter test --no-pub -r expanded --concurrency=1 apps/desktop/test` *(Explicit note: on a clean PC without `backend/.venv` or local vision `mmproj`, the 2 pre-existing `develop` baseline failures in `windows_runtime_supervision_acceptance_test.dart` and `desktop_m2_models_storage_autostart_test.dart:938` remain separate pre-existing baseline issues outside Pass 2 scope.)*
- [ ] Windows native desktop debug build compiles cleanly: `flutter build windows --debug`
- [ ] Headless Windows visual evidence capture succeeds across `1024×640`, `1280×800`, and `1600×900` (`Home`, `Chat`, `Studio`, Light & Dark) and all captured PNGs are visually inspected.
- [ ] Whitespace/hygiene check passes: `git diff --check`

### Manual & Host-Level Checks (Windows `1600×900` Live QA Ahead of Merge)
- [ ] Run `flutter run -d windows --profile --no-enable-impeller -a --preview-ui` on Chris's Ryzen 3 3200G / Vega 8 `1600×900` host:
  1. App opens on **Home** showing Hero Greeting + 4 live-wired cards without placeholder `"Planned"` spam.
  2. Click **`Ask <Character> [/]`** pill AND test **`/`** keyboard shortcut from Home, Schedule, Memory, Studio, and Settings -> switches to Chat and focuses the message input box; verify `/` typed inside a text field does **not** hijack typing.
  3. Scroll to the very bottom of Home, Schedule, Memory, and Settings -> floating `Ask <Character>` pill never blocks buttons, toggles, or bottom text.
  4. Test `Ctrl+1`..`Ctrl+6` tab switching, then minimize/hide to tray on Chat (or Studio) and restore -> restores to **that exact tab**, not reset to Home.
  5. Inspect **Chat** empty welcome starter chips, wide code block horizontal scrollbar, message hover actions, and scrolling smoothness.
  6. Inspect **Character Studio**: 8 `CompanionSlider` traits drag smoothly, Ambient Mood Halo renders subtly behind the portrait (and yields immediately if Low-Impact Mode is enabled), bottom zoom/backdrop toolbar has zero overlap with the `Ask <Character>` pill.

---

## 6. Risks, Dependencies, Assumptions & Safeguards

- **Risks & Mitigations:**
  - *Default tab shift breaks tests expecting `.chat` on startup:* Explicitly audit existing tests constructing `DesktopSettingsController()` without `initialDestination:` and keep `initialDestination:` configurable.
  - *GPU/RAM pressure on Vega 8 (`6.95 GB` usable, single-channel DDR4):* Never introduce live `BackdropFilter` inside scrolling lists (`ListView`, `HomeScreen` cards, Chat bubbles); reuse Pass 1's Cached Mica scope (`CompanionMicaScope`) and cap Studio halo opacity/complexity cleanly.
  - *ChatScreen (`2,955` lines) accidental regressions:* Keep edits surgical and strictly preserve all M3/M4 streaming, voice stage, D9 tool confirmation, weather card, and compaction logic and keys.
  - *Studio `GlobalAskPill` collision with bottom toolbar:* Lift/inset Studio bottom toolbar or adjust layout padding when floating pill is active at compact/standard heights (`640px` / `800px` / `900px`).
- **Dependencies & Assumptions:** Uses existing workspace packages (`companion_design`, `companion_api`, `companion_core`, `lucide_icons_flutter: ^4.0.5`, bundled `assets/studio/` imagery) — zero new third-party dependencies or binary assets required.
- **Required Permissions:** Task-bounded feature branch (`feature/flutter-ui-daily-experience-pass-2`), Conventional Commits, remote pushes, and one Phase 3 Draft PR against `develop`. Protected-branch writes/merges remain Human-Owner-only.
- **Genuine Stop Conditions:** Material scope expansion into backend/API/Pass 3 screens, unapproved dependency additions, discovery of blocking M3/M4 regressions that require backend protocol changes, or failing automated verification twice without clear in-scope resolution.
