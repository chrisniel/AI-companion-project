# Implementation Plan: Flutter UI Foundation, Shell Overhaul & Full Appearance Parity (Pass 1 of 3)

Template Version: Docs_ProjectWorkflowStarterKit_v2.0

- **Status:** Awaiting Approval — Phase 1 Plan Authored (Pending Independent Review & Human Plan Approval)
- **Delivery Level:** Level B — Planned Autonomous
- **Scope Mode:** New Feature & UI Foundation — **Pass 1 of 3** (Design System `companion_design`, Atmospheric Wallpaper/Glass Engine, `lucide_icons_flutter`, Unified `56px` Glass Top Header Bar, Smooth Animated Glass Navigation Rail, Full 8-Section Web-Parity Appearance Settings + `LiveAppearancePreview`, Persistence in `client_settings.json`, and `--preview-ui` Debug Mock Mode)
- **Target Files:**
  - `frontend/flutter/packages/companion_design/pubspec.yaml` (`[MODIFY]` — add `lucide_icons_flutter: ^4.0.5`)
  - `frontend/flutter/packages/companion_design/lib/` (`tokens/`, `theme/`, `widgets/`, `companion_design.dart`)
  - `frontend/flutter/packages/companion_design/test/`
  - `frontend/flutter/apps/desktop/lib/` (`platform/desktop_client_settings.dart`, `controllers/desktop_settings_controller.dart`, `main.dart`, `shell/desktop_shell.dart`, `shell/desktop_navigation_rail.dart`, `shell/desktop_top_header.dart` [ADD], `features/settings/sections/settings_appearance_section.dart`, `features/settings/sections/live_appearance_preview.dart` [ADD], `harness/visual_evidence_runner.dart`, `harness/preview_ui_harness.dart` [ADD])
  - `frontend/flutter/apps/desktop/test/` (`desktop_shell_test.dart`, `desktop_settings_revamp_test.dart`, `desktop_layout_responsive_test.dart`, `desktop_appearance_parity_test.dart` [ADD], `widget_test.dart`)
  - Phase 3 docs: [`docs/05_Design/01_PC_Desktop_Shell_and_Tray.md`](../../05_Design/01_PC_Desktop_Shell_and_Tray.md), [`docs/02_Planning/00_Master/DELIVERY_INDEX.md`](../../02_Planning/00_Master/DELIVERY_INDEX.md), [`docs/01_Tracking/task.md`](../../01_Tracking/task.md), `CHANGELOG.md`, `docs/03_Walkthroughs/walkthrough-flutter-ui-foundation-pass-1.md`, archived tracker.
- **Branch:** `feature/flutter-ui-foundation-pass-1`
- **Active Branch Tracker:** [`task-feature-flutter-ui-foundation-pass-1.md`](../../01_Tracking/active/task-feature-flutter-ui-foundation-pass-1.md)

> Notice: Update this plan in place during planning. After Phase 1 approval, track execution in `docs/01_Tracking/active/task-feature-flutter-ui-foundation-pass-1.md` and reopen this plan only when revising scope or architecture.

---

## 1. Request Understanding & Goals

- **Primary Objective:** Upgrade the Flutter Desktop client's visual foundation, shell layout, icons, motion timing, and Appearance customization to match the Web reference ([`frontend/web/`](../../../frontend/web/)) while keeping [`companion_design`](../../../frontend/flutter/packages/companion_design/) cleanly platform-neutral for the future Android Flutter client (`D-SHARED-FLUTTER-06`/`08`), stripping developer/milestone visual clutter, and preserving all existing runtime/policy/voice seams.
- **Relevant Canonical Requirements:**
  - [`SYSTEM_BASELINE.md`](../../04_Architecture/SYSTEM_BASELINE.md) — Local-first defaults, runtime independence (`Quit UI != Stop Runtime`), multi-Profile isolation, Low-Impact/Gaming responsiveness.
  - [`MOBILE_SYSTEM_BASELINE.md`](../../04_Architecture/MOBILE_SYSTEM_BASELINE.md) (§3 `D-SHARED-FLUTTER-01..08`) — Shared platform-neutral design tokens/primitives in `companion_design` without Windows/Android OS imports.
  - [`ADR-0017`](../../04_Architecture/decisions/ADR-0017-flutter-production-windows-client.md) — Flutter Desktop as primary Windows production client.
  - [`01_PC_Desktop_Shell_and_Tray.md`](../../05_Design/01_PC_Desktop_Shell_and_Tray.md) (§2, §4) — Neumorphism + Liquid Glass + Minimalism aligned with `frontend/web/`, adaptable window layout opening maximized (`maximizeOnStart: true`) to the active display (`1600×900`, `1920×1080`, `1440p+`) with `1280×800` as the safe un-maximized ("Restore Down") fallback and `1024×640` minimum floor, keyboard navigation & shortcuts, and system theme synchronization.
  - [`04_Emotion_and_Visual_Presence.md`](../../05_Design/04_Emotion_and_Visual_Presence.md) (§2) — Visual presence/effects automatically yield when Low-Impact / Gaming Mode is active.
  - [`DELIVERY_WORKFLOW.md`](../../06_Guides/DELIVERY_WORKFLOW.md) — Level B planning, TDD, verification, and closure gates.
