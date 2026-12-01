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

Complete the third and final UI/UX overhaul pass for the Flutter Desktop app (`frontend/flutter/apps/desktop/`), elevating **Settings**, **Schedule**, and **Memory** to the same calm, consumer-friendly, Lucide-unified standard established in Passes 1 and 2 across **Home**, **Chat**, and **Studio**, while delivering 7 high-impact Quality-of-Life (QoL) improvements and verifying zero-overflow responsiveness across all 6 navigation tabs.

### 1.1 Approved Scope (Slices 3A–3E)
- **Slice 3A — Settings Shell, Sidebar Cleanup, Reset Confirmation & 4-Tab Appearance:**
  - Remove `AVAILABLE` badge spam from 9/10 rows in `SettingsSidebar`; keep only a subtle muted pill for unimplemented/planned sections and soften `SettingsPlannedSection` copy.
  - Replace the raw `TextField` in `SettingsSidebar` with `CompanionSearchField` (preserving `Key('settings_search_input')`) and register `Ctrl+F` focus support.
  - Organize `SettingsAppearanceSection` into **4 calm sub-tabs** (`Theme`, `Backdrop & Glass`, `Text & Layout`, `Motion & Effects`) while preserving Instant-Apply.
  - Collapse `LiveAppearancePreview` **by default** into a sleek 1-row summary bar showing live values (`Theme`, `Opacity %`, `Blur px`, `Text Size`) and a **`Show Preview` / `Hide Preview`** toggle (`Key('appearance_preview_toggle')`) that expands the interactive glass & button preview card on demand.
  - **QoL #4:** Add a **Reset Appearance** action with a confirmation dialog (`Reset Appearance?`) and a 3-second Top-Center `CompanionToastSeverity.success` toast upon reset.
- **Slice 3B — Remaining 9 Settings Sections (Consumer Copy, Lucide Icons, Collapsible Diagnostics, Error Formatting):**
  - Unify **99** Material `Icons.*` references to `LucideIcons.*` across the remaining Settings files.
  - Rewrite developer/architecture jargon into plain consumer English across `settings_section.dart`, `settings_tools_section.dart` (D9 / Risk 0-1-2 policy explanations), `settings_voice_section.dart` (STT/VAD/TTS/WASAPI readiness labels), `settings_storage_section.dart`, `settings_runtime_section.dart`, `settings_performance_section.dart`, `settings_general_section.dart`, `settings_notifications_section.dart`, `settings_profiles_section.dart`, and `settings_planned_section.dart`.
  - **QoL #5:** Tuck raw technical diagnostics (PID, port, VRAM numbers, raw engine/runtime metadata) inside collapsible **Technical Details** / **Advanced** expansion panels while keeping `settings_runtime_section.dart` state-machine transitions strictly surgical.
  - Fix remaining raw `e.toString()` / `$e` error leaks in `settings_general_section.dart`, `settings_performance_section.dart`, `settings_runtime_section.dart`, and `settings_storage_section.dart` using `formatCompanionError(...)`.
- **Slice 3C — `ScheduleScreen` & `NotificationBacklogDrawer` (Lucide Icons, Consumer Copy, Inline Quick-Add, Subtle Success Toasts):**
  - Unify **57** Material `Icons.*` references to `LucideIcons.*` across `schedule_screen.dart` (33), `notification_backlog_drawer.dart` (8), `schedule_sidebar.dart` (7), `quiet_hours_card.dart` (5), and `schedule_edit_dialogs.dart` (4).
  - Replace robotic/placeholder empty and disconnected copy with `CompanionEmptyState` and calm consumer language.
  - Fix remaining raw error leaks (`quiet_hours_card.dart` ×1, `schedule_edit_dialogs.dart` ×1) via `formatCompanionError(...)` (`desktop_schedule_controller.dart` already delegates `_formatError` to `formatCompanionError`).
  - **QoL #1:** Add an **Inline Quick-Add Task Bar** in `Schedule > Tasks` (`Key('schedule_quick_add_field')` + `Key('schedule_quick_add_submit')`) so users can create a task in one Enter press without opening a modal.
  - **QoL #2:** Emit subtle 3-second Top-Center `CompanionToastSeverity.success` toasts via `CompanionToastScope.maybeOf(context)` on key Schedule mutations (quick-add task, task toggle/delete, quiet hours save, reminder actions).
