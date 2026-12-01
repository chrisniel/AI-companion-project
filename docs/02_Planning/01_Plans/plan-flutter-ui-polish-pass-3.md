# Implementation Plan: Flutter Desktop UI/UX Polish & Consumer Experience (Pass 3 of 3)

- **Branch:** `feature/flutter-ui-polish-pass-3`
- **Base Integration Branch:** `develop` (`55995d9ea846168db5893f613d7057444cb1e9f2`)
- **Delivery Risk Level:** `Level B — Planned Autonomous`
- **Active Branch Tracker:** [`docs/01_Tracking/active/task-feature-flutter-ui-polish-pass-3.md`](../../01_Tracking/active/task-feature-flutter-ui-polish-pass-3.md)
- **Preceding Deliveries:**
  - Pass 1 (Design System & Navigation Shell): `plan-flutter-ui-foundation-pass-1.md` (merged)
  - Pass 2 (Daily Experience — Home, Chat, Studio, Notifications, ESC Behavior): `plan-flutter-ui-daily-experience-pass-2.md` (merged @ `55995d9`)

---

## 1. Goal & Scope

Complete the third and final UI/UX overhaul pass for the Flutter Desktop app (`frontend/flutter/apps/desktop/`), unifying **Settings**, **Schedule**, **Memory**, **Home**, **Chat**, and **Studio** under one calm, consumer-friendly, 100% Lucide-unified design language while delivering 7 Quality-of-Life (QoL) improvements, Settings 6-row consolidation + top sub-tabs, Circular Resource Rings, Home hero typography upgrades, and zero-overflow responsiveness across all 6 navigation tabs.

### 1.1 Approved Scope (Slices 3A–3E)

- **Slice 3A — Settings 6-Row Consolidated Sidebar, Top Sub-Tabs Architecture & 4-Tab Appearance:**
  - Consolidate the cramped 10-row `SettingsSidebar` into **6 airy, single-focus categories**, removing all 9 green `AVAILABLE` pills, keeping `Key('settings_search_input')` via `CompanionSearchField`, and preserving all 10 `SettingsSectionId` enum values + `filterSettingsSections(...)` so existing deep links route cleanly to the owning category + sub-tab:
    1. **General** (`general`, `notifications`, `profiles`) — Top sub-tabs: `Startup & Window` · `Notifications` · `Profiles`
    2. **Appearance** (`appearance`) — Top sub-tabs: `Theme` · `Backdrop & Glass` · `Text & Layout` · `Motion & Effects`
    3. **AI & Models** (`runtime`) — Top sub-tabs: `Active Model` · `Model Library` · `Connection & Logs`
    4. **System & Performance** (`health`, `storage`, `network`) — Top sub-tabs: `Performance & Gaming` · `Storage & Folders` · `Network (Coming Soon)`
    5. **Voice & Audio** (`voice`) — Top sub-tabs: `Devices & Mic` · `Speech & Playback` · `Shortcuts`
    6. **Tools & Safety** (`tools`) — Top sub-tabs: `Permissions` · `Web & Search` · `Activity Log`
  - Introduce one shared, calm **top sub-tab bar** component used consistently across all 6 Settings categories.
  - Inside **Appearance**: preserve the 3-way Color Mode (`System` / `Light` / `Dark`), keep Instant-Apply, collapse `LiveAppearancePreview` **by default** into a 1-row summary bar (`Theme`, `Opacity %`, `Blur px`, `Text Size` + `Key('appearance_preview_toggle')`), and add **QoL #4 Reset Appearance** with confirmation dialog (`Reset Appearance?`) + 3s Top-Center `CompanionToastSeverity.success` toast (coordinating cleanly with existing `Reset Background` and `Reset Glass Defaults` controls).

