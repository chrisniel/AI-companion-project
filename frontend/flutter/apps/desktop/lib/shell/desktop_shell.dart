import 'dart:async';
import 'dart:io';

import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';

import '../controllers/desktop_settings_controller.dart';
import '../coordinator/desktop_runtime_coordinator.dart';
import '../dialogs/desktop_shutdown_dialogs.dart';
import '../features/chat/desktop_chat_controller.dart';
import '../features/profiles/desktop_profile_controller.dart';
import '../features/memory/desktop_memory_controller.dart';
import '../features/schedule/desktop_schedule_controller.dart';
import '../features/schedule/notification_backlog_drawer.dart';
import '../features/settings/settings_section.dart';
import '../features/studio/desktop_studio_controller.dart';
import '../features/tools/desktop_tool_policy_controller.dart';
import '../features/voice/desktop_voice_controller.dart';
import '../features/voice/voice_shortcut_recorder.dart';
import '../lifecycle/desktop_lifecycle_coordinator.dart';
import '../platform/companion_error_formatter.dart';
import '../platform/desktop_audio_adapter.dart';
import '../platform/desktop_client_settings.dart';
import '../platform/host_admin_secret_store.dart';
import '../platform/windows_dpapi_credential_store.dart';
import '../platform/windows_shell_adapter.dart';
import '../platform/windows_toast_adapter.dart';
import '../screens/chat_screen.dart';
import '../screens/home_screen.dart';
import '../screens/memory_screen.dart';
import '../screens/schedule_screen.dart';
import '../screens/settings_screen.dart';
import '../screens/studio_screen.dart';
import 'companion_toast_overlay.dart';
import 'desktop_autoscroll_overlay.dart';
import 'desktop_navigation_rail.dart';
import 'desktop_shortcuts_dialog.dart';
import 'desktop_top_header.dart';
import 'global_ask_pill.dart';

class DesktopShell extends StatefulWidget {
  const DesktopShell({
    super.key,
    required this.controller,
    this.coordinator,
    this.chatController,
    this.profileController,
    this.studioController,
    this.memoryController,
    this.runtimeCoordinator,
    this.clientSettings,
    this.credentialStore,
    this.scheduleController,
    this.toolPolicyController,
    this.voiceController,
    this.audioAdapter,
    this.toastAdapter,
    this.shellAdapter,
    this.enableSchedulePolling,
  });

  final DesktopSettingsController controller;
  final DesktopLifecycleCoordinator? coordinator;
  final DesktopChatController? chatController;
  final DesktopProfileController? profileController;
  final DesktopStudioController? studioController;
  final DesktopMemoryController? memoryController;
  final DesktopRuntimeCoordinator? runtimeCoordinator;
  final DesktopClientSettings? clientSettings;
  final CredentialStore? credentialStore;
  final DesktopScheduleController? scheduleController;
  final DesktopToolPolicyController? toolPolicyController;
  final DesktopVoiceController? voiceController;
  final DesktopAudioAdapter? audioAdapter;
  final DesktopToastAdapter? toastAdapter;
  final DesktopShellAdapter? shellAdapter;
  final bool? enableSchedulePolling;

  @override
  State<DesktopShell> createState() => _DesktopShellState();
}

class _DesktopShellState extends State<DesktopShell> {
  final Set<DesktopNavDestination> _visitedDestinations = <DesktopNavDestination>{};
  late final DesktopStudioController? _studioController;
  bool _ownsStudioController = false;
  late final DesktopMemoryController? _memoryController;
  bool _ownsMemoryController = false;
  late final DesktopScheduleController? _scheduleController;
  bool _ownsScheduleController = false;
  late final DesktopToolPolicyController? _toolPolicyController;
  bool _ownsToolPolicyController = false;
  late final DesktopVoiceController? _voiceController;
  bool _ownsVoiceController = false;
  String? _lastKnownToolProfileId;
  int _lastKnownVoiceProfileEpoch = 0;
  bool _lastKnownVoiceConnected = false;
  String? _lastKnownVoiceProfileId;
  bool Function()? _chatHistoryDrawerCloser;
  VoidCallback? _chatHistoryDrawerToggler;
  VoidCallback? _chatComposerFocusRequester;
  VoidCallback? _studioBackToRosterRequester;
  bool _pendingToggleHistoryDrawer = false;
  bool _pendingFocusComposer = false;
  bool _hasHydratedMemoryForConnection = false;
  DesktopToastAdapter? _toastAdapter;
  bool _ownsToastAdapter = false;
  bool _isBacklogDrawerOpen = false;
  bool _isShortcutsDialogOpen = false;
  String? _lastShownScheduleError;
  String? _lastShownVoiceError;
  String? _lastShownChatError;
  late DesktopNavDestination _lastDestination;
  final CompanionToastController _toastController = CompanionToastController();
  final FocusNode _memorySearchFocusNode = FocusNode();
  final FocusNode _settingsSearchFocusNode = FocusNode();
  final ValueNotifier<ResourcePolicyStatusOut?> _resourcePolicyNotifier =
      ValueNotifier<ResourcePolicyStatusOut?>(null);

