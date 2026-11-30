# Implementation Plan: Flutter UI Foundation, Shell Overhaul & Full Appearance Parity (Pass 1 of 3)

Template Version: Docs_ProjectWorkflowStarterKit_v2.0

- **Status:** Implemented (Awaiting Phase 4 Independent Review)
- **Delivery Level:** Level B — Planned Autonomous
- **Scope Mode:** New Feature & UI Foundation — **Pass 1 of 3** (Design System `companion_design`, Atmospheric Wallpaper/Glass Engine, `lucide_icons_flutter`, Unified `56px` Glass Top Header Bar, Smooth Animated Glass Navigation Rail, Full 8-Section Web-Parity Appearance Settings + `LiveAppearancePreview`, Persistence in `client_settings.json`, Win32 Image Picker Filter, and `--preview-ui` Debug Mock Mode)
- **Target Files:**
  - `frontend/flutter/pubspec.lock` (`[MODIFY]` via `flutter pub get`)
  - `frontend/flutter/packages/companion_design/pubspec.yaml` (`[MODIFY]` — add `lucide_icons_flutter: ^4.0.5`)
  - `frontend/flutter/packages/companion_design/lib/` (`tokens/`, `theme/`, `widgets/` including `companion_mica_scope.dart` [ADD], `companion_design.dart`)
  - `frontend/flutter/packages/companion_design/test/` (including `companion_mica_scope_test.dart` [ADD])
  - `frontend/flutter/apps/desktop/windows/runner/windows_shell_channel.cpp` (`[MODIFY]` — add `filterPreset == "images"` branch on existing `ai_companion/windows_shell` channel)
  - `frontend/flutter/apps/desktop/lib/` (`platform/windows_shell_adapter.dart`, `platform/desktop_client_settings.dart`, `controllers/desktop_settings_controller.dart`, `main.dart`, `shell/desktop_shell.dart`, `shell/desktop_navigation_rail.dart`, `shell/desktop_top_header.dart` [ADD], `screens/settings_screen.dart`, `features/settings/settings_section.dart`, `features/settings/sections/settings_appearance_section.dart`, `features/settings/sections/live_appearance_preview.dart` [ADD], `harness/visual_evidence_runner.dart`, `harness/preview_ui_harness.dart` [ADD])
  - `frontend/flutter/apps/desktop/test/` (`desktop_shell_test.dart`, `desktop_settings_test.dart`, `desktop_settings_revamp_test.dart`, `desktop_shortcuts_test.dart`, `desktop_layout_responsive_test.dart`, `desktop_m2_models_storage_autostart_test.dart`, `desktop_m5_resource_governance_test.dart`, `desktop_appearance_parity_test.dart` [ADD], `widget_test.dart`)
  - Phase 3 docs: [`docs/05_Design/01_PC_Desktop_Shell_and_Tray.md`](../../05_Design/01_PC_Desktop_Shell_and_Tray.md), [`docs/02_Planning/00_Master/DELIVERY_INDEX.md`](../../02_Planning/00_Master/DELIVERY_INDEX.md), [`docs/01_Tracking/task.md`](../../01_Tracking/task.md), `CHANGELOG.md`, `docs/03_Walkthroughs/walkthrough-flutter-ui-foundation-pass-1.md`, archived tracker.
- **Branch:** `feature/flutter-ui-foundation-pass-1`
- **Archived Branch Tracker:** [`task-feature-flutter-ui-foundation-pass-1.md`](../../01_Tracking/archive/task-feature-flutter-ui-foundation-pass-1.md)

> Notice: Update this plan in place during planning. After Phase 1 approval, track execution in `docs/01_Tracking/active/task-feature-flutter-ui-foundation-pass-1.md` and reopen this plan only when revising scope or architecture.

---

## 1. Request Understanding & Goals

- **Primary Objective:** Upgrade the Flutter Desktop client's visual foundation, shell layout, icons, motion timing, and Appearance customization to match the Web reference ([`frontend/web/`](../../../frontend/web/)) while keeping [`companion_design`](../../../frontend/flutter/packages/companion_design/) cleanly platform-neutral for the future Android Flutter client (`D-SHARED-FLUTTER-06`/`08`), stripping developer/milestone visual clutter, and preserving all existing runtime/policy/voice seams.
- **Relevant Canonical Requirements:**
  - [`SYSTEM_BASELINE.md`](../../04_Architecture/SYSTEM_BASELINE.md) — Local-first defaults, runtime independence (`Quit UI != Stop Runtime`), multi-Profile isolation, Low-Impact/Gaming responsiveness.
  - [`MOBILE_SYSTEM_BASELINE.md`](../../04_Architecture/MOBILE_SYSTEM_BASELINE.md) (§3 `D-SHARED-FLUTTER-01..08`) — Shared platform-neutral design tokens/primitives in `companion_design` without `dart:io` or Windows/Android OS imports.
  - [`ADR-0017`](../../04_Architecture/decisions/ADR-0017-flutter-production-windows-client.md) — Flutter Desktop as primary Windows production client.
  - [`01_PC_Desktop_Shell_and_Tray.md`](../../05_Design/01_PC_Desktop_Shell_and_Tray.md) (§2, §4) — Neumorphism + Liquid Glass + Minimalism aligned with `frontend/web/`, adaptable window layout opening maximized (`maximizeOnStart: true`) to the active display (`1600×900`, `1920×1080`, `1440p+`) with `1280×800` as the safe un-maximized ("Restore Down") fallback and `1024×640` minimum floor, keyboard navigation & shortcuts, and system theme synchronization.
  - [`04_Emotion_and_Visual_Presence.md`](../../05_Design/04_Emotion_and_Visual_Presence.md) (§2) — Visual presence/effects automatically yield when Low-Impact / Gaming Mode is active.
  - [`DELIVERY_WORKFLOW.md`](../../06_Guides/DELIVERY_WORKFLOW.md) — Level B planning, TDD, verification, and closure gates.