- **Slice 3D — `MemoryScreen` (Calm Card Hierarchy, Lucide Icons, `CompanionToggle`, Search & Clear Filters):**
  - Unify **20** Material `Icons.*` references to `LucideIcons.*` across `memory_item_card.dart` (6), `memory_screen.dart` (4), `memory_conflict_banner.dart` (4), `memory_filter_bar.dart` (3), and `memory_tier_sidebar.dart` (3).
  - Swap the raw Material `Switch` for `Auto-Extract Facts` to `CompanionToggle`.
  - Upgrade `MemoryFilterBar` search to `CompanionSearchField` (`Key('memory_search_field')`) and add a **1-click Clear Filters** pill (`Key('memory_clear_filters_button')`) when search or non-default filters are active.
  - **QoL #6:** Flip `MemoryItemCard` visual hierarchy so the **memory statement text comes first**, with calm metadata underneath, reserving colored status pills only for actionable/notable states (`Needs Review`, `Conflict`, `Expires…`, and Core `★`), and replace techy tier subtitles in `MemoryTierSidebar` with plain English.
- **Slice 3E — Global `Ctrl+F` Search Focus, `--preview-ui` Enrichment & Pass 3 Visual Evidence:**
  - **QoL #3:** Add a new `Ctrl+F` shortcut in `DesktopShell` (and document it in `DesktopShortcutsDialog`) that focuses the active tab's search input on **Memory** (`memory_search_field`) and **Settings** (`settings_search_input`).
  - **QoL #7 (Integrated across 3A–3D):** Complete the remaining **176** Material `Icons.*` → `LucideIcons.*` unifications and **7** UI-facing raw error string cleanups across Schedule and Settings.
  - Enrich `PreviewUiSeedBundle` (`frontend/flutter/apps/desktop/lib/harness/preview_ui_harness.dart`) with realistic Pass 3 seeded states for Settings, Schedule, and Memory, add Pass 3 captures to `frontend/flutter/apps/desktop/lib/harness/visual_evidence_runner.dart`, and verify Light/Dark + `1024×640` `XXL (1.46×)` zero-overflow across all 6 tabs.

### 1.2 Explicit Out-of-Scope Boundaries
- **Zero edits** to `backend/`, database migrations, `packages/companion_api/`, `android/`, `frontend/web/`, or `pubspec.*`.
- **Zero edits** to bundled character art (`assets/studio/` or character illustration assets) — explicitly deferred to a separate **Art Pass**.
- **No** alteration of `settings_runtime_section.dart` lifecycle/process state-machine logic; only presentation, copy, Lucide icons, collapsible diagnostics, and error formatting.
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
| **3A: Settings Shell & Appearance** | `settings_screen.dart`, `settings_sidebar.dart`, `settings_planned_section.dart`, `settings_appearance_section.dart`, `live_appearance_preview.dart` | 3 (sidebar/planned) + `0` needed in appearance (already Lucide) | 0 | Drop `AVAILABLE` spam, `CompanionSearchField`, 4 Appearance sub-tabs, collapsed-default summary bar + `Show Preview` toggle, Reset Appearance dialog + 3s toast |
| **3B: Other 9 Settings Sections** | `settings_section.dart`, `settings_tools_section.dart`, `settings_voice_section.dart`, `settings_storage_section.dart`, `settings_runtime_section.dart`, `settings_performance_section.dart`, `settings_general_section.dart`, `settings_notifications_section.dart`, `settings_profiles_section.dart` | 96 | 5 (`general` ×1, `performance` ×1, `runtime` ×2, `storage` ×1) | Lucide icons, consumer copy, collapsible Technical Details panels, `formatCompanionError` |
| **3C: Schedule & Notifications** | `schedule_screen.dart`, `notification_backlog_drawer.dart`, `schedule_sidebar.dart`, `quiet_hours_card.dart`, `schedule_edit_dialogs.dart` | 57 | 2 (`quiet_hours` ×1, `dialogs` ×1) | Lucide icons, `CompanionEmptyState`, consumer copy, Inline Quick-Add Task bar, 3s Top-Center success toasts, `formatCompanionError` |
| **3D: Memory** | `memory_screen.dart`, `memory_tier_sidebar.dart`, `memory_filter_bar.dart`, `memory_item_card.dart`, `memory_conflict_banner.dart` | 20 | 0 | Lucide icons, `CompanionToggle`, `CompanionSearchField` + Clear Filters pill, text-first card hierarchy, plain-English tier subtitles |
| **3E: Shell Shortcuts, Preview & Evidence** | `desktop_shell.dart`, `desktop_shortcuts_dialog.dart`, `lib/harness/preview_ui_harness.dart`, `lib/harness/visual_evidence_runner.dart` | 0 | 0 | New `Ctrl+F` focus wiring for Memory & Settings, enriched `--preview-ui` data, Pass 3 visual capture scenarios |

