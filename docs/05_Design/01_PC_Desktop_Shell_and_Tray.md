# PC Desktop Shell & System Tray Design

> **Document Role:** UX/UI presentation and interaction design specification.<br>
> **Status:** Active Baseline (PC V1).<br>
> **Normative Architectural Authority:** [`docs/04_Architecture/04_Infrastructure/windows-host-and-notifications.md`](../04_Architecture/04_Infrastructure/windows-host-and-notifications.md), [`ADR-0017`](../04_Architecture/decisions/ADR-0017-flutter-production-windows-client.md).

---

## 1. Overview & Shell Philosophy

The PC V1 companion experience is anchored by a native Windows Flutter desktop application. The desktop shell provides:
1. A distraction-free, elegant primary window for conversation, memory management, schedule coordination, and settings.
2. A persistent Windows System Tray icon ensuring the companion remains accessible, displays real-time runtime status, and clearly conveys the core lifecycle invariant: **"Quit UI != Stop Runtime"**.

---

## 2. Window Framing & Navigation Layout

### 2.1 Window States & Sizing
- **Initial Launch & Default Restore Size:** Launches maximized (`SW_SHOWMAXIMIZED`) on Win32 desktop while preserving an adaptive **1280 × 800** centered Restore-Down fallback (`16:10` / widescreen friendly across `1600×900` and `1920×1080` displays).
- **Minimum Resolution:** 1024 × 640 (verified at OS `1.2x` and `1.3x` text scaling without overflow).
- **Centered Wide Settings Workspace:** Settings content constrains inner two-column / pane width to a centered **`1280px`** max-width inside scrollable space on ultrawide and fullscreen displays.
- **Window Controls:** Custom title bar adhering to Windows 11 Fluent design principles, including minimize, maximize/restore, and close buttons.
- **Close Action Behavior:** Clicking the title bar close button (`×`) minimizes/hides the window to the System Tray. A subtle toast or first-run tooltip explains: *"AI Companion is still running in your system tray to deliver scheduled reminders and alarms."*

### 2.2 Top Utility Header & Primary Navigation Rail
The desktop shell pairs a **`56px` glass `DesktopTopHeader`** (clamped `maxScaleFactor: 1.15` for text-scale resilience) with a smooth **`180ms` animated collapsible `DesktopNavigationRail`** (`240px` expanded / `72px` collapsed, switching to compact icon tiles during collapse transitions) using crisp `lucide_icons_flutter` iconography:
- **Top Glass Header (`56px`, `DesktopTopHeader`):** Displays the active model pill (deep-linking to Runtime & Models Settings), Performance Mode quick selector pill, Quiet Hours badge, microphone privacy pill (glowing amber `Mic Active` label `shell_mic_privacy_indicator` down to `innerWidth >= 460`, or clickable `Audio Muted · Unmute` pill `shell_mic_muted_indicator`), Global Kill Switch control whenever `DesktopToolPolicyController` is wired, Notification Backlog bell button, active Profile Switcher chip, live runtime connectivity indicator, and a 1-click Light/Dark quick theme toggle.
- **Navigation Rail Header:** Companion emblem, brand title, and collapse/expand toggle button (omitting legacy placeholder `M3` badges).
- **Navigation Items (6 Destinations):**
  1. **Home:** Default landing daily dashboard (`DesktopNavDestination.home`) displaying context-aware greeting hero, active companion/model identity, live 2×2 summary cards (*Next Up*, *AI Companion*, *Today*, modular *Memory & Knowledge* highlight slot), and *Quick Actions* strip. Cold launch, full restart, and Windows boot open on **Home**; hiding/minimizing to the System Tray and restoring preserves whichever active destination was open.
  2. **Chat:** Primary conversational interface integrating text, media attachments, Welcome starter prompt chips, hover/focus-reveal Quick Actions (*Copy* / *Bookmark*), floating Scroll-to-Bottom control, Composer mic Dictate button, Header `Live Voice` & `Auto-Read` toggles, inline `LiveVoiceStagePanel` overlay, and per-message `Read Aloud / Stop` controls.
  3. **Schedule:** Tasks, Reminders, Alarms, and daily Routines.
  4. **Memory:** User-visible memory browser, fact verification, and forgetting controls.
  5. **Studio:** Two-Mode Character Studio (Showcase/Roster & Edit/Create inspector with traits, lore, custom 2D/GIF avatar, independent backdrops, and per-character TTS voice selection & preview).
  6. **Settings:** Responsive two-column categorized settings workspace (`1280px` centered max-width) featuring live sidebar search, active `AVAILABLE` sections (*Appearance*, *General & Lifecycle*, *Notifications & Quiet Hours*, *Profiles & Privacy*, *AI Runtime & Models*, *Storage & Diagnostics*, *Tools & Safety*, *Voice & Audio*, *Performance & Gaming*), and truthful `PLANNED` milestone tabs (*Network & Mesh* M5+), without duplicating window-exit or hide-to-tray action buttons inside Settings.