- **Concrete Deliverables (Pass 1 of 3):**
  1. **Expanded `companion_design` Token, Atmosphere & Primitive Kit:**
     - Add `lucide_icons_flutter: ^4.0.5` for 1:1 uniform geometric iconography matching Web's `lucide-react`.
     - Add full Web-parity appearance models (`ThemePreference`, `EffectIntensity`, `InterfaceDensity`, `AnimationPreference`, `CompanionGlassSettings`, `CompanionBackgroundSettings` w/ 4 Light + 4 Dark mesh presets, custom image, gradient, solid swatches, brightness/saturation/blur/overlay scrim, `customAccentColor`, `CompanionMotion` timings, and `6px` pill scrollbar theme).
     - Add `CompanionBackgroundLayer` (multi-stop radial mesh / gradient / image / solid + scrim) and upgrade `SoftGlassPanel`, `NeumorphicSurface`, `NeumorphicButton`, and `NeumorphicSegmentedControl` with smooth `150–200ms` transitions, `FocusableActionDetector` focus rings, OS `disableAnimations`/`highContrast` adaptation, and Low-Impact visual yield.
     - Add shared primitives: `CompanionButton` (fixing Web Light-Mode `+ New Chat` white-icon contrast bug), `CompanionCard`, `CompanionBadge`, `CompanionToggle`, `CompanionSlider`, `CompanionSearchField`, `CompanionTextField`, `CompanionEmptyState`, and `CompanionSectionHeader`.
  2. **Unified `56px` Glass Top Header Bar & Smooth Animated Sidebar:**
     - Add `DesktopTopHeader` (`56px` frosted `glass-bar`) with animated left brand + collapse toggle, quick Model & Performance Mode pills, live Runtime status pill, 1-click Sun/Moon toggle, Kill Switch, Mic Active/Muted privacy pill, Alerts bell, and Profile chip.
     - Upgrade `DesktopNavigationRail` (`240px ↔ 72px` `300ms` smooth animation), `.nav-menu-item` inset-hover/embossed-active states, remove legacy `M3` badge from `Studio`, and wire footer runtime status to live `DesktopSettingsController.runtimeProcessState` / `DesktopChatController.isConnected`.
  3. **Full 8-Section Web-Parity `SettingsAppearanceSection` + `LiveAppearancePreview` + Persistence:**
     - Persist all appearance preferences in `%LOCALAPPDATA%\AI Companion\client_settings.json` via `DesktopClientSettings` and apply reactively via `DesktopSettingsController` and `AiCompanionDesktopApp`.
     - Reuse existing Win32 `WindowsShellAdapter.pickFiles` for custom wallpaper image selection (zero new native plugins).
  4. **Lightweight `--preview-ui` Debug Mock Mode:**
     - Allow launching `flutter run -d windows --dart-entrypoint` / `--preview-ui` (debug-only) with safe in-memory mock data so Chris can visually inspect and QA all UI changes live on Windows without Python, local LLMs, STT, or TTS running.