- **Slice 3B — Settings Content, Circular Resource Rings, Dark-Mode Fixes & Consumer Copy:**
  - **Circular Resource Rings (`CustomPainter`, thin 6–7px matte stroke, tabular center label, no neon/rainbow styling)** inside `System & Performance`:
    - **System RAM:** Live % ring from `hostRamGb` & `availableRamGb` (`ResourcePolicyStatusOut`).
    - **Library Disk:** Live % ring from `freeBytes` & `totalBytes` (`StorageRootOut`).
    - **GPU VRAM Budget:** Honest estimated model footprint ring from `hostVramGb` + `estimatedVramGb` / `modelResident` (labeled *Est.* or *Standby*, never faking live NVML %).
    - **CPU Hardware Tile:** Clean stat tile (`cpuCount` cores + active mode — never a fake live CPU %).
  - **De-duplicate & split Runtime (`settings_runtime_section.dart`, 2,821 lines):** Distribute its cards cleanly across `Active Model`, `Model Library`, and `Connection & Logs`, remove intra-page duplicate `Unload Model / Free VRAM` and `Start Local Runtime` buttons, and keep its runtime supervision state machine strictly untouched.
  - **Fix Dark-Mode broken `profile_access_card.dart`:** Replace raw Material `Card` with `SoftGlassPanel`/`CompanionCard`, replace hardcoded `Colors.black54`/`Colors.orange.shade900`/`Colors.blue`/`Colors.grey`/`Colors.red` with `CompanionThemeExtension` tokens, show profile display name instead of raw `activeProfileId`, and swap its 7 Material `Icons.*` to `LucideIcons.*`.
  - **Plain-English copy across Settings & Shutdown dialogs:** Rewrite `PLANNED • PC-IDENTITY-003`, `Epistemic Truthfulness`, `capability roadmap`, `Client Fail-Closed Inspection`, `All Five Canonical Storage Roots`, `Stopped (Lazy)`, raw `degradationReason` fallback text, `Profile D9 Action Policy`, raw snake_case tool names/dropdown values (`allow`/`confirm`/`deny`/`open_meteo`/`public_search`), `Allow unsafe experimental CTX`, `DPAPI-protected pairing secret`, `Lifecycle Invariant`, `STT/VAD/TTS/WASAPI` jargon, and `desktop_shutdown_dialogs.dart` cooperative termination wording; tuck PID/port/lockfile/command diagnostics inside collapsible *Technical Details* / `Connection & Logs`.
  - **Replace raw Material Switches & Sliders:** Upgrade all 17 remaining raw `Switch`/`SwitchListTile` controls across Settings, Schedule, and Memory (18 total including `memory_screen.dart:106`) to `CompanionToggle` (or `CompanionToggle`-backed rows), and replace the raw `Slider` in `settings_voice_section.dart:677` with `CompanionSlider`.

- **Slice 3C — Home Hero Typography, Schedule/Notifications Polish & Studio Dev-Note Cleanup:**
  - **Home Hero Typography (`home_dashboard_cards.dart`):** Upgrade Cards #1–#3 hero values from `bodyMedium` (14px) to `titleMedium` (18–20px bold), Card #4 `_MemoryTierStat` counters from 18px to `metricValue`-style (26–28px tabular), and `HomeHeroBannerCard` greeting from `titleLarge` (24px) to `28–30px` (scaling cleanly at `1024×640` `XXL`), while softening repeated `"Local AI Runtime"` phrasing.
  - **Schedule & Notification Backlog (`schedule_screen.dart`, `notification_backlog_drawer.dart`, `schedule_sidebar.dart`, `quiet_hours_card.dart`, `schedule_edit_dialogs.dart`):** Replace all 57 Material `Icons.*` → `LucideIcons.*`, add **QoL #1 Inline Quick-Add Task Bar**, **QoL #2 3s Top-Center success toasts**, `CompanionEmptyState`, and format raw backend enums (`SUPPRESSED_QUIET_HOURS`, `MISSED_CATCHUP`, `task_reminder · quiet_hours_suppressed`) into human-readable labels.
  - **Studio Dev-Note Cleanup (`studio_inspector_panel.dart`, `studio_library_panel.dart`, `desktop_studio_controller.dart`):** Rewrite internal dev notes (`immutable system fallback`, `DEFAULT_PERSONA`, `Authoritative prompt modulation is compiled by the local Python runtime`, `Legacy Placeholder`).