- **Sticky Quick-Jump Pill (`GlobalAskPill`):** Anchored at bottom-center (`Ask <Character> [/]`, falling back to `Ask Companion` when offline/unassigned) across non-Chat tabs (hidden in Chat and Studio Edit Mode), paired with `76px` (`kGlobalAskPillBottomInset`) scroll clearance on scrollable workspaces and right-dock offset in Studio Showcase mode.
- **Rail Footer:** Compact **Shortcuts `[?]`** trigger (opening `Ctrl+/` keyboard & mouse reference modal when expanded) paired with a persistent **`⏻` Power Menu** (standalone icon when collapsed) providing global access to **Minimize to System Tray**, **Close & Startup Settings...** (deep-linking to `Settings -> General & Lifecycle`), and **Exit Companion**. Live runtime connection status resides solely in the utility top header (`Runtime: Connected`).
- **Unified Top-Center Transient Toasts (`CompanionToastOverlay`):** Floating top-center glass notices (`3s` info/success, `4s` warning/error) with a subtle bottom sliding progress bar (pauses on hover, no numeric countdown text), optional `Retry` / `Unmute` / `Open Settings` action, and plain-English consumer error formatting (`formatCompanionError`) unifying Chat, Voice, Schedule, Studio, and Memory transient feedback without inline composer clutter.

---

## 3. Windows System Tray Integration

### 3.1 Tray Icon Appearance
- **Normal State:** Companion icon with a subtle status pip.
- **Low-Impact / Gaming Mode:** Muted icon with a discrete feather or shield pip.
- **Muted Audio State:** Icon with a discrete mute slash.
- **Disconnected / Offline:** Grayscale icon with warning indicator.

### 3.2 System Tray Context Menu (Right-Click) & Lifecycle Distinctions
The system tray menu explicitly opens on both left-button release and right-button click (`onTrayIconRightMouseDown` -> `popUpContextMenu()`) and retains **Mute Audio** check state across periodic `updateRuntimeStatus()` refreshes, strictly distinguishing three distinct lifecycle concepts:
1. **Open AI Companion** *(Default click / double-click action)* — Restores and focuses the main window.
2. **Hide to System Tray** — Minimizes/hides the desktop UI window to the system tray. Both the Flutter UI process and the Local AI Runtime host process remain active and executing.
3. **Emergency Stop Tools / Tools Killed** — Immediately engages the persistent Global Tool Kill Switch (`POST /api/v1/tools/kill-switch`); disabled once engaged until reset in Settings under local Host Admin authority.
3. **Active Profile:** Shows current profile name with quick flyout to switch profiles.
4. --- (Separator) ---
5. **Mute Audio (`Ctrl+Shift+M` / `F8`):** Immediate hard-mute toggle to silence OS microphone capture (pausing active Live Voice capture in-place without closing the session), flush speech playback, and mute chime alerts.
6. **Performance Mode:** Quick toggle (`Normal` / `Low-Impact` / `Auto`).
7. --- (Separator) ---
8. **Runtime Status:** Informational label (e.g., *"Runtime: Active (PID 14220)"* or *"Runtime: Remote Host"*).
9. **Quit UI Only (Developer Test Only):** Exits or terminates the Flutter UI desktop process only. The Local AI Runtime host process survives independently and continues executing in the background ("Quit UI != Stop Runtime").
10. **Exit Companion (`PC-HOST-005` Planned):** Triggers explicit confirmation dialog: *"Exit Companion will stop the AI Companion and all scheduled reminders and alarms on this PC. Continue?"*. Upon user confirmation, it gracefully and securely stops the Flutter UI, the verified Local AI Runtime host, and its owned local inference engine (`llama-server.exe`). *(Note: Disabled in M2-H1 with label "Exit Companion (Full Shutdown - Planned PC-HOST-005)" until dedicated local host administration authority is delivered in PC-HOST-005).*

