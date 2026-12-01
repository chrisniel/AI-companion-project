import 'dart:async';
import 'dart:io';
import 'package:ai_companion_desktop/features/chat/desktop_chat_controller.dart';
import 'package:companion_api/companion_api.dart';
import 'package:flutter/material.dart';
import '../../platform/companion_error_formatter.dart';
import '../../platform/desktop_client_settings.dart';
import 'character_stage_presenter.dart';

/// Five session states for Desktop Character Studio (Section 3.5.1).
enum StudioSessionStatus {
  authenticatedReady,
  validatingConnection,
  runtimeOffline,
  sessionExpiredOrRevoked,
  confirmedProfileSwitch,
}

/// Mutable draft for the Character Studio inspector.
class CharacterStudioDraft {
  CharacterStudioDraft({
    String? instanceId,
    required this.sourceTemplateId,
    required String name,
    required String summary,
    required String lore,
    required String systemPrompt,
    required String avatarAsset,
    required String presetId,
    CharacterTraitVector? traits,
    String? voiceId,
    this.isLegacyPlaceholder = false,
    required this.onChanged,
  })  : _instanceId = instanceId,
        _name = name,
        _summary = summary,
        _lore = lore,
        _systemPrompt = systemPrompt,
        _avatarAsset = avatarAsset,
        _presetId = presetId,
        _traits = traits,
        _voiceId = (voiceId == null || voiceId.isEmpty) ? null : voiceId,
        _initialName = name,
        _initialSummary = summary,
        _initialLore = lore,
        _initialSystemPrompt = systemPrompt,
        _initialAvatarAsset = avatarAsset,
        _initialPresetId = presetId,
        _initialTraits = traits,
        _initialVoiceId = (voiceId == null || voiceId.isEmpty) ? null : voiceId;

  String? _instanceId;
  String? get instanceId => _instanceId;
  final String sourceTemplateId;
  final bool isLegacyPlaceholder;
  final VoidCallback onChanged;

  bool get isReadOnly => isLegacyPlaceholder;
  int _revision = 0;
  int get revision => _revision;
  bool _hasUncertainCreation = false;
  bool get hasUncertainCreation => _hasUncertainCreation;

  void markUncertainCreation() {
    _hasUncertainCreation = true;
    _revision++;
    onChanged();
  }

  String _name;
  String _summary;
  String _lore;
  String _systemPrompt;
  String _avatarAsset;
  String _presetId;
  CharacterTraitVector? _traits;
  String? _voiceId;

  String _initialName;
  String _initialSummary;
  String _initialLore;
  String _initialSystemPrompt;
  String _initialAvatarAsset;
  String _initialPresetId;
  CharacterTraitVector? _initialTraits;
  String? _initialVoiceId;

  bool get isNew => _instanceId == null;
  String get name => _name;
  String get summary => _summary;
  String get lore => _lore;
  String get systemPrompt => _systemPrompt;
  String get avatarAsset => _avatarAsset;
  String get presetId => _presetId;
  CharacterTraitVector? get traits => _traits;
  String? get voiceId => _voiceId;

  bool get isDirty =>
      _hasUncertainCreation ||
      _name != _initialName ||
      _summary != _initialSummary ||
      _lore != _initialLore ||
      _systemPrompt != _initialSystemPrompt ||
      _avatarAsset != _initialAvatarAsset ||
      _presetId != _initialPresetId ||
      _traits != _initialTraits ||
      _voiceId != _initialVoiceId;

  void updateName(String val) {
    if (isReadOnly) return;
    if (_name != val) {
      _name = val;
      _revision++;
      onChanged();
    }
  }

  void updateSummary(String val) {
    if (isReadOnly) return;
    if (_summary != val) {
      _summary = val;
      _revision++;
      onChanged();
    }
  }

  void updateLore(String val) {
    if (isReadOnly) return;
    if (_lore != val) {
      _lore = val;
      _revision++;
      onChanged();
    }
  }

  void updateSystemPrompt(String val) {
    if (isReadOnly) return;
    if (_systemPrompt != val) {
      _systemPrompt = val;
      _revision++;
      onChanged();
    }
  }

  void updateAvatar(String val) {
    if (isReadOnly) return;
    if (_avatarAsset != val) {
      _avatarAsset = val;
      _revision++;
      onChanged();
    }
  }

  void updateVoiceId(String? val) {
    if (isReadOnly) return;
    final normalized = (val == null || val.trim().isEmpty) ? null : val.trim();
    if (_voiceId != normalized) {
      _voiceId = normalized;
      _revision++;
      onChanged();
    }
  }

  void updatePreset(String newPresetId, CharacterTraitVector presetTraits) {
    if (isReadOnly) return;
    _presetId = newPresetId;
    _traits = presetTraits;
    _revision++;
    onChanged();
  }

  void updateTrait(String traitName, int val) {
    if (isReadOnly) return;
    final clamped = val.clamp(0, 100);
    final cur = _traits ?? const CharacterTraitVector(
      warmth: 50, teasing: 50, guardedness: 50, directness: 50,
      expressiveness: 50, affection: 50, formality: 50, verbosity: 50,
    );
    _traits = CharacterTraitVector(
      warmth: traitName == 'warmth' ? clamped : cur.warmth,
      teasing: traitName == 'teasing' ? clamped : cur.teasing,
      guardedness: traitName == 'guardedness' ? clamped : cur.guardedness,
      directness: traitName == 'directness' ? clamped : cur.directness,
      expressiveness: traitName == 'expressiveness' ? clamped : cur.expressiveness,
      affection: traitName == 'affection' ? clamped : cur.affection,
      formality: traitName == 'formality' ? clamped : cur.formality,
      verbosity: traitName == 'verbosity' ? clamped : cur.verbosity,
    );
    // Diverging from named preset switches presetId to 'custom'
    _presetId = 'custom';
    _revision++;
    onChanged();
  }

