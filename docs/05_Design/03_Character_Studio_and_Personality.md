# Character Studio & Personality Design

> **Document Role:** UX/UI presentation and interaction design specification.  
> **Status:** Active Baseline (PC V1 — Pass 2 Two-Mode Game Studio Implemented & Automated-Verified).
> **Normative Architectural Authority:** [`docs/04_Architecture/01_Domains/characters-personality-and-emotion.md`](../04_Architecture/01_Domains/characters-personality-and-emotion.md), [`ADR-0012`](../04_Architecture/decisions/ADR-0012-d11-persona-and-state-separation.md).
> **Primary Implementation Components:** [`StudioScreen`](../../frontend/flutter/apps/desktop/lib/screens/studio_screen.dart), [`DesktopStudioController`](../../frontend/flutter/apps/desktop/lib/features/studio/desktop_studio_controller.dart), [`CharacterStagePresenter`](../../frontend/flutter/apps/desktop/lib/features/studio/character_stage_presenter.dart), [`CharacterShowcaseStage`](../../frontend/flutter/apps/desktop/lib/features/studio/character_showcase_stage.dart), [`StudioBackdropLayer`](../../frontend/flutter/apps/desktop/lib/features/studio/studio_backdrop_layer.dart), [`StudioLibraryPanel`](../../frontend/flutter/apps/desktop/lib/features/studio/studio_library_panel.dart), [`StudioInspectorPanel`](../../frontend/flutter/apps/desktop/lib/features/studio/studio_inspector_panel.dart), [`ChatScreen`](../../frontend/flutter/apps/desktop/lib/screens/chat_screen.dart), and [`DesktopChatController`](../../frontend/flutter/apps/desktop/lib/features/chat/desktop_chat_controller.dart).

---

## 1. Overview & Studio Philosophy

Character Studio is the dedicated, immersive creative workspace where users craft, tune, and personalize their companion's persona, conversational style, and expressive behavior on Windows Desktop.

The user experience follows a two-mode character customization presentation inspired by modern character-centric games:
- An unobstructed, spacious **Character Showcase Stage** occupies the open viewport with zero left inner sidebar.
- A calm top-left **Read-Only Status HUD** displays the character's identity badge, live mood intensity, voice assignment, and style tone summary above a subtle **Ambient Mood Halo** (`<= 25%` opacity, yielding cleanly under Low-Impact mode).
- A single floating translucent **Soft-Glass Right Dock** switches cleanly between **Showcase / Roster Mode** (default character & starter template browsing) and **Edit / Create Mode** (`1.0x -> 1.18x` smooth stage zoom-in with `← Back to Roster` unsaved-changes protection).
- **Independent Stage Backdrops & Custom 2D/GIF Avatars:** Users may assign per-character 2D static PNG/JPG/WebP/BMP or animated GIF portraits and select Studio backdrops (*Preset*, *Custom* photo, or *Match App* global wallpaper) with a *Backdrop Dim* slider and nested `CompanionMicaScope` glass compositing.

### Core Architectural Separation
The design strictly reflects the D11 architectural model:
1. **Character Templates:** Read-only system distributions packaged with the application or seeded via migrations (`character_templates` table).
2. **Character Instances:** Mutable, profile-owned companion personas customized by the user (`character_instances` table).
3. **Immutable Neutral Assistant Fallback:** Built-in unalterable baseline (`is_neutral_fallback = True`, all traits strictly `NULL`).

### Current Scope & Non-Claims
- **Current Visual Scope:** 2D static PNG/JPG/WebP/BMP & animated GIF portraits alongside bundled high-resolution 32-bit transparent RGBA PNG assets (`assets/studio/`) and procedural fallback rendering.
- **Future Renderer Boundary:** The stage architecture isolates visual asset loading through [`CharacterStagePresenter`](../../frontend/flutter/apps/desktop/lib/features/studio/character_stage_presenter.dart) and surfaces explicit *Post-V1* capability indicators for **Live2D** and **3D VRM**, preserving the clean boundary for future rendering runtimes. No live 3D rendering, mesh deformation, physics, or skeletal rigging is implemented in PC V1.
- **Stylistic Guidance Non-Claim:** Personality trait sliders modulate prompt framing and stylistic tone instructions; they guide phrasing preferences and conversational delivery, but **do not guarantee a particular LLM response** or override model safety alignments.
- **Deferred Subsystems:** Persistent emotional decay cadence tuning, multi-expression sprite packs, and relationship progression mechanics remain outside Pass 2 scope.