---

## 4. Visual Design Identity & Invariants

### 4.1 Approved Product Design Language & Appearance Engine
The approved visual design language across the companion ecosystem is:
**Neumorphism + Glassmorphism / Liquid Glass + Minimalism**, maintaining strict visual parity with the primary `frontend/web/` reference implementation:

- **Shared Design System & Cached Mica Glass Engine (`companion_design`):** Uses crisp `lucide_icons_flutter` icons, a subtle `6px` pill `ScrollbarThemeData`, cached Mica glass (`CompanionMicaScope` + `CompanionMicaBackdrop` baking one downsampled `<= 420px` pre-blurred/pre-saturated wallpaper `ui.Image` with `TileMode.clamp` so `SoftGlassPanel` and `NeumorphicSurface(glass)` composite aligned slices via `drawImageRect` without live per-frame `BackdropFilter` passes across workspaces; `useLiveBackdropFilter: true` reserved for transient floating overlays over scrolling text), `NeumorphicSurface` (`_AnimatedDecoratedBox` without extra border padding distortion), keyboard focus rings (`FocusableActionDetector`), and reusable Web-parity primitives (`CompanionButton`, `CompanionCard`, `CompanionBadge`, `CompanionToggle`, `CompanionSlider`, `CompanionSearchField`, `CompanionTextField`, `CompanionEmptyState`, `CompanionSectionHeader`).
- **Atmospheric Wallpaper & 8-Section Appearance Parity (`CompanionBackgroundLayer`, `SettingsAppearanceSection`, `LiveAppearancePreview`):** Persists full `AppearanceConfig` in `client_settings.json` (`DesktopClientSettings`) supporting Color Mode (*System* / *Light* / *Dark*), 8 curated Light/Dark mesh presets, 3 pure-Dart procedural sample scenes, custom local images selected via native Win32 COM picker (`WindowsShellChannel` `filterPreset: "images"`, strict security & `20 MiB` file-size validation), multi-stop custom gradients, solid color washes, brightness/saturation/blur/overlay scrim optical tuning, Frosted Glass presets (*Clear* / *Balanced* / *Frosted* / *Custom* blur, opacity, tint, saturation), Accent Palettes (*Ocean Sky*, *Cobalt Indigo*, *Emerald Teal*, *Amethyst Violet*, plus custom accent `#hex` picker), global **Text Size Presets** (`TextSizePreset`: *Small* `0.95×`, *Medium* `1.05×` default, *Large* `1.18×`, *XL* `1.32×`, *XXL* `1.46×`), Effect Intensity (*Minimal* / *Standard* / *Lush*), Interface Density (*Compact* / *Comfortable* / *Spacious*), Animation Preference (*None* / *Reduced* / *Normal* / *Smooth*), Reset to Defaults, and real-time `LiveAppearancePreview`.
- **Debug & Profile `--preview-ui` Visual Inspection Harness:** Non-release builds (`!kReleaseMode`, supporting both Debug and AOT Profile modes) support `--preview-ui` (`PreviewUiApp` with `PreviewOfflineCompanionClient` + `PreviewUiSeedBundle` and `PreviewInMemoryClientSettings`) so all desktop tabs (*Home*, *Chat*, *Schedule*, *Memory*, *Studio*, *Settings*), shortcuts, and appearance combinations can be verified interactively without launching Python/LLM services.

### 4.2 Theme, Low-Impact, Keyboard & Pointer Ergonomics Invariants