- **Concrete Deliverables (Pass 1 of 3):**
  1. **Expanded `companion_design` Token, Atmosphere & Primitive Kit:**
     - Add `lucide_icons_flutter: ^4.0.5` (re-exported from `companion_design.dart`) for 1:1 uniform geometric iconography matching Web's `lucide-react`.
     - Add full Web-parity appearance models (`AppearanceConfig`, `EffectIntensity`, `InterfaceDensity`, `AnimationPreference`, `CompanionGlassSettings`, `CompanionBackgroundSettings` w/ 4 Light + 4 Dark mesh presets, 3 pure-Dart procedural sample painters, custom image, gradient, solid swatches, brightness/saturation/blur/overlay scrim, `customAccentColor`, `CompanionMotion` timings, and `6px` pill scrollbar theme).
     - Add `CompanionBackgroundLayer` (pure `dart:io`-free widget accepting `ImageProvider?` for custom images) and upgrade `SoftGlassPanel`, `NeumorphicSurface`, `NeumorphicButton`, and `NeumorphicSegmentedControl` with smooth finite `150–200ms` transitions, `FocusableActionDetector` focus rings, OS `disableAnimations`/`highContrast` adaptation, and Low-Impact visual yield.
     - Add shared primitives: `CompanionButton` (fixing Web Light-Mode `+ New Chat` white-icon contrast bug), `CompanionCard`, `CompanionBadge`, `CompanionToggle`, `CompanionSlider`, `CompanionSearchField`, `CompanionTextField`, `CompanionEmptyState`, and `CompanionSectionHeader`.
  2. **Unified `56px` Glass Top Header Bar & Smooth Animated Sidebar:**
     - Add `DesktopTopHeader` (`56px` frosted `glass-bar`) preserving the `'AI Companion'` brand + `'Collapse Navigation'`/`'Expand Navigation'` tooltips, quick Model & Performance Mode pills, live Runtime status pill, 1-click Sun/Moon toggle, Kill Switch (`shell_kill_switch_button`), Mic Active/Muted privacy pills (`shell_mic_privacy_indicator`, `shell_mic_muted_indicator`), Alerts bell (`shell_notification_bell_button`), Quiet Hours pill, and read-only Profile chip.
     - Upgrade `DesktopNavigationRail` (`240px ↔ 72px` `300ms` smooth animation), `.nav-menu-item` inset-hover/embossed-active states, preserve `ProfileSelectorHeader` in the rail, remove legacy `M3` badge from `Studio`, and wire footer runtime status to live `DesktopSettingsController.runtimeProcessState` / `isRuntimeConnected`.
  3. **Full 8-Section Web-Parity `SettingsAppearanceSection` + `LiveAppearancePreview` + Persistence:**
     - Persist all appearance preferences in `%LOCALAPPDATA%\AI Companion\client_settings.json` via `DesktopClientSettings`, hydrated in `main()` before `runApp()` (with debug CLI args overriding persisted values) and guarded under `FLUTTER_TEST` so tests never read/write real disk state.
     - Add `DesktopShellAdapter.pickImageFiles(...)` (`filterPreset: 'images'`) + C++ `windows_shell_channel.cpp` `*.png;*.jpg;*.jpeg;*.webp;*.bmp` filter on the existing `ai_companion/windows_shell` channel, pass `shellAdapter` from `SettingsScreen`, and enforce strict path validation & `ResizeImage` bounds on custom wallpapers.
  4. **Lightweight `--preview-ui` Debug Mock Mode:**
     - Support `flutter run -d windows -a --preview-ui` (and compiled `ai_companion_desktop.exe --preview-ui`) strictly under `kDebugMode` using isolated in-memory controllers (`PreviewUiHarness`) so Chris can inspect UI/UX live on Windows without Python, local LLMs, STT, or TTS running.
- **Explicit Out-of-Scope (Reserved for Pass 2, Pass 3, or Later Milestones):**
  - **Pass 2 (separate follow-on plan):** New `Home` dashboard screen (`Memory & Knowledge` card now, swappable `Wellness` slot later), sticky `Ask <Character> [/]` bottom pill, `ChatScreen` layout/bubble/markdown overhaul, and `StudioScreen` atmospheric/3D-stage visual polish.
  - **Pass 3 (separate follow-on plan):** `ScheduleScreen`, `MemoryScreen`, and remaining `Settings` sections consumer copy/jargon cleanup and `AVAILABLE` badge-spam removal.
  - **Backend / Contracts / Paused Tracks:** Zero Python `backend/` edits, zero SQLite/Alembic migrations, zero OpenAPI/`companion_api` changes, zero M5 Batch B/C or Stage 2 Rust Core changes, and zero Android SDK/emulator setup.

---

## 2. Architecture & Technical Approach