- **Slice 3D — Memory Polish & Full-App 100% Lucide + Error Sanitization Sweep:**
  - **Memory (`memory_screen.dart`, `memory_tier_sidebar.dart`, `memory_filter_bar.dart`, `memory_item_card.dart`, `memory_conflict_banner.dart`, `memory_edit_dialog.dart`):** Replace 20 Material `Icons.*` → `LucideIcons.*`, `CompanionToggle`, `CompanionSearchField` + 1-click Clear Filters pill, **QoL #6 text-first `MemoryItemCard`** hierarchy, plain-English tier subtitles & expiration labels (replace `TTL 48H LEFT`, `72h episodic buffer`, `Pinned facts & lorebook`, `Trigger Keywords (Optional Lorebook)`).
  - **Full-App 100% Lucide Icon Sweep (+118 remaining Material `Icons.*`, 294/294 total):** Unify `chat_screen.dart` (57), `live_voice_stage_panel.dart` (17), `conversation_history_drawer.dart` (8), `profile_selector_header.dart` (8), `profile_access_card.dart` (7), `desktop_top_header.dart` (6), `assistant_markdown_view.dart` (5), `studio_inspector_panel.dart` (5), `desktop_shell.dart` (4), and `profile_dialogs.dart` (1).
  - **Full-App 26 Real Raw Error Leak Sweep via `formatCompanionError(...)`:** Fix `settings_general_section.dart` (1), `settings_performance_section.dart` (1), `settings_runtime_section.dart` (3 — including `:2292` `$authErr`), `settings_storage_section.dart` (1), `desktop_tool_policy_controller.dart` (5), `desktop_chat_controller.dart` (12), and `desktop_studio_controller.dart` (3).

- **Slice 3E — `Ctrl+F` Shortcut, `--preview-ui` Enrichment & Pass 3 Visual Evidence:**
  - **QoL #3:** Add a new `Ctrl+F` shortcut handler in `DesktopShell` (and document it in `DesktopShortcutsDialog`) that focuses the active tab's search input on **Memory** (`memory_search_field`) and **Settings** (`settings_search_input`).
  - Enrich `PreviewUiSeedBundle` (`frontend/flutter/apps/desktop/lib/harness/preview_ui_harness.dart`) with realistic Pass 3 seeded states for Home, Settings (including RAM/Disk/VRAM rings & sub-tabs), Schedule, and Memory, add Pass 3 captures to `frontend/flutter/apps/desktop/lib/harness/visual_evidence_runner.dart`, and verify Light/Dark + `1024×640` `XXL (1.46×)` zero-overflow across all 6 tabs.

### 1.2 Explicit Out-of-Scope Boundaries
- **Zero edits** to `backend/`, database migrations, `packages/companion_api/`, `android/`, `frontend/web/`, or `pubspec.*`.
- **Zero edits** to bundled character art (`assets/studio/` or character illustration assets) — explicitly deferred to a separate **Art Pass**.
- **No** alteration of `settings_runtime_section.dart` lifecycle/process state-machine logic; only presentation layout, sub-tab distribution, copy, Lucide icons, collapsible diagnostics, and error formatting.
- **No** edits to `windows/flutter/generated_plugin*` or untracked build artifacts.

---

## 2. Canonical Alignment & Reference Ownership

- [`docs/04_Architecture/SYSTEM_BASELINE.md`](../../04_Architecture/SYSTEM_BASELINE.md): Desktop client owns presentation and local user preferences while respecting backend-authoritative state and D9 tool safety semantics.
- [`docs/05_Design/01_PC_Desktop_Shell_and_Tray.md`](../../05_Design/01_PC_Desktop_Shell_and_Tray.md): Desktop shell navigation, keyboard shortcut dispatch (`Ctrl+F`), and `DesktopShortcutsDialog` documentation.
- [`docs/05_Design/05_Voice_Mode_and_Audio_Controls.md`](../../05_Design/05_Voice_Mode_and_Audio_Controls.md): Consumer-readable audio/voice readiness labels without altering underlying audio pipeline contracts.
- [`docs/05_Design/06_Notifications_and_Backlog_Activity.md`](../../05_Design/06_Notifications_and_Backlog_Activity.md): Schedule, quiet hours, and notification backlog drawer UX + toast feedback alignment.

---

## 3. Baseline Audit & Exact File Inventory