- **System Theme Synchronization:** Automatic switching between Windows Dark Mode and Light Mode based on OS preference, with synchronized instant `MaterialApp` theme token updates (`themeAnimationDuration: Duration.zero`) paired with smooth surface transitions.
- **Low-Impact Visual Yield (`lowImpactVisualYield`):** Automatically bypasses expensive `BackdropFilter` blur layers and continuous backdrop transitions during Low-Impact / Gaming Mode to keep GPU frame overhead minimal while maintaining legible contrast borders.
- **OS Accessibility Overrides, Keyboard Shortcuts, Floating Toasts & Browser-Style Autoscroll:** Honors `MediaQuery.disableAnimations` and Windows High Contrast (`MediaQuery.highContrast`) at the shell layer alongside full keyboard focus traversal (`Tab` / `Shift+Tab`), app-wide `HardwareKeyboard` shortcuts (`Ctrl+1..6`, `Ctrl+B` rail collapse toggle, `Ctrl+N` jump to Chat + new conversation, `Ctrl+/` toggles the `showDesktopShortcutsDialog` reference card, `Ctrl++`/`-`/`0` global text size step/reset, modifier-free `/` jump to Chat & focus composer, `Ctrl+H`, `Ctrl+Shift+V`, `Ctrl+Alt+V`, `Ctrl+Shift+M`, `F8`, `Right Alt`, `Ctrl+,`, and `Esc` to dismiss open dialogs, drawers, floating toasts, active Chat generation, or Studio Edit mode without minimizing/hiding the window to tray), an **Option 1A Navigation Rail Footer** (`Shortcuts [?]` + Power menu when expanded, collapsing to Power-only in compact rail mode), **`DesktopAutoScrollOverlay`** (browser-style click-once middle-mouse autoscroll + hold-drag fallback with `12px` deadzone, on-demand `Ticker`, `Esc`/click cancel, `Shift+Wheel` horizontal scroll, and `DesktopAutoScrollIgnoreScope` exclusion for interactive Studio stages), and Top-Center **`CompanionToastOverlay`** (`Info` / `Success` 3s, `Warning` / `Error` 4s auto-dismiss via sliding bottom progress bar with pause-on-hover and zero numeric timer, manual dismiss, and optional Retry / Unmute / Open Settings actions for transient notices).

---

## 5. Desktop Conversation Experience & Chat Quality Design (`PC-CLIENT-006` / `PC-CLIENT-010`)

### 5.1 Chat Composer & Keyboard Interactions
- **Enter vs. Shift+Enter Semantics:** Pressing `Enter` in the chat input well submits the active message draft. Pressing `Shift+Enter` inserts a soft newline, allowing comfortable authoring of multiline prompts without premature submission.
- **Draft Persistence:** Unsent input text drafts persist locally across conversation switching and window minimization.
- **Asynchronous Scroll Restoration:** Scroll restoration is layout-aware. When opening a conversation or navigating between Chat and Settings, the viewport awaits authoritative message population and layout completion before applying scroll restoration, guaranteeing that reading positions in long conversation histories (30+ messages) are never jumpily overwritten.

### 5.2 Wide Markdown Tables
- **Horizontal Scrollbar:** Wide Markdown tables rendered in `AssistantMarkdownView` (via `_MarkdownTableWidget`) include a visible, interactive horizontal `Scrollbar` with `thumbVisibility: true`.
- **Gesture Support:** Supports mouse drag, trackpad pan, and horizontal wheel scrolling through explicit `ScrollConfiguration` configuration.
- **Cell Width Constraints:** Table cells enforce bounded width constraints (`minWidth: 80, maxWidth: 360`) with word-wrapping, preventing wide tables from clipping, overflowing message bubble bounds, or corrupting desktop layouts on compact viewports (1024×640).

### 5.3 Professional Mathematical Typesetting & LaTeX Syntax
- **Rendering Engine:** Mathematical expressions are rendered using `flutter_math_fork` (`SelectableMath`), delivering textbook-grade typography for scientific and mathematical formulations.
- **Supported Delimiters:**
  - **Display Math:** `\[ ... \]` and `$$ ... $$` (rendered centered with horizontal scroll capacity for long equations).
  - **Inline Math:** `\( ... \)` and `$...$`.