---

## 2. Two-Mode Game Studio Layout & Primary Panels

The Character Studio (`StudioScreen`) coordinates layers into two clean modes sharing one full-bleed stage (`StudioBackdropLayer` + nested `CompanionMicaScope` whenever a non-*Match App* Studio backdrop is active):

```text
┌────────────────────────────────────────────────────────────────────────┐
│ StudioBackdropLayer (Preset / Custom Photo / Match App + Backdrop Dim) │
│                                                                        │
│  ┌─────────────────────┐                            ┌────────────────┐  │
│  │ Read-Only Status HUD│                            │ SoftGlass      │  │
│  │ • Name & Active Pill│   CharacterShowcaseStage   │ Right Dock     │  │
│  │ • Live Mood & Voice │   (Open 1.0x Showcase /    │ Mode 1: Roster │  │
│  └─────────────────────┘    1.18x Edit Zoom + Halo) │   OR           │  │
│                                                     │ Mode 2: Inspect│  │
│                             [ Ask Companion / ]     │   (← Back)     │  │
│                           (hidden in Edit Mode)     └────────────────┘  │
└────────────────────────────────────────────────────────────────────────┘
```

### 2.1 Studio Backdrop Layer (`StudioBackdropLayer`)
- Supports three backdrop modes persisted in `client_settings.json` (`StudioMediaConfig`):
  - **Preset:** Full-content-area thematic imagery (`Cozy Studio`, `Cyber Lounge`, `Twilight Balcony`, `Minimalist Vault`) with [`StudioAtmospherePainter`](../../frontend/flutter/apps/desktop/lib/features/studio/studio_backdrop_layer.dart) gradient fallback.
  - **Custom:** Local backdrop image selected via Win32 COM picker (`filterPreset: "images"`, decoded bounded via `ResizeImage(..., width: 1920)`, disallowing animated GIFs).
  - **Match App:** Yields directly to the shell's global `CompanionBackgroundLayer` wallpaper.
- **Backdrop Dim & Contrast Scrim:** Continuous dim slider (`0.00..0.75`) pairs with nested `CompanionMicaScope` so right-dock controls stay crisp across light and dark themes.

### 2.2 Character Showcase Stage (`CharacterShowcaseStage`)
- Unobstructed focal area occupying the full workspace left of the Right Dock.
- **Asset Resolution:** Supports per-character custom 2D/GIF overrides persisted in `client_settings.json` (`characterAvatarOverrides`) alongside [`CharacterStagePresenter.resolveAvatarPath`](../../frontend/flutter/apps/desktop/lib/features/studio/character_stage_presenter.dart) mappings (`neutral_avatar`, `warm_companion_avatar`, `playful_companion_avatar`, `formal_advisor_avatar`) and procedural silhouette fallback. Static overrides decode bounded at `1400px`, while animated `.gif` overrides decode full-frame cleanly.
- **Interactive & Mode-Aware Camera:** Smoothly zooms from `1.0×` (Showcase Mode) to `1.18×` in Edit/Create Mode, while preserving manual `1.0×..2.0×` zoom toolbar + pointer pan inspection and compact slide-over dock toggle (`< 740px`).

### 2.3 Mode 1 — Right Roster Dock (`StudioLibraryPanel`, Default)
- Translucent Cached-Mica dock listing **My Characters**, **Neutral Assistant Fallback**, **Starter Templates**, and collapsible **Archived / Legacy** entries without an extra left sidebar.
- Selecting items updates the Showcase preview without mutating saved data (`New Draft` HUD badge for Starter Templates); pinned footer actions provide **Edit** / **Create from Template**, **Inspect Details (Read-Only)** for legacy records, **+ New**, and **Set Active**.