  void resetTraitToTemplate(String traitName, CharacterTraitVector tmplTraits) {
    if (isReadOnly) return;
    int resetVal;
    switch (traitName) {
      case 'warmth': resetVal = tmplTraits.warmth; break;
      case 'teasing': resetVal = tmplTraits.teasing; break;
      case 'guardedness': resetVal = tmplTraits.guardedness; break;
      case 'directness': resetVal = tmplTraits.directness; break;
      case 'expressiveness': resetVal = tmplTraits.expressiveness; break;
      case 'affection': resetVal = tmplTraits.affection; break;
      case 'formality': resetVal = tmplTraits.formality; break;
      case 'verbosity': resetVal = tmplTraits.verbosity; break;
      default: return;
    }
    updateTrait(traitName, resetVal);
  }

  void resetAllTraitsToTemplate(CharacterTraitVector tmplTraits, String? tmplPresetId) {
    if (isReadOnly) return;
    _traits = tmplTraits;
    _presetId = tmplPresetId ?? 'custom';
    _revision++;
    onChanged();
  }

  /// Reconciles draft with a committed server instance while strictly preserving
  /// user edits that occurred after the request snapshot was taken.
  void reconcileSavedInstance(CharacterInstanceOut saved, int snapshotRevision) {
    _instanceId = saved.id;
    _hasUncertainCreation = false;
    _initialName = saved.name;
    _initialSummary = saved.summary;
    _initialLore = saved.lore;
    _initialSystemPrompt = saved.systemPrompt;
    _initialAvatarAsset = saved.avatarAsset;
    _initialPresetId = saved.presetId ?? 'custom';
    _initialTraits = saved.traits;
    _initialVoiceId = saved.voiceId;

    if (_revision == snapshotRevision) {
      _name = saved.name;
      _summary = saved.summary;
      _lore = saved.lore;
      _systemPrompt = saved.systemPrompt;
      _avatarAsset = saved.avatarAsset;
      _presetId = saved.presetId ?? 'custom';
      _traits = saved.traits;
      _voiceId = saved.voiceId;
    }
    onChanged();
  }
}

/// Immutable snapshot of a submitted update payload for uncertain write reconciliation.
class PendingUpdateSnapshot {
  const PendingUpdateSnapshot({
    required this.instanceId,
    required this.targetDraft,
    required this.snapshotRevision,
    required this.submittedUpdate,
    this.submittedClearVoiceId = false,
    required this.baselineInstance,
  });

  final String instanceId;
  final CharacterStudioDraft targetDraft;
  final int snapshotRevision;
  final CharacterInstanceUpdate submittedUpdate;
  final bool submittedClearVoiceId;
  final CharacterInstanceOut? baselineInstance;
}

/// Controller managing Character Studio catalog, session fencing, Two-Mode UX,
/// and local [StudioMediaConfig] persistence.
class DesktopStudioController extends ChangeNotifier {
  DesktopStudioController({
    required this.chat,
    DesktopClientSettings? clientSettings,
  }) : _clientSettings = clientSettings {
    _boundProfileEpoch = chat.profileEpoch;
    _boundProfileId = chat.authenticatedProfileId;
    chat.addListener(_onChatChanged);
    _classifySession(
      status: chat.connectionStatus,
      authProfileId: chat.authenticatedProfileId,
      epoch: chat.profileEpoch,
    );
    _hydrateMediaConfig();
  }

  final DesktopChatController chat;
  DesktopClientSettings? _clientSettings;

  int _sessionFenceId = 0;
  int _readGeneration = 0;
  int _activeMutationToken = 0;
  bool _isMutating = false;
  bool _isDisposed = false;

  PendingUpdateSnapshot? _pendingUpdateSnapshot;
  CharacterInstanceCreate? _uncertainCreatePayload;

  String? _boundProfileId;
  int _boundProfileEpoch = -1;

  StudioSessionStatus _sessionStatus = StudioSessionStatus.runtimeOffline;

  List<CharacterTemplateOut> _templates = [];
  List<CharacterPresetOut> _presets = [];
  NeutralAssistantOut? _neutral;
  List<CharacterInstanceOut> _instances = [];
  ActiveCharacterStateOut? _activeState;

  CharacterStudioDraft? _draft;
  bool _isNeutralSelected = false;
  bool _isEditing = false;
  int _activeInspectorTab = 0;
  String? _stagedNewDraftAvatarPath;
  String? _stagedNewDraftIconPath;
  StudioMediaConfig _mediaConfig = const StudioMediaConfig();
  bool _isLoading = false;
  String? _error;
  bool _uncertainWriteWarning = false;
  bool _uncertainCreateWarning = false;

  double _zoomLevel = 1.0;
  Offset _panOffset = Offset.zero;
  StudioBackdropPreset _backdropPreset = StudioBackdropPreset.cozyStudio;
  bool _showArchived = false;

  // Getters
  StudioSessionStatus get sessionStatus => _sessionStatus;
  int get sessionFenceId => _sessionFenceId;
  String? get boundProfileId => _boundProfileId;
  bool get isMutating => _isMutating;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get uncertainWriteWarning => _uncertainWriteWarning;
  bool get uncertainCreateWarning => _uncertainCreateWarning;
  PendingUpdateSnapshot? get pendingUpdateSnapshot => _pendingUpdateSnapshot;
  CharacterInstanceCreate? get uncertainCreatePayload => _uncertainCreatePayload;
  double get zoomLevel => _zoomLevel;
  Offset get panOffset => _panOffset;
  StudioBackdropPreset get backdropPreset => _backdropPreset;
  StudioMediaConfig get studioMediaConfig => _mediaConfig;
  StudioBackdropMode get backdropMode => _mediaConfig.backdropMode;
  String? get customBackdropPath => _mediaConfig.customBackdropPath;
  double get backdropDim => _mediaConfig.backdropDim;
  bool get isEditing => _isEditing;
  int get activeInspectorTab => _activeInspectorTab;
  String? get stagedNewDraftAvatarPath => _stagedNewDraftAvatarPath;
  String? get stagedNewDraftIconPath => _stagedNewDraftIconPath;
  bool get hasPendingLocalAvatar =>
      _draft != null && _draft!.isNew && _stagedNewDraftAvatarPath != null;
  bool get hasPendingLocalIcon =>
      _draft != null && _draft!.isNew && _stagedNewDraftIconPath != null;
  bool get hasPendingLocalMedia => hasPendingLocalAvatar || hasPendingLocalIcon;
  bool get showArchived => _showArchived;