- **Supported Syntax:** Standard LaTeX math syntax including fractions (`\frac{a}{b}`), definite/indefinite integrals (`\int_{a}^{b}`), limits (`\lim_{x \to \infty}`), summations (`\sum`), text annotations (`\text{...}`), square roots, matrices, and greek symbols.
- **Copy & Inspection:** The raw LaTeX source remains accessible via selection and copy actions.
- **Code Block Isolation:** Fenced code blocks with language tags (e.g. ` ```latex `) remain literal code blocks and are never converted to math widgets.
- **Graceful Fallback:** Syntax errors or unsupported TeX commands fall back cleanly to formatted monospace text without throwing exceptions or corrupting adjacent message flow.

### 5.4 Global Text Size Presets (`TextSizePreset`)
- **Preset-Only Scaling:** Application-wide typography scales across five curated accessibility presets defined in `companion_design` without exposing arbitrary raw font size inputs: **Small (`0.95×`)**, **Medium (`1.05×`, Default)**, **Large (`1.18×`)**, **XL (`1.32×`)**, and **XXL (`1.46×`)**.
- **Keyboard & Pointer Controls:**
  - `Ctrl + =` / `Ctrl + +`: Step to next larger global `TextSizePreset`.
  - `Ctrl + -`: Step to next smaller global `TextSizePreset`.
  - `Ctrl + 0`: Reset global text size to default **Medium (`1.05×`)**.
  - `Ctrl + Mouse Wheel` (inside **Chat**): Zooms **only the conversation transcript** (`0.85×–1.50×`, revealing a clickable reset pill while zoomed) without scaling chrome or scrolling messages.
  - Interactive 5-pill **Text Size** selector in *Settings -> Appearance* with live badge preview.
- **Chrome Clamp Invariant:** Global `MediaQuery` `TextScaler.linear(config.textSize.scaleFactor)` scales workspace content uniformly, while the `56px` `DesktopTopHeader` utility strip clamps scaling via `MediaQuery.withClampedTextScaling(maxScaleFactor: 1.15)` so header pills remain single-row without clipping at `1024×640`.
- **Persistence:** Persisted across restarts in `%LOCALAPPDATA%\AI Companion\client_settings.json` inside `AppearanceConfig.textSize` (with environment/custom-path overrides honored).

### 5.5 Generation Limits & Continuation Turns
- **Truthful Finish Reason Propagation:** The full generation pipeline (inference engine $\rightarrow$ provider $\rightarrow$ orchestrator SSE $\rightarrow$ Flutter client) preserves and propagates genuine completion reasons (`stop`, `length`, `cancelled`, `error`).
- **Terminal Status vs. Client Interrupted State:** Backend terminal statuses persisted in SQLite are `"completed"`, `"length"`, `"cancelled"`, or `"failed"` (`"streaming"` placeholder during turn generation). If an active SSE stream drops unexpectedly or transport disconnects before the terminal `done` event is received, Flutter transitions the in-memory client turn to a client-side transient `"interrupted"` state without falsely claiming successful completion.
- **Generation Limit Indicator:** When a response ends because the model reached its allocated output token limit (`finish_reason == "length"`), the UI displays a clear, non-intrusive status banner below the message bubble: *"Response reached generation limit"*.
- **Continuation Turn Action:** A `"Continue response"` button is rendered alongside the limit indicator. Activating it submits an explicit follow-up prompt (`"Continue"`) as a new conversation turn, seamlessly continuing the generated content without modifying past turn history.

### 5.6 Settings Model Management & Truthful Unload (`PC-CLIENT-010`)
- **Explicit Model Unload Control:** The Settings screen provides an *"Unload Model / Free VRAM"* button under the Active Model card whenever a model is resident in memory.
- **Generation Protection:** The unload action is disabled and blocked while active generation is in progress, preventing race conditions.
- **Truthful Unload Verification:** Activating unload calls authenticated `POST /api/v1/models/unload`. The backend returns `409 Conflict` if the provider is busy and `500 Internal Server Error` if unload fails or the model remains loaded. Flutter verifies that `status.model_loaded == false` before announcing success (`"Model unloaded successfully."`).
- **No Unevidenced VRAM Claims:** UI feedback truthfully reports model unload without claiming exact byte-for-byte VRAM reclamation without diagnostic hardware hooks.
- **Configuration Preservation:** Unloading a model evicts resident weights from memory while preserving saved model selection in `host_config.json`, allowing instant reload on demand.
- **Deferred Target Capabilities:** Hardware-aware dynamic memory budgeting formulas (e.g. 50% dedicated VRAM ceiling) and automated model recommendation algorithms remain target capabilities tracked under `PC-CLIENT-010` and are not currently enforced in code.

### 5.7 Remaining Chat UX Items (`PC-CLIENT-006` Follow-Up Status)
- **Visible Horizontal Scrollbar for Fenced Code Blocks (Delivered in Pass 2):** `_CodeBlockWidget` renders a dedicated disposed horizontal `ScrollController` paired with a visible `Scrollbar(thumbVisibility: true)` matching `_MarkdownTableWidget`.
- **Improved Model-Generated Mathematical Presentation:** Remains a future prompt/render refinement while strictly preserving the invariant that fenced literal code blocks (` ```latex `) are never converted into math widgets.