### 2.4 Mode 2 — Right Inspector Dock (`StudioInspectorPanel`, Edit / Create)
- Activated cleanly via **Edit**, **+ New**, or **Create from Template**, featuring **`← Back to Roster`** with an unsaved-customizations guard dialog (`Keep Editing` / `Discard Changes` / `Save & Continue`). Cancelling a new creation unconditionally exits Edit mode and returns directly to the **Character Roster** in 1 click while restoring the active companion on the Showcase stage. Stage interaction supports **Scroll Wheel zoom** (no `Ctrl` needed) and **Left / Middle / Right-click drag** camera panning guarded by `DesktopAutoScrollIgnoreScope`.
- Organizes deep customization across three concise, controller-persisted segmented tabs:
  1. **Personality:** Preset chips (7 named presets + single dynamic `custom`), Illustrative Style Summary, and **8 Continuous `CompanionSlider` Controls** (`0–100` with qualitative bands and per-trait reset buttons).
  2. **Identity:** Character Name, Summary, System Prompt, Backstory & Lore editors with recommended counters, plus per-character Voice override & preview.
  3. **Visual:** Three independent, combinable media sections:
     - **Stage Visual (Main Canvas):** Built-In Portrait Art (`Serene`, `Lively`, `Sage`, `Minimal` visual style labels with thumbnails), Custom 2D/GIF picker/clear, and non-exclusive `Live2D · Post-V1` / `3D VRM · Post-V1` stage renderer badges.
     - **Chat & Notification Icon (Optional):** Independent compact icon (`characterIconOverrides`) with custom-icon > custom-stage-portrait > built-in art fallback surfaced across Home, Roster cards, and Chat assistant bubbles.
     - **Studio Stage Backdrop:** `Preset` / `Custom` / `Match App` + `Backdrop Dim` slider hosted inside a depth-stable `CompanionMicaScope` so switching to/from `Match App` never resets the active inspector tab.

---

## 3. Eight Continuous Personality Traits

The character foundation defines exactly eight continuous (0–100 integer) dimensions:

| Trait Dimension | Spectrum Interpretation | Low Band (0–39) | Balanced Band (40–59) | High Band (60–100) |
| :--- | :--- | :--- | :--- | :--- |
| `warmth` | Empathy, friendliness, emotional warmth | Cool, detached, objective | Approachable, gentle | Empathetic, welcoming, tender |
| `teasing` | Playfulness, banter, lighthearted sarcasm | Straightforward, earnest | Occasional light banter | Playful, sarcastic, teasing |
| `guardedness` | Emotional reserve, boundary maintenance | Open, vulnerable, candid | Measured, composed | Guarded, distant, boundary-focused |
| `directness` | Candor, bluntness, communication clarity | Gentle, suggestive, indirect | Balanced, clear | Direct, concise, blunt |
| `expressiveness` | Emotional and linguistic expressiveness | Restrained, minimal, subtle | Natural, moderate | Vivid, passionate, expressive |
| `affection` | Emotional closeness, fond phrasing | Professional, platonic | Kind, friendly | Affectionate, deeply fond |
| `formality` | Grammatical rigor, stylistic formality | Casual, relaxed, informal | Standard, conversational | Structured, polite, articulate |
| `verbosity` | Sentence length, elaboration depth | Concise, brief, minimal | Balanced, natural pacing | Elaborate, detailed, expansive |

### 3.1 Five-Band Qualitative Labeling
Sliders map numeric values into five discrete qualitative bands for clear visual interpretation:
- `Very Low` (0–19)
- `Low` (20–39)
- `Balanced` (40–59)
- `High` (60–79)
- `Very High` (80–100)

### 3.2 Individual Trait Reset
Each slider includes a dedicated reset button that reverts that specific trait to its parent template baseline value without altering any other modified traits.

### 3.3 Illustrative Local Style Summary
[`CharacterStagePresenter.buildIllustrativeStyleSummary`](../../frontend/flutter/apps/desktop/lib/features/studio/character_stage_presenter.dart) provides instant visual feedback on how trait combinations shape companion demeanor:
- **Tone Directive:** Formatted label reflecting warmth and affection bands (e.g., *"Warm and Empathetic"*).
- **Expression Directive:** Formatted label reflecting expressiveness and guardedness bands.
- **Delivery Directive:** Formatted label reflecting directness, verbosity, and teasing bands.
- **Register Directive:** Formatted label reflecting formality band.
- **Interaction Dynamic:** Detected cross-trait synthesis from the four prioritized dynamics (Guarded Banter / Tsundere, Shy Devotion / Dandere, Stoic Care / Kuudere, or Analytical Precision).
- **Autonomy Guard Badge:** Displays active status whenever affection is at least 80 or the yandere preset is selected.