- **Explicit Out-of-Scope (Reserved for Pass 2, Pass 3, or Later Milestones):**
  - **Pass 2 (separate follow-on plan):** New `Home` dashboard screen (`Memory & Knowledge` card now, swappable `Wellness` slot later), sticky `Ask <Character> [/]` bottom pill, `ChatScreen` layout/bubble/markdown overhaul, and `StudioScreen` atmospheric/3D-stage visual polish.
  - **Pass 3 (separate follow-on plan):** `ScheduleScreen`, `MemoryScreen`, and remaining `Settings` sections consumer copy/jargon cleanup and `AVAILABLE` badge-spam removal.
  - **Backend / Contracts / Paused Tracks:** Zero Python `backend/` edits, zero SQLite/Alembic migrations, zero OpenAPI/`companion_api` changes, zero M5 Batch B/C or Stage 2 Rust Core changes, and zero Android SDK/emulator setup.

---

## 2. Architecture & Technical Approach

- **Current Findings & Technical Baseline:**

  | Observation / Evidence | Verified Interpretation |
  | --- | --- |
  | `frontend/flutter/` baseline on `develop` (`a5bf4a9`): `dart analyze .` clean; `companion_core` `24/24`, `companion_api` `117/117`, `companion_design` `18/18` passed; `flutter build windows --debug` succeeded (`97.5s`). | Clean Flutter 3.47.1 / VS 2022 C++ desktop build toolchain ready; two pre-existing `apps/desktop/test` failures (`windows_runtime_supervision_acceptance_test.dart` without `backend/.venv`, and `desktop_m2_models_storage_autostart_test.dart:938`) are unrelated to Pass 1 UI scope. |
  | Side-by-side screenshots (`web_light_assistant_1280x800.png` vs `02_light_oceansky_chat_expanded_1280x800.png`) & `frontend/web/src/index.css` + `GlobalBackground.tsx`: Web floats `glass-panel` over multi-stop radial mesh wallpapers. | Flutter Desktop currently draws flat `#F1F5F9` / `#0B0F17` behind `BackdropFilter`, making frosted glass look nearly opaque and flat. |
  | `frontend/web/src/components/workspace/settings/AppearanceSection.tsx` & `LiveAppearancePreview.tsx` implement 8 full appearance sections; Flutter `settings_appearance_section.dart` only has `Color Mode`, 4 static `AccentPreset` chips, and a *"Planned Follow-Up"* card. | Full appearance state & `LiveAppearancePreview` belong in `companion_design` models + `DesktopClientSettings` + `SettingsAppearanceSection`. |
  | `frontend/flutter/packages/companion_design/` has only 4 widgets (`SoftGlassPanel`, `NeumorphicSurface`, `NeumorphicButton`, `NeumorphicSegmentedControl`), zero focus rings, and instant state swaps (`0ms`). | Adding Web-aligned animations (`120–300ms`), `FocusableActionDetector`, and 9 missing shared primitives benefits Desktop immediately and carries over to future Android Flutter. |
  | `desktop_shell_test.dart` asserts legacy `'M3'` badge and `'Runtime: Standalone (Unconnected)'`; `widget_test.dart` asserts `'Runtime: Standalone (Unconnected)'`; existing keys `shell_top_utility_strip`, `shell_mic_privacy_indicator`, `shell_mic_muted_indicator`, `rail_power_menu_button` are relied upon by M3/M4/M5 tests. | Keep all functional widget keys intact during Top Header migration; update only stale legacy string assertions (`'M3'`, hardcoded offline text) in tests. |