  void setActiveInspectorTab(int index) {
    final clamped = index.clamp(0, 2);
    if (_activeInspectorTab != clamped) {
      _activeInspectorTab = clamped;
      _notify();
    }
  }

  List<CharacterTemplateOut> get templates => _templates;
  List<CharacterPresetOut> get presets => _presets;
  NeutralAssistantOut? get neutral => _neutral;
  List<CharacterInstanceOut> get instances => _instances;
  ActiveCharacterStateOut? get activeState => _activeState;
  CharacterStudioDraft? get draft => _draft;
  bool get isNeutralSelected => _isNeutralSelected;
  bool get isNeutralActive => _activeState?.isNeutralFallback ?? true;
  String? get activeInstanceId => _activeState?.activeCharacterInstanceId;

  String? resolveCustomAvatarPathForDraft() {
    if (_draft == null || _isNeutralSelected) return null;
    if (_draft!.isNew) return _stagedNewDraftAvatarPath;
    final id = _draft!.instanceId;
    if (id == null) return null;
    return _mediaConfig.characterAvatarOverrides[id];
  }

  String? resolveCustomIconPathForDraft() {
    if (_draft == null || _isNeutralSelected) return null;
    if (_draft!.isNew) return _stagedNewDraftIconPath;
    final id = _draft!.instanceId;
    if (id == null) return null;
    return _mediaConfig.characterIconOverrides[id];
  }

  /// Resolves the compact character icon (used in Chat, Home, Roster, Notifications)
  /// with independent custom icon > custom stage portrait > built-in art fallback.
  ImageProvider<Object>? resolveCharacterIconProvider({
    required String? instanceId,
    required String fallbackAsset,
  }) {
    if (instanceId != null && instanceId.isNotEmpty) {
      final iconPath = _mediaConfig.characterIconOverrides[instanceId];
      if (iconPath != null) {
        final iconProvider = buildValidatedStudioAvatarProvider(iconPath);
        if (iconProvider != null) return iconProvider;
      }
      final avatarPath = _mediaConfig.characterAvatarOverrides[instanceId];
      if (avatarPath != null) {
        final avatarProvider = buildValidatedStudioAvatarProvider(avatarPath);
        if (avatarProvider != null) return avatarProvider;
      }
    }
    final builtInPath = CharacterStagePresenter.resolveAvatarPath(fallbackAsset);
    return builtInPath != null ? AssetImage(builtInPath) : null;
  }

  ImageProvider<Object>? resolveActiveStageAvatarProvider(String fallbackAsset) {
    final customPath = resolveCustomAvatarPathForDraft();
    if (customPath != null) {
      final custom = buildValidatedStudioAvatarProvider(customPath);
      if (custom != null) return custom;
    }
    final assetPath = CharacterStagePresenter.resolveAvatarPath(fallbackAsset);
    return assetPath != null ? AssetImage(assetPath) : null;
  }

  ImageProvider<Object>? resolveActiveBackdropImageProvider() {
    if (_mediaConfig.backdropMode == StudioBackdropMode.custom) {
      final custom =
          buildValidatedStudioBackdropProvider(_mediaConfig.customBackdropPath);
      if (custom != null) return custom;
    }
    if (_mediaConfig.backdropMode == StudioBackdropMode.matchApp) {
      return null;
    }
    return AssetImage(_backdropPreset.assetPath);
  }

  void _hydrateMediaConfig() {
    final sink = _clientSettings;
    if (sink == null) return;
    if (Platform.environment.containsKey('FLUTTER_TEST') &&
        sink.runtimeType == DesktopClientSettings &&
        sink.customFilePath == null) {
      return;
    }
    unawaited(sink.readStudioMediaConfig().then((cfg) {
      if (_isDisposed) return;
      _mediaConfig = cfg;
      _backdropPreset = StudioBackdropPreset.values.firstWhere(
        (p) => p.name == cfg.backdropPresetName,
        orElse: () => _backdropPreset,
      );
      _notify();
    }).catchError((_) {}));
  }

  void _persistMediaConfig(StudioMediaConfig next) {
    _mediaConfig = next;
    final sink = _clientSettings;
    if (sink != null) {
      unawaited(sink.writeStudioMediaConfig(next));
    }
    _notify();
  }

  CharacterStageVisualSpec get visualSpec {
    if (_isNeutralSelected || (_draft == null && isNeutralActive)) {
      return CharacterStageVisualSpec(
        avatarAsset: _neutral?.avatarAsset ?? 'avatar_neutral',
        displayName: _neutral?.name ?? 'Neutral Assistant',
        badgeText: isNeutralActive ? 'Active in Chat' : 'Built-in Default',
        voiceLabel: 'Profile Default',
        styleSummary: 'Impartial & Unmodulated · 2D Portrait',
        isEditing: false,
        zoomLevel: _zoomLevel,
        panOffset: _panOffset,
        backdropPreset: _backdropPreset,
        backdropMode: _mediaConfig.backdropMode,
        customBackdropProvider: resolveActiveBackdropImageProvider(),
        backdropDim: _mediaConfig.backdropDim,
      );
    }
    if (_draft != null) {
      final isActive =
          _draft!.instanceId != null && _draft!.instanceId == activeInstanceId;
      final badge = _draft!.isLegacyPlaceholder
          ? 'Legacy (Read-Only)'
          : (isActive ? 'Active in Chat' : (_draft!.isNew ? 'New Draft' : 'Saved'));
      final matchingInstance = _draft!.instanceId != null
          ? _instances.where((i) => i.id == _draft!.instanceId).firstOrNull
          : null;
      final traits = _draft!.traits;
      final styleSummary = traits != null
          ? CharacterStagePresenter.buildIllustrativeStyleSummary(
              traits,
              _draft!.presetId,
            ).toneLabel
          : null;
      final customPath = resolveCustomAvatarPathForDraft();
      final customAvatar = customPath != null
          ? buildValidatedStudioAvatarProvider(customPath)
          : null;

      return CharacterStageVisualSpec(
        avatarAsset: _draft!.avatarAsset,
        customAvatarProvider: customAvatar,
        displayName:
            _draft!.name.isNotEmpty ? _draft!.name : 'Custom Character',
        badgeText: badge,
        moodLabel: matchingInstance?.moodBadgeText,
        moodIntensity: matchingInstance?.moodIntensity ?? 50,
        voiceLabel: _draft!.voiceId ?? 'Profile Default',
        styleSummary: styleSummary,
        isEditing: _isEditing && !_draft!.isReadOnly,
        zoomLevel: _zoomLevel,
        panOffset: _panOffset,
        backdropPreset: _backdropPreset,
        backdropMode: _mediaConfig.backdropMode,
        customBackdropProvider: resolveActiveBackdropImageProvider(),
        backdropDim: _mediaConfig.backdropDim,
      );
    }
    return CharacterStageVisualSpec(
      avatarAsset: 'default_avatar',
      displayName: 'Character Studio',
      zoomLevel: _zoomLevel,
      panOffset: _panOffset,
      backdropPreset: _backdropPreset,
      backdropMode: _mediaConfig.backdropMode,
      customBackdropProvider: resolveActiveBackdropImageProvider(),
      backdropDim: _mediaConfig.backdropDim,
    );
  }