---

## 4. Detailed Design & Implementation Plan

### 4.1 Slice 3A — Settings Shell & 4-Tab Appearance
1. **`SettingsSidebar` (`settings_sidebar.dart`) & `SettingsPlannedSection` (`settings_planned_section.dart`):**
   - Replace the raw `TextField` with `CompanionSearchField` (preserving `key: const Key('settings_search_input')`, optional `FocusNode` passed from `SettingsScreen`).
   - Remove the green `AVAILABLE` pill (`_buildStatusBadge`) from implemented sections; keep only a muted `Coming Soon` / `Planned` indicator for planned sections (`SettingsPlannedSection` rewritten with calm consumer wording instead of `PLANNED • M5+` / `Architecture Status`).
   - Replace remaining Material `Icons.*` in `settings_sidebar.dart` (3) and `settings_planned_section.dart` (1) with `LucideIcons.*`.
2. **`LiveAppearancePreview` (`live_appearance_preview.dart`):**
   - Add an `expanded` state (default `false` — collapsed by default) toggled by `Key('appearance_preview_toggle')` (`Show Preview` / `Hide Preview`).
   - When collapsed, render a compact 1-row summary bar displaying live current setting chips (`Theme`, `Opacity %`, `Blur px`, `Text Size`) so users immediately see their active state without sacrificing ~320px of vertical space.
   - When expanded, render the full interactive glass & button preview (`Live Appearance & Glass Preview`, `'Click to Press'` / `'Pressed State Active'`, and live optical preview).
3. **`SettingsAppearanceSection` (`settings_appearance_section.dart`):**
   - Organize controls into **4 calm sub-tabs** (`Key('appearance_tab_theme')`, `Key('appearance_tab_backdrop')`, `Key('appearance_tab_text')`, `Key('appearance_tab_motion')`):
     1. **Theme:** Color Mode (`Light` / `Dark`), Accent Color Preset, Custom Accent Color.
     2. **Backdrop & Glass:** Background Presets (`Light Presets`, `Dark Presets`, `Blue Ember`, `Cosmic Mist`, `Custom Image`, `Upload Image File`), plus a collapsible **Fine-Tune Backdrop** disclosure for optical sliders (opacity/blur/overlay).
     3. **Text & Layout:** Text Scale, `Compact Density`, spacing/readability controls.
     4. **Motion & Effects:** `Enhanced (Glass)`, `Reduced (Intensity)`, `Reduced Motion`.
   - Add a **Reset to Defaults** button (`Key('appearance_reset_button')`) in the Appearance header/footer that opens a confirmation dialog (`Reset Appearance?` with `Cancel` and `Reset`), resets appearance preferences on confirm, and shows a 3s Top-Center `CompanionToastSeverity.success` toast via `CompanionToastScope.maybeOf(context)`.

