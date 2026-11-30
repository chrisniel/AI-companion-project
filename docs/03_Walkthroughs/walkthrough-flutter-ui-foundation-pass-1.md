# Walkthrough: Flutter UI Foundation, Shell Overhaul & Full Appearance Parity (Pass 1 of 3)

Template Version: Docs_ProjectWorkflowStarterKit_v2.0

- Purpose: Documents the implementation and local automated/visual verification of Pass 1 of 3 (`feature/flutter-ui-foundation-pass-1`): bringing Web-parity UI design tokens, Lucide iconography, an atmospheric background & glass engine, a unified `56px` glass top header, a smoothly animated navigation rail, full 8-section Appearance settings with real-time `LiveAppearancePreview`, custom image picking, and `--preview-ui` debug inspection to the Flutter Windows Desktop client.
- Audience: Human Owner, Independent Reviewers, Developers, and Windows Desktop QA.
- Status: Implemented & Automated-Verified Locally — Phase 4 Independent Review & Live Windows `1600×900` `--preview-ui` QA Remaining
- Last Updated: 2026-11-30

---

## 1. What Was Delivered

- **`companion_design` Tokens, Motion, Atmospheric Layer & Primitive Library (Slices 1A–1B):**
  - Added [`motion_tokens.dart`](../../frontend/flutter/packages/companion_design/lib/tokens/motion_tokens.dart) (`CompanionMotion`, `AnimationPreference`) and [`appearance_tokens.dart`](../../frontend/flutter/packages/companion_design/lib/tokens/appearance_tokens.dart) (`EffectIntensity`, `InterfaceDensity`, `GlassPreset`, `CompanionGlassSettings`, `BackgroundType`, `BackgroundFit`, `BackgroundPosition`, `GradientDirection`, 8 `BuiltinBackgroundPreset`s, 3 `SampleBackgroundPreset`s, `CompanionBackgroundSwatches`, `CompanionBackgroundSettings`, `AppearanceConfig`).
  - Added [`lucide_icons_flutter: ^4.0.5`](../../frontend/flutter/packages/companion_design/pubspec.yaml) and re-exported `LucideIcons` through [`companion_design.dart`](../../frontend/flutter/packages/companion_design/lib/companion_design.dart).
  - Updated [`color_tokens.dart`](../../frontend/flutter/packages/companion_design/lib/tokens/color_tokens.dart), [`layout_tokens.dart`](../../frontend/flutter/packages/companion_design/lib/tokens/layout_tokens.dart), [`typography.dart`](../../frontend/flutter/packages/companion_design/lib/tokens/typography.dart), [`companion_theme_extension.dart`](../../frontend/flutter/packages/companion_design/lib/theme/companion_theme_extension.dart), and [`companion_theme.dart`](../../frontend/flutter/packages/companion_design/lib/theme/companion_theme.dart) (config-driven dynamic glass opacity/blur/tint/saturation, contrast-safe `contrastForegroundFor()`, density-scaled spacing/shadows, and subtle `6px` pill `ScrollbarThemeData`).
  - Created strictly `dart:io`-free [`companion_background_layer.dart`](../../frontend/flutter/packages/companion_design/lib/widgets/companion_background_layer.dart) (`CompanionBackgroundLayer` + `SampleWallpaperPainter`) rendering built-in meshes, procedural scenes, injected `ImageProvider?` custom wallpapers, multi-stop gradients, and solid washes with brightness/saturation filtering, pre-blur, and contrast scrim.
  - Upgraded [`soft_glass_panel.dart`](../../frontend/flutter/packages/companion_design/lib/widgets/soft_glass_panel.dart) (`ImageFilter.compose` saturation + Low-Impact blur bypass), [`neumorphic_surface.dart`](../../frontend/flutter/packages/companion_design/lib/widgets/neumorphic_surface.dart) (`_AnimatedDecoratedBox` preserving exact border layout bounds), and [`neumorphic_button.dart`](../../frontend/flutter/packages/companion_design/lib/widgets/neumorphic_button.dart) / [`neumorphic_segmented_control.dart`](../../frontend/flutter/packages/companion_design/lib/widgets/neumorphic_segmented_control.dart) (`FocusableActionDetector` focus rings and finite motion durations).
  - Added 9 reusable Web-parity primitives: `CompanionButton`, `CompanionCard`, `CompanionBadge`, `CompanionToggle`, `CompanionSlider`, `CompanionSearchField`, `CompanionTextField`, `CompanionEmptyState`, and `CompanionSectionHeader`.