  void _notify() {
    if (!_isDisposed) notifyListeners();
  }

  bool _isSessionValid(int fenceSession, String? fenceProfile) {
    return !_isDisposed &&
        _sessionFenceId == fenceSession &&
        _boundProfileId == fenceProfile &&
        _sessionStatus != StudioSessionStatus.sessionExpiredOrRevoked;
  }

  bool _isAuthFailure(dynamic e) {
    if (e is CompanionApiException && (e.statusCode == 401 || e.statusCode == 403)) {
      return true;
    }
    final msg = e.toString();
    return msg.contains('401') ||
        msg.contains('403') ||
        msg.contains('Unauthorized') ||
        msg.contains('Forbidden');
  }

  void _handleAuthorizationLoss() {
    _sessionFenceId++;
    _readGeneration++;
    _activeMutationToken++;
    _isMutating = false;
    _boundProfileId = null;
    _instances = [];
    _activeState = null;
    _draft = null;
    _isEditing = false;
    _stagedNewDraftAvatarPath = null;
    _stagedNewDraftIconPath = null;
    _pendingUpdateSnapshot = null;
    _uncertainCreatePayload = null;
    _isNeutralSelected = false;
    _sessionStatus = StudioSessionStatus.sessionExpiredOrRevoked;
    _error = 'Profile authorization lost. Select or authenticate a Profile in Settings.';
    _notify();
    unawaited(chat.invalidateProfileSession(clearStoredToken: false));
  }

  void _onChatChanged() {
    _classifySession(
      status: chat.connectionStatus,
      authProfileId: chat.authenticatedProfileId,
      epoch: chat.profileEpoch,
    );
  }

  /// Public test helper to simulate chat controller state transitions directly.
  void simulateChatState({
    required RuntimeConnectionStatus connectionStatus,
    String? authenticatedProfileId,
    int? profileEpoch,
  }) {
    _classifySession(
      status: connectionStatus,
      authProfileId: authenticatedProfileId,
      epoch: profileEpoch ?? _boundProfileEpoch,
    );
  }

  void _classifySession({
    required RuntimeConnectionStatus status,
    required String? authProfileId,
    required int epoch,
  }) {
    // 1. Confirmed Unauthorized (Highest priority; even with unchanged profileEpoch)
    if (status == RuntimeConnectionStatus.unauthorized) {
      _sessionFenceId++;
      _readGeneration++;
      _activeMutationToken++;
      _isMutating = false;
      _boundProfileId = null;
      _instances = [];
      _activeState = null;
      _draft = null;
      _isEditing = false;
      _stagedNewDraftAvatarPath = null;
      _stagedNewDraftIconPath = null;
      _pendingUpdateSnapshot = null;
      _uncertainCreatePayload = null;
      _isNeutralSelected = false;
      _sessionStatus = StudioSessionStatus.sessionExpiredOrRevoked;
      _notify();
      return;
    }

    // 2. Confirmed Profile Switch
    if (authProfileId != null &&
        _boundProfileId != null &&
        (authProfileId != _boundProfileId || epoch != _boundProfileEpoch)) {
      _sessionFenceId++;
      _readGeneration++;
      _activeMutationToken++;
      _isMutating = false;
      _instances = [];
      _activeState = null;
      _draft = null;
      _isEditing = false;
      _stagedNewDraftAvatarPath = null;
      _stagedNewDraftIconPath = null;
      _pendingUpdateSnapshot = null;
      _uncertainCreatePayload = null;
      _isNeutralSelected = false;
      _boundProfileId = authProfileId;
      _boundProfileEpoch = epoch;
      _sessionStatus = StudioSessionStatus.confirmedProfileSwitch;
      _notify();
      loadStudioCatalog();
      return;
    }

    // 3. Transient probe (connecting / reconnecting with same profile)
    if (status == RuntimeConnectionStatus.connecting ||
        status == RuntimeConnectionStatus.reconnecting) {
      _sessionStatus = StudioSessionStatus.validatingConnection;
      _notify();
      return;
    }

    // 4. Runtime Offline (unconnected / error with same profile)
    if (status == RuntimeConnectionStatus.unconnected ||
        status == RuntimeConnectionStatus.error) {
      _sessionStatus = StudioSessionStatus.runtimeOffline;
      _notify();
      return;
    }

    // 5. Authenticated Ready
    if (status == RuntimeConnectionStatus.connected && authProfileId != null) {
      final wasNull = _boundProfileId == null;
      _boundProfileId = authProfileId;
      _boundProfileEpoch = epoch;
      _sessionStatus = StudioSessionStatus.authenticatedReady;
      _notify();
      if (wasNull) {
        loadStudioCatalog();
      }
    }
  }