- **Architectural Approach:**
  1. **Pure Platform-Neutral `companion_design` Package:**
     - Store all appearance configuration in immutable value classes (`AppearanceConfig`, `CompanionGlassSettings`, `CompanionBackgroundSettings`, `CompanionMotion`, `EffectIntensity`, `InterfaceDensity`, `AnimationPreference`) with JSON `toJson`/`fromJson` serialization and `copyWith`/`==`/`hashCode` so both Windows (`DesktopClientSettings`) and future Android (`SharedPreferences`/secure store) can reuse them without `dart:io` inside `companion_design`.
     - Implement `CompanionBackgroundLayer` using a `CustomPainter` for the 8 multi-stop radial mesh gradients (`Aurora Mist`, `Pearl Bloom`, `Cloud Glass`, `Lavender Flow`, `Midnight Aurora`, `Graphite Waves`, `Deep Violet`, `Blue Ember`), Flutter `LinearGradient`/`RadialGradient` for custom gradients, `Image.file` / `ImageProvider` abstraction for custom wallpapers (injectable loader so `companion_design` stays `dart:io`-free or uses `MemoryImage`/`FileImage` passed from `apps/desktop`), plus `ColorFiltered` (brightness/saturation), `ImageFiltered` (pre-blur), and the scrim overlay.
     - Derive effective `AnimationPreference` and `EffectIntensity` centrally in `DesktopShell` / `CompanionThemeScope`:
       - Respect `MediaQuery.disableAnimationsOf(context)` (downgrade `fluid` → `reduced`/`none`) and `MediaQuery.highContrastOf(context)` (boost borders/contrast, reduce blur).
       - Respect active Low-Impact / Gaming Mode (`ResourcePolicyStatusOut.effectiveMode == 'low_impact'`): yield heavy `BackdropFilter` blur and ambient animations automatically per `04_Emotion_and_Visual_Presence.md` §2 while preserving readable contrast.
  2. **Unified `56px` Top Header Bar + Animated Rail (`DesktopShell`):**
     - `DesktopShell` mounts `CompanionBackgroundLayer` as the bottom `Stack` layer behind `Column(children: [DesktopTopHeader, Expanded(Row(children: [DesktopNavigationRail, Expanded(workspaceStack)]))])`.
     - Preserve the `Key('shell_top_utility_strip')` semantic container inside `DesktopTopHeader` (and keep `shell_mic_privacy_indicator`, `shell_mic_muted_indicator`, `rail_power_menu_button`, and notification backlog triggers) so M4/M5 policy, voice, and notification flows work seamlessly with cleaner layout.
     - Animate rail width (`240px ↔ 72px`) and header left-brand segment (`240px ↔ 72px`) in lockstep over `CompanionMotion.panelDuration` (`300ms` fluid, `100ms` reduced, `0ms` none).
     - Adaptable multi-resolution responsiveness: preserve `maximizeOnStart: true` in `main.dart` so the window adapts naturally to `1600×900`, `1920×1080`, and larger displays (keeping `1280×800` strictly as the un-maximized Restore-Down fallback and `1024×640` as the minimum resize floor). Apply Web's centered wide-screen max-content width (`maxWidth: 1280` matching `max-w-7xl` on scrollable workspaces so cards/settings don't stretch awkwardly on `1600×900` / `1920×1080`+ screens), and gracefully hide secondary header labels/pills on narrower widths (`<= 1280` / `1024×640`) with zero overflow.
  3. **Live `--preview-ui` Debug Mode:**
     - Add a debug-only `if (kDebugMode && args.contains('--preview-ui'))` branch in `main.dart` mounting `DesktopShell` over rich in-memory fake controllers/state (`PreviewUiHarness`) without launching Python or touching `%LOCALAPPDATA%`, allowing immediate interactive UI/UX testing on this 8 GB PC.
- **Contract & Schema Impact:** **None.** Zero backend endpoints, zero SQLite/Alembic migrations, zero OpenAPI or `companion_api` changes. `client_settings.json` adds optional backward-compatible JSON keys under `appearance` (missing/corrupt values cleanly fall back to defaults).

---

## 3. Proposed File Changes & In-Place Logic

### `[MODIFY]` `frontend/flutter/packages/companion_design/pubspec.yaml`
- **Primary Responsibility:** Declare geometric icon dependency matching Web `lucide-react`.
- **Planned Change:** Add `lucide_icons_flutter: ^4.0.5` under `dependencies:`. *(Note: requires user plan approval per `AGENTS.md` dependency rule.)*
- **Invariants to Preserve:** Keep `resolution: workspace` and SDK constraint `>=3.6.0 <4.0.0`.

### `[ADD]` `frontend/flutter/packages/companion_design/lib/tokens/appearance_tokens.dart` & `motion_tokens.dart`
- **Primary Responsibility:** Define Web-parity appearance models, built-in mesh wallpaper definitions, solid swatches, effect intensity presets, interface density scales, and motion durations/curves.
- **Planned Change:** Add `ThemePreference`, `EffectIntensity`, `InterfaceDensity`, `AnimationPreference`, `GlassPreset`, `CompanionGlassSettings`, `BackgroundType`, `BackgroundFit`, `BackgroundPosition`, `GradientDirection`, `BuiltinBackgroundPreset` (all 8 presets matching `frontend/web/src/context/backgroundPresets.ts` colors & stops), `CompanionBackgroundSettings`, `AppearanceConfig`, and `CompanionMotion`.
- **Invariants to Preserve:** Pure Dart + `package:flutter/material.dart` only; no `dart:io` or OS-specific imports (`D-SHARED-FLUTTER-05`).