- **Persistence, Controller Wiring & Win32 COM Image Picker (Slice 1C):**
  - Extended [`windows_shell_channel.cpp`](../../frontend/flutter/apps/desktop/windows/runner/windows_shell_channel.cpp) with `else if (filter_preset == "images")` on the existing `ai_companion/windows_shell` channel and exposed `pickImageFiles` in [`windows_shell_adapter.dart`](../../frontend/flutter/apps/desktop/lib/platform/windows_shell_adapter.dart).
  - Persisted full `AppearanceConfig` cleanly in `%LOCALAPPDATA%\AI Companion\client_settings.json` via [`desktop_client_settings.dart`](../../frontend/flutter/apps/desktop/lib/platform/desktop_client_settings.dart) without clobbering unrelated keys.
  - Updated [`desktop_settings_controller.dart`](../../frontend/flutter/apps/desktop/lib/controllers/desktop_settings_controller.dart) with debounced `clientSettings` persistence (strictly starting zero timers when `clientSettings` is omitted and cancelling cleanly on `dispose()`), `lowImpactVisualYield`, fail-closed local custom image validation (`validateCustomWallpaperPath` / `buildValidatedWallpaperImageProvider`), Lucide destination icons, and removed the placeholder `badge: 'M3'` on `DesktopNavDestination`.
- **Unified `56px` Glass Header, Animated Navigation Rail & Shell Enhancements (Slice 1D):**
  - Added [`desktop_top_header.dart`](../../frontend/flutter/apps/desktop/lib/shell/desktop_top_header.dart): responsive `56px` frosted-glass bar consolidating model pill, Performance Mode pill, Quiet Hours badge, `Mic Active` (`showActiveLabel: innerWidth >= 460`) / clickable `Audio Muted · Unmute` privacy pill, Kill Switch button, notification bell, active Profile Switcher, runtime status pill, and 1-click theme toggle.
  - Updated [`desktop_navigation_rail.dart`](../../frontend/flutter/apps/desktop/lib/shell/desktop_navigation_rail.dart) (`300ms` animated `240px`/`72px` width with compact tile mode, live runtime footer, no placeholder `M3` badge) and [`desktop_shell.dart`](../../frontend/flutter/apps/desktop/lib/shell/desktop_shell.dart) (mounts global `CompanionBackgroundLayer`, wires `lowImpactVisualYield` and disconnect reset, honors `MediaQuery.disableAnimations` and `MediaQuery.highContrast`).
- **Full 8-Section Web-Parity Appearance Settings, Live Preview & `--preview-ui` Mode (Slice 1E + Phase 4 QA Remediation):**
  - Created [`live_appearance_preview.dart`](../../frontend/flutter/apps/desktop/lib/features/settings/sections/live_appearance_preview.dart) (overflow-free across `< 720px` and wide viewports, with neutral `accentOnSelected: false` preview press state matching rail tiles) and rebuilt [`settings_appearance_section.dart`](../../frontend/flutter/apps/desktop/lib/features/settings/sections/settings_appearance_section.dart) to cover all 8 Web-parity customization sections (Preview, Color Mode, Background & Optical Adjustments, Glass Presets & Tuning, Accents + custom hex, Effect Intensity, Interface Density, Animation Preference + Reset).
  - Updated [`settings_screen.dart`](../../frontend/flutter/apps/desktop/lib/screens/settings_screen.dart) (`maxWidth: 1280` centered scroll pane) and [`settings_section.dart`](../../frontend/flutter/apps/desktop/lib/features/settings/settings_section.dart) search keywords.
  - Added `!kReleaseMode` [`preview_ui_harness.dart`](../../frontend/flutter/apps/desktop/lib/harness/preview_ui_harness.dart) (`--preview-ui` enabled in both Debug and AOT Profile modes), updated [`main.dart`](../../frontend/flutter/apps/desktop/lib/main.dart) (`LucideIcons.forceCompileTimeTreeShaking()`, pre-`runApp()` `AppearanceConfig` hydration guarded against `FLUTTER_TEST`, `themeAnimationDuration: Duration.zero` preventing Light↔Dark card/text lag, `appearanceListenable` rebuild isolation, and `RepaintBoundary` layers in `DesktopShell`), replaced `AnimatedContainer` + `maxWidth < 130` jumps with smooth synchronized `TweenAnimationBuilder<double>` rail width/opacity transitions and unified `_DesktopNavTile` surfaces (zero overflow and `0.0px` sibling hover shift), deduplicated the top-left `ProfileSelectorHeader` in favor of the top-right `DesktopTopHeader` profile switcher menu, and added `09_light_settings_appearance_1280x800.png` to [`visual_evidence_runner.dart`](../../frontend/flutter/apps/desktop/lib/harness/visual_evidence_runner.dart).
