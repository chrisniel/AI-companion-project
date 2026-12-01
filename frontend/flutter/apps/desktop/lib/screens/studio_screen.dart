import 'dart:async';

import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import '../features/studio/character_showcase_stage.dart';
import '../features/studio/character_stage_presenter.dart';
import '../features/studio/desktop_studio_controller.dart';
import '../features/studio/studio_backdrop_layer.dart';
import '../features/studio/studio_inspector_panel.dart';
import '../features/studio/studio_library_panel.dart';
import '../features/voice/desktop_voice_controller.dart';
import '../platform/desktop_client_settings.dart';
import '../platform/windows_shell_adapter.dart';

/// Two-Mode Game-Inspired Windows Desktop Character Studio (`PC-CLIENT-007`):
/// - Mode 1 (Showcase / Roster, default): Zero left inner dock, calm read-only
///   Top-Left Status HUD, Ambient Mood Halo, and Right Character Roster.
/// - Mode 2 (Edit / Create): Triggered explicitly via `Edit` or `+ New` /
///   `Create from Template`, smoothly zooming stage camera in (`1.0x -> 1.18x`)
///   and swapping the Right Dock to [StudioInspectorPanel].
class StudioScreen extends StatefulWidget {
  const StudioScreen({
    super.key,
    required this.controller,
    this.voiceController,
    this.shellAdapter,
    this.lowImpactYield = false,
    this.animationPreference = AnimationPreference.fluid,
    this.onNavigateToSettings,
    this.onRegisterBackToRoster,
  });

  final DesktopStudioController controller;
  final DesktopVoiceController? voiceController;
  final DesktopShellAdapter? shellAdapter;
  final bool lowImpactYield;
  final AnimationPreference animationPreference;
  final VoidCallback? onNavigateToSettings;
  final ValueChanged<VoidCallback?>? onRegisterBackToRoster;

  @override
  State<StudioScreen> createState() => _StudioScreenState();
}

class _StudioScreenState extends State<StudioScreen> {
  bool _isCompactDrawerOpen = false;

  @override
  void initState() {
    super.initState();
    widget.onRegisterBackToRoster?.call(_handleBackToRoster);
  }

