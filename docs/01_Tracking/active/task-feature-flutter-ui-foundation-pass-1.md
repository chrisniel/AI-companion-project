# Active Branch Task: Flutter UI Foundation, Shell Overhaul & Full Appearance Parity (Pass 1 of 3)

- **Branch:** `feature/flutter-ui-foundation-pass-1`
- **Plan:** [`plan-flutter-ui-foundation-pass-1.md`](../../02_Planning/01_Plans/plan-flutter-ui-foundation-pass-1.md)
- **Delivery Level:** Level B — Planned Autonomous
- **Phase Status:** Phase 1 — Plan Authored (Pending Independent Plan Review & Human Plan Approval)

## Checklist

- [x] Verify clean `develop` baseline (`a5bf4a9`) and create `feature/flutter-ui-foundation-pass-1`
- [x] Author Level B Pass 1 implementation plan (`plan-flutter-ui-foundation-pass-1.md`)
- [ ] Complete Phase 1 Review and obtain Human Plan Approval (including `lucide_icons_flutter: ^4.0.5` dependency) before starting Phase 2 code edits
- [ ] Phase 2 Slice 1A: `companion_design` Appearance tokens, mesh presets, motion timings, `CompanionThemeExtension`, and `CompanionBackgroundLayer`
- [ ] Phase 2 Slice 1B: Add `lucide_icons_flutter: ^4.0.5`, upgrade animated Glass/Neumorphic surfaces w/ focus rings, and add reusable `Companion*` primitives
- [ ] Phase 2 Slice 1C: Persist `AppearanceConfig` in `DesktopClientSettings` (`client_settings.json`) and wire `DesktopSettingsController` + Low-Impact visual yield
- [ ] Phase 2 Slice 1D: Implement `DesktopTopHeader` (`56px` glass bar), mount `CompanionBackgroundLayer`, and upgrade `DesktopNavigationRail` (`300ms` animation, live runtime footer, remove `M3` badge)
- [ ] Phase 2 Slice 1E: Rebuild 8-section `SettingsAppearanceSection`, add `LiveAppearancePreview`, add debug `--preview-ui` mock mode, and update visual snapshots
- [ ] Phase 2 Full Automated Verification (`dart analyze .`, all 4 package test suites, `flutter build windows --debug`, `git diff --check`)
- [ ] Phase 3 Canonical Documentation Sync (`01_PC_Desktop_Shell_and_Tray.md`, `DELIVERY_INDEX.md`, `task.md`), Walkthrough, Changelog, Branch Closure & Draft PR
- [ ] Phase 4 Combined Independent Review, Live `--preview-ui` Windows QA, CI Green & Human Owner Squash Merge