  Future<void> loadStudioCatalog({bool reconcileUncertainWrite = false}) async {
    final fenceSession = _sessionFenceId;
    final fenceProfile = _boundProfileId;
    final readGen = ++_readGeneration;

    _isLoading = true;
    _error = null;
    _notify();

    try {
      final futures = await Future.wait([
        chat.client.listCharacterPresets(),
        chat.client.listCharacterTemplates(),
        chat.client.getNeutralAssistant(),
        chat.client.listCharacterInstances(includeArchived: true, includeLegacy: true),
        chat.client.getActiveCharacterState(),
      ]);

      if (!_isSessionValid(fenceSession, fenceProfile) || _readGeneration != readGen) {
        return; // Drop stale or superseded read
      }

      _presets = futures[0] as List<CharacterPresetOut>;
      _templates = futures[1] as List<CharacterTemplateOut>;
      _neutral = futures[2] as NeutralAssistantOut;
      _instances = futures[3] as List<CharacterInstanceOut>;
      _activeState = futures[4] as ActiveCharacterStateOut;

      if (reconcileUncertainWrite && _pendingUpdateSnapshot != null) {
        final snapshot = _pendingUpdateSnapshot!;
        final matching = _instances.where((i) => i.id == snapshot.instanceId).firstOrNull;
        if (matching != null) {
          final isCommitted = _matchesUpdatePayload(
            matching,
            snapshot.submittedUpdate,
            clearVoiceId: snapshot.submittedClearVoiceId,
          );
          if (isCommitted) {
            snapshot.targetDraft.reconcileSavedInstance(matching, snapshot.snapshotRevision);
            _uncertainWriteWarning = false;
            _pendingUpdateSnapshot = null;
            _error = null;
          } else {
            final isConflict = snapshot.baselineInstance != null &&
                !_matchesBaseline(matching, snapshot.baselineInstance!);
            if (isConflict) {
              _error = 'Conflict detected: this character was modified remotely on the server. Your local edits have been preserved.';
            } else {
              _error = 'Character update was not confirmed by the server. Your unsaved edits have been preserved.';
            }
            _uncertainWriteWarning = false;
            _pendingUpdateSnapshot = null;
          }
        } else {
          _error = 'Character update failed: instance no longer exists on server.';
          _uncertainWriteWarning = false;
          _pendingUpdateSnapshot = null;
        }
      }
    } catch (e) {
      if (_isSessionValid(fenceSession, fenceProfile)) {
        if (_isAuthFailure(e)) {
          _handleAuthorizationLoss();
          return;
        }
        _error = formatCompanionError(e);
      }
    } finally {
      if (_isSessionValid(fenceSession, fenceProfile) && _readGeneration == readGen) {
        _isLoading = false;
        _notify();
      }
    }
  }

  bool _matchesUpdatePayload(
    CharacterInstanceOut inst,
    CharacterInstanceUpdate update, {
    bool clearVoiceId = false,
  }) {
    if (update.name != null && inst.name != update.name) return false;
    if (update.summary != null && inst.summary != update.summary) return false;
    if (update.lore != null && inst.lore != update.lore) return false;
    if (update.systemPrompt != null && inst.systemPrompt != update.systemPrompt) return false;
    if (update.avatarAsset != null && inst.avatarAsset != update.avatarAsset) return false;
    if (update.presetId != null && inst.presetId != update.presetId) return false;
    if (update.traits != null && inst.traits != update.traits) return false;
    if (clearVoiceId) {
      if (inst.voiceId != null) return false;
    } else if (update.voiceId != null && inst.voiceId != update.voiceId) {
      return false;
    }
    return true;
  }

  bool _matchesBaseline(CharacterInstanceOut inst, CharacterInstanceOut baseline) {
    return inst.name == baseline.name &&
        inst.summary == baseline.summary &&
        inst.lore == baseline.lore &&
        inst.systemPrompt == baseline.systemPrompt &&
        inst.avatarAsset == baseline.avatarAsset &&
        inst.presetId == baseline.presetId &&
        inst.traits == baseline.traits &&
        inst.voiceId == baseline.voiceId;
  }

  void enterEditMode() {
    if (_isNeutralSelected || _draft == null) return;
    if (!_isEditing) {
      _activeInspectorTab = 0;
      _isEditing = true;
      _notify();
    }
  }

  void enterCreateFromTemplate(CharacterTemplateOut tmpl) {
    if (_isMutating) return;
    selectTemplate(tmpl);
    _activeInspectorTab = 0;
    _isEditing = true;
    _notify();
  }

  void exitEditMode() {
    if (_isEditing) {
      _isEditing = false;
      if (_zoomLevel <= 1.0) {
        _panOffset = Offset.zero;
      }
      _notify();
    }
  }

  void selectTemplate(CharacterTemplateOut tmpl) {
    if (_isMutating) return;
    _isNeutralSelected = false;
    _stagedNewDraftAvatarPath = null;
    _stagedNewDraftIconPath = null;
    final defaultPreset = tmpl.defaultPresetId ?? 'custom';
    final initialTraits = tmpl.traits ??
        const CharacterTraitVector(
          warmth: 50, teasing: 50, guardedness: 50, directness: 50,
          expressiveness: 50, affection: 50, formality: 50, verbosity: 50,
        );

    _draft = CharacterStudioDraft(
      instanceId: null,
      sourceTemplateId: tmpl.id,
      isLegacyPlaceholder: false,
      name: tmpl.name,
      summary: tmpl.summary,
      lore: tmpl.lore,
      systemPrompt: tmpl.systemPrompt,
      avatarAsset: tmpl.avatarAsset,
      presetId: defaultPreset,
      traits: initialTraits,
      onChanged: _notify,
    );
    _uncertainCreateWarning = false;
    _uncertainWriteWarning = false;
    _notify();
  }

  void selectInstance(CharacterInstanceOut inst) {
    if (_isMutating) return;
    _isNeutralSelected = false;
    _stagedNewDraftAvatarPath = null;
    _stagedNewDraftIconPath = null;
    _selectInstanceDirect(inst);
    _notify();
  }