### 4.2 Slice 3B — Remaining 9 Settings Sections
1. **Icon Unification:** Replace all 96 remaining Material `Icons.*` in `settings_section.dart`, `settings_tools_section.dart`, `settings_voice_section.dart`, `settings_storage_section.dart`, `settings_runtime_section.dart`, `settings_performance_section.dart`, `settings_general_section.dart`, `settings_notifications_section.dart`, and `settings_profiles_section.dart` with `LucideIcons.*`.
2. **Consumer Copy & Collapsible Diagnostics (QoL #5):**
   - Rewrite `kSettingsSections` descriptions in `settings_section.dart` to remove internal milestone/policy jargon (`D9 policy`, `fail-closed checks`).
   - In `settings_tools_section.dart`: explain tool permissions in plain user terms (e.g., *Read-Only*, *Ask Before Changing*, *Needs Explicit Approval*) while preserving existing test keys/contracts.
   - In `settings_voice_section.dart`: present *Speech Recognition*, *Voice Detection*, *Voice Output*, and *Audio Device* cleanly while keeping technical model/driver strings inside a collapsible *Technical Details* block.
   - In `settings_runtime_section.dart`, `settings_storage_section.dart`, and `settings_performance_section.dart`: move raw PID, port, VRAM MB, and diagnostic paths into collapsible *Technical Details* / *Advanced* panels without changing any runtime controller state transitions.
3. **Error Sanitization:** Route all 5 raw `_formatError` / `$e` spots through `formatCompanionError(...)`.

### 4.3 Slice 3C — `ScheduleScreen` & `NotificationBacklogDrawer`
1. **Icon & Copy Polish:** Replace all 57 Material `Icons.*` with `LucideIcons.*`; adopt `CompanionEmptyState` for empty schedules/reminders/notifications; soften robotic status banners.
2. **Error Sanitization:** Route both remaining UI-facing raw error spots (`quiet_hours_card.dart` ×1, `schedule_edit_dialogs.dart` ×1) through `formatCompanionError(...)`.
3. **Inline Quick-Add Task Bar (QoL #1):** Add a compact inline bar at the top of `Schedule > Tasks` with `TextField` (`Key('schedule_quick_add_field')`, placeholder e.g. `"Add a task and press Enter..."`) and submit button (`Key('schedule_quick_add_submit')`) wired to the existing task creation controller method.
4. **Subtle Success Toasts (QoL #2):** Trigger 3-second Top-Center `CompanionToastSeverity.success` toasts via `CompanionToastScope.maybeOf(context)` on quick-add, task completion/delete, and quiet-hours save.

### 4.4 Slice 3D — `MemoryScreen`
1. **Icon & Control Polish:** Replace all 20 Material `Icons.*` with `LucideIcons.*`; replace raw `Switch` for `Auto-Extract Facts` with `CompanionToggle`.
2. **Search & 1-Click Clear Filters:** Upgrade `MemoryFilterBar` search to `CompanionSearchField` (`Key('memory_search_field')`) and add a `Clear Filters` pill (`Key('memory_clear_filters_button')`) whenever a search query or non-default filter is active.
3. **Text-First Card Hierarchy (QoL #6):** In `MemoryItemCard`, display the memory statement text **first** at the top of the card, move calm metadata (timestamp, recall count, source) to a secondary footer row, and show colored badges only for notable states (`Needs Review`, `Conflict`, `Expires…`, Core `★`).
4. **Plain-English Tier Subtitles:** Update `MemoryTierSidebar` subtitles (`Knowledge & Profile`, `Long-Term Memories`, `Short-Term Context`) to warm consumer descriptions.

### 4.5 Slice 3E — `Ctrl+F` Shortcuts, `--preview-ui` & Visual Evidence
1. **`Ctrl+F` Search Focus (QoL #3):** Add a new `Ctrl+F` shortcut handler in `DesktopShell` that wires `FocusNode` callbacks from `MemoryScreen` (`memory_search_field`) and `SettingsScreen` (`settings_search_input`), and document it in `DesktopShortcutsDialog`.
2. **`--preview-ui` & `visual_evidence_runner.dart`:** Enrich `PreviewUiSeedBundle` (`frontend/flutter/apps/desktop/lib/harness/preview_ui_harness.dart`) so Settings, Schedule, and Memory render realistic Pass 3 states in `--preview-ui` mode, and add Pass 3 screenshot captures in `frontend/flutter/apps/desktop/lib/harness/visual_evidence_runner.dart` (Light/Dark + `1024×640` `XXL (1.46×)`).

---

## 5. TDD Implementation Sequence

1. **Slice 3A:** Write/update widget tests for collapsed-default `LiveAppearancePreview` + toggle, 4 Appearance sub-tabs, Reset Appearance dialog + toast, and `SettingsSidebar` search/badges → implement Slice 3A → run targeted Settings tests.
2. **Slice 3B:** Update Settings section widget tests (`desktop_settings_revamp_test.dart`, `desktop_settings_test.dart`, `desktop_d9_tools_and_kill_switch_test.dart`) for consumer copy, collapsible diagnostics, and sanitized errors → implement Slice 3B → run targeted tests.
3. **Slice 3C:** Write/update `schedule_screen_test.dart` for Inline Quick-Add Task Bar, Lucide icons, sanitized errors, and subtle success toast → implement Slice 3C → run targeted tests.
4. **Slice 3D:** Write/update `memory_screen_test.dart` for text-first `MemoryItemCard`, `CompanionToggle`, `CompanionSearchField` + Clear Filters, and Lucide icons → implement Slice 3D → run targeted tests.
5. **Slice 3E:** Update `desktop_shell` shortcut tests (`Ctrl+F` on Memory & Settings), enrich `PreviewUiSeedBundle` & `visual_evidence_runner.dart`, run full `flutter analyze` + `flutter test` + Pass 3 visual evidence captures.

---

## 6. Verification Plan & Known Test Safeguards

- **Toast Animation Safeguard:** Any widget test inside `DesktopShell` that triggers a 3s toast activates `_ToastCard`'s `AnimationController.reverse()`. Tests verifying mid-flight toast visibility MUST use `await tester.pump(const Duration(milliseconds: 150))` and MUST NOT call `pumpAndSettle()` (which advances past 3s and auto-dismisses the toast).
- **Existing Test Alignment:**
  - `desktop_appearance_parity_test.dart`: Update test steps to tap `Key('appearance_preview_toggle')` before asserting `'Click to Press'` / `'Pressed State Active'`, and tap the corresponding 4 Appearance sub-tabs (`Theme`, `Backdrop & Glass`, `Text & Layout`, `Motion & Effects`) before asserting controls inside each tab.
  - `desktop_settings_revamp_test.dart`: Preserve `Key('settings_search_input')` and update any planned/unavailable section copy assertions if wording is softened.
  - `memory_screen_test.dart`: Preserve semantic state labels/test keys while aligning assertions with the text-first `MemoryItemCard` layout and `CompanionToggle`.
- **Automated Verification Commands (Phase 2):**
  ```powershell
  flutter analyze
  flutter test
  ```
- **Visual Evidence Gate (Phase 2/3):**
  - Run `flutter test test/visual_evidence_test.dart` (invoking `lib/harness/visual_evidence_runner.dart`) or `flutter run -d windows -t lib/harness/visual_evidence_runner.dart` across Pass 3 Settings, Schedule, and Memory screens at `1280×800` (Light & Dark) and `1024×640` with `XXL (1.46×)` text scale, confirming zero `RenderFlex` overflow errors.

---

## 7. Risks, Rollback & Stop Conditions

- **Risk 1 (`settings_runtime_section.dart` 2,821 lines):** Accidental alteration of runtime start/stop/health polling state machine. *Mitigation:* Restrict edits strictly to presentation wrappers, `LucideIcons`, collapsible *Technical Details*, and `formatCompanionError`.
- **Risk 2 (Test Breakage from Sub-Tabs & Collapsed Preview):** *Mitigation:* Explicit test updates in `desktop_appearance_parity_test.dart` and `memory_screen_test.dart` are planned upfront in Slice 3A/3D.
- **Stop Conditions:** Escalate to the Human Owner before proceeding if any change requires modifying `backend/`, `packages/companion_api/`, `pubspec.*`, or bundled character art.