| Area | Files Targeted | Material `Icons.*` | Raw Error Leaks (`$e` / `e.toString()`) | Primary UX / QoL Changes |
| :--- | :--- | :---: | :---: | :--- |
| **3A: Settings Shell, 6-Row Sidebar & Appearance** | `settings_screen.dart`, `settings_sidebar.dart`, `settings_section.dart`, `settings_planned_section.dart`, `settings_appearance_section.dart`, `live_appearance_preview.dart`, shared sub-tab bar | 4 (`sidebar` 3, `planned` 1) | 0 | 6-row consolidated sidebar, drop `AVAILABLE` pills, `CompanionSearchField`, shared top sub-tabs, 4 Appearance sub-tabs, 3-way Color Mode, collapsed-default summary bar + `Show Preview` toggle, Reset Appearance dialog + 3s toast |
| **3B: Settings Sections, Rings & Dark-Mode Fixes** | `settings_runtime_section.dart`, `settings_performance_section.dart`, `settings_storage_section.dart`, `settings_voice_section.dart`, `settings_tools_section.dart`, `settings_general_section.dart`, `settings_notifications_section.dart`, `settings_profiles_section.dart`, `profile_access_card.dart`, `desktop_shutdown_dialogs.dart`, `desktop_tool_policy_controller.dart` | 102 (95 Settings + 7 `profile_access_card`) | 11 (`general` 1, `performance` 1, `runtime` 3, `storage` 1, `tool_policy_ctrl` 5) | Circular Resource Rings (RAM, Disk, VRAM Budget + CPU tile), Runtime de-duplication & 3 sub-tabs, `profile_access_card` dark-mode fix, `CompanionToggle` + `CompanionSlider`, consumer copy |
| **3C: Home Hero, Schedule & Studio Copy** | `home_dashboard_cards.dart`, `schedule_screen.dart`, `notification_backlog_drawer.dart`, `schedule_sidebar.dart`, `quiet_hours_card.dart`, `schedule_edit_dialogs.dart`, `studio_inspector_panel.dart`, `studio_library_panel.dart`, `desktop_studio_controller.dart` | 62 (57 Schedule + 5 `studio_inspector_panel`) | 3 (`studio_ctrl` 3) | Home hero typography bump, Schedule Lucide + `CompanionEmptyState` + `CompanionToggle` + enum formatting + Inline Quick-Add + 3s success toasts, Studio dev-note copy cleanup |
| **3D: Memory & Full-App Lucide / Error Sweep** | `memory_screen.dart`, `memory_tier_sidebar.dart`, `memory_filter_bar.dart`, `memory_item_card.dart`, `memory_conflict_banner.dart`, `memory_edit_dialog.dart`, `chat_screen.dart`, `live_voice_stage_panel.dart`, `conversation_history_drawer.dart`, `profile_selector_header.dart`, `desktop_top_header.dart`, `assistant_markdown_view.dart`, `desktop_shell.dart`, `profile_dialogs.dart`, `desktop_chat_controller.dart` | 126 (20 Memory + 106 Chat/Voice/Shell/Header) | 12 (`chat_ctrl` 12) | Text-first `MemoryItemCard`, `CompanionToggle`, `CompanionSearchField` + Clear Filters, plain-English tier/TTL copy, 100% Lucide unification (294/294), `formatCompanionError` |
| **3E: Shell Shortcuts, Preview & Evidence** | `desktop_shell.dart`, `desktop_shortcuts_dialog.dart`, `lib/harness/preview_ui_harness.dart`, `lib/harness/visual_evidence_runner.dart` | 0 | 0 | New `Ctrl+F` focus wiring for Memory & Settings, enriched `--preview-ui` data, Pass 3 visual capture scenarios |

---

## 4. Detailed Design & Implementation Plan