### `[MODIFY]` `frontend/flutter/packages/companion_design/lib/tokens/color_tokens.dart` & `layout_tokens.dart` & `typography.dart`
- **Primary Responsibility:** Extend color, glow, shadow intensity, density, and typography scale tokens.
- **Planned Change:** Add `glowAccent` / `glowAccentSm` helpers, intensity-scaled `CompanionShadows.resolveRaised(...)` / `resolveGlass(...)`, custom accent color support (`resolveAccentPalette`), and density-aware spacing/padding helpers.
- **Invariants to Preserve:** Existing `CompanionColors`, `AccentPreset`, `CompanionSpacing`, `CompanionRadius`, `CompanionShadows`, `CompanionInnerShadows`, and `CompanionTypography` constants remain backward-compatible.

### `[MODIFY]` `frontend/flutter/packages/companion_design/lib/theme/companion_theme.dart` & `companion_theme_extension.dart`
- **Primary Responsibility:** Build `ThemeData` with dynamic `AppearanceConfig`, custom `ScrollbarThemeData` (`6px` pill thumbs matching `index.css`), and focus-visible styling.
- **Planned Change:** Extend `CompanionThemeExtension` with `effectIntensity`, `interfaceDensity`, `animationPreference`, `glassOpacity`, `glassTintStrength`, `glassSaturation`, `accentGlowShadow`, `motionDuration`, and `customAccentColor`; update `copyWith` & `lerp`. Add optional `AppearanceConfig? config` parameter to `CompanionTheme.light(...)` and `CompanionTheme.dark(...)`.
- **Invariants to Preserve:** Default zero-arg `CompanionTheme.light()` / `.dark()` calls continue working identically for existing tests.

### `[ADD / MODIFY]` `frontend/flutter/packages/companion_design/lib/widgets/` & `companion_design.dart`
- **Primary Responsibility:** Atmospheric canvas, upgraded animated surfaces, and full reusable primitive kit.
- **Planned Change:**
  - `[ADD] companion_background_layer.dart` — Renders built-in radial mesh presets, custom image (`ImageProvider`), custom gradient, or solid color with brightness/saturation `ColorFilter`, pre-blur `ImageFilter`, and contrast scrim overlay.
  - `[MODIFY] soft_glass_panel.dart`, `neumorphic_surface.dart`, `neumorphic_button.dart`, `neumorphic_segmented_control.dart` — Honor `CompanionThemeExtension` dynamic glass opacity/blur/saturation & `EffectIntensity`, add smooth `150–200ms` transitions (disabled when `animationPreference == AnimationPreference.none`), and add `FocusableActionDetector` focus rings.
  - `[ADD] companion_button.dart`, `companion_card.dart`, `companion_badge.dart`, `companion_toggle.dart`, `companion_slider.dart`, `companion_search_field.dart`, `companion_text_field.dart`, `companion_empty_state.dart`, `companion_section_header.dart`.
  - `[MODIFY] companion_design.dart` — Export all new tokens and widgets.
- **Invariants to Preserve:** Existing widget constructors and default behavior remain backward-compatible.

### `[MODIFY]` `frontend/flutter/apps/desktop/lib/platform/desktop_client_settings.dart` & `controllers/desktop_settings_controller.dart` & `main.dart`
- **Primary Responsibility:** Persist & hydrate full `AppearanceConfig`, wire Lucide/custom theme into `AiCompanionDesktopApp`, and expose debug `--preview-ui` entrypoint.
- **Planned Change:**
  - Add `readAppearanceConfig()` / `writeAppearanceConfig(AppearanceConfig)` to `DesktopClientSettings` (`client_settings.json` key `'appearance'`).
  - Add `AppearanceConfig` state + mutators (`setThemePreference`, `setAccentPreset`, `setCustomAccentColor`, `setEffectIntensity`, `setInterfaceDensity`, `setAnimationPreference`, `updateGlassSettings`, `setGlassPreset`, `resetGlassSettings`, `updateBackgroundSettings`, `setThemePreset`, `resetBackgroundSettings`, `setLowImpactVisualYield`) to `DesktopSettingsController` with async debounced persistence and safe error handling.
  - Wire `DesktopSettingsController` appearance hydration + `MaterialApp` theme/darkTheme/themeMode updates in `main.dart`, plus `if (kDebugMode && args.contains('--preview-ui'))` launcher.