  @override
  void initState() {
    super.initState();
    _lastDestination = widget.controller.currentDestination;
    _visitedDestinations.add(widget.controller.currentDestination);
    if (widget.studioController != null) {
      _studioController = widget.studioController;
    } else if (widget.chatController != null) {
      _studioController = DesktopStudioController(
        chat: widget.chatController!,
        clientSettings: widget.clientSettings,
      );
      _ownsStudioController = true;
    } else {
      _studioController = null;
    }

    if (widget.memoryController != null) {
      _memoryController = widget.memoryController;
    } else if (widget.chatController != null) {
      final active = widget.profileController?.activeProfile;
      final profileId = active?['id'] as String?;
      final extractionEnabled = active?['memory_extraction_enabled'] as bool? ?? true;
      _memoryController = DesktopMemoryController(
        client: widget.chatController!.client,
        profileId: profileId,
        initialExtractionEnabled: extractionEnabled,
      );
      _ownsMemoryController = true;
    } else {
      _memoryController = null;
    }

    if (widget.scheduleController != null) {
      _scheduleController = widget.scheduleController;
      _ownsScheduleController = false;
      _scheduleController!.onNavigateRequested ??= _handleToastNavigation;
    } else if (widget.chatController != null) {
      final isFlutterTest = Platform.environment.containsKey('FLUTTER_TEST');
      _toastAdapter = widget.toastAdapter ??
          (!isFlutterTest && Platform.isWindows
              ? WindowsWinRtToastAdapter()
              : NoOpDesktopToastAdapter());
      _ownsToastAdapter = widget.toastAdapter == null;
      _scheduleController = DesktopScheduleController(
        clientProvider: () => widget.chatController!.client,
        toastAdapter: _toastAdapter,
        profileId: _resolveActiveProfileId(),
        isConnected: widget.chatController!.isConnected,
        onNavigateRequested: _handleToastNavigation,
      );
      _ownsScheduleController = true;
    } else {
      _scheduleController = null;
    }

    if (widget.toolPolicyController != null) {
      _toolPolicyController = widget.toolPolicyController;
      _ownsToolPolicyController = false;
    } else if (widget.chatController != null) {
      _toolPolicyController = DesktopToolPolicyController(
        clientProvider: () => widget.chatController!.client,
      );
      _ownsToolPolicyController = true;
    } else {
      _toolPolicyController = null;
    }

    if (widget.voiceController != null) {
      _voiceController = widget.voiceController;
      _ownsVoiceController = false;
    } else if (widget.chatController != null) {
      final chat = widget.chatController!;
      _voiceController = DesktopVoiceController(
        clientProvider: () => chat.client,
        audioAdapter: widget.audioAdapter,
        clientSettings: widget.clientSettings,
        ensureActiveConversationId: () async {
          if (chat.activeConversation?.id == null) {
            await chat.createNewConversation();
          }
          return chat.activeConversation?.id;
        },
        onConversationMessagesUpdated: (conversationId) async {
          if (chat.activeConversation?.id == conversationId) {
            await chat.loadMessages(conversationId);
          } else {
            await chat.loadConversations();
          }
        },
        onAudioMutedChanged: (muted) {
          try {
            unawaited(widget.coordinator?.updateAudioMutedStatus(muted));
          } on UnimplementedError {
            // Minimal Fake coordinators in widget tests may omit optional tray sync.
          }
        },
        onGlobalHotkeyTriggered: _handleGlobalVoiceHotkeyTriggered,
      );
      _ownsVoiceController = true;
    } else {
      _voiceController = null;
    }

    _lastKnownToolProfileId = _resolveActiveProfileId();
    _lastKnownVoiceProfileEpoch = widget.chatController?.profileEpoch ?? 0;
    _lastKnownVoiceConnected = widget.chatController?.isConnected ?? false;
    _lastKnownVoiceProfileId = _lastKnownToolProfileId;
    HardwareKeyboard.instance.addHandler(_handleShellHardwareKey);
    _toolPolicyController?.addListener(_handleToolPolicyChange);
    if (_toolPolicyController != null && widget.coordinator != null) {
      final toolCtrl = _toolPolicyController;
      try {
        widget.coordinator!.onKillSwitchTriggered = () async {
          if (!toolCtrl.globalKillSwitch) {
            await toolCtrl.toggleKillSwitch(
              enabled: true,
              reason: 'tray_emergency_stop',
            );
          }
        };
      } on UnimplementedError {
        // Minimal Fake coordinators in widget tests may omit optional callbacks.
      }
    }
    if (_voiceController != null && widget.coordinator != null) {
      final voiceCtrl = _voiceController;
      try {
        widget.coordinator!.onMuteToggleTriggered = () async {
          await voiceCtrl.setMuted(!voiceCtrl.isAudioMuted);
        };
      } on UnimplementedError {
        // Minimal Fake coordinators in widget tests may omit optional callbacks.
      }
    }

    _lastDestination = widget.controller.currentDestination;
    if ((widget.chatController?.isConnected ?? false) &&
        _resolveActiveProfileId() != null &&
        widget.memoryController == null) {
      _hasHydratedMemoryForConnection = true;
      unawaited(_memoryController?.loadMemories());
    }
    widget.controller.addListener(_handleDestinationChange);
    widget.profileController?.addListener(_handleProfileChange);
    widget.chatController?.addListener(_handleProfileChange);
    _scheduleController?.addListener(_handleScheduleErrorToast);
    _voiceController?.addListener(_handleVoiceErrorToast);
    widget.chatController?.addListener(_handleChatErrorToast);
    widget.controller.navigationGuard = _handleNavigationGuard;
    _initScheduleActivation();
    if (_ownsVoiceController && _shouldPollSchedule) {
      unawaited(_voiceController?.initialize());
    }
    if (_ownsToolPolicyController &&
        _shouldPollSchedule &&
        (widget.chatController?.isConnected ?? false)) {
      unawaited(_toolPolicyController?.refreshKillSwitch());
    }
    if (widget.coordinator != null) {
      try {
        widget.coordinator!.onResourceModeSelected =
            _handleTrayResourceModeSelected;
        widget.coordinator!.onTrayMenuOpening = _refreshResourcePolicyForTray;
      } on UnimplementedError {
        // Minimal Fake coordinators in widget tests may omit optional callbacks.
      }
    }
    if (_shouldPollSchedule && (widget.chatController?.isConnected ?? false)) {
      unawaited(_refreshResourcePolicyForTray());
    }
    widget.coordinator?.onExitMenuTriggered = () async {
      if (mounted) {
        await _handleExitCompanion();
      }
    };
  }