### 4.1 Slice 3A — Settings 6-Row Consolidated Sidebar, Top Sub-Tabs & 4-Tab Appearance
1. **6-Row Sidebar & Deep-Link Routing (`settings_section.dart`, `settings_sidebar.dart`, `settings_screen.dart`):**
   - Preserve all 10 `SettingsSectionId` enum values and `filterSettingsSections(...)` so callers and deep links never break.
   - Render **6 consolidated category rows** in `SettingsSidebar`: `General`, `Appearance`, `AI & Models`, `System & Performance`, `Voice & Audio`, and `Tools & Safety`.
   - Remove the green `AVAILABLE` pill (`_buildStatusBadge`) across all rows; replace the raw `TextField` with `CompanionSearchField` (preserving `Key('settings_search_input')` and accepting an optional `FocusNode` for `Ctrl+F`).
   - Selecting a legacy `SettingsSectionId` (e.g., `notifications`, `profiles`, `storage`, `network`) automatically selects its owning sidebar category and activates the corresponding top sub-tab.
2. **Shared Top Sub-Tab Bar:**
   - Create one calm, consistent segmented/pill sub-tab bar widget used across all 6 Settings categories (`Startup & Window` / `Notifications` / `Profiles`; `Theme` / `Backdrop & Glass` / `Text & Layout` / `Motion & Effects`; `Active Model` / `Model Library` / `Connection & Logs`; `Performance & Gaming` / `Storage & Folders` / `Network (Coming Soon)`; `Devices & Mic` / `Speech & Playback` / `Shortcuts`; `Permissions` / `Web & Search` / `Activity Log`).
3. **`LiveAppearancePreview` (`live_appearance_preview.dart`) & `SettingsAppearanceSection` (`settings_appearance_section.dart`):**
   - Collapse `LiveAppearancePreview` **by default** (`expanded = false`) into a compact 1-row summary bar showing live `Theme`, `Opacity %`, `Blur px`, and `Text Size`, toggled by `Key('appearance_preview_toggle')` (`Show Preview` / `Hide Preview`) to reveal `'Live Appearance & Glass Preview'` / `'Click to Press'`.
   - Preserve 3-way Color Mode (`System` / `Light` / `Dark`), Instant-Apply, and split controls across the 4 Appearance sub-tabs (`Key('appearance_tab_theme')`, `Key('appearance_tab_backdrop')`, `Key('appearance_tab_text')`, `Key('appearance_tab_motion')`).
   - Add **QoL #4 Reset Appearance** (`Key('appearance_reset_button')`) with a confirmation dialog (`Reset Appearance?`), coordinating cleanly with `Reset Background` and `Reset Glass Defaults`, and emitting a 3s Top-Center `CompanionToastSeverity.success` toast.

### 4.2 Slice 3B — Circular Resource Rings, Runtime Split, `profile_access_card` Dark-Mode Fix & Consumer Copy
1. **Circular Resource Rings (`CustomPainter`, 6–7px matte stroke, tabular center label):**
   - Inside `System & Performance > Performance & Gaming`: display calm circular rings for **System RAM** (live `hostRamGb` / `availableRamGb`), **Library Disk** (live `freeBytes` / `totalBytes` when available), and **GPU VRAM Budget** (honest *Est.* footprint from `hostVramGb` + `estimatedVramGb` / `modelResident`), plus a clean **CPU Cores** stat tile (`cpuCount` cores + active mode).
2. **Runtime Split & De-duplication (`settings_runtime_section.dart`):**
   - Place active model selection/status/profile/CTX inside `Active Model`, local model import/registry inside `Model Library`, and DPAPI pairing + process supervision + logfile path inside `Connection & Logs`.
   - Remove the duplicate `Unload Model / Free VRAM` and `Start Local Runtime` buttons on the same view, while keeping all runtime supervision state-machine transitions strictly untouched.
3. **`profile_access_card.dart` Dark-Mode Fix:**
   - Replace Material `Card` with `SoftGlassPanel`/`CompanionCard`, replace hardcoded `Colors.black54`/`Colors.orange.shade900`/`Colors.blue`/`Colors.grey`/`Colors.red` with `CompanionThemeExtension` tokens, show profile display name instead of raw ID, and swap 7 `Icons.*` → `LucideIcons.*`.