- **Invariants to Preserve:** Existing `hostUrl`, `selectedModel`, `chatZoomLevel`, `voiceSettings`, and `windowBounds` keys in `client_settings.json` are untouched; `DesktopSettingsController()` zero-arg constructor continues to work synchronously in tests.

### `[ADD / MODIFY]` `frontend/flutter/apps/desktop/lib/shell/desktop_top_header.dart` [ADD], `desktop_shell.dart`, `desktop_navigation_rail.dart`
- **Primary Responsibility:** Implement Web-parity `56px` frosted glass Top Header Bar, atmospheric `CompanionBackgroundLayer`, animated collapsible Sidebar, and live runtime status footer.
- **Planned Change:**
  - Mount `CompanionBackgroundLayer` at the base of `DesktopShell` and route `ResourceGovernor` Low-Impact status into visual yield (`setLowImpactVisualYield`).
  - Replace the floating `shell_top_utility_strip` with `DesktopTopHeader` (preserving `Key('shell_top_utility_strip')`, `shell_mic_privacy_indicator`, `shell_mic_muted_indicator`, Kill Switch, Alerts bell, Model/Performance pills, live Runtime pill, 1-click Sun/Moon theme toggle, and Profile avatar chip; synced `240px ↔ 72px` brand block).
  - Animate `DesktopNavigationRail` width (`300ms`), upgrade nav tiles to `.nav-menu-item` states + Lucide icons + focus rings, remove the `'M3'` badge from `Studio`, and replace hardcoded `'Runtime: Standalone (Unconnected)'` in the footer with live runtime/connection truth.
- **Invariants to Preserve:** Window close-to-tray, `HardwareKeyboard` shortcuts (`Ctrl+H`, `Ctrl+N`, `Ctrl+Shift+M`, `F8`, `Esc`, etc.), `rail_power_menu_button`, `NotificationBacklogDrawer`, and Studio unsaved-draft guard remain unchanged.

### `[ADD / MODIFY]` `frontend/flutter/apps/desktop/lib/features/settings/sections/settings_appearance_section.dart` & `live_appearance_preview.dart` [ADD]
- **Primary Responsibility:** Deliver full 8-section Web-parity Appearance & Visual Styling controls and real-time preview.
- **Planned Change:**
  - Create `LiveAppearancePreview` card mirroring `LiveAppearancePreview.tsx` (environmental canvas frame, floating glass preview card, interactive Raised Surface press demo, Recessed Sensor readout, live `Opacity`/`Blur`/`Overlay` pills).
  - Rebuild `SettingsAppearanceSection` with `Theme Mode` (3 cards), `Application Background` (4 tabs: Built-in Presets w/ Light & Dark sub-tabs, Custom Image via `WindowsShellAdapter.pickFiles` + sample presets + Fit/Position, Gradient, Solid Color + 4 visual adjustment sliders), `Glass Appearance` (3 presets + 4 precision `CompanionSlider`s), `Accent Color Palette` (4 cards + Custom Hex toggle & input), `Tactile Effect Intensity`, `Animations & Motion Dynamics`, and `Interface Density`.
  - Remove the obsolete *"Extended Web Appearance Parity (Planned Follow-Up)"* notice card.
- **Invariants to Preserve:** No unapproved backend calls; gracefully handle `WindowsShellAdapter` returning empty/cancelled selection in custom wallpaper picker.

### `[ADD / MODIFY]` `frontend/flutter/apps/desktop/lib/harness/visual_evidence_runner.dart` & `preview_ui_harness.dart` [ADD]
- **Primary Responsibility:** Enable live backend-free Windows visual inspection (`--preview-ui`) and expand visual evidence capture to cover updated Light/Dark themes and Appearance controls.
- **Planned Change:** Add `PreviewUiHarness` providing realistic offline fake data (sample conversations, active persona, mock schedule/memory items, mock resource telemetry) strictly under `kDebugMode` when `--preview-ui` is passed; update `kVisualReviewSpecs` as needed.
- **Invariants to Preserve:** Strictly gated behind `kDebugMode`; zero impact on release binary behavior or normal startup.