  void _selectInstanceDirect(CharacterInstanceOut inst) {
    _draft = CharacterStudioDraft(
      instanceId: inst.id,
      sourceTemplateId: inst.templateId ?? '',
      isLegacyPlaceholder: inst.isLegacyPlaceholder,
      name: inst.name,
      summary: inst.summary,
      lore: inst.lore,
      systemPrompt: inst.systemPrompt,
      avatarAsset: inst.avatarAsset,
      presetId: inst.presetId ?? 'custom',
      traits: inst.traits,
      voiceId: inst.voiceId,
      onChanged: _notify,
    );
    _uncertainCreateWarning = false;
    _uncertainWriteWarning = false;
  }

  void selectNeutral() {
    if (_isMutating) return;
    _isNeutralSelected = true;
    _isEditing = false;
    _stagedNewDraftAvatarPath = null;
    _stagedNewDraftIconPath = null;
    _draft = null;
    _notify();
  }

  Future<bool> saveDraft({bool forceRetryCreate = false}) async {
    if (_isMutating || _draft == null || _draft!.isReadOnly) return false;

    // Guard against silent duplicate creation after uncertain outcome
    final isSameAsUncertain = _uncertainCreatePayload != null &&
        _draft!.isNew &&
        _draft!.sourceTemplateId == _uncertainCreatePayload!.templateId &&
        _draft!.name == _uncertainCreatePayload!.name;

    if (_draft!.isNew && (_uncertainCreateWarning || isSameAsUncertain) && !forceRetryCreate) {
      _uncertainCreateWarning = true;
      _error = 'Previous creation attempt timed out. Confirm retry to attempt creation again.';
      _notify();
      return false;
    }

    final mutationToken = ++_activeMutationToken;
    _isMutating = true;
    _error = null;
    _notify();

    final fenceSession = _sessionFenceId;
    final fenceProfile = _boundProfileId;
    final targetDraft = _draft!;
    final snapshotRevision = targetDraft.revision;

    CharacterInstanceCreate? createPayload;
    CharacterInstanceUpdate? updatePayload;
    CharacterInstanceOut? baselineInstance;
    var clearVoiceId = false;

    try {
      CharacterInstanceOut saved;
      if (targetDraft.isNew) {
        createPayload = CharacterInstanceCreate(
          templateId: targetDraft.sourceTemplateId,
          name: targetDraft.name,
          summary: targetDraft.summary.isNotEmpty ? targetDraft.summary : null,
          lore: targetDraft.lore.isNotEmpty ? targetDraft.lore : null,
          systemPrompt: targetDraft.systemPrompt.isNotEmpty ? targetDraft.systemPrompt : null,
          avatarAsset: targetDraft.avatarAsset,
          presetId: targetDraft.presetId,
          voiceId: targetDraft.voiceId,
          traits: targetDraft.traits ??
              const CharacterTraitVector(
                warmth: 50, teasing: 50, guardedness: 50, directness: 50,
                expressiveness: 50, affection: 50, formality: 50, verbosity: 50,
              ),
        );
        saved = await chat.client.createCharacterInstance(createPayload);
      } else {
        baselineInstance = _instances.where((i) => i.id == targetDraft.instanceId).firstOrNull;
        clearVoiceId = targetDraft.voiceId == null &&
            (targetDraft._initialVoiceId != null || baselineInstance?.voiceId != null);
        updatePayload = CharacterInstanceUpdate(
          name: targetDraft.name,
          summary: targetDraft.summary,
          lore: targetDraft.lore,
          systemPrompt: targetDraft.systemPrompt,
          avatarAsset: targetDraft.avatarAsset,
          presetId: targetDraft.presetId,
          voiceId: targetDraft.voiceId,
          traits: targetDraft.traits,
        );
        saved = await chat.client.updateCharacterInstance(
          targetDraft.instanceId!,
          updatePayload,
          clearVoiceId: clearVoiceId,
        );
      }

      if (!_isSessionValid(fenceSession, fenceProfile) || _activeMutationToken != mutationToken) {
        return false; // Dropped cross-session or superseded mutation response
      }

      _readGeneration++;
      if (_stagedNewDraftAvatarPath != null || _stagedNewDraftIconPath != null) {
        final nextAvatarOverrides =
            Map<String, String>.from(_mediaConfig.characterAvatarOverrides);
        final nextIconOverrides =
            Map<String, String>.from(_mediaConfig.characterIconOverrides);
        if (_stagedNewDraftAvatarPath != null) {
          nextAvatarOverrides[saved.id] = _stagedNewDraftAvatarPath!;
          _stagedNewDraftAvatarPath = null;
        }
        if (_stagedNewDraftIconPath != null) {
          nextIconOverrides[saved.id] = _stagedNewDraftIconPath!;
          _stagedNewDraftIconPath = null;
        }
        _persistMediaConfig(
          _mediaConfig.copyWith(
            characterAvatarOverrides: nextAvatarOverrides,
            characterIconOverrides: nextIconOverrides,
          ),
        );
      }
      if (identical(_draft, targetDraft)) {
        _draft!.reconcileSavedInstance(saved, snapshotRevision);
      } else {
        targetDraft.reconcileSavedInstance(saved, snapshotRevision);
      }
      if (chat.authenticatedProfileId == _boundProfileId) {
        chat.cacheCharacterInstance(saved);
        if (chat.activeCharacterState?.activeCharacterInstanceId == saved.id) {
          unawaited(chat.refreshActiveCharacter());
        }
      }
      _uncertainWriteWarning = false;
      _uncertainCreateWarning = false;
      _uncertainCreatePayload = null;
      _pendingUpdateSnapshot = null;
      _isMutating = false;
      _notify();

      // Trigger fresh post-mutation catalog reload
      await loadStudioCatalog();
      return true;
    } catch (e) {
      if (!_isSessionValid(fenceSession, fenceProfile) || _activeMutationToken != mutationToken) {
        return false;
      }
      _isMutating = false;
      if (_isAuthFailure(e)) {
        _handleAuthorizationLoss();
        return false;
      }

      if (e.toString().contains('408') || e.toString().contains('Timeout') || e.toString().contains('SocketException')) {
        _uncertainWriteWarning = true;
        if (targetDraft.isNew) {
          _uncertainCreateWarning = true;
          _uncertainCreatePayload = createPayload;
          targetDraft.markUncertainCreation();
          _error = 'Character creation timed out. The server outcome is uncertain; the character may have been created.';
          _notify();
          unawaited(loadStudioCatalog(reconcileUncertainWrite: false));
        } else {
          _pendingUpdateSnapshot = PendingUpdateSnapshot(
            instanceId: targetDraft.instanceId!,
            targetDraft: targetDraft,
            snapshotRevision: snapshotRevision,
            submittedUpdate: updatePayload!,
            submittedClearVoiceId: clearVoiceId,
            baselineInstance: baselineInstance,
          );
          _error = 'Character update timed out. Investigating server state...';
          _notify();
          unawaited(loadStudioCatalog(reconcileUncertainWrite: true));
        }
      } else {
        _error = formatCompanionError(e);
        _notify();
      }
      return false;
    }
  }