4. **Raw Switches/Sliders & Consumer Copy:**
   - Upgrade all remaining raw `Switch`/`SwitchListTile` controls across Settings, Schedule, and Memory to `CompanionToggle` (or `CompanionToggle`-backed rows), and `settings_voice_section.dart:677` `Slider` to `CompanionSlider`.
   - Rewrite developer jargon across Settings & `desktop_shutdown_dialogs.dart` into plain English, and route the 11 Settings-side raw error leaks (`general` 1, `performance` 1, `runtime` 3, `storage` 1, `desktop_tool_policy_controller` 5) through `formatCompanionError(...)`.

### 4.3 Slice 3C — Home Hero Typography, Schedule Polish & Studio Copy
1. **Home Hero Typography (`home_dashboard_cards.dart`):**
   - Upgrade Cards #1–#3 hero values (`bodyMedium` 14px → `titleMedium` 18–20px bold), Card #4 `_MemoryTierStat` counters (18px → 26–28px tabular `metricValue`-style), and `HomeHeroBannerCard` greeting (`titleLarge` 24px → 28–30px, scaling cleanly at `1024×640` `XXL`). Soften repeated `"Local AI Runtime"` wording.
2. **Schedule & Notification Backlog:**
   - Swap 57 `Icons.*` → `LucideIcons.*`, adopt `CompanionEmptyState`, format raw enums (`SUPPRESSED_QUIET_HOURS`, `MISSED_CATCHUP`, `task_reminder · quiet_hours_suppressed`), add **QoL #1 Inline Quick-Add Task Bar** (`Key('schedule_quick_add_field')` + `Key('schedule_quick_add_submit')`), and emit **QoL #2 3s Top-Center success toasts** via `CompanionToastScope.maybeOf(context)`.
3. **Studio Copy (`studio_inspector_panel.dart`, `studio_library_panel.dart`, `desktop_studio_controller.dart`):**
   - Replace internal engineering notes (`DEFAULT_PERSONA`, `immutable system fallback`, `Authoritative prompt modulation is compiled by the local Python runtime`, `Legacy Placeholder`) with calm consumer copy.

### 4.4 Slice 3D — Memory Polish & Full-App 100% Lucide + Error Sweep
1. **Memory:** Swap 20 `Icons.*` → `LucideIcons.*`, upgrade `Auto-Extract Facts` to `CompanionToggle`, upgrade `MemoryFilterBar` search to `CompanionSearchField` (`Key('memory_search_field')`) + 1-click `Clear Filters` pill (`Key('memory_clear_filters_button')`), flip `MemoryItemCard` to **QoL #6 text-first** hierarchy, and replace `TTL 48H LEFT`, `72h episodic buffer`, `Pinned facts & lorebook`, and `Trigger Keywords (Optional Lorebook)` with plain English.
2. **Full-App 100% Lucide & Error Sweep:** Convert the remaining 118 Material `Icons.*` across Chat, Live Voice, Profile Header/Dialogs, Top Header, Studio Inspector, and Shell (294/294 total), and sanitize the remaining 15 raw error leaks in `desktop_chat_controller.dart` (12) and `desktop_studio_controller.dart` (3) via `formatCompanionError(...)`.