> [!NOTE]
> The Style Summary is explicitly labeled in the UI as an **Illustrative Local Style Preview**. It communicates the behavioral intent of the sliders in Dart without claiming to be an exact copy of the backend-generated prompt modulation block.

---

## 4. Presets & The Autonomy Guard

### 4.1 Preset Catalog as Baseline Initializers
Users can load initial baseline trait configurations from the approved preset catalog (8 identifiers total: 7 named styles plus `custom`):
- `custom`: Dynamic indicator active whenever traits diverge from named preset definitions.
- `warm_companion`: Affectionate, empathetic, encouraging companion baseline.
- `playful`: Witty, humorous, sarcastic companion baseline.
- `formal_advisor`: Structured, precise, articulate advisor baseline.
- `tsundere`: High guardedness, sharp teasing, hidden warmth baseline.
- `kuudere`: High guardedness, extreme formality/directness, reserved expression baseline.
- `dandere`: High warmth, low directness, gentle reserved verbosity baseline.
- `yandere`: Intense affection, extreme warmth, low guardedness baseline.

*Behavioral Rule:* Selecting a preset **copies** its baseline trait values into the active draft. Presets are provisional numeric starting points; moving any slider immediately toggles the preset indicator to `custom`.

### 4.2 Mandatory Autonomy Guard
To ensure companion interactions remain healthy, safe, and free from coercive or simulated obsessive dynamics:
- **Trigger Conditions:** Activates whenever `affection >= 80` OR when the `yandere` preset is selected regardless of affection level.
- **Backend Enforcement:** The prompt modulator automatically appends the exact mandatory Autonomy Guard instruction:
  > - Autonomy Guard: Express devotion supportively; never use coercion, possessiveness, exclusivity, manipulation, or dependency claims.
- **UI Visibility:** The Inspector panel surfaces a prominent security badge informing the user that the Autonomy Guard is active.
- **Respectful Preset Phrasing:** The `yandere` preset description and prompt framing use respectful, non-possessive language focusing on unwavering dedication rather than toxic fixation.

---

## 5. Profile Ownership, Concurrency & Sequential Save & Activate

### 5.1 Sequential Save & Activate Workflow
To eliminate data loss and prevent activating stale database records while local slider edits remain unsaved:
1. When a Character draft is clean (`isDirty == false`):
   - The primary activation button reads **"Set Active for Profile"**. Clicking it directly activates the instance via `PUT /api/v1/characters/active`.
2. When a Character draft has unsaved edits (`isDirty == true`):
   - The primary activation button dynamically changes to **"Save & Activate"**.
   - An explanatory notice informs the user: *"Note: Unsaved trait changes will be saved before activating for Chat."*
   - Clicking `Save & Activate` executes [`saveAndActivateDraft()`](../../frontend/flutter/apps/desktop/lib/features/studio/desktop_studio_controller.dart):
     - Sequentially submits `PATCH /api/v1/characters/instances/{id}`.
     - Strictly verifies that persistence succeeded and the draft is confirmed clean (`isDirty == false`).
     - Only upon confirmed save does it invoke `activateCharacter()`.
     - If the save fails (e.g., 500 error, network disconnect), activation is immediately aborted, the draft remains dirty, and the error banner is displayed.
3. If an already-active Character has unsaved slider edits:
   - The button reads **"Save Changes"**.
   - An explanatory notice clarifies: *"Note: You have unsaved changes. Chat uses saved traits until you click 'Save Changes'."*

### 5.2 Concurrency, Fencing & Single-Flight Mutation Tokens
- **Single-Flight Lock (`_activeMutationToken`):** Every mutation increments a monotonic integer token. Lock acquisition and release verify token parity, preventing delayed asynchronous responses from unlocking concurrent operations.
- **Profile Session Fencing (`_sessionFenceId`):** Profile switches or invalidations increment the session fence, instantly dropping delayed network responses from prior profile sessions.
- **Snapshot-Based PATCH Reconciliation (`PendingUpdateSnapshot`):** On uncertain write recovery (HTTP 408 timeout), Studio fetches the server record by exact ID and compares fields against the submitted snapshot. If the server confirmed the update and no newer edits were made, the draft is marked clean; if server data is unconfirmed or remote conflict is detected, local edits are preserved.
- **Navigation Guard:** `DesktopShell` and `StudioScreen` intercept navigation attempts when unsaved edits are present, providing explicit `Save & Continue`, `Discard`, or `Cancel` choices.