  Future<bool> retryCreateDraft() => saveDraft(forceRetryCreate: true);

  /// Saves dirty edits first (if any) and upon verified clean persistence,
  /// activates the Character instance for the Profile.
  Future<bool> saveAndActivateDraft() async {
    if (_draft == null || _draft!.isReadOnly || _isMutating) return false;
    if (_draft!.isDirty) {
      final saved = await saveDraft();
      if (!saved || _draft?.isDirty != false) {
        return false;
      }
    }
    final targetId = _draft?.instanceId;
    if (targetId == null) return false;
    return activateCharacter(targetId);
  }

  Future<bool> activateCharacter(String instanceId) async {
    if (_isMutating) return false;
    final inst = _instances.where((i) => i.id == instanceId).firstOrNull;
    if (inst?.isLegacyPlaceholder == true) {
      _error = 'Archived legacy characters cannot be activated.';
      _notify();
      return false;
    }
    final mutationToken = ++_activeMutationToken;
    _isMutating = true;
    _error = null;
    _notify();

    final fenceSession = _sessionFenceId;
    final fenceProfile = _boundProfileId;

    try {
      final updated = await chat.client.selectActiveCharacter(instanceId);
      if (!_isSessionValid(fenceSession, fenceProfile) || _activeMutationToken != mutationToken) {
        return false;
      }
      _readGeneration++;
      _activeState = updated;
      if (chat.authenticatedProfileId == _boundProfileId) {
        chat.updateActiveCharacterState(updated);
      }
      _isMutating = false;
      _notify();
      return true;
    } catch (e) {
      if (!_isSessionValid(fenceSession, fenceProfile) || _activeMutationToken != mutationToken) {
        return false;
      }
      _isMutating = false;
      if (_isAuthFailure(e)) {
        _handleAuthorizationLoss();
        return false;
      }
      _error = 'Failed to activate character: ${formatCompanionError(e)}';
      _notify();
      return false;
    }
  }

  Future<bool> resetProfileToNeutral() async {
    if (_isMutating) return false;
    final mutationToken = ++_activeMutationToken;
    _isMutating = true;
    _error = null;
    _notify();

    final fenceSession = _sessionFenceId;
    final fenceProfile = _boundProfileId;

    try {
      final updated = await chat.client.resetActiveCharacterToNeutral();
      if (!_isSessionValid(fenceSession, fenceProfile) || _activeMutationToken != mutationToken) {
        return false;
      }
      _readGeneration++;
      _activeState = updated;
      if (chat.authenticatedProfileId == _boundProfileId) {
        chat.updateActiveCharacterState(updated);
      }
      _isMutating = false;
      _notify();
      return true;
    } catch (e) {
      if (!_isSessionValid(fenceSession, fenceProfile) || _activeMutationToken != mutationToken) {
        return false;
      }
      _isMutating = false;
      if (_isAuthFailure(e)) {
        _handleAuthorizationLoss();
        return false;
      }
      _error = 'Failed to reset to neutral: ${formatCompanionError(e)}';
      _notify();
      return false;
    }
  }

  Future<bool> archiveInstance(String instanceId) async {
    if (_isMutating) return false;
    final inst = _instances.where((i) => i.id == instanceId).firstOrNull;
    if (inst?.isLegacyPlaceholder == true) {
      _error = 'Archived legacy characters cannot be archived.';
      _notify();
      return false;
    }
    final mutationToken = ++_activeMutationToken;
    _isMutating = true;
    _error = null;
    _notify();

    final fenceSession = _sessionFenceId;
    final fenceProfile = _boundProfileId;

    try {
      await chat.client.deleteCharacterInstance(instanceId);
      if (!_isSessionValid(fenceSession, fenceProfile) || _activeMutationToken != mutationToken) {
        return false;
      }
      _readGeneration++;
      if (_draft?.instanceId == instanceId) {
        _draft = null;
        _isEditing = false;
        _stagedNewDraftAvatarPath = null;
        _stagedNewDraftIconPath = null;
        _isNeutralSelected = true;
      }
      if (_mediaConfig.characterAvatarOverrides.containsKey(instanceId) ||
          _mediaConfig.characterIconOverrides.containsKey(instanceId)) {
        final nextAvatarOverrides =
            Map<String, String>.from(_mediaConfig.characterAvatarOverrides)
              ..remove(instanceId);
        final nextIconOverrides =
            Map<String, String>.from(_mediaConfig.characterIconOverrides)
              ..remove(instanceId);
        _persistMediaConfig(
          _mediaConfig.copyWith(
            characterAvatarOverrides: nextAvatarOverrides,
            characterIconOverrides: nextIconOverrides,
          ),
        );
      }
      _isMutating = false;
      _notify();
      await loadStudioCatalog();
      return true;
    } catch (e) {
      if (!_isSessionValid(fenceSession, fenceProfile) || _activeMutationToken != mutationToken) {
        return false;
      }
      _isMutating = false;
      if (_isAuthFailure(e)) {
        _handleAuthorizationLoss();
        return false;
      }
      _error = 'Failed to archive character: ${formatCompanionError(e)}';
      _notify();
      return false;
    }
  }