### 4.5 Slice 3E — `Ctrl+F` Shortcuts, `--preview-ui` & Visual Evidence
1. **`Ctrl+F` Search Focus (QoL #3):** Add a new `Ctrl+F` shortcut handler in `DesktopShell` that wires `FocusNode` callbacks from `MemoryScreen` (`memory_search_field`) and `SettingsScreen` (`settings_search_input`), and document it in `DesktopShortcutsDialog`.
2. **`--preview-ui` & `visual_evidence_runner.dart`:** Enrich `PreviewUiSeedBundle` (`frontend/flutter/apps/desktop/lib/harness/preview_ui_harness.dart`) with realistic Pass 3 seeded states for Home, Settings (rings + sub-tabs), Schedule, and Memory, and add Pass 3 captures in `frontend/flutter/apps/desktop/lib/harness/visual_evidence_runner.dart` (`1280×800` Light/Dark + `1024×640` `XXL (1.46×)`).

---

## 5. TDD Implementation Sequence

1. **Slice 3A:** Write/update tests for 6-row Settings sidebar + sub-tab routing, collapsed-default `LiveAppearancePreview` + toggle, 4 Appearance sub-tabs, and Reset Appearance dialog + toast → implement Slice 3A → run targeted Settings tests.
2. **Slice 3B:** Write/update tests for Circular Resource Rings, Runtime sub-tab de-duplication, `profile_access_card` dark-mode tokens, `CompanionToggle`/`CompanionSlider`, consumer copy, and sanitized errors → implement Slice 3B → run targeted tests.
3. **Slice 3C:** Write/update tests for Home hero typography, Schedule Inline Quick-Add + enum formatting + toast, and Studio copy → implement Slice 3C → run targeted tests.
4. **Slice 3D:** Write/update tests for text-first `MemoryItemCard`, `CompanionToggle`, `CompanionSearchField` + Clear Filters, and full-app Lucide/error sweeps → implement Slice 3D → run targeted tests.
5. **Slice 3E:** Update `desktop_shell` shortcut tests (`Ctrl+F` on Memory & Settings), enrich `PreviewUiSeedBundle` & `visual_evidence_runner.dart`, run full `flutter analyze` + `flutter test` + Pass 3 visual evidence captures.

---

## 6. Verification Plan & Known Test Safeguards

- **Toast Animation Safeguard:** Any widget test inside `DesktopShell` that triggers a 3s toast activates `_ToastCard`'s `AnimationController.reverse()`. Tests verifying mid-flight toast visibility MUST use `await tester.pump(const Duration(milliseconds: 150))` and MUST NOT call `pumpAndSettle()` (which advances past 3s and auto-dismisses the toast).
- **Existing Test Alignment:**
  - `desktop_appearance_parity_test.dart`: Update test steps to tap `Key('appearance_preview_toggle')` before asserting `'Click to Press'` / `'Pressed State Active'`, tap the 4 Appearance sub-tabs before asserting controls inside each tab, and keep 3-way Color Mode (`System` / `Light` / `Dark`) assertions intact.
  - `desktop_settings_revamp_test.dart`: Preserve `SettingsSectionId` enum, `filterSettingsSections`, and `Key('settings_search_input')`; update sidebar row assertions for the 6 consolidated categories + sub-tab routing and any softened planned/unavailable copy.
  - `desktop_d9_tools_and_kill_switch_test.dart`: Update copy assertions where `D9` / `Risk 0/1/2` jargon is translated to plain English while preserving underlying test keys and safety behavior.
  - `schedule_screen_test.dart`: Update assertions for formatted status/policy labels, `CompanionToggle`, Inline Quick-Add, and mid-flight toast pump timing.
  - `memory_screen_test.dart`: Preserve semantic state labels/test keys while aligning assertions with the text-first `MemoryItemCard` layout, plain-English TTL/tier labels, and `CompanionToggle`.
- **Automated Verification Commands (Phase 2):**
  ```powershell
  flutter analyze
  flutter test
  ```
- **Visual Evidence Gate (Phase 2/3):**
  - Run `flutter test test/visual_evidence_test.dart` (invoking `lib/harness/visual_evidence_runner.dart`) or `flutter run -d windows -t lib/harness/visual_evidence_runner.dart` across Pass 3 Home, Settings, Schedule, and Memory screens at `1280×800` (Light & Dark) and `1024×640` with `XXL (1.46×)` text scale, confirming zero `RenderFlex` overflow errors.

---

## 7. Risks, Rollback & Stop Conditions

- **Risk 1 (`settings_runtime_section.dart` 2,821 lines):** Accidental alteration of runtime start/stop/health polling state machine while splitting across 3 sub-tabs. *Mitigation:* Restrict edits strictly to presentation layout, `LucideIcons`, sub-tab visibility, and `formatCompanionError`.
- **Risk 2 (Test Breakage from 6-Row Consolidation, Sub-Tabs & Copy):** *Mitigation:* Explicit test updates in `desktop_appearance_parity_test.dart`, `desktop_settings_revamp_test.dart`, `desktop_d9_tools_and_kill_switch_test.dart`, `schedule_screen_test.dart`, and `memory_screen_test.dart` are planned upfront in Section 6.
- **Stop Conditions:** Escalate to the Human Owner before proceeding if any change requires modifying `backend/`, `packages/companion_api/`, `pubspec.*`, or bundled character art.