- **Current Findings & Technical Baseline:**

  | Observation / Evidence | Verified Interpretation |
  | --- | --- |
  | `frontend/flutter/` baseline on `develop` (`a5bf4a9`): `dart analyze .` clean; `companion_core` `24/24`, `companion_api` `117/117`, `companion_design` `18/18` passed; `flutter build windows --debug` succeeded (`97.5s`). | Clean Flutter 3.47.1 / VS 2022 C++ build toolchain ready. Two pre-existing `apps/desktop/test` failures (`windows_runtime_supervision_acceptance_test.dart` without `backend/.venv`, and `desktop_m2_models_storage_autostart_test.dart:938`) are unrelated to Pass 1. |
  | `frontend/web/src/index.css` + `GlobalBackground.tsx` float `glass-panel` over multi-stop radial mesh wallpapers; Flutter Desktop renders flat `#F1F5F9` / `#0B0F17` behind `BackdropFilter`. | Without an atmospheric background canvas behind glass surfaces, frosted glass looks nearly opaque and flat. |
  | `windows_shell_adapter.dart` exposes only `pickFolder`, `pickModelFiles`, `pickExecutableFiles`, `openFolder`, `stageFilesToInbox` (no public `pickFiles`); `windows_shell_channel.cpp:613-630` handles only `"executables"` or falls back to `*.gguf`. | Custom image picking requires adding `pickImageFiles` to `DesktopShellAdapter` / `WindowsShellAdapter` (+ two test fakes), adding `else if (filter_preset == "images")` in C++, and wiring `shellAdapter` from `SettingsScreen` into `SettingsAppearanceSection`. |
  | Existing widget tests assert `Appearance & Theme`, `Color Mode`, `Accent Color Preset`, `'AI Companion'`, `'Collapse Navigation'`/`'Expand Navigation'`, `shell_top_utility_strip`, `shell_kill_switch_button`, `shell_notification_bell_button`, `shell_mic_privacy_indicator`, `shell_mic_muted_indicator`, `rail_power_menu_button`, and call `pumpAndSettle()` heavily (including `SettingsScreen`'s `IndexedStack`). | Must preserve tested headings/keys/tooltips, avoid duplicate `'Light'` labels, keep zero infinite repeating animations, and update only `desktop_settings_test.dart:62` (`ensureVisible` for `'Cobalt Indigo'`) + obsolete `'M3'` / `'Runtime: Standalone (Unconnected)'` assertions. |
  | `DesktopSettingsController()` is instantiated in tests without `dispose()`, and `widget_test.dart` mounts `AiCompanionDesktopApp()` without `clientSettings`. | Controller debounce timers must only start when `clientSettings != null` (and cancel in `dispose()`), and `AiCompanionDesktopApp` / `main()` must guard default `DesktopClientSettings` disk I/O under `FLUTTER_TEST`. |

- **Architectural Approach:**
  1. **Pure Platform-Neutral `companion_design` Package:**
     - Store all appearance configuration in immutable value classes (`AppearanceConfig` using Flutter's `ThemeMode` directly, `CompanionGlassSettings`, `CompanionBackgroundSettings`, `CompanionMotion`, `EffectIntensity`, `InterfaceDensity`, `AnimationPreference`) with JSON `toJson`/`fromJson` serialization and `copyWith`/`==`/`hashCode` so both Windows and future Android share them without `dart:io`.
     - Changing `EffectIntensity` (`reduced` / `normal` / `enhanced`) snaps `GlassPreset` to the matching tier (`ThemeContext.tsx:336-347`), while adjusting any individual glass slider (`transparency`, `blur`, `tintStrength`, `saturation`) switches `glassSettings.preset` to `GlassPreset.custom`.
     - Implement `CompanionBackgroundLayer` in `companion_design` using:
       - `CustomPainter` for the 8 built-in radial mesh presets (`Aurora Mist`, `Pearl Bloom`, `Cloud Glass`, `Lavender Flow`, `Midnight Aurora`, `Graphite Waves`, `Deep Violet`, `Blue Ember`) **and** the 3 curated sample wallpapers (`Architectural Frosted Glass`, `Fluid Cyan Waves`, `Cosmic Mist`, keyed by `customSampleId` — avoiding Web's SVG `data:image/svg+xml` URIs and requiring zero `flutter_svg` dependency).
       - `LinearGradient`/`RadialGradient` for custom gradients, solid `Color` fill for solid mode, and an optional `ImageProvider? customImageProvider` parameter (injected from `apps/desktop`, keeping `companion_design` strictly `dart:io`-free per `D-SHARED-FLUTTER-05`), followed by `ColorFiltered` (brightness/saturation), `ImageFiltered` (pre-blur), and the scrim overlay.
     - Implement `SoftGlassPanel` / `NeumorphicSurface` glass saturation (`100–150%`) via `ImageFilter.compose(outer: ColorFilter.matrix(...), inner: ImageFilter.blur(...))` inside `BackdropFilter` so only the backdrop is saturated/blurred (never tinting child text). Bypass `BackdropFilter` entirely whenever `effectiveBlur <= 0` or `lowImpactVisualYield == true`.
     - Derive effective `AnimationPreference` and `EffectIntensity` inside `MaterialApp.builder` / `DesktopShell.build()` (never above `MaterialApp` where `MediaQuery` would fail):
       - Respect `MediaQuery.disableAnimationsOf(context)` and `MediaQuery.highContrastOf(context)`.
       - Respect active Low-Impact / Gaming Mode (`ResourcePolicyStatusOut.lowImpactActive == true`, resetting `lowImpactVisualYield = false` if runtime disconnects): yield heavy `BackdropFilter` blur and animations automatically per `04_Emotion_and_Visual_Presence.md` §2.
     - **Zero Infinite Animations:** Strictly forbid `AnimationController.repeat()` in `DesktopTopHeader`, `DesktopNavigationRail`, `LiveAppearancePreview`, and static `CompanionBadge` indicators so `pumpAndSettle()` never hangs across widget tests (including inside `SettingsScreen`'s `IndexedStack`).
  2. **Unified `56px` Top Header Bar + Animated Rail + Responsive Centering:**
     - `DesktopShell` mounts `CompanionBackgroundLayer` as the bottom `Stack` layer behind `Column(children: [DesktopTopHeader, Expanded(Row(children: [DesktopNavigationRail, Expanded(workspaceStack)]))])`.
     - `DesktopTopHeader` (`56px` frosted `glass-bar`, carrying `Key('shell_top_utility_strip')`):
       - **Left (`240px ↔ 72px` synced `300ms` animation):** `'AI Companion'` brand + `'Collapse Navigation'` / `'Expand Navigation'` toggle button (preserving existing `desktop_shell_test.dart` expectations).
       - **Center-left:** Model pill (`chatController?.modelStatusLabel` or `'No Model'`, tapping opens `Settings -> AI Runtime & Models`) + Performance Mode pill (`Normal`/`Low-Impact`/`Auto` from `ResourcePolicyStatusOut`, tapping opens quick mode menu reusing `_handleTrayResourceModeSelected` or opens `Settings -> Performance & Gaming` when offline/null).
       - **Right:** Single live Runtime status pill, Quiet Hours badge (when enabled), `shell_kill_switch_button`, `shell_mic_privacy_indicator` / `shell_mic_muted_indicator`, `shell_notification_bell_button`, 1-click Sun/Moon theme toggle (toggles opposite of resolved `Theme.of(context).brightness` when on `ThemeMode.system` and persists), and compact Profile avatar chip (`ProfileSelectorHeader` stays in `DesktopNavigationRail` to preserve `desktop_profile_admin_test.dart`).
       - **Narrow-width (`1024×640 @ 1.3x` text scale) collapse budget:** At compact header widths (`< 1120px`), hide text labels inside Quiet Hours / Runtime / Performance pills or collapse Model + Performance into compact icon pills while keeping `shell_kill_switch_button`, `shell_mic_*`, `shell_notification_bell_button`, and theme toggle unconditionally visible and tappable with zero overflow.
     - `DesktopNavigationRail` adds optional `bool? isRuntimeConnected` / `RuntimeConnectionStatus?` (backward-compatible for standalone widget tests), removes `'M3'` from `Studio`, and renders truthful footer status (`Connected`, `Connecting...`, `Auth Required`, `Offline` when `null` or unconnected).
     - **Adaptable Multi-Resolution Layout:** Keep `maximizeOnStart: true` in `main.dart` so the app fills `1600×900`, `1920×1080`, and larger monitors naturally (keeping `1280×800` as un-maximized Restore-Down fallback and `1024×640` as minimum resize floor). Apply Web's `maxWidth: 1280` (`max-w-7xl`) centered constraint inside scrollable workspace panes (e.g., `SettingsScreen`), explicitly **excluding** full-bleed `StudioScreen` and shell overlays/drawers (`NotificationBacklogDrawer`, `ConversationHistoryDrawer`, `centerAlertModal`).
  3. **Custom Wallpaper Security & Memory Safety (`apps/desktop`):**
     - Validate any `customImagePath` (from picker or `client_settings.json`) before creating a `FileImage`: reject UNC/network paths (`\\...`, `//...`) and relative paths (preventing Windows SMB/NTLM credential leakage), allowlist `.png`, `.jpg`, `.jpeg`, `.webp`, `.bmp`, check file exists and size `<= 20 MiB`, wrap in `ResizeImage(FileImage(File(path)), width: 1920)` to cap RAM/VRAM on 8 GB / Vega 8, and fallback cleanly via `errorBuilder` to the active built-in mesh preset.
  4. **Safe Startup Hydration & Live `--preview-ui` Debug Mode:**
     - Hydrate `AppearanceConfig` in `main()` before `runApp()` (with `--theme-light`/`--theme-dark`/`--accent-*` debug CLI args overriding persisted values) to avoid startup theme flicker; keep `DesktopClientSettings` disk I/O disabled by default under `FLUTTER_TEST` unless injected.
     - Support `flutter run -d windows -a --preview-ui` (and compiled `ai_companion_desktop.exe --preview-ui`) under `kDebugMode`, wiring `PreviewUiHarness` with strictly in-memory `DesktopClientSettings`, `InMemoryCredentialStore`, and `enableSchedulePolling: false`.
- **Contract & Schema Impact:** **None.** Zero backend endpoints, zero SQLite/Alembic migrations, zero OpenAPI or `companion_api` changes. `client_settings.json` adds an optional backward-compatible `'appearance'` object alongside existing keys (`hostUrl`, `selectedModel`, `chatZoomLevel`, `selectedProfileId`, `selectedProfileSessionExpiry`, `profileExplicitlyLocked`, `voiceHardwarePrefs`, `voiceShortcuts`, `updatedAt`).

---

## 3. Proposed File Changes & In-Place Logic

### `[MODIFY]` `frontend/flutter/packages/companion_design/pubspec.yaml` & `frontend/flutter/pubspec.lock`
- **Primary Responsibility:** Declare geometric icon dependency matching Web `lucide-react`.
- **Planned Change:** Add `lucide_icons_flutter: ^4.0.5` under `dependencies:` and resolve workspace `pubspec.lock` via `flutter pub get`. *(Requires Human Plan Approval per `AGENTS.md` dependency rule.)*
- **Invariants to Preserve:** Keep `resolution: workspace` and SDK constraint `>=3.6.0 <4.0.0`.

### `[ADD]` `frontend/flutter/packages/companion_design/lib/tokens/appearance_tokens.dart` & `motion_tokens.dart`
- **Primary Responsibility:** Define Web-parity appearance models, built-in mesh & sample painter specs, solid swatches, effect intensity presets, interface density scales, and motion durations/curves.
- **Planned Change:** Add `EffectIntensity`, `InterfaceDensity`, `AnimationPreference`, `GlassPreset`, `CompanionGlassSettings`, `BackgroundType`, `BackgroundFit`, `BackgroundPosition`, `GradientDirection`, `BuiltinBackgroundPreset` (8 presets matching `backgroundPresets.ts`), `SampleBackgroundPreset` (3 procedural samples), `CompanionBackgroundSettings`, `AppearanceConfig` (using Flutter `ThemeMode`), and `CompanionMotion`.
- **Invariants to Preserve:** Pure Dart + `package:flutter/material.dart` only; zero `dart:io` or OS-specific imports (`D-SHARED-FLUTTER-05`).

### `[MODIFY]` `frontend/flutter/packages/companion_design/lib/tokens/color_tokens.dart`, `layout_tokens.dart` & `typography.dart`
- **Primary Responsibility:** Extend color, glow, shadow intensity, density, and typography scale tokens.
- **Planned Change:** Add `glowAccent` / `glowAccentSm` helpers, intensity-scaled `CompanionShadows.resolveRaised(...)` / `resolveGlass(...)`, custom accent color palette resolver, and density-aware spacing/padding helpers.
- **Invariants to Preserve:** Existing `CompanionColors`, `AccentPreset`, `CompanionSpacing`, `CompanionRadius`, `CompanionShadows`, `CompanionInnerShadows`, and `CompanionTypography` constants remain backward-compatible.

### `[MODIFY]` `frontend/flutter/packages/companion_design/lib/theme/companion_theme.dart` & `companion_theme_extension.dart`
- **Primary Responsibility:** Build `ThemeData` with dynamic `AppearanceConfig`, custom `ScrollbarThemeData` (`6px` pill thumbs matching `index.css`), and focus-visible styling.
- **Planned Change:** Extend `CompanionThemeExtension` with `effectIntensity`, `interfaceDensity`, `animationPreference`, `glassOpacity`, `glassTintStrength`, `glassSaturation`, `accentGlowShadow`, `motionDuration`, and `customAccentColor`; update `copyWith` & `lerp`. Add optional `AppearanceConfig? config` parameter to `CompanionTheme.light(...)` and `CompanionTheme.dark(...)`.
- **Invariants to Preserve:** Default zero-arg `CompanionTheme.light()` / `.dark()` calls continue working identically for existing tests.

### `[ADD / MODIFY]` `frontend/flutter/packages/companion_design/lib/widgets/` & `companion_design.dart`
- **Primary Responsibility:** Atmospheric canvas, upgraded animated surfaces, and full reusable primitive kit.
- **Planned Change:**
  - `[ADD] companion_background_layer.dart` — Renders built-in radial mesh presets, 3 procedural sample wallpapers (`CustomPainter`), custom image (`ImageProvider?`), custom gradient, or solid color with brightness/saturation `ColorFilter`, pre-blur `ImageFilter`, and scrim overlay. Strictly `dart:io`-free.
  - `[MODIFY] soft_glass_panel.dart`, `neumorphic_surface.dart`, `neumorphic_button.dart`, `neumorphic_segmented_control.dart` — Honor `CompanionThemeExtension` dynamic glass opacity/blur/saturation (`ImageFilter.compose`, bypassed when blur <= 0) & `EffectIntensity`, add finite `150–200ms` transitions (disabled when `animationPreference == AnimationPreference.none`), and add `FocusableActionDetector` focus rings.
  - `[ADD] companion_button.dart` (ensures crisp `onPrimary` contrast on Light/Dark primary buttons), `companion_card.dart`, `companion_badge.dart` (static dot / finite animations only), `companion_toggle.dart`, `companion_slider.dart`, `companion_search_field.dart`, `companion_text_field.dart`, `companion_empty_state.dart`, `companion_section_header.dart`.
  - `[MODIFY] companion_design.dart` — Export all new tokens, widgets, and re-export `lucide_icons_flutter/lucide_icons.dart` (preventing `depend_on_referenced_packages` lint in `apps/desktop`).
- **Invariants to Preserve:** Existing widget constructors and default behavior remain backward-compatible.

### `[MODIFY]` `frontend/flutter/apps/desktop/windows/runner/windows_shell_channel.cpp` & `lib/platform/windows_shell_adapter.dart`
- **Primary Responsibility:** Add image file filter preset for custom wallpaper selection on the existing `ai_companion/windows_shell` COM channel.
- **Planned Change:**
  - In `windows_shell_channel.cpp`, add `else if (filter_preset == "images")` with `COMDLG_FILTERSPEC` for `Image Files (*.png;*.jpg;*.jpeg;*.webp;*.bmp)`.
  - In `windows_shell_adapter.dart`, add `Future<List<String>> pickImageFiles({String? title, bool allowMultiple = false, String? initialDirectory})` to `DesktopShellAdapter` and implement it via `_pickFilesWithPreset(..., filterPreset: 'images')` in `WindowsShellAdapter`.
- **Invariants to Preserve:** Keep `pickFolder`, `pickModelFiles`, `pickExecutableFiles`, `openFolder`, and `stageFilesToInbox` signatures and behavior intact; zero new MethodChannels or plugins.

### `[MODIFY]` `frontend/flutter/apps/desktop/lib/platform/desktop_client_settings.dart`, `controllers/desktop_settings_controller.dart` & `main.dart`
- **Primary Responsibility:** Persist & hydrate `AppearanceConfig` safely, wire Lucide tree-shaking & dynamic theme into `AiCompanionDesktopApp`, and expose debug `--preview-ui`.
- **Planned Change:**
  - Add `readAppearanceConfig()` / `writeAppearanceConfig(AppearanceConfig)` to `DesktopClientSettings` (`client_settings.json` key `'appearance'`).
  - Add `AppearanceConfig` state + mutators + `setLowImpactVisualYield(bool)` to `DesktopSettingsController`. Only trigger debounced persistence when a `DesktopClientSettings` sink is explicitly attached (zero timers when `clientSettings == null`; always cancel debounce timer in `dispose()`).
  - Hydrate `AppearanceConfig` in `main()` before `runApp()` (CLI args `--theme-*`/`--accent-*` override persisted values; skip default disk reads under `FLUTTER_TEST`); call `LucideIcons.forceCompileTimeTreeShaking()` if provided by `4.0.5`; add `if (kDebugMode && args.contains('--preview-ui'))` launcher.
- **Invariants to Preserve:** Existing keys (`hostUrl`, `selectedModel`, `chatZoomLevel`, `selectedProfileId`, `selectedProfileSessionExpiry`, `profileExplicitlyLocked`, `voiceHardwarePrefs`, `voiceShortcuts`, `updatedAt`) remain untouched; `DesktopSettingsController()` zero-arg constructor works synchronously without timers.

### `[ADD / MODIFY]` `frontend/flutter/apps/desktop/lib/shell/desktop_top_header.dart` [ADD], `desktop_shell.dart`, `desktop_navigation_rail.dart`
- **Primary Responsibility:** Implement Web-parity `56px` frosted glass Top Header Bar, atmospheric `CompanionBackgroundLayer`, animated collapsible Sidebar, and live runtime footer.
- **Planned Change:**
  - Mount `CompanionBackgroundLayer` (with validated/resized `ImageProvider` for local custom images) behind `DesktopShell`; compute OS accessibility + `status.lowImpactActive` visual yield inside `MaterialApp.builder` / `DesktopShell.build()`.
  - Add `DesktopTopHeader` (`56px` `glass-bar`) preserving `Key('shell_top_utility_strip')`, `'AI Companion'` brand, `'Collapse Navigation'`/`'Expand Navigation'` tooltips, `shell_kill_switch_button`, `shell_mic_privacy_indicator`, `shell_mic_muted_indicator`, `shell_notification_bell_button`, Model pill, Performance Mode pill, live Runtime pill, Quiet Hours badge, 1-click Sun/Moon toggle, and Profile avatar chip, with responsive collapse at `1024×640 @ 1.3x` text scale.
  - Animate `DesktopNavigationRail` width (`300ms`), upgrade nav tiles to `.nav-menu-item` states + Lucide icons + focus rings, keep `ProfileSelectorHeader` in rail, remove `'M3'` from `Studio`, add optional `bool? isRuntimeConnected` param, and show truthful live runtime status in footer.
- **Invariants to Preserve:** Window close-to-tray, `HardwareKeyboard` shortcuts (`Ctrl+H`, `Ctrl+N`, `Ctrl+Shift+M`, `F8`, `Esc`, etc.), `rail_power_menu_button`, `NotificationBacklogDrawer`, `StudioScreen` full-bleed layout, and Studio unsaved-draft guard remain unchanged.

### `[ADD / MODIFY]` `frontend/flutter/apps/desktop/lib/screens/settings_screen.dart`, `features/settings/settings_section.dart`, `features/settings/sections/settings_appearance_section.dart` & `live_appearance_preview.dart` [ADD]
- **Primary Responsibility:** Deliver full 8-section Web-parity Appearance & Visual Styling controls, live preview, search keywords, and wide-screen centering.
- **Planned Change:**
  - In `settings_screen.dart`, pass `shellAdapter: widget.shellAdapter` to `SettingsAppearanceSection` and constrain scrollable settings content to `maxWidth: 1280` centered on wide displays (`1600×900`, `1920×1080`+).
  - In `settings_section.dart`, add `wallpaper`, `background`, `glass`, `blur`, `opacity`, `density`, `animation`, `motion`, `intensity` to `SettingsSectionId.appearance` keywords.
  - Create `LiveAppearancePreview` card (static styled indicator dot — zero `animate-pulse` repeaters) and rebuild `SettingsAppearanceSection` preserving `'Appearance & Theme'`, `'Color Mode'`, and `'Accent Color Preset'` headings while adding Web's full 8 sections (using `'Light Presets'` / `'Dark Presets'` sub-tabs to avoid duplicate `'Light'` matches) and removing the obsolete *"Planned Follow-Up"* notice card.
- **Invariants to Preserve:** Gracefully handle cancelled/empty `WindowsShellAdapter.pickImageFiles` results; keep `IndexedStack` ticker-safe.

### `[ADD / MODIFY]` `frontend/flutter/apps/desktop/lib/harness/visual_evidence_runner.dart` & `preview_ui_harness.dart` [ADD]
- **Primary Responsibility:** Enable live backend-free Windows visual inspection (`--preview-ui`) and expand visual evidence capture.
- **Planned Change:** Add `PreviewUiHarness` using strictly in-memory `DesktopClientSettings`, `InMemoryCredentialStore`, and `enableSchedulePolling: false` under `kDebugMode` when `--preview-ui` is passed; update `kVisualReviewSpecs` as needed.
- **Invariants to Preserve:** Strictly gated behind `kDebugMode`; zero disk writes to `%LOCALAPPDATA%` and zero impact on release builds.

### `[ADD / MODIFY]` Test Suites (`packages/companion_design/test/` & `apps/desktop/test/`)
- **Planned Change:**
  - Add `companion_design` unit/widget tests for tokens, presets, `CompanionBackgroundLayer`, animated surfaces, focus rings, and all 9 new `Companion*` primitives.
  - Add `desktop_appearance_parity_test.dart` covering persistence round-trip, path security validation (UNC/relative/size/ext rejection), `LiveAppearancePreview`, all 8 Appearance sections, Low-Impact visual yield, and `--preview-ui` harness smoke test.
  - Update `_FakeDesktopShellAdapter` (`desktop_m2_models_storage_autostart_test.dart:1034`), `_FakeExecutablePickerShellAdapter` (`desktop_m5_resource_governance_test.dart:116`), `_InMemoryDesktopClientSettings` (`desktop_settings_revamp_test.dart:580`), `desktop_settings_test.dart:62` (`ensureVisible` for `'Cobalt Indigo'`), and obsolete `'M3'` / `'Runtime: Standalone (Unconnected)'` assertions in `desktop_shell_test.dart` & `widget_test.dart`. Add `1600×900` & `1920×1080` assertions in `desktop_layout_responsive_test.dart`.

---

## 4. Step-by-Step Implementation Sequence (TDD)

1. **Phase 2 Implementation Steps:**
   - **Slice 1A (`companion_design` Tokens, Motion & Atmosphere):**
     - Write unit/widget tests (RED) for `AppearanceConfig` serialization, 8 built-in + 3 sample presets, `EffectIntensity` shadow/blur scaling, `CompanionThemeExtension.lerp`, and `dart:io`-free `CompanionBackgroundLayer`.
     - Implement `appearance_tokens.dart`, `motion_tokens.dart`, updated `color_tokens.dart`/`layout_tokens.dart`/`typography.dart`/`companion_theme*.dart`, and `CompanionBackgroundLayer` (GREEN -> REFACTOR).
   - **Slice 1B (`companion_design` Animated Surfaces, Focus Rings & Primitives + `lucide_icons_flutter`):**
     - Add `lucide_icons_flutter: ^4.0.5` to `companion_design/pubspec.yaml` and run `flutter pub get`.
     - Write widget tests (RED) for finite transitions on `SoftGlassPanel`/`NeumorphicSurface`/`NeumorphicButton`/`NeumorphicSegmentedControl`, `FocusableActionDetector` focus rings, and all 9 new `Companion*` primitives (including Light/Dark primary `CompanionButton` contrast).
     - Implement primitives, animations, and re-export `lucide_icons_flutter` from `companion_design.dart` (GREEN -> REFACTOR).
   - **Slice 1C (`DesktopClientSettings`, `DesktopSettingsController` & Win32 Image Picker):**
     - Write unit/widget tests (RED) for `client_settings.json` appearance round-trip, UNC/relative/oversized wallpaper rejection, zero pending timers when `clientSettings == null`, Low-Impact yield via `lowImpactActive`, and `DesktopShellAdapter.pickImageFiles`.
     - Implement persistence, controller mutators, `WindowsShellAdapter.pickImageFiles`, `windows_shell_channel.cpp` `"images"` filter, and update fake adapters in `desktop_m2_models_storage_autostart_test.dart` / `desktop_m5_resource_governance_test.dart` / `_InMemoryDesktopClientSettings` (GREEN -> REFACTOR).
   - **Slice 1D (`DesktopShell`, `DesktopTopHeader` & `DesktopNavigationRail`):**
     - Write/update widget tests (RED) for `DesktopTopHeader` (`56px` bar, preserved shell keys/tooltips, Sun/Moon toggle, Model/Performance/Runtime pills, Quiet Hours), `300ms` animated rail collapse, live runtime footer status, wide-screen `1280px` max-content centering (`1600×900`, `1920×1080`), and `1024×640 @ 1.3x` overflow safety; update stale `'M3'` / `'Runtime: Standalone (Unconnected)'` assertions in `desktop_shell_test.dart` and `widget_test.dart`.
     - Implement `DesktopTopHeader`, update `DesktopShell` and `DesktopNavigationRail`, and verify `pumpAndSettle()` completes cleanly (GREEN -> REFACTOR).
   - **Slice 1E (`SettingsAppearanceSection`, `LiveAppearancePreview`, `--preview-ui` & Visual Snapshots):**
     - Write/update widget tests (RED) for all 8 Appearance sections, `LiveAppearancePreview`, `SettingsScreen` `shellAdapter` pass-through + `1280px` centering, search keywords, `desktop_settings_test.dart:62` `ensureVisible`, and `--preview-ui` in-memory harness.
     - Implement `LiveAppearancePreview`, rebuilt `SettingsAppearanceSection`, `PreviewUiHarness`, and `main.dart` pre-`runApp()` hydration (GREEN -> REFACTOR).
   - **Slice 1F — Cached Mica Glass Engine & GPU/Layout Optimization (Phase 4 QA Remediation — Option A):**
     - Extract `paintCompanionWallpaperCanvas(...)` in `companion_background_layer.dart` for reuse by both live backdrop painting and offscreen cache baking (strictly `dart:io`-free).
     - Add `companion_mica_scope.dart` (`CompanionMicaScope`, `CompanionMicaData`, `CompanionMicaBackdrop`): synchronously bakes ONE downsampled (`<= 420px` longest side, quantized at `8px` viewport buckets) pre-blurred & pre-saturated `ui.Image` via `ui.PictureRecorder` + `picture.toImageSync(...)` only when wallpaper, blur, saturation, brightness, `lowImpactYield`, or quantized window bounds change, disposing superseded images safely.
     - Wire `CompanionMicaBackdrop` into `SoftGlassPanel` and `NeumorphicSurface` (`useLiveBackdropFilter = false` by default, keeping explicit `useLiveBackdropFilter: true` overlays and standalone non-scoped unit tests working via `BackdropFilter` with `TileMode.clamp`), eliminating stacked full-resolution per-frame `BackdropFilter` `saveLayer` passes inside `DesktopShell` and `LiveAppearancePreview`.
     - Remove resizing `RepaintBoundary` wrappers on `DesktopNavigationRail` and the workspace `Stack`, freeze inactive `Offstage` tab relayout via `_FreezeLayoutWhenHidden`, and tighten rail transitions to `CompanionMotion.normal` (`200ms`) + `CompanionMotion.easeOut`.
     - Add `companion_mica_scope_test.dart` and `DesktopShell` zero-live-`BackdropFilter` assertions; verify `dart analyze .`, all suites, Windows debug build, and re-captured visual evidence PNGs.
2. **Integration & Wiring:**
   - Run `flutter build windows --debug`, verify `ai_companion_desktop.exe --capture-visual-evidence`, and inspect Light/Dark screenshots visually before Phase 3.
3. **Phase 3 Documentation & Packaging:**
   - Update [`docs/05_Design/01_PC_Desktop_Shell_and_Tray.md`](../../05_Design/01_PC_Desktop_Shell_and_Tray.md) (§2.1 maximized launch + `1280×800` Restore-Down fallback, §2.2 Top Header + animated Rail, §4.1 full Web-parity Appearance & wallpaper/glass engine).
   - Update [`DELIVERY_INDEX.md`](../../02_Planning/00_Master/DELIVERY_INDEX.md), [`task.md`](../../01_Tracking/task.md), and append to [`CHANGELOG.md`](../../../CHANGELOG.md).
   - Author walkthrough under `docs/03_Walkthroughs/walkthrough-flutter-ui-foundation-pass-1.md`.
   - Archive active tracker to `docs/01_Tracking/archive/task-feature-flutter-ui-foundation-pass-1.md`, verify links & `git diff --check` (ensuring unstaged CRLF `generated_plugin_registrant.*` noise is excluded), commit, push, and open one Draft PR targeting `develop`.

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
- [ ] Launch `--preview-ui` live on Windows (`flutter run -d windows -a --preview-ui` or built `ai_companion_desktop.exe --preview-ui`) and capture `--capture-visual-evidence` PNGs.
- [ ] Verify Light & Dark modes across all 8 built-in mesh presets, 3 procedural samples, Custom Image (via Win32 `pickImageFiles` dialog), Gradient, and Solid backgrounds; verify glass blur/opacity/tint/saturation sliders visibly refract background depth.
- [ ] Verify Effect Intensity (`Reduced`/`Normal`/`Enhanced`), Interface Density (`Comfortable`/`Compact`), and Animations (`Fluid`/`Reduced`/`Instant`) apply immediately and survive app restart (`client_settings.json`).
- [ ] Verify sidebar + top header brand collapse/expand smoothly (`300ms`), centered wide-screen content (`1280px` max-content width) looks balanced on maximized `1600×900` and `1920×1080` displays, and narrower fallback/minimum sizes (`1280×800`, `1024×640`) render cleanly without overflow.
- [ ] Verify keyboard `Tab` / `Shift+Tab` focus rings on nav tiles, header controls, buttons, segmented controls, and Appearance cards.

---

## 6. Risks, Dependencies, Assumptions & Safeguards

- **Risks & Mitigations:**
  - *Vega 8 iGPU `BackdropFilter` & image decode cost:* Eliminate stacked full-resolution live `BackdropFilter` passes across workspaces using `CompanionMicaScope` (one downsampled `<= 420px` cached blurred `ui.Image` drawn via `drawImageRect` in `CompanionMicaBackdrop`), keep `useLiveBackdropFilter: true` strictly for small floating popups/drawers, freeze inactive `Offstage` tab layout during rail resize (`_FreezeLayoutWhenHidden`), cap blur (`4–32px`), bypass glass effects when blur <= 0 or `lowImpactVisualYield == true`, and resize custom wallpapers via `ResizeImage(..., width: 1920)`.
  - *Windows UNC/SMB path leak from `client_settings.json`:* Validate `customImagePath` strictly (reject `\\`/`//`/relative paths, enforce image extensions & `<= 20 MiB` limit).
  - *`pumpAndSettle()` hangs & test timer leaks:* Ban infinite repeating animations, start debounce timers only when `clientSettings != null`, cancel in `dispose()`, and guard disk I/O under `FLUTTER_TEST`.
  - *Top Header crowding at `1024×640 @ 1.3x` & test contract regressions:* Enforce responsive pill collapse while preserving `shell_top_utility_strip`, `shell_kill_switch_button`, `shell_notification_bell_button`, `shell_mic_privacy_indicator`, `shell_mic_muted_indicator`, `rail_power_menu_button`, `'AI Companion'`, `'Collapse Navigation'`/`'Expand Navigation'`, and `'Appearance & Theme'`/`'Color Mode'`/`'Accent Color Preset'`.
  - *Working tree CRLF noise:* Do not stage or commit regenerated CRLF-only `generated_plugin_registrant.*` files unless genuinely changed.
- **Dependencies & Assumptions:**
  - Adds `lucide_icons_flutter: ^4.0.5` to `packages/companion_design/pubspec.yaml` (re-exported by `companion_design.dart`, pure icon font, tree-shaken in `main()`).
  - Extends existing Win32 `ai_companion/windows_shell` channel (`windows_shell_channel.cpp` + `WindowsShellAdapter.pickImageFiles`) with zero new plugins.
- **Required Permissions:** Task-bounded Git permissions on `feature/flutter-ui-foundation-pass-1` (branch, commits, push, and Phase 3 Draft PR against `develop`), plus approval for adding `lucide_icons_flutter: ^4.0.5`.
- **Genuine Stop Conditions:** Do not implement Phase 2 code until Human Plan Approval is granted; stop if any architectural divergence, unapproved backend/API change, or unresolvable test regression arises.