- **Explicit Out-of-Scope / Pass 2 & Pass 3 Deferrals:**
  - Zero edits to `backend/`, SQLite/Alembic schemas, `contracts/openapi/openapi.json`, or `companion_api`. Screen-level UI revamps (Chat empty state/bubbles, Character Studio showcase/stage, Memory 3-tier polish, Schedule polish) are deferred to Pass 2 and Pass 3.

---

## 2. Files Changed

- `frontend/flutter/pubspec.lock`, `frontend/flutter/packages/companion_design/pubspec.yaml`, `frontend/flutter/packages/companion_design/lib/` (`tokens/{motion_tokens.dart,appearance_tokens.dart,color_tokens.dart,layout_tokens.dart,typography.dart}`, `theme/{companion_theme.dart,companion_theme_extension.dart}`, `widgets/{companion_background_layer.dart,soft_glass_panel.dart,neumorphic_surface.dart,neumorphic_button.dart,neumorphic_segmented_control.dart,companion_button.dart,companion_card.dart,companion_badge.dart,companion_toggle.dart,companion_slider.dart,companion_search_field.dart,companion_text_field.dart,companion_empty_state.dart,companion_section_header.dart}`, `companion_design.dart`)
- `frontend/flutter/apps/desktop/windows/runner/windows_shell_channel.cpp`
- `frontend/flutter/apps/desktop/lib/` (`main.dart`, `platform/{windows_shell_adapter.dart,desktop_client_settings.dart}`, `controllers/desktop_settings_controller.dart`, `shell/{desktop_top_header.dart,desktop_navigation_rail.dart,desktop_shell.dart}`, `screens/settings_screen.dart`, `features/settings/{settings_section.dart,settings_sidebar.dart}`, `features/settings/sections/{live_appearance_preview.dart,settings_appearance_section.dart,settings_performance_section.dart,settings_runtime_section.dart,settings_storage_section.dart}`, `harness/{preview_ui_harness.dart,visual_evidence_runner.dart}`)
- Tests: `frontend/flutter/packages/companion_design/test/{appearance_tokens_test.dart,companion_background_layer_test.dart,companion_primitives_test.dart}`, `frontend/flutter/apps/desktop/test/{desktop_appearance_parity_test.dart,desktop_shell_test.dart,desktop_settings_test.dart,desktop_settings_revamp_test.dart,desktop_shortcuts_test.dart,desktop_layout_responsive_test.dart,desktop_m2_models_storage_autostart_test.dart,desktop_m5_resource_governance_test.dart,widget_test.dart}`
- Docs: `docs/05_Design/01_PC_Desktop_Shell_and_Tray.md`, `docs/02_Planning/00_Master/DELIVERY_INDEX.md`, `docs/01_Tracking/task.md`, `docs/02_Planning/01_Plans/plan-flutter-ui-foundation-pass-1.md`, `docs/01_Tracking/archive/task-feature-flutter-ui-foundation-pass-1.md`, `docs/03_Walkthroughs/walkthrough-flutter-ui-foundation-pass-1.md`, `CHANGELOG.md`

---

## 3. How the Logic Works

1. At Windows process launch (`main.dart`), `DesktopClientSettings` hydrates `AppearanceConfig` from `%LOCALAPPDATA%\AI Companion\client_settings.json` before `runApp()` (skipped in `FLUTTER_TEST` unless injected, or replaced by `PreviewInMemoryClientSettings` when `--preview-ui` is passed in debug mode).
2. `AiCompanionDesktopApp` builds `CompanionTheme.light(config:)` and `CompanionTheme.dark(config:)` into `MaterialApp` with `themeAnimationDuration: Duration.zero` so `ThemeData` typography/ink tokens swap immediately on Light↔Dark flips while `SoftGlassPanel`, `NeumorphicSurface` (`_AnimatedDecoratedBox`), and `CompanionBackgroundLayer` execute one synchronized surface transition without intermediate mixed-contrast frames.
3. `DesktopShell` mounts `CompanionBackgroundLayer` behind the `Row([DesktopNavigationRail, Expanded(Column([DesktopTopHeader, Expanded(content)]))])`, forwarding `lowImpactVisualYield` (triggered by active Low-Impact/Gaming Mode) and OS `disableAnimations` / `highContrast` flags into `CompanionThemeExtension.copyWith(...)`.

---

## 4. Key Concepts