  Future<void> _handleExitCompanion() async {
    final confirmed = await DesktopShutdownDialogs.showExitConfirmationDialog(context);
    if (!confirmed || !mounted) return;

    final rc = widget.runtimeCoordinator;
    if (rc == null) {
      widget.coordinator?.handleExitRequested();
      return;
    }

    final outcome = await rc.shutdownLocalRuntime();
    if (!mounted) return;

    if (outcome == ShutdownOutcome.gracefulSuccess ||
        outcome == ShutdownOutcome.emergencyTerminated) {
      widget.coordinator?.handleExitRequested();
      return;
    }

    if (outcome == ShutdownOutcome.incompleteCleanup) {
      final action = await DesktopShutdownDialogs.showIncompleteShutdownDialog(
        context,
        diagnostic: rc.currentState.diagnosticMessage,
      );
      if (!mounted) return;

      switch (action) {
        case IncompleteShutdownAction.retryGraceful:
          await _handleExitCompanion();
          break;
        case IncompleteShutdownAction.forceStop:
          final forceOutcome = await rc.forceEmergencyStopLocalRuntime();
          if (mounted) {
            if (forceOutcome == ShutdownOutcome.emergencyTerminated ||
                forceOutcome == ShutdownOutcome.gracefulSuccess) {
              widget.coordinator?.handleExitRequested();
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Emergency stop failed: ${rc.currentState.diagnosticMessage ?? "Unable to terminate runtime process"}'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
          break;
        case IncompleteShutdownAction.quitUiOnly:
          widget.coordinator?.handleExitRequested();
          break;
        case IncompleteShutdownAction.cancel:
        case null:
          break;
      }
      return;
    }

    if (outcome == ShutdownOutcome.unresponsiveRuntime) {
      final action = await DesktopShutdownDialogs.showUnresponsiveShutdownDialog(
        context,
        diagnostic: rc.currentState.diagnosticMessage,
      );
      if (!mounted) return;

      switch (action) {
        case UnresponsiveShutdownAction.forceStop:
          final forceOutcome = await rc.forceEmergencyStopLocalRuntime();
          if (mounted) {
            if (forceOutcome == ShutdownOutcome.emergencyTerminated ||
                forceOutcome == ShutdownOutcome.gracefulSuccess) {
              widget.coordinator?.handleExitRequested();
            } else {
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text('Emergency stop failed: ${rc.currentState.diagnosticMessage ?? "Unable to terminate runtime process"}'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          }
          break;
        case UnresponsiveShutdownAction.quitUiOnly:
          widget.coordinator?.handleExitRequested();
          break;
        case UnresponsiveShutdownAction.cancel:
        case null:
          break;
      }
    }
  }

  bool get _shouldPollSchedule =>
      widget.enableSchedulePolling ??
      !Platform.environment.containsKey('FLUTTER_TEST');

  String? _resolveActiveProfileId() {
    return widget.profileController?.activeProfileId ??
        widget.chatController?.authenticatedProfileId;
  }

  String? _resolveActiveProfileName() {
    return widget.profileController?.activeProfileName ??
        widget.chatController?.authenticatedProfileName;
  }

  void _initScheduleActivation() {
    final ctrl = _scheduleController;
    if (ctrl == null) return;
    final active = ctrl.isConnected &&
        ctrl.profileId != null &&
        ctrl.profileId!.isNotEmpty;
    if (!active) return;

    if (_ownsScheduleController) {
      unawaited(ctrl.refreshAll());
    }
    if (_shouldPollSchedule) {
      ctrl.startPolling();
    }
  }

  void _handleToastNavigation(ToastNavigationTarget target) {
    if (!mounted) return;
    unawaited(
      widget.coordinator?.restoreAndFocusWindow() ?? Future<void>.value(),
    );
    switch (target) {
      case ToastNavigationTarget.chat:
        widget.controller.requestDestination(DesktopNavDestination.chat);
        break;
      case ToastNavigationTarget.schedule:
        widget.controller.requestDestination(DesktopNavDestination.schedule);
        break;
      case ToastNavigationTarget.backlogDrawer:
        setState(() => _isBacklogDrawerOpen = true);
        break;
    }
  }

  void _syncScheduleScope() {
    final ctrl = _scheduleController;
    if (ctrl == null || !_ownsScheduleController) return;
    final connected = widget.chatController?.isConnected ?? false;
    final profileId = _resolveActiveProfileId();
    final scopeChanged =
        ctrl.profileId != profileId || ctrl.isConnected != connected;
    if (!scopeChanged) return;

    if (!connected || profileId == null || profileId.isEmpty) {
      ctrl.clearForDisconnect();
      if (_isBacklogDrawerOpen && mounted) {
        setState(() => _isBacklogDrawerOpen = false);
      }
      return;
    }

    ctrl.updateProfileScope(profileId: profileId, isConnected: connected);
    unawaited(ctrl.refreshAll());
    if (_shouldPollSchedule) {
      ctrl.startPolling();
    }
  }

  void _handleDestinationChange() {
    final dest = widget.controller.currentDestination;
    if (dest != _lastDestination) {
      _lastDestination = dest;
      if (_isBacklogDrawerOpen && mounted) {
        setState(() => _isBacklogDrawerOpen = false);
      }
      if (dest == DesktopNavDestination.memory) {
        _memoryController?.loadMemories();
      } else if (dest == DesktopNavDestination.schedule &&
          (_scheduleController?.isConnected == true) &&
          (_scheduleController?.profileId?.isNotEmpty == true) &&
          _ownsScheduleController) {
        unawaited(_scheduleController?.refreshAll());
      }
    }
  }

  Future<void> _handleGlobalVoiceHotkeyTriggered() async {
    final vc = _voiceController;
    if (!mounted || vc == null) return;
    try {
      await widget.coordinator?.restoreAndFocusWindow();
    } on UnimplementedError {
      // Test coordinator doubles may omit window management.
    }
    await widget.controller.requestDestination(DesktopNavDestination.chat);
    if (vc.isLiveVoiceActive) {
      await vc.stopLiveVoice();
    } else {
      await vc.startLiveVoice();
    }
  }

  void _handleToolPolicyChange() {
    final ctrl = _toolPolicyController;
    final coord = widget.coordinator;
    if (ctrl == null || coord == null) return;
    try {
      unawaited(coord.updateKillSwitchStatus(ctrl.globalKillSwitch));
    } on UnimplementedError {
      // Minimal Fake coordinators in widget tests may omit optional tray status sync.
    }
  }

  void _handleProfileChange() {
    final active = widget.profileController?.activeProfile;
    final profileId = active?['id'] as String?;
    final extractionEnabled = active?['memory_extraction_enabled'] as bool?;
    final connected = widget.chatController?.isConnected ?? false;
    _memoryController?.updateProfileScope(
      profileId: profileId,
      memoryExtractionEnabled: extractionEnabled,
      isConnected: connected,
    );
    if (connected &&
        !_hasHydratedMemoryForConnection &&
        profileId != null &&
        profileId.isNotEmpty &&
        widget.memoryController == null) {
      _hasHydratedMemoryForConnection = true;
      unawaited(_memoryController?.loadMemories());
    } else if (!connected) {
      _hasHydratedMemoryForConnection = false;
    }
    _syncScheduleScope();
    final effectiveProfileId = _resolveActiveProfileId();
    if (effectiveProfileId != _lastKnownToolProfileId) {
      _lastKnownToolProfileId = effectiveProfileId;
      _toolPolicyController?.resetForProfileChange();
      if (effectiveProfileId != null && effectiveProfileId.isNotEmpty) {
        unawaited(_toolPolicyController?.refreshAll());
      } else {
        unawaited(_toolPolicyController?.refreshKillSwitch());
      }
    }
    final voiceEpoch = widget.chatController?.profileEpoch;
    if (voiceEpoch != null && voiceEpoch != _lastKnownVoiceProfileEpoch) {
      _lastKnownVoiceProfileEpoch = voiceEpoch;
      _lastKnownVoiceConnected = connected;
      _lastKnownVoiceProfileId = effectiveProfileId;
      unawaited(_voiceController?.handleProfileEpochChanged(voiceEpoch));
    } else if (connected &&
        (!_lastKnownVoiceConnected ||
            effectiveProfileId != _lastKnownVoiceProfileId ||
            (_voiceController?.initialized == true &&
                _voiceController?.voiceSettings == null &&
                _voiceController?.isLoading == false))) {
      _lastKnownVoiceConnected = connected;
      _lastKnownVoiceProfileId = effectiveProfileId;
      unawaited(_voiceController?.refreshBackendState());
    } else {
      _lastKnownVoiceConnected = connected;
      _lastKnownVoiceProfileId = effectiveProfileId;
    }
    if (!connected) {
      _resourcePolicyNotifier.value = null;
      widget.controller.setLowImpactVisualYield(false);
    } else if (_shouldPollSchedule && _resourcePolicyNotifier.value == null) {
      unawaited(_refreshResourcePolicyForTray());
    }
  }

  void _syncTrayFromResourcePolicy(ResourcePolicyStatusOut status) {
    if (!mounted) return;
    _resourcePolicyNotifier.value = status;
    widget.controller.setLowImpactVisualYield(status.lowImpactActive);
    try {
      unawaited(
        widget.coordinator?.updateResourceMode(
          status.requestedMode,
          status.lowImpactActive,
        ),
      );
    } on UnimplementedError {
      // Minimal Fake coordinators in widget tests may omit optional tray sync.
    }
  }

  Future<void> _refreshResourcePolicyForTray() async {
    final existing = widget.chatController?.client;
    CompanionClient? owned;
    try {
      final client = existing ??
          CompanionClient(
            baseUrl: await (widget.clientSettings ?? DesktopClientSettings())
                .readHostUrl(),
            credentialStore:
                widget.credentialStore ?? WindowsDpapiCredentialStore(),
            hostAdminStore: HostAdminSecretStore(),
          );
      if (existing == null) owned = client;
      final status = await client.getResourcePolicy();
      _syncTrayFromResourcePolicy(status);
    } catch (_) {
      // Best-effort tray hydration; Settings pane surfaces detailed errors.
    } finally {
      owned?.close();
    }
  }

  Future<void> _handleTrayResourceModeSelected(String mode) async {
    final existing = widget.chatController?.client;
    CompanionClient? owned;
    try {
      final client = existing ??
          CompanionClient(
            baseUrl: await (widget.clientSettings ?? DesktopClientSettings())
                .readHostUrl(),
            credentialStore:
                widget.credentialStore ?? WindowsDpapiCredentialStore(),
            hostAdminStore: HostAdminSecretStore(),
          );
      if (existing == null) owned = client;
      final updated = await client.updateResourcePolicy(
        ResourcePolicyUpdateRequest(resourceMode: mode),
      );
      _syncTrayFromResourcePolicy(updated);
    } catch (_) {
      // Ignore transient offline tray click failures cleanly.
    } finally {
      owned?.close();
    }
  }

  bool _isEditableTextFocused() {
    final ctx = FocusManager.instance.primaryFocus?.context;
    if (ctx == null) return false;
    return ctx.widget is EditableText ||
        ctx.findAncestorWidgetOfExactType<EditableText>() != null;
  }

  Future<void> _jumpToAskChat({bool createNewConversation = false}) async {
    final allowed = await widget.controller.requestDestination(
      DesktopNavDestination.chat,
    );
    if (!mounted || !allowed) return;

    if (createNewConversation) {
      final chat = widget.chatController;
      if (chat != null &&
          chat.isConnected &&
          !chat.isGenerating &&
          !chat.isAwaitingAcceptance &&
          !chat.isCreatingConversation) {
        await chat.createNewConversation();
        if (!mounted) return;
      }
    }

    final focusFn = _chatComposerFocusRequester;
    if (focusFn != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) focusFn();
      });
    } else {
      _pendingFocusComposer = true;
    }
  }

  void _handleScheduleErrorToast() {
    if (!mounted) return;
    final ctrl = _scheduleController;
    final err = ctrl?.errorMessage;
    if (err == null || err.trim().isEmpty) {
      _lastShownScheduleError = null;
      return;
    }
    if (err == _lastShownScheduleError) return;
    _lastShownScheduleError = err;
    _toastController.show(
      severity: CompanionToastSeverity.error,
      title: 'Schedule & Notification Sync',
      message: formatCompanionError(err),
      actionLabel: 'Retry',
      onAction: () {
        ctrl?.clearError();
        unawaited(ctrl?.refreshAll() ?? Future<void>.value());
      },
    );
  }

  void _handleVoiceErrorToast() {
    if (!mounted) return;
    final vc = _voiceController;
    if (vc == null || vc.isLiveVoiceActive) return;
    final err = vc.errorMessage;
    if (err == null || err.trim().isEmpty) {
      _lastShownVoiceError = null;
      return;
    }
    if (err == _lastShownVoiceError) return;
    _lastShownVoiceError = err;
    final formatted = formatCompanionError(err);
    final isPreviewNotice = formatted.contains('offline preview');
    final isMutedNotice = vc.isAudioMuted;
    _toastController.show(
      severity: isMutedNotice
          ? CompanionToastSeverity.warning
          : (isPreviewNotice
              ? CompanionToastSeverity.info
              : CompanionToastSeverity.error),
      title: isMutedNotice
          ? 'Audio Muted'
          : (isPreviewNotice ? 'Offline Preview' : 'Voice Unavailable'),
      message: formatted,
      actionLabel: isMutedNotice ? 'Unmute' : null,
      onAction: isMutedNotice ? () => unawaited(vc.setMuted(false)) : null,
      onDismissed: () {
        if (vc.errorMessage == err) {
          vc.clearError();
        }
      },
    );
  }

  void _handleChatErrorToast() {
    if (!mounted) return;
    final chat = widget.chatController;
    if (chat == null || chat.isGenerating) return;
    final err = chat.errorMessage;
    if (err == null || err.trim().isEmpty) {
      _lastShownChatError = null;
      return;
    }
    if (err == _lastShownChatError) return;
    _lastShownChatError = err;
    final formatted = formatCompanionError(err);
    final isSelectionError = formatted.contains('Settings') ||
        formatted.contains('MODEL_SELECTION_REQUIRED');
    _toastController.show(
      severity: isSelectionError
          ? CompanionToastSeverity.warning
          : CompanionToastSeverity.error,
      title: isSelectionError ? 'Model Setup Needed' : 'Chat Error',
      message: formatted,
      actionLabel: isSelectionError ? 'Open Settings' : null,
      onAction: isSelectionError
          ? () => unawaited(
                widget.controller
                    .requestOpenSettingsSection(SettingsSectionId.runtime),
              )
          : null,
    );
  }

  Future<void> _toggleShortcutsDialog() async {
    if (!mounted) return;
    if (_isShortcutsDialogOpen) {
      await Navigator.of(context).maybePop();
      return;
    }
    _isShortcutsDialogOpen = true;
    try {
      await showDesktopShortcutsDialog(context);
    } finally {
      _isShortcutsDialogOpen = false;
    }
  }

  bool _handleShellHardwareKey(KeyEvent event) {
    if (!mounted || VoiceShortcutKeyMapper.isCaptureModalOpen) return false;
    if (event is! KeyDownEvent || event is KeyRepeatEvent) return false;

    final hw = HardwareKeyboard.instance;
    final isCtrlOnly = hw.isControlPressed &&
        !hw.isAltPressed &&
        !hw.isShiftPressed &&
        !hw.isMetaPressed;
    final hasNoModifiers = !hw.isControlPressed &&
        !hw.isAltPressed &&
        !hw.isShiftPressed &&
        !hw.isMetaPressed;

    final route = ModalRoute.of(context);
    if (isCtrlOnly && event.logicalKey == LogicalKeyboardKey.slash) {
      if (_isShortcutsDialogOpen || route == null || route.isCurrent) {
        unawaited(_toggleShortcutsDialog());
        return true;
      }
    }
    if (route != null && !route.isCurrent) return false;

    if (isCtrlOnly) {
      if (event.logicalKey == LogicalKeyboardKey.comma) {
        widget.controller.requestDestination(DesktopNavDestination.settings);
        return true;
      }
      if (event.logicalKey == LogicalKeyboardKey.keyB) {
        widget.controller.toggleRailCollapsed();
        return true;
      }
      if (event.logicalKey == LogicalKeyboardKey.keyN) {
        unawaited(_jumpToAskChat(createNewConversation: true));
        return true;
      }
      if (event.logicalKey == LogicalKeyboardKey.keyF) {
        final dest = widget.controller.currentDestination;
        if (dest == DesktopNavDestination.memory &&
            _memorySearchFocusNode.canRequestFocus) {
          _memorySearchFocusNode.requestFocus();
          return true;
        }
        if (dest == DesktopNavDestination.settings &&
            _settingsSearchFocusNode.canRequestFocus) {
          _settingsSearchFocusNode.requestFocus();
          return true;
        }
      }
      if (event.logicalKey == LogicalKeyboardKey.equal ||
          event.logicalKey == LogicalKeyboardKey.add ||
          event.logicalKey == LogicalKeyboardKey.numpadAdd) {
        widget.controller.stepTextSize(1);
        return true;
      }
      if (event.logicalKey == LogicalKeyboardKey.minus ||
          event.logicalKey == LogicalKeyboardKey.numpadSubtract) {
        widget.controller.stepTextSize(-1);
        return true;
      }
      if (event.logicalKey == LogicalKeyboardKey.digit0 ||
          event.logicalKey == LogicalKeyboardKey.numpad0) {
        widget.controller.resetTextSize();
        return true;
      }

      final tabKeys = <LogicalKeyboardKey, int>{
        LogicalKeyboardKey.digit1: 0,
        LogicalKeyboardKey.digit2: 1,
        LogicalKeyboardKey.digit3: 2,
        LogicalKeyboardKey.digit4: 3,
        LogicalKeyboardKey.digit5: 4,
        LogicalKeyboardKey.digit6: 5,
      };
      final tabIndex = tabKeys[event.logicalKey];
      if (tabIndex != null &&
          tabIndex < DesktopNavDestination.values.length) {
        widget.controller
            .requestDestination(DesktopNavDestination.values[tabIndex]);
        return true;
      }

      if (event.logicalKey == LogicalKeyboardKey.keyH) {
        final notOnChat =
            widget.controller.currentDestination != DesktopNavDestination.chat;
        if (notOnChat) {
          unawaited(() async {
            final allowed = await widget.controller.requestDestination(
              DesktopNavDestination.chat,
            );
            if (!mounted || !allowed) return;
            final toggler = _chatHistoryDrawerToggler;
            if (toggler != null) {
              // Ensure History Drawer is open when switching from another tab.
              if (_chatHistoryDrawerCloser == null ||
                  !_visitedDestinations.contains(DesktopNavDestination.chat)) {
                toggler();
              } else {
                final wasOpen = _chatHistoryDrawerCloser!.call();
                if (!wasOpen) {
                  toggler();
                } else {
                  // Keep open when jumping into Chat from Settings via Ctrl+H.
                  toggler();
                }
              }
            } else {
              _pendingToggleHistoryDrawer = true;
            }
          }());
        } else {
          _chatHistoryDrawerToggler?.call();
        }
        return true;
      }
    }

    if (hasNoModifiers &&
        event.logicalKey == LogicalKeyboardKey.slash &&
        !_isEditableTextFocused()) {
      unawaited(_jumpToAskChat());
      return true;
    }

    final vc = _voiceController;
    if (vc != null) {
      if (VoiceShortcutKeyMapper.matchesKeyEvent(
        event,
        vc.shortcuts.inAppToggle,
      )) {
        if (vc.isLiveVoiceActive) {
          unawaited(vc.stopLiveVoice());
        } else {
          unawaited(widget.controller.requestDestination(DesktopNavDestination.chat));
          unawaited(vc.startLiveVoice());
        }
        return true;
      }
      final isF8Backup = event.logicalKey == LogicalKeyboardKey.f8 &&
          hasNoModifiers &&
          vc.shortcuts.inAppToggle.virtualKey != 0x77 &&
          vc.shortcuts.pushToTalk.virtualKey != 0x77;
      if (VoiceShortcutKeyMapper.matchesKeyEvent(
            event,
            vc.shortcuts.muteToggle,
          ) ||
          isF8Backup) {
        unawaited(vc.setMuted(!vc.isAudioMuted));
        return true;
      }
    }

    if (event.logicalKey == LogicalKeyboardKey.escape && hasNoModifiers) {
      // Yield to any open modal route (e.g. Shortcuts Help or confirmation dialogs)
      // so Flutter's Navigator closes the dialog cleanly on Esc.
      if (ModalRoute.of(context)?.isCurrent != true ||
          _isEditableTextFocused()) {
        return false;
      }
      if (_isBacklogDrawerOpen) {
        setState(() => _isBacklogDrawerOpen = false);
        return true;
      }
      if (widget.controller.currentDestination == DesktopNavDestination.chat &&
          (_chatHistoryDrawerCloser?.call() ?? false)) {
        return true;
      }
      if (_toastController.dismissLatest()) {
        return true;
      }
      if (widget.controller.currentDestination == DesktopNavDestination.studio &&
          (_studioController?.isEditing ?? false) &&
          _studioBackToRosterRequester != null) {
        _studioBackToRosterRequester!.call();
        return true;
      }
      return false;
    }
    return false;
  }

  @override
  void dispose() {
    _chatComposerFocusRequester = null;
    _studioBackToRosterRequester = null;
    HardwareKeyboard.instance.removeHandler(_handleShellHardwareKey);
    widget.controller.removeListener(_handleDestinationChange);
    widget.profileController?.removeListener(_handleProfileChange);
    widget.chatController?.removeListener(_handleProfileChange);
    _scheduleController?.removeListener(_handleScheduleErrorToast);
    _voiceController?.removeListener(_handleVoiceErrorToast);
    widget.chatController?.removeListener(_handleChatErrorToast);
    _toolPolicyController?.removeListener(_handleToolPolicyChange);
    _toastController.dispose();
    _memorySearchFocusNode.dispose();
    _settingsSearchFocusNode.dispose();
    if (_ownsStudioController) {
      _studioController?.dispose();
    }
    if (_ownsMemoryController) {
      _memoryController?.dispose();
    }
    if (_ownsScheduleController) {
      _scheduleController?.dispose();
    } else if (_scheduleController?.onNavigateRequested ==
        _handleToastNavigation) {
      _scheduleController?.onNavigateRequested = null;
    }
    if (_ownsToolPolicyController) {
      _toolPolicyController?.dispose();
    }
    if (_ownsVoiceController) {
      _voiceController?.dispose();
    }
    if (_ownsToastAdapter) {
      _toastAdapter?.dispose();
    }
    try {
      if (widget.coordinator?.onResourceModeSelected ==
          _handleTrayResourceModeSelected) {
        widget.coordinator?.onResourceModeSelected = null;
      }
      if (widget.coordinator?.onTrayMenuOpening ==
          _refreshResourcePolicyForTray) {
        widget.coordinator?.onTrayMenuOpening = null;
      }
    } on UnimplementedError {
      // Ignore minimal fakes.
    }
    _resourcePolicyNotifier.dispose();
    super.dispose();
  }

  Future<bool> _handleNavigationGuard(DesktopNavDestination from, DesktopNavDestination to) async {
    final studio = _studioController;
    final hasDirtyStudio = studio != null &&
        (studio.draft?.isDirty == true || studio.hasPendingLocalMedia);
    if (from == DesktopNavDestination.studio && hasDirtyStudio) {
      final draft = studio.draft;
      final label = draft?.name ?? 'current character';
      final decision = await showDialog<String>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Unsaved Studio Customizations'),
          content: Text('You have unsaved changes to "$label". What would you like to do before leaving Studio?'),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('stay'),
              child: const Text('Stay in Studio'),
            ),
            TextButton(
              onPressed: () => Navigator.of(ctx).pop('discard'),
              child: const Text('Discard & Leave'),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(ctx).pop('save'),
              child: const Text('Save & Leave'),
            ),
          ],
        ),
      );

      if (decision == 'save') {
        final success = await studio.saveDraft();
        if (success &&
            studio.draft?.isDirty == false &&
            !studio.hasPendingLocalMedia) {
          return true;
        }
        return false;
      } else if (decision == 'discard') {
        return true;
      }
      return false;
    }
    return true;
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        _visitedDestinations.add(widget.controller.currentDestination);
        final currentDest = widget.controller.currentDestination;
        final theme = Theme.of(context);
        final baseExt = theme.extension<CompanionThemeExtension>();
        final isDark = theme.brightness == Brightness.dark;
        final disableAnimations =
            MediaQuery.maybeDisableAnimationsOf(context) ?? false;
        final highContrast = MediaQuery.maybeHighContrastOf(context) ?? false;
        final lowImpactYield = widget.controller.lowImpactVisualYield;

        CompanionThemeExtension? effectiveExt = baseExt;
        if (effectiveExt != null &&
            (disableAnimations || highContrast || lowImpactYield)) {
          effectiveExt = effectiveExt.copyWith(
            animationPreference: (disableAnimations || lowImpactYield)
                ? AnimationPreference.none
                : effectiveExt.animationPreference,
            glassBlur: lowImpactYield ? 0.0 : effectiveExt.glassBlur,
            borderSubtle: highContrast
                ? effectiveExt.textMuted
                : effectiveExt.borderSubtle,
            surfaceGlassBorder: highContrast
                ? effectiveExt.textSecondary
                : effectiveExt.surfaceGlassBorder,
          );
        }

        final shellTheme = (effectiveExt != null && effectiveExt != baseExt)
            ? theme.copyWith(extensions: [effectiveExt])
            : theme;
        final headerMerge = Listenable.merge([
          if (widget.chatController != null) widget.chatController!,
          if (widget.profileController != null) widget.profileController!,
          if (_scheduleController != null) _scheduleController,
          if (_toolPolicyController != null) _toolPolicyController,
          if (_voiceController != null) _voiceController,
          _resourcePolicyNotifier,
        ]);

        final customWallpaperProvider =
            widget.controller.resolveCustomWallpaperImageProvider();

        return Theme(
          data: shellTheme,
          child: Focus(
            autofocus: true,
            child: Scaffold(
              backgroundColor: effectiveExt?.appBg ??
                  (isDark ? CompanionColors.darkAppBg : CompanionColors.lightAppBg),
              body: CompanionToastScope(
                controller: _toastController,
                child: DesktopAutoScrollOverlay(
                child: CompanionMicaScope(
                settings: widget.controller.backgroundSettings,
                customImageProvider: customWallpaperProvider,
                lowImpactYield: lowImpactYield,
                child: Stack(
                  children: [
                    // Atmospheric Wallpaper Canvas behind all SoftGlass surfaces
                    Positioned.fill(
                      child: CompanionBackgroundLayer(
                        settings: widget.controller.backgroundSettings,
                        customImageProvider: customWallpaperProvider,
                        lowImpactYield: lowImpactYield,
                      ),
                    ),

                    // Main Layout: Full-width 56px Glass Top Header + (Rail | Workspace)
                    SafeArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          RepaintBoundary(
                            child: ListenableBuilder(
                              listenable: headerMerge,
                              builder: (context, _) {
                                return DesktopTopHeader(
                                  controller: widget.controller,
                                  chatController: widget.chatController,
                                  profileController: widget.profileController,
                                  scheduleController: _scheduleController,
                                  toolPolicyController: _toolPolicyController,
                                  voiceController: _voiceController,
                                  resourcePolicy: _resourcePolicyNotifier.value,
                                  onResourceModeSelected:
                                      _handleTrayResourceModeSelected,
                                  onToggleNotificationDrawer: () => setState(
                                    () => _isBacklogDrawerOpen =
                                        !_isBacklogDrawerOpen,
                                  ),
                                  activeProfileName:
                                      _resolveActiveProfileName(),
                                );
                              },
                            ),
                          ),
                          Expanded(
                            child: Row(
                              children: [
                                DesktopNavigationRail(
                                  controller: widget.controller,
                                  coordinator: widget.coordinator,
                                  profileController: widget.profileController,
                                  isRuntimeConnected:
                                      widget.chatController?.isConnected,
                                  connectionStatus:
                                      widget.chatController?.connectionStatus,
                                  onHideToTrayRequested: () =>
                                      widget.coordinator?.hideToTray(),
                                  onExitRequested: _handleExitCompanion,
                                  onOpenLifecycleSettings: () => widget
                                      .controller
                                      .requestOpenSettingsSection(
                                    SettingsSectionId.general,
                                  ),
                                  onOpenShortcutsDialog: () =>
                                      unawaited(_toggleShortcutsDialog()),
                                ),
                                Expanded(
                                  child: Stack(
                                    fit: StackFit.expand,
                                    children: [
                                      for (final destination
                                          in _visitedDestinations)
                                        Offstage(
                                          offstage: currentDest != destination,
                                          child: TickerMode(
                                            enabled: currentDest == destination,
                                            child: _FreezeLayoutWhenHidden(
                                              hidden:
                                                  currentDest != destination,
                                              child: _buildActiveScreen(
                                                destination,
                                              ),
                                            ),
                                          ),
                                        ),
                                      Positioned.fill(
                                        child: ListenableBuilder(
                                          listenable: Listenable.merge([
                                            if (widget.chatController != null)
                                              widget.chatController!,
                                            if (_studioController != null)
                                              _studioController,
                                          ]),
                                          builder: (context, _) {
                                            final isHidden = currentDest ==
                                                    DesktopNavDestination.chat ||
                                                (currentDest ==
                                                        DesktopNavDestination
                                                            .studio &&
                                                    (_studioController
                                                            ?.isEditing ??
                                                        false)) ||
                                                _isBacklogDrawerOpen;
                                            if (isHidden) {
                                              return const SizedBox.shrink();
                                            }
                                            final displayName =
                                                (widget.chatController
                                                            ?.isConnected ??
                                                        false)
                                                    ? resolveSafeCompanionDisplayName(
                                                        widget.chatController
                                                            ?.getActiveProfileCharacterName(),
                                                      )
                                                    : 'Companion';
                                            return LayoutBuilder(
                                              builder: (context, constraints) {
                                                final isWideStudioRoster =
                                                    currentDest ==
                                                            DesktopNavDestination
                                                                .studio &&
                                                        constraints.maxWidth >=
                                                            900;
                                                return Align(
                                                  alignment:
                                                      Alignment.bottomCenter,
                                                  child: Padding(
                                                    padding: EdgeInsets.only(
                                                      left: CompanionSpacing.md,
                                                      right: isWideStudioRoster
                                                          ? 332.0
                                                          : CompanionSpacing.md,
                                                      bottom:
                                                          CompanionSpacing.md,
                                                    ),
                                                    child: GlobalAskPill(
                                                      companionName:
                                                          displayName,
                                                      onPressed: () =>
                                                          unawaited(
                                                        _jumpToAskChat(),
                                                      ),
                                                    ),
                                                  ),
                                                );
                                              },
                                            );
                                          },
                                        ),
                                      ),
                                    CompanionToastOverlay(
                                      controller: _toastController,
                                      topOffset: 16.0,
                                    ),
                                    if (_scheduleController != null)
                                      Positioned.fill(
                                        child: ListenableBuilder(
                                          listenable: _scheduleController,
                                          builder: (context, _) {
                                            final centerAlert =
                                                _scheduleController
                                                    .centerPopupAlert;
                                            return IgnorePointer(
                                              ignoring: centerAlert == null,
                                              child: centerAlert == null
                                                  ? const SizedBox.shrink()
                                                  : _buildCenterAlertModal(
                                                      context,
                                                      _scheduleController,
                                                      centerAlert,
                                                      effectiveExt,
                                                    ),
                                            );
                                          },
                                        ),
                                      ),
                                    if (_scheduleController != null)
                                      Positioned(
                                        top: CompanionSpacing.md,
                                        left: CompanionSpacing.xl,
                                        right: CompanionSpacing.xl,
                                        child: ListenableBuilder(
                                          listenable: _scheduleController,
                                          builder: (context, _) {
                                            final topAlert =
                                                _scheduleController
                                                    .topBannerAlert;
                                            if (topAlert == null) {
                                              return const SizedBox.shrink();
                                            }
                                            return Align(
                                              alignment: Alignment.topRight,
                                              child: _buildActiveAlertBanner(
                                                context,
                                                _scheduleController,
                                                topAlert,
                                                effectiveExt,
                                              ),
                                            );
                                          },
                                        ),
                                      ),
                                    if (_isBacklogDrawerOpen &&
                                        _scheduleController != null) ...[
                                      Positioned.fill(
                                        child: GestureDetector(
                                          key: const Key(
                                            'backlog_drawer_dismiss_barrier',
                                          ),
                                          behavior: HitTestBehavior.translucent,
                                          onTap: () => setState(
                                            () => _isBacklogDrawerOpen = false,
                                          ),
                                        ),
                                      ),
                                      Positioned(
                                        top: 0,
                                        bottom: 0,
                                        right: 0,
                                        child: NotificationBacklogDrawer(
                                          controller: _scheduleController,
                                          activeProfileName:
                                              _resolveActiveProfileName(),
                                          onClose: () => setState(
                                            () => _isBacklogDrawerOpen = false,
                                          ),
                                          onOpenChat: () {
                                            setState(
                                              () => _isBacklogDrawerOpen = false,
                                            );
                                            widget.controller.requestDestination(
                                              DesktopNavDestination.chat,
                                            );
                                          },
                                          onOpenHistory: () {
                                            setState(
                                              () => _isBacklogDrawerOpen = false,
                                            );
                                            _scheduleController.selectSection(
                                              ScheduleSection.notifications,
                                            );
                                            widget.controller.requestDestination(
                                              DesktopNavDestination.schedule,
                                            );
                                          },
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              ),
              ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildActiveScreen(DesktopNavDestination destination) {
    switch (destination) {
      case DesktopNavDestination.home:
        return HomeScreen(
          key: const ValueKey('home_screen'),
          chatController: widget.chatController,
          scheduleController: _scheduleController,
          memoryController: _memoryController,
          studioController: _studioController,
          profileController: widget.profileController,
          resourcePolicyListenable: _resourcePolicyNotifier,
          onNavigateToChat: () => unawaited(_jumpToAskChat()),
          onNavigateToSchedule: () => widget.controller.requestDestination(
            DesktopNavDestination.schedule,
          ),
          onNavigateToMemory: () => widget.controller.requestDestination(
            DesktopNavDestination.memory,
          ),
          onNavigateToStudio: () => widget.controller.requestDestination(
            DesktopNavDestination.studio,
          ),
          onNavigateToModelsSettings: () =>
              widget.controller.requestOpenSettingsSection(
            SettingsSectionId.runtime,
          ),
          onOpenNotifications: () =>
              setState(() => _isBacklogDrawerOpen = true),
        );
      case DesktopNavDestination.chat:
        final chatListenable = Listenable.merge([
          if (widget.chatController != null) widget.chatController!,
          if (_studioController != null) _studioController,
        ]);
        return ListenableBuilder(
          key: const ValueKey('chat_screen_icon_scope'),
          listenable: chatListenable,
          builder: (context, _) {
            final activeInst =
                widget.chatController?.activeCharacterState?.activeInstance;
            final isOnline = widget.chatController?.isConnected ?? false;
            final companionIconProvider = (isOnline && activeInst != null)
                ? _studioController?.resolveCharacterIconProvider(
                    instanceId: activeInst.id,
                    fallbackAsset: activeInst.avatarAsset,
                  )
                : null;
            return ChatScreen(
              key: const ValueKey('chat_screen'),
              controller: widget.chatController,
              toolPolicyController: _toolPolicyController,
              voiceController: _voiceController,
              clientSettings: widget.clientSettings,
              isActiveTab: widget.controller.currentDestination ==
                  DesktopNavDestination.chat,
              companionIconProvider: companionIconProvider,
              onRegisterCloseHistoryDrawer: (closer) =>
                  _chatHistoryDrawerCloser = closer,
              onRegisterToggleHistoryDrawer: (toggler) {
                _chatHistoryDrawerToggler = toggler;
                if (toggler != null && _pendingToggleHistoryDrawer) {
                  _pendingToggleHistoryDrawer = false;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      toggler();
                    }
                  });
                }
              },
              onRegisterFocusComposer: (focusFn) {
                _chatComposerFocusRequester = focusFn;
                if (focusFn != null && _pendingFocusComposer) {
                  _pendingFocusComposer = false;
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      focusFn();
                    }
                  });
                }
              },
              onNavigateToSettings: () => widget.controller
                  .requestDestination(DesktopNavDestination.settings),
            );
          },
        );
      case DesktopNavDestination.schedule:
        return ScheduleScreen(
          key: const ValueKey('schedule_screen'),
          controller: _scheduleController,
          onNavigateToSettings: () => widget.controller.requestDestination(
            DesktopNavDestination.settings,
          ),
          onNavigateToChat: () => widget.controller.requestDestination(
            DesktopNavDestination.chat,
          ),
        );
      case DesktopNavDestination.memory:
        return MemoryScreen(
          key: const ValueKey('memory_screen'),
          controller: _memoryController,
          searchFocusNode: _memorySearchFocusNode,
        );
      case DesktopNavDestination.studio:
        final studio = _studioController;
        if (studio != null) {
          return StudioScreen(
            key: const ValueKey('studio_screen'),
            controller: studio,
            voiceController: _voiceController,
            shellAdapter: widget.shellAdapter ?? const WindowsShellAdapter(),
            lowImpactYield: widget.controller.lowImpactVisualYield,
            animationPreference: widget.controller.animationPreference,
            onNavigateToSettings: () => widget.controller.requestDestination(DesktopNavDestination.settings),
            onRegisterBackToRoster: (cb) => _studioBackToRosterRequester = cb,
          );
        }
        return const Center(child: Text('Studio unavailable'));
      case DesktopNavDestination.settings:
        return SettingsScreen(
          key: const ValueKey('settings_screen'),
          controller: widget.controller,
          coordinator: widget.coordinator,
          chatController: widget.chatController,
          profileController: widget.profileController,
          runtimeCoordinator: widget.runtimeCoordinator,
          clientSettings: widget.clientSettings,
          credentialStore: widget.credentialStore,
          scheduleController: _scheduleController,
          toolPolicyController: _toolPolicyController,
          voiceController: _voiceController,
          shellAdapter: widget.shellAdapter ?? const WindowsShellAdapter(),
          resourceStatusListenable: _resourcePolicyNotifier,
          onResourcePolicyChanged: _syncTrayFromResourcePolicy,
          searchFocusNode: _settingsSearchFocusNode,
        );
    }
  }

  Widget _buildActiveAlertBanner(
    BuildContext context,
    DesktopScheduleController ctrl,
    NotificationEventOut alert,
    CompanionThemeExtension? ext,
  ) {
    final isUrgent = ctrl.isUrgentAlert(alert);
    final isTaskReminder = ctrl.isTaskReminderAlert(alert);
    final isRoutine = alert.sourceType == 'routine';
    final accentColor = isUrgent
        ? (ext?.danger ?? CompanionColors.danger)
        : (ext?.accent ?? CompanionColors.lightAccent);
    final nonModalCount =
        ctrl.activeAlerts.where((e) => !ctrl.usesCenterPopup(e)).length;
    final kindLabel = switch (alert.sourceType) {
      'routine' => 'ROUTINE',
      'task_reminder' => 'TASK REMINDER',
      'alarm' => 'ALARM',
      _ => 'REMINDER',
    };

    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 420),
      child: SoftGlassPanel(
        key: const Key('shell_active_alert_banner'),
        padding: const EdgeInsets.all(CompanionSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: accentColor.withValues(alpha: 0.14),
                    borderRadius: CompanionRadius.borderSm,
                  ),
                  child: Icon(
                    isRoutine
                        ? LucideIcons.sparkles
                        : LucideIcons.bellRing,
                    size: 18,
                    color: accentColor,
                  ),
                ),
                const SizedBox(width: CompanionSpacing.sm),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        children: [
                          Text(
                            kindLabel,
                            style: CompanionTypography.caption.copyWith(
                              color: accentColor,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.6,
                            ),
                          ),
                          if (nonModalCount > 1) ...[
                            const SizedBox(width: CompanionSpacing.xs),
                            Text(
                              '(+${nonModalCount - 1} more)',
                              style: CompanionTypography.caption.copyWith(
                                color: ext?.textMuted,
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        alert.title,
                        style: CompanionTypography.bodyMedium.copyWith(
                          color: ext?.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      if (alert.body != null &&
                          alert.body!.trim().isNotEmpty) ...[
                        const SizedBox(height: 2),
                        Text(
                          alert.body!,
                          style: CompanionTypography.bodySmall.copyWith(
                            color: ext?.textSecondary,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: CompanionSpacing.sm),
            Wrap(
              spacing: CompanionSpacing.xs,
              runSpacing: CompanionSpacing.xs,
              children: [
                FilledButton.tonal(
                  key: const Key('banner_acknowledge_button'),
                  onPressed: ctrl.isMutating
                      ? null
                      : () => ctrl.acknowledgeNotification(
                            alert.id,
                            completeTask: isTaskReminder,
                          ),
                  child: Text(ctrl.primaryActionLabel(alert)),
                ),
                if (!isRoutine)
                  OutlinedButton(
                    key: const Key('banner_snooze_button'),
                    onPressed: ctrl.isMutating
                        ? null
                        : () => ctrl.snoozeNotification(alert.id),
                    child: const Text('Snooze 10m'),
                  ),
                if (isRoutine)
                  OutlinedButton(
                    key: const Key('banner_open_chat_button'),
                    onPressed: ctrl.isMutating
                        ? null
                        : () async {
                            await ctrl.markNotificationRead(alert.id);
                            widget.controller.requestDestination(
                              DesktopNavDestination.chat,
                            );
                          },
                    child: const Text('Open Chat'),
                  ),
                TextButton(
                  key: const Key('banner_dismiss_button'),
                  onPressed: ctrl.isMutating
                      ? null
                      : () => ctrl.dismissNotification(alert.id),
                  child: const Text('Dismiss'),
                ),
                TextButton(
                  key: const Key('banner_view_all_button'),
                  onPressed: () =>
                      setState(() => _isBacklogDrawerOpen = true),
                  child: const Text('View All'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCenterAlertModal(
    BuildContext context,
    DesktopScheduleController ctrl,
    NotificationEventOut alert,
    CompanionThemeExtension? ext,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isUrgent = ctrl.isUrgentAlert(alert);
    final isTaskReminder = ctrl.isTaskReminderAlert(alert);
    final accentColor = isUrgent
        ? (ext?.danger ?? CompanionColors.danger)
        : (ext?.accent ?? CompanionColors.lightAccent);
    final modalCount =
        ctrl.activeAlerts.where((e) => ctrl.usesCenterPopup(e)).length;
    final triggeredLocal = parseServerUtcDateTime(alert.triggeredAt);
    final headerLabel = switch (alert.sourceType) {
      'alarm' => 'ALARM RINGING',
      'task_reminder' => 'TASK REMINDER',
      _ => 'REMINDER DUE',
    };

    return Container(
      color: Colors.black.withValues(alpha: isDark ? 0.56 : 0.34),
      padding: const EdgeInsets.all(CompanionSpacing.lg),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 460),
          child: SoftGlassPanel(
            key: const Key('shell_center_alert_modal'),
            padding: const EdgeInsets.all(CompanionSpacing.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: accentColor.withValues(alpha: 0.16),
                        borderRadius: CompanionRadius.borderMd,
                      ),
                      child: Icon(
                        isUrgent
                            ? LucideIcons.alarmClockCheck
                            : LucideIcons.bellRing,
                        size: 24,
                        color: accentColor,
                      ),
                    ),
                    const SizedBox(width: CompanionSpacing.md),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            modalCount > 1
                                ? '$headerLabel (+${modalCount - 1} more)'
                                : headerLabel,
                            style: CompanionTypography.caption.copyWith(
                              color: accentColor,
                              fontWeight: FontWeight.w700,
                              letterSpacing: 0.7,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            alert.title,
                            style: CompanionTypography.titleMedium.copyWith(
                              color: ext?.textPrimary,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                if (triggeredLocal != null) ...[
                  const SizedBox(height: CompanionSpacing.sm),
                  Text(
                    formatDateTime12h(triggeredLocal),
                    style: CompanionTypography.caption.copyWith(
                      color: ext?.textMuted,
                    ),
                  ),
                ],
                if (alert.body != null && alert.body!.trim().isNotEmpty) ...[
                  const SizedBox(height: CompanionSpacing.sm),
                  Text(
                    alert.body!,
                    style: CompanionTypography.bodyMedium.copyWith(
                      color: ext?.textSecondary,
                    ),
                  ),
                ],
                const SizedBox(height: CompanionSpacing.lg),
                Wrap(
                  spacing: CompanionSpacing.sm,
                  runSpacing: CompanionSpacing.sm,
                  alignment: WrapAlignment.end,
                  children: [
                    TextButton(
                      key: const Key('center_alert_view_all_button'),
                      onPressed: () =>
                          setState(() => _isBacklogDrawerOpen = true),
                      child: const Text('View All'),
                    ),
                    TextButton(
                      key: const Key('center_alert_dismiss_button'),
                      onPressed: ctrl.isMutating
                          ? null
                          : () => ctrl.dismissNotification(alert.id),
                      child: const Text('Dismiss'),
                    ),
                    OutlinedButton(
                      key: const Key('center_alert_snooze_button'),
                      onPressed: ctrl.isMutating
                          ? null
                          : () => ctrl.snoozeNotification(alert.id),
                      child: const Text('Snooze 10m'),
                    ),
                    FilledButton(
                      key: const Key('center_alert_primary_button'),
                      style: isUrgent
                          ? FilledButton.styleFrom(
                              backgroundColor: accentColor,
                              foregroundColor: Colors.white,
                            )
                          : null,
                      onPressed: ctrl.isMutating
                          ? null
                          : () => ctrl.acknowledgeNotification(
                                alert.id,
                                completeTask: isTaskReminder,
                              ),
                      child: Text(ctrl.primaryActionLabel(alert)),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FreezeLayoutWhenHidden extends SingleChildRenderObjectWidget {
  const _FreezeLayoutWhenHidden({
    required this.hidden,
    required super.child,
  });

  final bool hidden;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderFreezeLayoutWhenHidden(hidden);

  @override
  void updateRenderObject(
    BuildContext context,
    covariant _RenderFreezeLayoutWhenHidden renderObject,
  ) {
    renderObject.hidden = hidden;
  }
}

class _RenderFreezeLayoutWhenHidden extends RenderProxyBox {
  _RenderFreezeLayoutWhenHidden(this._hidden);

  bool _hidden;
  bool get hidden => _hidden;
  set hidden(bool value) {
    if (_hidden == value) return;
    _hidden = value;
    if (!_hidden) {
      markNeedsLayout();
    }
  }

  @override
  void performLayout() {
    final c = child;
    if (c == null) {
      size = constraints.smallest;
      return;
    }
    if (_hidden && c.hasSize) {
      size = constraints.constrain(c.size);
      return;
    }
    c.layout(constraints, parentUsesSize: true);
    size = c.size;
  }
}