---

## 4. Step-by-Step Implementation Sequence (TDD)

1. **Phase 2 Implementation Steps:**
   - **Slice 1A (`companion_design` Tokens, Motion & Atmosphere):**
     - Write unit tests (RED) for `AppearanceConfig` serialization, built-in 8 presets, `EffectIntensity` shadow/blur scaling, `CompanionThemeExtension.lerp`, and `CompanionBackgroundLayer` rendering across all 4 background types (`builtin`, `custom`, `gradient`, `solid`).
     - Implement `appearance_tokens.dart`, `motion_tokens.dart`, updated `color_tokens.dart`/`layout_tokens.dart`/`companion_theme*.dart`, and `CompanionBackgroundLayer` (GREEN -> REFACTOR).
   - **Slice 1B (`companion_design` Animated Surfaces & Primitives + `lucide_icons_flutter`):**
     - Add `lucide_icons_flutter: ^4.0.5` to `companion_design/pubspec.yaml` and run `flutter pub get`.
     - Write widget tests (RED) for animated `SoftGlassPanel`, `NeumorphicSurface`, `NeumorphicButton` / `NeumorphicSegmentedControl` focus rings, and new primitives (`CompanionButton` Light/Dark primary contrast, `CompanionCard`, `CompanionBadge`, `CompanionToggle`, `CompanionSlider`, `CompanionSearchField`, `CompanionTextField`, `CompanionEmptyState`, `CompanionSectionHeader`).
     - Implement primitives and animations (GREEN -> REFACTOR).
   - **Slice 1C (`DesktopClientSettings` & `DesktopSettingsController` Appearance Persistence):**
     - Write unit tests (RED) for `client_settings.json` appearance round-trip, corrupt/partial fallback, key preservation (`hostUrl`, `chatZoomLevel`), and `DesktopSettingsController` + Low-Impact visual yield state transitions.
     - Implement persistence and controller mutators (GREEN -> REFACTOR).
   - **Slice 1D (`DesktopShell`, `DesktopTopHeader` & `DesktopNavigationRail`):**
     - Write/update widget tests (RED) for `DesktopTopHeader` (`56px` bar, Theme toggle, Model/Performance/Runtime pills, Kill Switch, Mic privacy pills, Alerts bell), `300ms` animated rail collapse, `.nav-menu-item` states, live runtime footer status, wide-screen `1280px` max-content centering (`1600×900` and `1920×1080`), and responsive `1280×800` / `1024×640` fit without overflow. Update stale legacy `'M3'` / `'Runtime: Standalone (Unconnected)'` assertions in `desktop_shell_test.dart` and `widget_test.dart`.
     - Implement `DesktopTopHeader`, update `DesktopShell` and `DesktopNavigationRail` (GREEN -> REFACTOR).
   - **Slice 1E (`SettingsAppearanceSection`, `LiveAppearancePreview`, `--preview-ui` & Visual Snapshots):**
     - Write widget tests (RED) for all 8 Appearance sections, `LiveAppearancePreview` live metric badges, custom wallpaper picker integration (mocked `DesktopShellAdapter`), and `--preview-ui` debug harness smoke test.
     - Implement `LiveAppearancePreview`, rebuilt `SettingsAppearanceSection`, and `PreviewUiHarness` (GREEN -> REFACTOR).
2. **Integration & Wiring:**
   - Wire `DesktopSettingsController` persistence and `main.dart` initialization (`AiCompanionDesktopApp`), verify `flutter build windows --debug`, and re-run `--capture-visual-evidence` to inspect Light/Dark screenshots visually before Phase 3.
3. **Phase 3 Documentation & Packaging:**
   - Update [`docs/05_Design/01_PC_Desktop_Shell_and_Tray.md`](../../05_Design/01_PC_Desktop_Shell_and_Tray.md) to reflect the delivered `56px` glass Top Header, animated sidebar, Lucide iconography, and full Web-parity Appearance system.
   - Update [`DELIVERY_INDEX.md`](../../02_Planning/00_Master/DELIVERY_INDEX.md), [`task.md`](../../01_Tracking/task.md), and append to [`CHANGELOG.md`](../../../CHANGELOG.md).
   - Author technical walkthrough under `docs/03_Walkthroughs/walkthrough-flutter-ui-foundation-pass-1.md`.
   - Archive active tracker to `docs/01_Tracking/archive/task-feature-flutter-ui-foundation-pass-1.md`, check links & `git diff --check`, commit, push, and open one Draft PR targeting `develop`.