  void setBackdropPreset(StudioBackdropPreset preset) {
    final modeChanged = _mediaConfig.backdropMode != StudioBackdropMode.preset;
    final presetChanged = _backdropPreset != preset ||
        _mediaConfig.backdropPresetName != preset.name;
    if (presetChanged || modeChanged) {
      _backdropPreset = preset;
      _persistMediaConfig(
        _mediaConfig.copyWith(
          backdropMode: StudioBackdropMode.preset,
          backdropPresetName: preset.name,
        ),
      );
    }
  }

  void setStudioBackdropMode(StudioBackdropMode mode) {
    if (_mediaConfig.backdropMode != mode) {
      _persistMediaConfig(_mediaConfig.copyWith(backdropMode: mode));
    }
  }

  bool setCustomStudioBackdropPath(String? rawPath) {
    final validated = validateCustomStudioMediaPath(rawPath, allowGif: false);
    if (validated == null) return false;
    _persistMediaConfig(
      _mediaConfig.copyWith(
        backdropMode: StudioBackdropMode.custom,
        customBackdropPath: validated,
      ),
    );
    return true;
  }

  void clearCustomStudioBackdropPath() {
    _persistMediaConfig(
      _mediaConfig.copyWith(
        backdropMode: StudioBackdropMode.preset,
        clearCustomBackdropPath: true,
      ),
    );
  }

  void setBackdropDim(double dim) {
    final clamped = dim.clamp(0.0, 0.75);
    if ((_mediaConfig.backdropDim - clamped).abs() >= 0.005) {
      _persistMediaConfig(_mediaConfig.copyWith(backdropDim: clamped));
    }
  }

  bool setCustomAvatarPath(String? rawPath) {
    if (_draft == null || _draft!.isReadOnly || _isNeutralSelected) {
      return false;
    }
    final validated = validateCustomStudioMediaPath(rawPath, allowGif: true);
    if (validated == null) return false;
    if (_draft!.isNew) {
      _stagedNewDraftAvatarPath = validated;
      _notify();
      return true;
    }
    final id = _draft!.instanceId;
    if (id == null) return false;
    final nextOverrides =
        Map<String, String>.from(_mediaConfig.characterAvatarOverrides);
    nextOverrides[id] = validated;
    _persistMediaConfig(
      _mediaConfig.copyWith(characterAvatarOverrides: nextOverrides),
    );
    return true;
  }

  void clearCustomAvatarPath() {
    if (_draft == null || _draft!.isReadOnly) return;
    if (_draft!.isNew) {
      if (_stagedNewDraftAvatarPath != null) {
        _stagedNewDraftAvatarPath = null;
        _notify();
      }
      return;
    }
    final id = _draft!.instanceId;
    if (id == null) return;
    if (_mediaConfig.characterAvatarOverrides.containsKey(id)) {
      final nextOverrides =
          Map<String, String>.from(_mediaConfig.characterAvatarOverrides)
            ..remove(id);
      _persistMediaConfig(
        _mediaConfig.copyWith(characterAvatarOverrides: nextOverrides),
      );
    }
  }

  bool setCustomIconPath(String? rawPath) {
    if (_draft == null || _draft!.isReadOnly || _isNeutralSelected) {
      return false;
    }
    final validated = validateCustomStudioMediaPath(rawPath, allowGif: true);
    if (validated == null) return false;
    if (_draft!.isNew) {
      _stagedNewDraftIconPath = validated;
      _notify();
      return true;
    }
    final id = _draft!.instanceId;
    if (id == null) return false;
    final nextOverrides =
        Map<String, String>.from(_mediaConfig.characterIconOverrides);
    nextOverrides[id] = validated;
    _persistMediaConfig(
      _mediaConfig.copyWith(characterIconOverrides: nextOverrides),
    );
    return true;
  }

  void clearCustomIconPath() {
    if (_draft == null || _draft!.isReadOnly) return;
    if (_draft!.isNew) {
      if (_stagedNewDraftIconPath != null) {
        _stagedNewDraftIconPath = null;
        _notify();
      }
      return;
    }
    final id = _draft!.instanceId;
    if (id == null) return;
    if (_mediaConfig.characterIconOverrides.containsKey(id)) {
      final nextOverrides =
          Map<String, String>.from(_mediaConfig.characterIconOverrides)
            ..remove(id);
      _persistMediaConfig(
        _mediaConfig.copyWith(characterIconOverrides: nextOverrides),
      );
    }
  }

  void updatePan(Offset delta, {double? effectiveZoom}) {
    final scale = effectiveZoom ?? _zoomLevel;
    if (scale <= 1.0) {
      if (_panOffset != Offset.zero) {
        _panOffset = Offset.zero;
        _notify();
      }
      return;
    }
    final maxPanX = 180.0 * (scale - 1.0);
    final maxPanY = 240.0 * (scale - 1.0);
    final nextX = (_panOffset.dx + delta.dx).clamp(-maxPanX, maxPanX);
    final nextY = (_panOffset.dy + delta.dy).clamp(-maxPanY, maxPanY);
    _panOffset = Offset(nextX, nextY);
    _notify();
  }

  void zoomIn() {
    _zoomLevel = double.parse((_zoomLevel + 0.1).clamp(1.0, 2.0).toStringAsFixed(1));
    _notify();
  }

  void zoomOut() {
    _zoomLevel = double.parse((_zoomLevel - 0.1).clamp(1.0, 2.0).toStringAsFixed(1));
    if (_zoomLevel <= 1.0) {
      _panOffset = Offset.zero;
    }
    _notify();
  }

  void resetZoom() {
    _zoomLevel = 1.0;
    _panOffset = Offset.zero;
    _notify();
  }

  void toggleShowArchived() {
    _showArchived = !_showArchived;
    _notify();
  }

  @override
  void dispose() {
    _isDisposed = true;
    _sessionFenceId++;
    _readGeneration++;
    _activeMutationToken++;
    _isMutating = false;
    _pendingUpdateSnapshot = null;
    _uncertainCreatePayload = null;
    chat.removeListener(_onChatChanged);
    super.dispose();
  }
}