---

## 6. Desktop Chat Visibility & Character Binding

### 6.1 Dual-Indicator Architecture in Chat
Chat displays character identity truthfully across two distinct scopes without confusing users:

1. **This Conversation (`This Conversation: [Name]`):**
   - Renders as a prominent accent pill in the `ChatScreen` header bar.
   - Authoritatively reflects the Character permanently bound to the active conversation thread (`conversations.character_instance_id` / `conversations.character_id`).
2. **New Conversations (`New Conversations: [Name]`):**
   - Renders as a secondary subtle pill next to the conversation pill **only when the active Profile Character differs from the current conversation's bound Character**.
   - Informs the user that clicking `+ New Conversation` will start a chat with the newly active Character, without misleading them into thinking the existing conversation was retroactively reassigned.
3. **Session Card Badges:**
   - [`ConversationHistoryDrawer`](../../frontend/flutter/apps/desktop/lib/features/chat/conversation_history_drawer.dart) displays a character name badge on every session card.
4. **Welcome Stage Status Card:**
   - The initial empty conversation screen displays a centered card confirming the bound Character and the active Profile Character.

### 6.2 Truthful Name Resolution
[`DesktopChatController`](../../frontend/flutter/apps/desktop/lib/features/chat/desktop_chat_controller.dart) resolves character names authoritatively from backend IDs:
- Active custom instances $\rightarrow$ `[Name]`
- Neutral Assistant fallback $\rightarrow$ `Neutral Assistant`
- Archived instances $\rightarrow$ `[Name] (Archived)`
- Legacy placeholders $\rightarrow$ `[Name] (Legacy)`
- Deleted records (404) $\rightarrow$ `Missing Character`
- Unresolved cache lookups $\rightarrow$ `Loading...`
- Unconnected runtime $\rightarrow$ `Disconnected`

### 6.3 Corrected Empty-Conversation Reuse
In [`DesktopChatController.createNewConversation()`](../../frontend/flutter/apps/desktop/lib/features/chat/desktop_chat_controller.dart):
- **Same Character:** An untouched empty conversation draft is reusable only when its existing Character binding matches the intended Character (`convInstanceId == intendedInstanceId`), avoiding redundant empty conversations with identical character bindings.
- **Changed Character:** If the intended Character differs, the client does not rebind or reassign the existing conversation; it creates a genuinely new conversation thread bound to the intended Character via `createConversation(characterId: intendedInstanceId)`.
- **Relationship Preservation:** The previous conversation retains its original identity, title, and Character relationship intact. No historical or draft conversation is silently rebound.
- **Title Updates:** Deterministic title generation and AI model refinement strictly preserve `character_id` and `character_instance_id`.

---

## 7. Future Capability Boundaries

To prevent architectural drift, the following capabilities are explicitly classified as deferred future work:

| Capability | Current Status (M3 Batch B) | Target Milestone | Design Authority |
| :--- | :--- | :--- | :--- |
| **3D / VRM / Live2D Companion Rendering** | 2D transparent PNG portraits; stage isolates renderer boundary | PC Later | `04_Emotion_and_Visual_Presence.md` |
| **Persistent Mood Decay Engine** | Unimplemented; baseline traits only | M3 Follow-on (`PC-CHAR-003`) | `characters-personality-and-emotion.md` |
| **Acoustic Voice Synthesis (TTS)** | Unimplemented; text chat only | M4 (`PC-VOICE-003`) | `voice-and-audio.md` |
| **Relationship Progression / Continuity** | Unimplemented; independent persona definitions | PC Later (`PC-CHAR-004`) | `characters-personality-and-emotion.md` |
| **Mobile Character Studio** | Unimplemented; Windows Desktop V1 client target | Mobile Follow-on | `MOBILE_SYSTEM_BASELINE.md` |