- **Platform-Neutral `companion_design`:** `CompanionBackgroundLayer` takes an injected `ImageProvider?` from `DesktopSettingsController.resolveCustomWallpaperImageProvider()` rather than importing `dart:io`, keeping `companion_design` clean across desktop/web/mobile targets.
- **Zero-Timer Test Hygiene & Safe Wallpaper Paths:** `DesktopSettingsController` schedules debounced persistence timers only when `clientSettings` is attached and cancels on `dispose()`. `validateCustomWallpaperPath` enforces finite extensions (`.png`, `.jpg`, `.jpeg`, `.webp`, `.bmp`), blocks UNC paths and non-absolute/oversized files (`> 25 MB`), and checks existence synchronously only after UI selection.
- **Animated Surface Layout Stability:** Replacing `AnimatedContainer(decoration: ...)` inside `NeumorphicSurface` with `_AnimatedDecoratedBox` stops `Container` from injecting `decoration.padding` offset into border height calculations, preserving tight viewport fits (`1024×640 @ 1.3x` text scaling).

---

## 5. Verification Steps

The following commands and checks ran locally during Pass 1 verification:

1. **Workspace & Static Analysis (after final code edit):**
   - Command: `dart pub workspace list; dart analyze .` (from `frontend/flutter/`)
   - Result: `No issues found!` across `ai_companion_workspace`, `ai_companion_desktop`, `companion_core`, `companion_api`, and `companion_design`.
2. **Package Unit & Widget Tests:**
   - `flutter test --no-pub -r compact packages/companion_core/test`: **24/24 passed**
   - `flutter test --no-pub -r compact packages/companion_api/test`: **117/117 passed**
   - `flutter test --no-pub -r compact packages/companion_design/test`: **30/30 passed**
3. **Full Desktop Test Suite (`flutter test --no-pub -r expanded --concurrency=1 apps/desktop/test`):**
   - Latest result after all Phase 4 QA animation, hover-stability, profile-dedup, and rebuild-isolation fixes: **451 passed / 2 pre-existing clean-PC baseline failures** out of 453 (`windows_runtime_supervision_acceptance_test.dart` due to intentionally absent `backend/.venv` on the UI dev machine, and pre-existing `desktop_m2_models_storage_autostart_test.dart:938` `Vision Paired: mmproj-gemma3.gguf`; zero Pass 1 regressions).
   - Targeted post-edit suites (`desktop_shell_test.dart`, `desktop_appearance_parity_test.dart`, `desktop_profile_admin_test.dart`): **29/29 passed** (`No issues found!` from `dart analyze .` and **30/30 passed** in `companion_design/test`).
4. **Windows Debug Compilation & Visual Evidence Capture:**
   - Command: `flutter build windows --debug` (from `frontend/flutter/apps/desktop/`) -> exited `0`, built `build\windows\x64\runner\Debug\ai_companion_desktop.exe` verifying C++ `windows_shell_channel.cpp` (`filterPreset == "images"`) and `LucideIcons.forceCompileTimeTreeShaking()`.
   - Command: `ai_companion_desktop.exe --capture-visual-evidence --output-dir=<artifact-dir>\flutter_screenshots_pass1` -> `CaptureExitCode=0`, producing 9 PNG captures (`01` through `09`). Inspected `01`, `02`, `03`, `07`, and `09` cleanly with resolved contrast and zero overflows.

---

## 6. Safe Customization & Invariants

- Do not add `dart:io` imports into `packages/companion_design/`; inject OS file providers from `apps/desktop/` via `ImageProvider?`.
- Keep `PreviewUiApp` strictly gated under `!kReleaseMode` (`kDebugMode || kProfileMode`) in `main.dart` so release builds never bypass normal runtime/client initialization.
- Preserve existing JSON keys in `%LOCALAPPDATA%\AI Companion\client_settings.json` when extending `DesktopClientSettings.writeAppearanceConfig()`.

---

## 7. Troubleshooting

- **Custom Wallpaper Rejected or Cleared:** Verify the selected file is a local drive path (`C:\...`), uses `.png`/`.jpg`/`.jpeg`/`.webp`/`.bmp`, is `<= 25 MB`, and is not a UNC path (`\\server\share\...`).
- **Clean Dev Machine Baseline Failures in `apps/desktop/test`:** Running the full suite without `backend/.venv` prepared causes `windows_runtime_supervision_acceptance_test.dart` (`setUpAll`) to fail; inspect failure names separately before triaging desktop UI work.
- **Launch `--preview-ui` Without Backend:** Run `flutter run -d windows --profile -a --preview-ui` (recommended for release-speed 60 FPS animations) or `flutter run -d windows -a --preview-ui` from `frontend/flutter/apps/desktop/` (or invoke `ai_companion_desktop.exe --preview-ui`) to test themes, meshes, glass presets, rail animation, and `Pick Image...` interactively.