---

## 5. Acceptance Criteria & Verification Strategy

### Automated Repository Checks
- [ ] Static analysis: `dart analyze .` (from `frontend/flutter/`, zero issues)
- [ ] Workspace layout: `dart pub workspace list`
- [ ] Shared package tests: `flutter test packages/companion_core/test`, `flutter test packages/companion_api/test`, `flutter test packages/companion_design/test`
- [ ] Desktop application suite: `flutter test --concurrency=1 apps/desktop/test` *(report Pass 1 suites & full count truthfully, explicitly noting the 2 pre-existing clean-PC baseline items if `backend/.venv` is absent and `desktop_m2_models_storage_autostart_test.dart:938` remains untouched)*
- [ ] Windows native build: `flutter build windows --debug` (from `frontend/flutter/apps/desktop/`)
- [ ] Hygiene: `git diff --check` and Markdown link check

### Manual & Host-Level Checks (Where Applicable — per Synapse `447f18e7`)
- [ ] Launch `--preview-ui` live on Windows (`flutter run -d windows -t lib/main.dart -- --preview-ui` or built `ai_companion_desktop.exe --preview-ui`) and capture `--capture-visual-evidence` PNGs.
- [ ] Verify Light & Dark modes across all 8 built-in mesh presets, Custom Image (via Win32 file picker), Gradient, and Solid backgrounds; verify glass blur/opacity/tint/saturation sliders visibly refract background depth.
- [ ] Verify Effect Intensity (`Reduced`/`Normal`/`Enhanced`), Interface Density (`Comfortable`/`Compact`), and Animations (`Fluid`/`Reduced`/`Instant`) apply immediately and survive app restart (`client_settings.json`).
- [ ] Verify sidebar + top header brand collapse/expand smoothly (`300ms`), centered wide-screen content (`1280px` max-content width) looks balanced on maximized `1600×900` and `1920×1080` displays, and narrower fallback/minimum sizes (`1280×800`, `1024×640`) render cleanly without overflow.
- [ ] Verify keyboard `Tab` / `Shift+Tab` focus rings on nav tiles, header controls, buttons, segmented controls, and Appearance cards.

---

## 6. Risks, Dependencies, Assumptions & Safeguards

- **Risks & Mitigations:**
  - *Vega 8 iGPU `BackdropFilter` cost:* Avoid nested/excessive blur layers; cap blur cleanly (`4–32px`), keep `BackdropFilter` only on structural glass chrome (`DesktopTopHeader`, `DesktopNavigationRail`, floating panels, preview card), and yield blur/animations automatically in Low-Impact mode.
  - *Top Header crowding at `1024×640`:* Use responsive visibility/compact spacing inside `DesktopTopHeader` and test `1024×640` explicitly in `desktop_layout_responsive_test.dart` and `--capture-visual-evidence`.
  - *Existing test key/label breakage:* Keep all functional test keys (`shell_top_utility_strip`, `shell_mic_privacy_indicator`, `shell_mic_muted_indicator`, `rail_power_menu_button`) intact; explicitly update only obsolete `'M3'` / hardcoded `'Runtime: Standalone (Unconnected)'` assertions.
- **Dependencies & Assumptions:**
  - Adds `lucide_icons_flutter: ^4.0.5` to `packages/companion_design/pubspec.yaml` (pure icon font, zero native OS plugins).
  - Reuses existing `WindowsShellAdapter.pickFiles` for custom wallpaper selection; zero new C++ channels or plugins required.
- **Required Permissions:** Task-bounded Git permissions on `feature/flutter-ui-foundation-pass-1` (branch, commits, push, and Phase 3 Draft PR against `develop`), plus approval for adding `lucide_icons_flutter: ^4.0.5`.
- **Genuine Stop Conditions:** Do not implement Phase 2 code until Human Plan Approval is granted; stop if any architectural divergence, unapproved backend/API change, or unresolvable test regression arises.