  @override
  void didUpdateWidget(covariant StudioScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.onRegisterBackToRoster != widget.onRegisterBackToRoster) {
      oldWidget.onRegisterBackToRoster?.call(null);
      widget.onRegisterBackToRoster?.call(_handleBackToRoster);
    }
  }

  @override
  void dispose() {
    widget.onRegisterBackToRoster?.call(null);
    super.dispose();
  }

  void _handleBackToRoster() {
    final ctrl = widget.controller;
    if (!ctrl.isEditing || ctrl.isNeutralSelected || ctrl.draft == null) {
      return;
    }
    unawaited(
      _handleUnsavedGuardedAction(() {
        if (ctrl.draft?.isNew == true) {
          final activeId = ctrl.activeInstanceId;
          final activeInst = activeId != null
              ? ctrl.instances.where((i) => i.id == activeId).firstOrNull
              : null;
          if (activeInst != null) {
            ctrl.selectInstance(activeInst);
          } else {
            ctrl.selectNeutral();
          }
        }
        ctrl.exitEditMode();
      }),
    );
  }

  void _toggleCompactDrawer() {
    setState(() => _isCompactDrawerOpen = !_isCompactDrawerOpen);
  }

  void _closeCompactDrawer() {
    if (_isCompactDrawerOpen) {
      setState(() => _isCompactDrawerOpen = false);
    }
  }

  Future<bool> _handleUnsavedGuardedAction(VoidCallback action) async {
    final draft = widget.controller.draft;
    final hasDirty = (draft != null && draft.isDirty) ||
        widget.controller.hasPendingLocalMedia;
    if (!hasDirty) {
      action();
      _closeCompactDrawer();
      return true;
    }

    final initialProfileId = widget.controller.boundProfileId;
    final initialFenceId = widget.controller.sessionFenceId;

    final decision = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Text('Unsaved Studio Customizations'),
        content: Text(
          'You have unsaved changes to "${draft?.name ?? 'Character'}". What would you like to do before leaving?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('stay'),
            child: const Text('Keep Editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop('discard'),
            child: const Text('Discard Changes'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.of(ctx).pop('save'),
            child: const Text('Save & Continue'),
          ),
        ],
      ),
    );

    if (!mounted) return false;
    if (widget.controller.boundProfileId != initialProfileId ||
        widget.controller.sessionFenceId != initialFenceId ||
        widget.controller.sessionStatus !=
            StudioSessionStatus.authenticatedReady) {
      return false;
    }

    if (decision == 'save') {
      final success = await widget.controller.saveDraft();
      if (!mounted) return false;
      if (widget.controller.boundProfileId != initialProfileId ||
          widget.controller.sessionFenceId != initialFenceId ||
          widget.controller.sessionStatus !=
              StudioSessionStatus.authenticatedReady) {
        return false;
      }
      if (success &&
          widget.controller.draft?.isDirty == false &&
          !widget.controller.hasPendingLocalMedia) {
        action();
        _closeCompactDrawer();
        return true;
      }
      return false;
    } else if (decision == 'discard') {
      action();
      _closeCompactDrawer();
      return true;
    }
    return false;
  }

  Widget _buildRightDock(BuildContext context, {required bool isCompact}) {
    final ctrl = widget.controller;
    if (ctrl.isEditing && !ctrl.isNeutralSelected && ctrl.draft != null) {
      return StudioInspectorPanel(
        key: const Key('studio_inspector_dock'),
        controller: ctrl,
        voiceController: widget.voiceController,
        shellAdapter: widget.shellAdapter,
        onBackToRoster: _handleBackToRoster,
        onSave: ctrl.saveDraft,
        onActivate: ctrl.activateCharacter,
        onResetNeutral: ctrl.resetProfileToNeutral,
        onArchive: ctrl.archiveInstance,
      );
    }

    return StudioLibraryPanel(
      key: const Key('studio_roster_dock'),
      controller: ctrl,
      onSelectTemplate: (t) =>
          _handleUnsavedGuardedAction(() => ctrl.selectTemplate(t)),
      onCreateFromTemplate: (t) => _handleUnsavedGuardedAction(() {
        ctrl.enterCreateFromTemplate(t);
      }),
      onSelectInstance: (i) =>
          _handleUnsavedGuardedAction(() => ctrl.selectInstance(i)),
      onSelectNeutral: () =>
          _handleUnsavedGuardedAction(ctrl.selectNeutral),
      onEnterEdit: () {
        ctrl.enterEditMode();
        if (isCompact) _closeCompactDrawer();
      },
      onActivateInstance: ctrl.activateCharacter,
      onResetNeutral: ctrl.resetProfileToNeutral,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final ctrl = widget.controller;
        final sessionStatus = ctrl.sessionStatus;

        if (sessionStatus == StudioSessionStatus.sessionExpiredOrRevoked) {
          return _buildUnauthorizedGate(context);
        }

        final baseSpec = ctrl.visualSpec;
        final effectiveSpec = CharacterStageVisualSpec(
          renderMode: baseSpec.renderMode,
          avatarAsset: baseSpec.avatarAsset,
          customAvatarProvider: baseSpec.customAvatarProvider,
          displayName: baseSpec.displayName,
          badgeText: baseSpec.badgeText,
          moodLabel: baseSpec.moodLabel,
          moodIntensity: baseSpec.moodIntensity,
          voiceLabel: baseSpec.voiceLabel,
          styleSummary: baseSpec.styleSummary,
          isEditing: baseSpec.isEditing,
          lowImpactYield: widget.lowImpactYield,
          animationPreference: widget.animationPreference,
          zoomLevel: baseSpec.zoomLevel,
          panOffset: baseSpec.panOffset,
          backdropPreset: baseSpec.backdropPreset,
          backdropMode: baseSpec.backdropMode,
          customBackdropProvider: baseSpec.customBackdropProvider,
          backdropDim: baseSpec.backdropDim,
        );

        final stageStack = Stack(
          fit: StackFit.expand,
          children: [
            StudioBackdropLayer(
              preset: ctrl.backdropPreset,
              backdropMode: ctrl.backdropMode,
              customBackdropProvider: ctrl.resolveActiveBackdropImageProvider(),
              backdropDim: ctrl.backdropDim,
            ),
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  final contentWidth = constraints.maxWidth;
                  if (contentWidth >= 920) {
                    return _buildOpenStageLayout(
                      context,
                      contentWidth,
                      effectiveSpec,
                    );
                  }
                  return _buildCompactLayout(
                    context,
                    contentWidth,
                    effectiveSpec,
                  );
                },
              ),
            ),
            if (sessionStatus == StudioSessionStatus.validatingConnection)
              _buildTransientProbeBanner(
                context,
                'Verifying connection with local runtime...',
              ),
            if (sessionStatus == StudioSessionStatus.runtimeOffline)
              _buildRuntimeOfflineBanner(context),
          ],
        );

        // Always keep CompanionMicaScope mounted so toggling Preset / Custom / Match App
        // preserves subtree state and active inspector tabs without depth changes.
        final customMicaBackdrop = ctrl.backdropMode != StudioBackdropMode.matchApp
            ? ctrl.resolveActiveBackdropImageProvider()
            : null;
        return CompanionMicaScope(
          enabled: customMicaBackdrop != null,
          settings: CompanionBackgroundSettings(
            type: BackgroundType.custom,
            overlayOpacity: (ctrl.backdropDim * 100).round().clamp(0, 75),
          ),
          customImageProvider: customMicaBackdrop,
          lowImpactYield: widget.lowImpactYield,
          child: stageStack,
        );
      },
    );
  }

  Widget _buildOpenStageLayout(
    BuildContext context,
    double contentWidth,
    CharacterStageVisualSpec spec,
  ) {
    final isWide = contentWidth >= 1120;
    final isEditing = widget.controller.isEditing &&
        !widget.controller.isNeutralSelected &&
        widget.controller.draft != null;
    final rightWidth = isEditing
        ? (isWide ? 372.0 : 344.0)
        : (isWide ? 336.0 : 312.0);
    final padX = isWide ? 16.0 : 12.0;

    return Padding(
      padding: EdgeInsets.fromLTRB(padX, 12.0, padX, 12.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Expanded(
            child: CharacterShowcaseStage(
              spec: spec,
              onZoomIn: widget.controller.zoomIn,
              onZoomOut: widget.controller.zoomOut,
              onResetZoom: widget.controller.resetZoom,
              onPanUpdate: (delta, effectiveZoom) => widget.controller
                  .updatePan(delta, effectiveZoom: effectiveZoom),
              onSelectBackdrop: widget.controller.setBackdropPreset,
            ),
          ),
          SizedBox(width: padX),
          SizedBox(
            width: rightWidth,
            child: Padding(
              padding: EdgeInsets.only(bottom: isEditing ? 0.0 : 56.0),
              child: _buildRightDock(context, isCompact: false),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactLayout(
    BuildContext context,
    double contentWidth,
    CharacterStageVisualSpec spec,
  ) {
    final isEditing = widget.controller.isEditing &&
        !widget.controller.isNeutralSelected &&
        widget.controller.draft != null;
    final dockWidth = (contentWidth * 0.42).clamp(296.0, 344.0);

    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.all(12.0),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: CharacterShowcaseStage(
                  spec: spec,
                  onZoomIn: widget.controller.zoomIn,
                  onZoomOut: widget.controller.zoomOut,
                  onResetZoom: widget.controller.resetZoom,
                  onPanUpdate: (delta, effectiveZoom) => widget.controller
                      .updatePan(delta, effectiveZoom: effectiveZoom),
                  onSelectBackdrop: widget.controller.setBackdropPreset,
                  isCompactMode: contentWidth < 740,
                  onToggleDrawer: _toggleCompactDrawer,
                ),
              ),
              if (contentWidth >= 740) ...[
                const SizedBox(width: 12.0),
                SizedBox(
                  width: dockWidth,
                  child: Padding(
                    padding: EdgeInsets.only(bottom: isEditing ? 0.0 : 56.0),
                    child: _buildRightDock(context, isCompact: false),
                  ),
                ),
              ],
            ],
          ),
        ),
        if (contentWidth < 740 && _isCompactDrawerOpen) ...[
          Positioned.fill(
            child: GestureDetector(
              onTap: _closeCompactDrawer,
              child: Container(
                color: Colors.black.withValues(alpha: 0.4),
              ),
            ),
          ),
          Positioned(
            top: 10.0,
            bottom: 10.0,
            right: 12.0,
            width: 316,
            child: _buildRightDock(context, isCompact: true),
          ),
        ],
      ],
    );
  }

  Widget _buildUnauthorizedGate(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();

    return Center(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 420),
        child: SoftGlassPanel(
          padding: const EdgeInsets.all(24.0),
          borderRadius: CompanionRadius.borderXl,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.lock, size: 48, color: ext?.accent),
              const SizedBox(height: 16.0),
              Text(
                'Profile Access Required',
                style: CompanionTypography.titleLarge
                    .copyWith(color: ext?.textPrimary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 10.0),
              Text(
                'Character Studio customization requires an active Profile session. Select a Profile in Settings to access and customize your characters.',
                style: CompanionTypography.bodyMedium
                    .copyWith(color: ext?.textSecondary),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24.0),
              if (widget.onNavigateToSettings != null)
                NeumorphicButton(
                  onPressed: widget.onNavigateToSettings,
                  icon: const Icon(LucideIcons.settings, size: 18),
                  child: const Text('Go to Settings'),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTransientProbeBanner(BuildContext context, String text) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();

    return Positioned(
      top: 12.0,
      left: 0,
      right: 0,
      child: Center(
        child: SoftGlassPanel(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
          borderRadius: CompanionRadius.borderFull,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 12,
                height: 12,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: ext?.accent,
                ),
              ),
              const SizedBox(width: 8.0),
              Text(
                text,
                style:
                    CompanionTypography.caption.copyWith(color: ext?.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildRuntimeOfflineBanner(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();

    return Positioned(
      top: 12.0,
      left: 0,
      right: 0,
      child: Center(
        child: SoftGlassPanel(
          padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 6.0),
          borderRadius: CompanionRadius.borderFull,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.wifiOff, size: 14, color: ext?.warning),
              const SizedBox(width: 8.0),
              Text(
                'Local AI Runtime unreachable — draft preserved locally',
                style:
                    CompanionTypography.caption.copyWith(color: ext?.textPrimary),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
