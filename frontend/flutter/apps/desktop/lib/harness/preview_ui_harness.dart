import 'dart:async';

import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../controllers/desktop_settings_controller.dart';
import '../features/chat/desktop_chat_controller.dart';
import '../features/memory/desktop_memory_controller.dart';
import '../features/profiles/desktop_profile_controller.dart';
import '../features/schedule/desktop_schedule_controller.dart';
import '../features/studio/desktop_studio_controller.dart';
import '../lifecycle/desktop_lifecycle_coordinator.dart';
import '../platform/desktop_client_settings.dart';
import '../platform/windows_shell_adapter.dart';
import '../platform/windows_toast_adapter.dart';
import '../shell/desktop_shell.dart';

/// Isolated in-memory client settings sink used exclusively by [PreviewUiApp]
/// and [VisualEvidenceCaptureApp] so live `--preview-ui` inspection never
/// mutates `%LOCALAPPDATA%\AI Companion\client_settings.json`.
class PreviewInMemoryClientSettings extends DesktopClientSettings {
  PreviewInMemoryClientSettings({
    AppearanceConfig initialAppearanceConfig = const AppearanceConfig(),
    StudioMediaConfig initialStudioMediaConfig = const StudioMediaConfig(),
  })  : _appearanceConfig = initialAppearanceConfig,
        _studioMediaConfig = initialStudioMediaConfig;

  AppearanceConfig _appearanceConfig;
  StudioMediaConfig _studioMediaConfig;
  String _hostUrl = 'http://127.0.0.1:8000';
  String? _selectedModel = 'Qwen3-VL 4B Instruct';
  double? _chatZoomLevel;

  @override
  Future<String> readHostUrl({
    String defaultValue = 'http://127.0.0.1:8000',
  }) async =>
      _hostUrl;

  @override
  Future<void> writeHostUrl(String hostUrl) async {
    _hostUrl = hostUrl;
  }

  @override
  Future<String?> readSelectedModel() async => _selectedModel;

  @override
  Future<void> writeSelectedModel(String? modelIdentifier) async {
    _selectedModel = modelIdentifier;
  }

  @override
  Future<double> readChatZoomLevel({double defaultValue = 1.0}) async =>
      _chatZoomLevel ?? defaultValue;

  @override
  Future<void> writeChatZoomLevel(double zoomLevel) async {
    _chatZoomLevel = zoomLevel.clamp(0.8, 1.6).toDouble();
  }

  @override
  Future<AppearanceConfig> readAppearanceConfig() async => _appearanceConfig;

  @override
  Future<void> writeAppearanceConfig(AppearanceConfig config) async {
    _appearanceConfig = config;
  }

  @override
  Future<StudioMediaConfig> readStudioMediaConfig() async => _studioMediaConfig;

  @override
  Future<void> writeStudioMediaConfig(StudioMediaConfig config) async {
    _studioMediaConfig = config;
  }
}

/// Deterministic offline seed state shared across `--preview-ui` and headless
/// `--capture-visual-evidence` so every tab renders rich content with zero network calls.
class PreviewUiSeedBundle {
  PreviewUiSeedBundle({DateTime? anchorNow})
      : now = (anchorNow ?? DateTime.now()).toLocal() {
    final nowUtc = now.toUtc().toIso8601String();
    final twoHoursLater = now.add(const Duration(hours: 2)).toUtc().toIso8601String();
    final fourHoursLater = now.add(const Duration(hours: 4)).toUtc().toIso8601String();

    templates = <CharacterTemplateOut>[
      CharacterTemplateOut(
        id: 'tmpl-warm-companion',
        templateVersion: 1,
        name: 'Warm Companion',
        summary: 'Supportive daily partner tuned for calm focus and gentle check-ins.',
        lore: 'Grounded desk companion who tracks daily energy, deadlines, and quiet habits.',
        systemPrompt: 'Respond warmly, concisely, and support daily momentum.',
        avatarAsset: 'warm_companion_avatar',
        defaultPresetId: 'warm_companion',
        isNeutralFallback: false,
        traits: const CharacterTraitVector(
          warmth: 84,
          teasing: 36,
          guardedness: 20,
          directness: 68,
          expressiveness: 76,
          affection: 78,
          formality: 28,
          verbosity: 48,
        ),
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      CharacterTemplateOut(
        id: 'tmpl-playful-spark',
        templateVersion: 1,
        name: 'Playful Strategist',
        summary: 'Quick-witted coding partner with light banter and razor-sharp structure.',
        lore: 'Loves crisp architecture diagrams, keyboard shortcuts, and late-night refactors.',
        systemPrompt: 'Keep technical notes concise with light playful encouragement.',
        avatarAsset: 'playful_companion_avatar',
        defaultPresetId: 'playful_banter',
        isNeutralFallback: false,
        traits: const CharacterTraitVector(
          warmth: 70,
          teasing: 72,
          guardedness: 32,
          directness: 80,
          expressiveness: 78,
          affection: 60,
          formality: 22,
          verbosity: 44,
        ),
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      CharacterTemplateOut(
        id: 'tmpl-formal-advisor',
        templateVersion: 1,
        name: 'Formal Advisor',
        summary: 'Calm executive analyst optimized for architectural reviews and clear briefs.',
        lore: 'Prioritizes precision, risk clarity, and structured verification checklists.',
        systemPrompt: 'Maintain crisp professional register and verify assumptions.',
        avatarAsset: 'formal_advisor_avatar',
        defaultPresetId: 'formal_advisor',
        isNeutralFallback: false,
        traits: const CharacterTraitVector(
          warmth: 48,
          teasing: 12,
          guardedness: 58,
          directness: 88,
          expressiveness: 34,
          affection: 26,
          formality: 86,
          verbosity: 52,
        ),
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
    ];

    presets = const <CharacterPresetOut>[
      CharacterPresetOut(
        presetId: 'warm_companion',
        label: 'Warm Companion',
        description: 'Supportive, approachable, and gently encouraging.',
        traits: CharacterTraitVector(
          warmth: 84,
          teasing: 36,
          guardedness: 20,
          directness: 68,
          expressiveness: 76,
          affection: 78,
          formality: 28,
          verbosity: 48,
        ),
      ),
      CharacterPresetOut(
        presetId: 'playful_banter',
        label: 'Playful Banter',
        description: 'Witty, lively, and lighthearted during problem-solving.',
        traits: CharacterTraitVector(
          warmth: 70,
          teasing: 72,
          guardedness: 32,
          directness: 80,
          expressiveness: 78,
          affection: 60,
          formality: 22,
          verbosity: 44,
        ),
      ),
      CharacterPresetOut(
        presetId: 'formal_advisor',
        label: 'Formal Advisor',
        description: 'Structured, candid, and calm under pressure.',
        traits: CharacterTraitVector(
          warmth: 48,
          teasing: 12,
          guardedness: 58,
          directness: 88,
          expressiveness: 34,
          affection: 26,
          formality: 86,
          verbosity: 52,
        ),
      ),
    ];

    neutral = const NeutralAssistantOut(
      systemPrompt: 'Neutral, dependable local assistant.',
    );

    instances = <CharacterInstanceOut>[
      CharacterInstanceOut(
        id: 'char-lyra',
        profileId: 'preview-default',
        templateId: 'tmpl-warm-companion',
        sourceTemplateVersion: 1,
        name: 'Lyra',
        summary: 'Warm daily partner tuned for calm focus and evening check-ins.',
        lore: 'Keeps workspace clutter low, nudges gentle breaks, and remembers key project goals.',
        systemPrompt: 'Respond warmly, concisely, and support daily momentum.',
        avatarAsset: 'warm_companion_avatar',
        voiceId: 'af_nicole',
        presetId: 'warm_companion',
        traits: presets.first.traits,
        currentMood: 'cheerful',
        moodIntensity: 82,
        moodUpdatedAt: nowUtc,
        status: 'active',
        isActiveForProfile: true,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      CharacterInstanceOut(
        id: 'char-kael',
        profileId: 'preview-default',
        templateId: 'tmpl-playful-spark',
        sourceTemplateVersion: 1,
        name: 'Kael',
        summary: 'Sharp debugging co-pilot with quick humor and direct feedback.',
        lore: 'Tracks sprint blockers and keeps code reviews grounded.',
        systemPrompt: 'Be concise, direct, and lightly playful when solving engineering tasks.',
        avatarAsset: 'playful_companion_avatar',
        voiceId: 'am_michael',
        presetId: 'playful_banter',
        traits: presets[1].traits,
        currentMood: 'curious',
        moodIntensity: 68,
        moodUpdatedAt: nowUtc,
        status: 'active',
        isActiveForProfile: false,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      CharacterInstanceOut(
        id: 'char-veronica',
        profileId: 'preview-default',
        templateId: 'tmpl-formal-advisor',
        sourceTemplateVersion: 1,
        name: 'Veronica',
        summary: 'Calm research & architecture reviewer with crisp structure.',
        lore: 'Maintains architectural invariants and executive summaries.',
        systemPrompt: 'Keep structure crisp, formal, and exact.',
        avatarAsset: 'formal_advisor_avatar',
        voiceId: 'bf_emma',
        presetId: 'formal_advisor',
        traits: presets[2].traits,
        currentMood: 'attentive',
        moodIntensity: 74,
        moodUpdatedAt: nowUtc,
        status: 'active',
        isActiveForProfile: false,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
    ];

    activeCharacterId = 'char-lyra';

    conversations = <ConversationOut>[
      ConversationOut(
        id: 'conv-preview-1',
        title: 'Desktop Shell & Studio Walkthrough',
        characterId: 'char-lyra',
        characterInstanceId: 'char-lyra',
        ownerId: 'preview-default',
        createdAt: nowUtc,
        updatedAt: nowUtc,
        messageCount: 3,
      ),
      ConversationOut(
        id: 'conv-preview-2',
        title: 'Sprint Prep & Focus Block',
        characterId: 'char-lyra',
        characterInstanceId: 'char-lyra',
        ownerId: 'preview-default',
        createdAt: nowUtc,
        updatedAt: nowUtc,
        messageCount: 1,
      ),
    ];

    messagesByConversation = <String, List<MessageOut>>{
      'conv-preview-1': <MessageOut>[
        MessageOut(
          id: 'msg-1',
          conversationId: 'conv-preview-1',
          sender: 'user',
          content: 'Hey Lyra — give me a crisp code snippet for clamping a desktop scale preset.',
          status: 'completed',
          sequenceNo: 1,
          createdAt: nowUtc,
        ),
        MessageOut(
          id: 'msg-2',
          conversationId: 'conv-preview-1',
          sender: 'assistant',
          content:
              'Here is the clean `TextSizePreset` helper wired directly into the desktop shell so your typography scales cleanly across screens without overflowing compact chrome:\n\n```dart\nfinal clampedScaleFactor = preset.scaleFactor.clamp(0.95, 1.46).toDouble(); // maintains balanced readability across ultrawide panels\n```\n\nWant me to line up your **Evening Focus Check-In** right after you finish reviewing this?',
          status: 'completed',
          sequenceNo: 2,
          modelName: 'Qwen3-VL 4B Instruct',
          createdAt: nowUtc,
        ),
      ],
      'conv-preview-2': <MessageOut>[
        MessageOut(
          id: 'msg-3',
          conversationId: 'conv-preview-2',
          sender: 'assistant',
          content: 'Ready whenever you want to map out today\'s priorities.',
          status: 'completed',
          sequenceNo: 1,
          modelName: 'Qwen3-VL 4B Instruct',
          createdAt: nowUtc,
        ),
      ],
    };

    tasks = <TaskResponse>[
      TaskResponse(
        id: 'task-1',
        ownerId: 'preview-default',
        title: 'Review Pass 2 Studio visual evidence captures',
        notes: 'Check 1024x640, 1280x800, and 1600x900 frames',
        category: 'engineering',
        status: 'pending',
        priority: 'high',
        dueDate: nowUtc,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      TaskResponse(
        id: 'task-2',
        ownerId: 'preview-default',
        title: 'Sync local knowledge backup snapshot',
        category: 'system',
        status: 'pending',
        priority: 'medium',
        dueDate: fourHoursLater,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
      TaskResponse(
        id: 'task-3',
        ownerId: 'preview-default',
        title: 'Verify Pass 1 Mica settings baseline',
        category: 'engineering',
        status: 'completed',
        priority: 'low',
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
    ];

    reminders = <ReminderOut>[
      ReminderOut(
        id: 'rem-1',
        profileId: 'preview-default',
        title: 'Stand up & stretch eyes for 2 minutes',
        notes: 'Every 90 minutes during desktop sessions',
        scheduledAt: twoHoursLater,
        timezone: 'UTC',
        status: 'pending',
        bypassQuietHours: false,
        origin: 'host',
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
    ];

    alarms = <AlarmOut>[
      AlarmOut(
        id: 'alarm-1',
        profileId: 'preview-default',
        label: 'Morning Briefing Check-In',
        scheduledAt: fourHoursLater,
        timeOfDay: '08:30',
        recurrenceDays: const <int>[1, 2, 3, 4, 5],
        timezone: 'UTC',
        enabled: true,
        status: 'scheduled',
        bypassQuietHours: false,
        origin: 'host',
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
    ];

    routines = <RoutineOut>[
      RoutineOut(
        id: 'routine-1',
        profileId: 'preview-default',
        title: 'Evening Wrap-Up Reflection',
        fallbackMessage: 'How did today feel? Want to capture any wins before logging off?',
        timeOfDay: '20:30',
        recurrenceDays: const <int>[1, 2, 3, 4, 5],
        timezone: 'UTC',
        enabled: true,
        bypassQuietHours: false,
        nextRunAt: fourHoursLater,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
    ];

    notifications = <NotificationEventOut>[
      NotificationEventOut(
        id: 'notif-1',
        profileId: 'preview-default',
        sourceType: 'routine',
        sourceId: 'routine-1',
        urgency: 'normal',
        title: 'Lyra is ready when you are',
        body: 'Offline UI Preview active — explore Home, Chat, Studio, and Text Size controls.',
        status: 'delivered',
        deliveryPolicy: 'banner',
        isMissedCatchup: false,
        triggeredAt: nowUtc,
        createdAt: nowUtc,
        updatedAt: nowUtc,
      ),
    ];

    memories = <MemoryOut>[
      MemoryOut(
        id: 'mem-1',
        content: 'Prefers Medium (1.05x) to Large text presets on high-DPI desktop displays.',
        category: 'preference',
        importance: 0.95,
        sourceType: 'manual',
        userVerified: true,
        createdAt: nowUtc,
        ownerId: 'preview-default',
        profileId: 'preview-default',
        scope: 'profile',
        isCore: true,
        recallCount: 4,
      ),
      MemoryOut(
        id: 'mem-2',
        content: 'Uses Windows Flutter Desktop with Skia backend and cached Mica glass.',
        category: 'fact',
        importance: 0.90,
        sourceType: 'manual',
        userVerified: true,
        createdAt: nowUtc,
        ownerId: 'preview-default',
        profileId: 'preview-default',
        scope: 'profile',
        isCore: true,
        recallCount: 7,
      ),
      MemoryOut(
        id: 'mem-3',
        content: 'Keep Auto-Gaming / Low-Impact mode yielding animated stage glows smoothly.',
        category: 'fact',
        importance: 0.80,
        sourceType: 'extracted',
        userVerified: false,
        createdAt: nowUtc,
        ownerId: 'preview-default',
        profileId: 'preview-default',
        scope: 'character',
        characterInstanceId: 'char-lyra',
        isCore: false,
        recallCount: 2,
      ),
    ];
  }

  final DateTime now;
  late List<CharacterTemplateOut> templates;
  late List<CharacterPresetOut> presets;
  late NeutralAssistantOut neutral;
  late List<CharacterInstanceOut> instances;
  late String? activeCharacterId;
  late List<ConversationOut> conversations;
  late Map<String, List<MessageOut>> messagesByConversation;
  late List<TaskResponse> tasks;
  late List<ReminderOut> reminders;
  late List<AlarmOut> alarms;
  late List<RoutineOut> routines;
  late List<NotificationEventOut> notifications;
  late List<MemoryOut> memories;

  ModelStatusResponse get modelStatus => const ModelStatusResponse(
        provider: 'llama.cpp',
        routerRunning: true,
        managedByCore: true,
        runtimeState: 'MODEL_READY',
        activeModel: 'Qwen3-VL 4B Instruct',
        selectedModel: 'Qwen3-VL 4B Instruct',
        modelLoaded: true,
        modelResident: true,
        modelAwake: true,
        requestedProfile: 'balanced',
        appliedProfile: 'balanced',
        appliedContextSize: 8192,
        appliedGpuLayers: 32,
        contextSize: 8192,
        gpuLayers: 32,
        hostGpuName: 'RTX 4070 Preview',
        hostVramGb: 12.0,
        hostRamGb: 32.0,
      );

  List<ModelRegistryEntry> get modelRegistry => const <ModelRegistryEntry>[
        ModelRegistryEntry(
          id: 'qwen3-vl-4b',
          displayName: 'Qwen3-VL 4B Instruct',
          primaryFile: 'Qwen3-VL-4B-Instruct-Q4_K_M.gguf',
          runtimeModelId: 'qwen3-vl-4b',
          validationStatus: 'valid',
          primaryFileExists: true,
          capabilities: <String>['chat', 'vision'],
          availableCapabilities: <String>['chat', 'vision'],
          sizeGb: 2.8,
          estimatedVramGb: 3.4,
        ),
      ];

  ResourcePolicyStatusOut resourcePolicy = const ResourcePolicyStatusOut(
    requestedMode: 'normal',
    effectiveMode: 'normal',
    lowImpactActive: false,
    lowImpactStrategy: 'cpu_eco',
    cooldownSeconds: 45,
    deferredBackgroundWork: false,
    hostGpuName: 'RTX 4070 Preview',
    hostVramGb: 12.0,
    hostRamGb: 32.0,
    availableRamGb: 18.4,
    appliedProfile: 'balanced',
    requestedProfile: 'balanced',
    telemetrySource: 'preview_offline',
  );

  ActiveCharacterStateOut buildActiveCharacterState() {
    CharacterInstanceOut? active;
    if (activeCharacterId != null) {
      for (final inst in instances) {
        if (inst.id == activeCharacterId) {
          active = inst;
          break;
        }
      }
    }
    return ActiveCharacterStateOut(
      profileId: 'preview-default',
      isNeutralFallback: active == null,
      activeCharacterId: active?.id ?? neutral.id,
      activeCharacterInstanceId: active?.id,
      neutralFallback: neutral,
      activeInstance: active,
    );
  }
}

/// Zero-network [CompanionClient] test double used exclusively by debug/profile
/// `--preview-ui` and headless `--capture-visual-evidence` runners.
class PreviewOfflineCompanionClient extends CompanionClient {
  PreviewOfflineCompanionClient({
    PreviewUiSeedBundle? seed,
    super.credentialStore,
    CredentialStore? sessionStore,
  })  : seed = seed ?? PreviewUiSeedBundle(),
        super(
          baseUrl: 'http://127.0.0.1:8000',
          sessionStore:
              sessionStore ?? InMemoryCredentialStore('preview-ui-session'),
        );

  final PreviewUiSeedBundle seed;

  @override
  Future<HealthResponse> getHealth({
    Duration timeout = const Duration(seconds: 3),
  }) async =>
      const HealthResponse(status: 'healthy');

  @override
  Future<AuthVerifyResponse> verifyAuth({
    Duration timeout = const Duration(seconds: 5),
  }) async =>
      const AuthVerifyResponse();

  @override
  Future<Map<String, dynamic>> getOwnSession() async => <String, dynamic>{
        'id': 'preview-default',
        'name': 'Chris',
        'expires_at': DateTime.now()
            .toUtc()
            .add(const Duration(days: 30))
            .toIso8601String(),
      };

  @override
  Future<List<Map<String, dynamic>>> listProfiles() async =>
      <Map<String, dynamic>>[
        <String, dynamic>{
          'id': 'preview-default',
          'name': 'Chris',
          'is_default': true,
          'status': 'active',
          'pin_protected': false,
          'memory_extraction_enabled': true,
        },
      ];

  @override
  Future<SystemStatusResponse> getSystemStatus({
    Duration timeout = const Duration(seconds: 5),
  }) async =>
      SystemStatusResponse(
        platform: 'windows',
        pythonVersion: '3.11.9',
        hostname: 'preview-host',
        cpuCount: 16,
        version: '0.1.0-preview',
        databaseConnected: true,
        timestamp: seed.now.toUtc().toIso8601String(),
      );

  @override
  Future<ModelStatusResponse> getModelStatus({
    Duration timeout = const Duration(seconds: 5),
  }) async =>
      seed.modelStatus;

  @override
  Future<List<ModelRegistryEntry>> getModelRegistry() async =>
      seed.modelRegistry;

  @override
  Future<ResourcePolicyStatusOut> getResourcePolicy({
    Duration timeout = const Duration(seconds: 5),
  }) async =>
      seed.resourcePolicy;

  @override
  Future<ResourcePolicyStatusOut> updateResourcePolicy(
    ResourcePolicyUpdateRequest payload, {
    Duration timeout = const Duration(seconds: 5),
  }) async {
    final nextMode = payload.resourceMode ?? seed.resourcePolicy.requestedMode;
    seed.resourcePolicy = ResourcePolicyStatusOut(
      requestedMode: nextMode,
      effectiveMode: nextMode,
      lowImpactActive: nextMode == 'low_impact',
      lowImpactStrategy:
          payload.lowImpactStrategy ?? seed.resourcePolicy.lowImpactStrategy,
      cooldownSeconds:
          payload.cooldownSeconds ?? seed.resourcePolicy.cooldownSeconds,
      deferredBackgroundWork: nextMode == 'low_impact',
      hostGpuName: seed.resourcePolicy.hostGpuName,
      hostVramGb: seed.resourcePolicy.hostVramGb,
      hostRamGb: seed.resourcePolicy.hostRamGb,
      availableRamGb: seed.resourcePolicy.availableRamGb,
      appliedProfile: seed.resourcePolicy.appliedProfile,
      requestedProfile: seed.resourcePolicy.requestedProfile,
      telemetrySource: 'preview_offline',
    );
    return seed.resourcePolicy;
  }

  @override
  Future<StorageRootsResponse> getStorageRoots({
    Duration timeout = const Duration(seconds: 5),
  }) async =>
      const StorageRootsResponse(
        bootstrapPath: r'C:\Preview\Local\AI Companion\bootstrap.json',
        libraryRoot: r'C:\Preview\Documents\AI Companion Library',
        importInboxDir: r'C:\Preview\Documents\AI Companion Library\import_inbox',
        roots: <StorageRootOut>[
          StorageRootOut(
            key: 'models',
            label: 'Models Library',
            path: r'C:\Preview\Documents\AI Companion Library\models',
            exists: true,
            freeBytes: 128000000000,
            totalBytes: 512000000000,
            source: 'preview_offline',
          ),
        ],
      );

  @override
  Future<AutostartStatusOut> getAutostartStatus({
    Duration timeout = const Duration(seconds: 5),
  }) async =>
      const AutostartStatusOut(
        supported: true,
        enabled: false,
        taskRegistered: false,
        taskName: 'AICompanionAutostart',
        minimizedToTray: true,
        statusDetail: 'Offline preview stub',
      );

  @override
  Future<List<CharacterTemplateOut>> listCharacterTemplates() async =>
      List<CharacterTemplateOut>.unmodifiable(seed.templates);

  @override
  Future<List<CharacterPresetOut>> listCharacterPresets() async =>
      List<CharacterPresetOut>.unmodifiable(seed.presets);

  @override
  Future<NeutralAssistantOut> getNeutralAssistant() async => seed.neutral;

  @override
  Future<ActiveCharacterStateOut> getActiveCharacterState() async =>
      seed.buildActiveCharacterState();

  @override
  Future<List<CharacterInstanceOut>> listCharacterInstances({
    bool includeArchived = true,
    bool includeLegacy = false,
  }) async =>
      List<CharacterInstanceOut>.unmodifiable(seed.instances);

  @override
  Future<CharacterInstanceOut> getCharacterInstance(String instanceId) async =>
      seed.instances.firstWhere((e) => e.id == instanceId);

  @override
  Future<CharacterInstanceOut> createCharacterInstance(
    CharacterInstanceCreate payload,
  ) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final created = CharacterInstanceOut(
      id: 'char-preview-${seed.instances.length + 1}',
      profileId: 'preview-default',
      templateId: payload.templateId,
      sourceTemplateVersion: 1,
      name: payload.name ?? 'New Companion',
      summary: payload.summary ?? '',
      lore: payload.lore ?? '',
      systemPrompt: payload.systemPrompt ?? 'Helpful desktop companion.',
      avatarAsset: payload.avatarAsset ?? 'warm_companion_avatar',
      voiceId: payload.voiceId,
      presetId: payload.presetId,
      traits: payload.traits ?? seed.presets.first.traits,
      currentMood: 'calm',
      moodIntensity: 60,
      moodUpdatedAt: nowIso,
      status: 'active',
      isActiveForProfile: false,
      createdAt: nowIso,
      updatedAt: nowIso,
    );
    seed.instances = <CharacterInstanceOut>[...seed.instances, created];
    return created;
  }

  @override
  Future<CharacterInstanceOut> updateCharacterInstance(
    String instanceId,
    CharacterInstanceUpdate payload, {
    bool clearVoiceId = false,
  }) async {
    final idx = seed.instances.indexWhere((e) => e.id == instanceId);
    if (idx < 0) {
      throw StateError('Unknown preview instance $instanceId');
    }
    final cur = seed.instances[idx];
    final updated = CharacterInstanceOut(
      id: cur.id,
      profileId: cur.profileId,
      templateId: cur.templateId,
      sourceTemplateVersion: cur.sourceTemplateVersion,
      name: payload.name ?? cur.name,
      summary: payload.summary ?? cur.summary,
      lore: payload.lore ?? cur.lore,
      systemPrompt: payload.systemPrompt ?? cur.systemPrompt,
      avatarAsset: payload.avatarAsset ?? cur.avatarAsset,
      voiceId: clearVoiceId ? null : (payload.voiceId ?? cur.voiceId),
      presetId: payload.presetId ?? cur.presetId,
      traits: payload.traits ?? cur.traits,
      currentMood: cur.currentMood,
      moodIntensity: cur.moodIntensity,
      moodUpdatedAt: cur.moodUpdatedAt,
      status: payload.status ?? cur.status,
      isActiveForProfile: cur.isActiveForProfile,
      createdAt: cur.createdAt,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    seed.instances = <CharacterInstanceOut>[
      ...seed.instances.sublist(0, idx),
      updated,
      ...seed.instances.sublist(idx + 1),
    ];
    return updated;
  }

  @override
  Future<ActiveCharacterStateOut> selectActiveCharacter(
    String characterId,
  ) async {
    seed.activeCharacterId = characterId;
    seed.instances = seed.instances
        .map(
          (e) => CharacterInstanceOut(
            id: e.id,
            profileId: e.profileId,
            templateId: e.templateId,
            sourceTemplateVersion: e.sourceTemplateVersion,
            name: e.name,
            summary: e.summary,
            lore: e.lore,
            systemPrompt: e.systemPrompt,
            avatarAsset: e.avatarAsset,
            voiceId: e.voiceId,
            presetId: e.presetId,
            traits: e.traits,
            currentMood: e.currentMood,
            moodIntensity: e.moodIntensity,
            moodUpdatedAt: e.moodUpdatedAt,
            status: e.status,
            isActiveForProfile: e.id == characterId,
            createdAt: e.createdAt,
            updatedAt: e.updatedAt,
          ),
        )
        .toList(growable: false);
    return seed.buildActiveCharacterState();
  }

  @override
  Future<ActiveCharacterStateOut> resetActiveCharacterToNeutral() async {
    seed.activeCharacterId = null;
    seed.instances = seed.instances
        .map(
          (e) => CharacterInstanceOut(
            id: e.id,
            profileId: e.profileId,
            templateId: e.templateId,
            sourceTemplateVersion: e.sourceTemplateVersion,
            name: e.name,
            summary: e.summary,
            lore: e.lore,
            systemPrompt: e.systemPrompt,
            avatarAsset: e.avatarAsset,
            voiceId: e.voiceId,
            presetId: e.presetId,
            traits: e.traits,
            currentMood: e.currentMood,
            moodIntensity: e.moodIntensity,
            moodUpdatedAt: e.moodUpdatedAt,
            status: e.status,
            isActiveForProfile: false,
            createdAt: e.createdAt,
            updatedAt: e.updatedAt,
          ),
        )
        .toList(growable: false);
    return seed.buildActiveCharacterState();
  }

  @override
  Future<ConversationListOut> listConversations({
    int skip = 0,
    int limit = 50,
  }) async =>
      ConversationListOut(
        items: seed.conversations,
        total: seed.conversations.length,
      );

  @override
  Future<ConversationOut> createConversation({
    String? title,
    String? characterId,
  }) async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final created = ConversationOut(
      id: 'conv-preview-${seed.conversations.length + 1}',
      title: title ?? 'New Preview Thread',
      characterId: characterId ?? seed.activeCharacterId ?? 'neutral-assistant',
      characterInstanceId: seed.activeCharacterId,
      ownerId: 'preview-default',
      createdAt: nowIso,
      updatedAt: nowIso,
      messageCount: 0,
    );
    seed.conversations = <ConversationOut>[created, ...seed.conversations];
    seed.messagesByConversation[created.id] = <MessageOut>[];
    return created;
  }

  @override
  Future<MessageListOut> listMessages(
    String conversationId, {
    int skip = 0,
    int limit = 100,
  }) async {
    final list = seed.messagesByConversation[conversationId] ?? const <MessageOut>[];
    return MessageListOut(items: list, total: list.length);
  }

  @override
  Future<ConversationSummaryOut?> getConversationSummary(
    String conversationId,
  ) async =>
      null;

  @override
  Stream<SseEvent> sendMessageStream(
    String conversationId,
    MessageSend payload, {
    Object? customClient,
    void Function()? onAccepted,
  }) async* {
    onAccepted?.call();
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final existing = seed.messagesByConversation[conversationId] ?? <MessageOut>[];
    final replyText =
        'Offline preview response to: "${payload.userText}". Start the local AI backend to enable live llama.cpp streaming.';
    final nextSeq = existing.length + 1;
    seed.messagesByConversation[conversationId] = <MessageOut>[
      ...existing,
      MessageOut(
        id: 'msg-user-$nextSeq',
        conversationId: conversationId,
        sender: 'user',
        content: payload.userText,
        status: 'completed',
        sequenceNo: nextSeq,
        createdAt: nowIso,
      ),
      MessageOut(
        id: 'msg-asst-${nextSeq + 1}',
        conversationId: conversationId,
        sender: 'assistant',
        content: replyText,
        status: 'completed',
        sequenceNo: nextSeq + 1,
        modelName: 'Qwen3-VL 4B Instruct (Preview)',
        createdAt: nowIso,
      ),
    ];
    yield SseTokenEvent(replyText);
    yield const SseDoneEvent();
  }

  @override
  Future<MemoryListOut> listMemories({
    String? category,
    String? scope,
    String? characterInstanceId,
    bool? isCore,
    bool? userVerified,
    String? sourceType,
    String? tier,
    String? q,
    bool includeExpired = false,
    int skip = 0,
    int limit = 50,
  }) async {
    var filtered = seed.memories;
    if (sourceType != null) {
      filtered = filtered
          .where((m) => m.sourceType == sourceType)
          .toList(growable: false);
    }
    if (userVerified != null) {
      filtered = filtered
          .where((m) => m.userVerified == userVerified)
          .toList(growable: false);
    }
    if (scope != null) {
      filtered =
          filtered.where((m) => m.scope == scope).toList(growable: false);
    }
    if (category != null) {
      filtered = filtered
          .where((m) => m.category == category)
          .toList(growable: false);
    }
    if (isCore != null) {
      filtered =
          filtered.where((m) => m.isCore == isCore).toList(growable: false);
    }
    if (q != null && q.trim().isNotEmpty) {
      final needle = q.trim().toLowerCase();
      filtered = filtered
          .where((m) => m.content.toLowerCase().contains(needle))
          .toList(growable: false);
    }
    if (tier == 'knowledge') {
      filtered = filtered.where((m) => m.isCore).toList(growable: false);
    } else if (tier == 'long_term') {
      filtered = filtered.where((m) => !m.isCore).toList(growable: false);
    } else if (tier == 'short_term') {
      filtered = const <MemoryOut>[];
    }
    return MemoryListOut(
      items: filtered,
      total: filtered.length,
      knowledgeCount: seed.memories.where((m) => m.isCore).length,
      longTermCount: seed.memories.where((m) => !m.isCore).length,
      shortTermCount: 0,
    );
  }

  @override
  Future<TaskListResponse> listTasks({
    String? status,
    String? priority,
    String? category,
    int skip = 0,
    int limit = 50,
  }) async {
    final items = status == null
        ? seed.tasks
        : seed.tasks.where((t) => t.status == status).toList(growable: false);
    return TaskListResponse(items: items, total: items.length);
  }

  @override
  Future<TaskResponse> updateTask(
    String taskId,
    TaskUpdate payload, {
    bool clearNotes = false,
    bool clearDueDate = false,
    bool clearReminderMinutesBefore = false,
    bool clearReminderAt = false,
  }) async {
    final idx = seed.tasks.indexWhere((t) => t.id == taskId);
    final cur = seed.tasks[idx];
    final updated = TaskResponse(
      id: cur.id,
      ownerId: cur.ownerId,
      title: payload.title ?? cur.title,
      notes: payload.notes ?? cur.notes,
      category: payload.category ?? cur.category,
      status: payload.status ?? cur.status,
      priority: payload.priority ?? cur.priority,
      dueDate: payload.dueDate ?? cur.dueDate,
      createdAt: cur.createdAt,
      updatedAt: DateTime.now().toUtc().toIso8601String(),
    );
    seed.tasks[idx] = updated;
    return updated;
  }

  @override
  Future<TrashListResponse> listTrashTasks({
    int skip = 0,
    int limit = 50,
  }) async =>
      const TrashListResponse(total: 0);

  @override
  Future<ReminderListOut> listReminders({
    String? status,
    String? taskId,
    int skip = 0,
    int limit = 50,
  }) async =>
      ReminderListOut(items: seed.reminders, total: seed.reminders.length);

  @override
  Future<AlarmListOut> listAlarms({
    bool? enabled,
    String? status,
    int skip = 0,
    int limit = 50,
  }) async =>
      AlarmListOut(items: seed.alarms, total: seed.alarms.length);

  @override
  Future<RoutineListOut> listRoutines({
    bool? enabled,
    int skip = 0,
    int limit = 50,
  }) async =>
      RoutineListOut(items: seed.routines, total: seed.routines.length);

  @override
  Future<NotificationListOut> listNotifications({
    String? status,
    String? sourceType,
    bool unreadOnly = false,
    int skip = 0,
    int limit = 50,
  }) async {
    var items = seed.notifications;
    if (status != null && status.isNotEmpty) {
      items = items.where((n) => n.status == status).toList(growable: false);
    }
    if (sourceType != null && sourceType.isNotEmpty) {
      items = items
          .where((n) => n.sourceType == sourceType)
          .toList(growable: false);
    }
    if (unreadOnly) {
      items = items
          .where((n) => n.readAt == null && n.status != 'acknowledged' && n.status != 'dismissed')
          .toList(growable: false);
    }
    return NotificationListOut(
      items: items,
      total: items.length,
      unreadCount: seed.notifications
          .where((n) => n.readAt == null && n.status != 'acknowledged' && n.status != 'dismissed')
          .length,
      missedCount: 0,
    );
  }

  NotificationEventOut _updatePreviewNotification(
    String eventId, {
    required String nextStatus,
    bool markRead = false,
    bool markResolved = false,
  }) {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    final idx = seed.notifications.indexWhere((n) => n.id == eventId);
    if (idx < 0) {
      return NotificationEventOut(
        id: eventId,
        profileId: 'preview-default',
        sourceType: 'routine',
        sourceId: 'routine-1',
        urgency: 'normal',
        title: 'Preview Notification',
        status: nextStatus,
        deliveryPolicy: 'banner',
        isMissedCatchup: false,
        triggeredAt: nowIso,
        readAt: markRead ? nowIso : null,
        resolvedAt: markResolved ? nowIso : null,
        createdAt: nowIso,
        updatedAt: nowIso,
      );
    }
    final cur = seed.notifications[idx];
    final updated = NotificationEventOut(
      id: cur.id,
      profileId: cur.profileId,
      sourceType: cur.sourceType,
      sourceId: cur.sourceId,
      urgency: cur.urgency,
      title: cur.title,
      body: cur.body,
      status: nextStatus,
      deliveryPolicy: cur.deliveryPolicy,
      isMissedCatchup: false,
      triggeredAt: cur.triggeredAt,
      readAt: markRead ? (cur.readAt ?? nowIso) : cur.readAt,
      resolvedAt: markResolved ? (cur.resolvedAt ?? nowIso) : cur.resolvedAt,
      createdAt: cur.createdAt,
      updatedAt: nowIso,
    );
    seed.notifications = List<NotificationEventOut>.from(seed.notifications)
      ..[idx] = updated;
    return updated;
  }

  @override
  Future<NotificationEventOut> markNotificationRead(String eventId) async =>
      _updatePreviewNotification(
        eventId,
        nextStatus: 'acknowledged',
        markRead: true,
        markResolved: true,
      );

  @override
  Future<NotificationEventOut> acknowledgeNotification(
    String eventId, {
    AcknowledgeRequest? payload,
  }) async =>
      _updatePreviewNotification(
        eventId,
        nextStatus: 'acknowledged',
        markRead: true,
        markResolved: true,
      );

  @override
  Future<NotificationEventOut> snoozeNotification(
    String eventId, {
    SnoozeRequest? payload,
  }) async =>
      _updatePreviewNotification(
        eventId,
        nextStatus: 'snoozed',
        markRead: true,
      );

  @override
  Future<NotificationEventOut> dismissNotification(String eventId) async =>
      _updatePreviewNotification(
        eventId,
        nextStatus: 'dismissed',
        markRead: true,
        markResolved: true,
      );

  @override
  Future<NotificationMarkReadResponse> markAllNotificationsRead() async {
    final nowIso = DateTime.now().toUtc().toIso8601String();
    var count = 0;
    seed.notifications = seed.notifications.map((cur) {
      final isOpen = cur.readAt == null ||
          (cur.status != 'acknowledged' && cur.status != 'dismissed');
      if (!isOpen) return cur;
      count++;
      return NotificationEventOut(
        id: cur.id,
        profileId: cur.profileId,
        sourceType: cur.sourceType,
        sourceId: cur.sourceId,
        urgency: cur.urgency,
        title: cur.title,
        body: cur.body,
        status: 'acknowledged',
        deliveryPolicy: cur.deliveryPolicy,
        isMissedCatchup: false,
        triggeredAt: cur.triggeredAt,
        readAt: cur.readAt ?? nowIso,
        resolvedAt: cur.resolvedAt ?? nowIso,
        createdAt: cur.createdAt,
        updatedAt: nowIso,
      );
    }).toList(growable: false);
    return NotificationMarkReadResponse(updatedCount: count);
  }

  @override
  Future<NotificationClearResponse> clearAllNotifications() async {
    final count = seed.notifications.length;
    seed.notifications = const <NotificationEventOut>[];
    return NotificationClearResponse(clearedCount: count);
  }

  @override
  Future<QuietHoursOut> getQuietHours() async => const QuietHoursOut();

  @override
  Future<QuietHoursOut> updateQuietHours(QuietHoursUpdate payload) async =>
      QuietHoursOut(
        quietHoursEnabled: payload.quietHoursEnabled ?? false,
        quietHoursStart: payload.quietHoursStart ?? '22:00',
        quietHoursEnd: payload.quietHoursEnd ?? '07:00',
        quietHoursTimezone: payload.quietHoursTimezone ?? 'UTC',
      );

  @override
  Future<ToolCatalogOut> getToolCatalog() async => const ToolCatalogOut();

  @override
  Future<ToolPolicyOut> getToolPolicy() async => ToolPolicyOut(
        profileId: 'preview-default',
        globalKillSwitch: false,
        risk0Policy: 'allow',
        risk1ExplicitPolicy: 'allow',
        risk1SuggestedPolicy: 'ask',
        risk2Policy: 'ask',
        weatherProvider: 'open_meteo',
        webSearchProvider: 'searxng',
        updatedAt: seed.now.toUtc().toIso8601String(),
      );

  @override
  Future<ToolConfirmationListOut> listToolConfirmations({
    String? status,
    String? conversationId,
    int skip = 0,
    int limit = 50,
  }) async =>
      const ToolConfirmationListOut(total: 0);

  @override
  Future<ToolAuditLogListOut> listToolAuditLogs({int limit = 50}) async =>
      const ToolAuditLogListOut(total: 0);

  @override
  Future<VoiceStatusOut> getVoiceStatus() async => const VoiceStatusOut(
        sttAvailable: false,
        sttProvider: 'unavailable',
        vadAvailable: false,
        vadProvider: 'unavailable',
        ttsAvailable: false,
        ttsProvider: 'unavailable',
      );

  @override
  Future<VoiceCatalogOut> listVoices() async =>
      const VoiceCatalogOut(voices: <VoiceDescriptorOut>[
        VoiceDescriptorOut(
          voiceId: 'af_nicole',
          name: 'Nicole (Preview)',
          provider: 'kokoro',
          language: 'en-US',
          sampleRate: 24000,
        ),
        VoiceDescriptorOut(
          voiceId: 'am_michael',
          name: 'Michael (Preview)',
          provider: 'kokoro',
          language: 'en-US',
          sampleRate: 24000,
        ),
      ]);

  VoiceSettingsOut? _voiceSettings;

  @override
  Future<VoiceSettingsOut> getVoiceSettings() async =>
      _voiceSettings ??= VoiceSettingsOut(
        profileId: 'preview-default',
        bargeInPolicy: 'smart_auto',
        vadSensitivity: 'medium',
        sttLanguage: 'en',
        ttsSpeed: 1.0,
        defaultVoiceId: 'af_nicole',
        autoReadReplies: false,
        proactiveSpeechEnabled: false,
        cloudSttEnabled: false,
        cloudTtsEnabled: false,
        updatedAt: seed.now.toUtc(),
      );

  @override
  Future<VoiceSettingsOut> updateVoiceSettings(
    VoiceSettingsUpdate payload,
  ) async {
    final cur = await getVoiceSettings();
    _voiceSettings = VoiceSettingsOut(
      profileId: cur.profileId,
      bargeInPolicy: payload.bargeInPolicy ?? cur.bargeInPolicy,
      vadSensitivity: payload.vadSensitivity ?? cur.vadSensitivity,
      sttLanguage: payload.sttLanguage ?? cur.sttLanguage,
      ttsSpeed: payload.ttsSpeed ?? cur.ttsSpeed,
      defaultVoiceId: payload.defaultVoiceId ?? cur.defaultVoiceId,
      autoReadReplies: payload.autoReadReplies ?? cur.autoReadReplies,
      proactiveSpeechEnabled:
          payload.proactiveSpeechEnabled ?? cur.proactiveSpeechEnabled,
      cloudSttEnabled: payload.cloudSttEnabled ?? cur.cloudSttEnabled,
      cloudTtsEnabled: payload.cloudTtsEnabled ?? cur.cloudTtsEnabled,
      updatedAt: DateTime.now().toUtc(),
    );
    return _voiceSettings!;
  }

  @override
  Future<VoiceSynthesizeOut> synthesizeSpeech(
    VoiceSynthesizeRequest payload,
  ) async {
    throw const CompanionApiException(
      statusCode: 503,
      message: "Voice playback isn't available in offline preview mode.",
    );
  }

  @override
  Future<VoiceTranscribeOut> transcribeAudio(
    VoiceTranscribeRequest payload,
  ) async {
    throw const CompanionApiException(
      statusCode: 503,
      message: "Voice dictation isn't available in offline preview mode.",
    );
  }

  @override
  void close() {}
}

/// Debug/profile-only backend-free shell harness (`--preview-ui`) for live
/// UI/UX inspection on Windows without Python, llama.cpp, STT, or TTS running.
class PreviewUiApp extends StatefulWidget {
  const PreviewUiApp({
    super.key,
    this.coordinator,
    this.initialAppearanceConfig = const AppearanceConfig(),
    this.initialDestination = DesktopNavDestination.home,
    this.shellAdapter = const WindowsShellAdapter(),
  });

  final DesktopLifecycleCoordinator? coordinator;
  final AppearanceConfig initialAppearanceConfig;
  final DesktopNavDestination initialDestination;
  final DesktopShellAdapter shellAdapter;

  @override
  State<PreviewUiApp> createState() => _PreviewUiAppState();
}

class _PreviewUiAppState extends State<PreviewUiApp> {
  late final PreviewInMemoryClientSettings _inMemorySettings;
  late final InMemoryCredentialStore _credentialStore;
  late final InMemoryCredentialStore _sessionStore;
  late final PreviewOfflineCompanionClient _client;
  late final DesktopSettingsController _settingsController;
  late final DesktopChatController _chatController;
  late final DesktopProfileController _profileController;
  late final DesktopStudioController _studioController;
  late final DesktopMemoryController _memoryController;
  late final DesktopScheduleController _scheduleController;

  @override
  void initState() {
    super.initState();
    assert(
      !kReleaseMode,
      'PreviewUiApp is strictly restricted to debug and profile builds.',
    );

    _inMemorySettings = PreviewInMemoryClientSettings(
      initialAppearanceConfig: widget.initialAppearanceConfig,
    );
    _credentialStore = InMemoryCredentialStore('preview-ui-token');
    _sessionStore = InMemoryCredentialStore('preview-ui-session');
    _client = PreviewOfflineCompanionClient(
      credentialStore: _credentialStore,
      sessionStore: _sessionStore,
    );

    _settingsController = DesktopSettingsController(
      initialAppearanceConfig: widget.initialAppearanceConfig,
      clientSettings: _inMemorySettings,
      initialDestination: widget.initialDestination,
    );

    _chatController = DesktopChatController(client: _client);
    _chatController.updateModelStatus(_client.seed.modelStatus);
    _chatController.updateActiveCharacterState(
      _client.seed.buildActiveCharacterState(),
    );

    _profileController = DesktopProfileController(
      chat: _chatController,
      clientSettings: _inMemorySettings,
    );
    _profileController.profiles = <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'preview-default',
        'name': 'Chris',
        'is_default': true,
        'status': 'active',
        'pin_protected': false,
        'memory_extraction_enabled': true,
      },
    ];
    _profileController.selectedProfileId = 'preview-default';
    _profileController.activeProfileId = 'preview-default';

    _studioController = DesktopStudioController(
      chat: _chatController,
      clientSettings: _inMemorySettings,
    );
    _memoryController = DesktopMemoryController(
      client: _client,
      profileId: 'preview-default',
      activeCharacterInstanceId: _client.seed.activeCharacterId,
      initialExtractionEnabled: true,
    );
    _scheduleController = DesktopScheduleController(
      client: _client,
      toastAdapter: NoOpDesktopToastAdapter(),
      profileId: 'preview-default',
      isConnected: true,
    );

    unawaited(_hydrateOfflineControllers());
  }

  Future<void> _hydrateOfflineControllers() async {
    await _chatController.checkConnection();
    if (!mounted) return;
    await Future.wait(<Future<void>>[
      _studioController.loadStudioCatalog(),
      _memoryController.loadMemories(),
      _scheduleController.refreshAll(),
    ]);
    if (!mounted) return;
    final initialTarget = _studioController.activeState?.activeInstance ??
        (_studioController.instances.isNotEmpty
            ? _studioController.instances.first
            : null);
    if (initialTarget != null) {
      _studioController.selectInstance(initialTarget);
    }
  }

  @override
  void dispose() {
    _scheduleController.dispose();
    _memoryController.dispose();
    _studioController.dispose();
    _profileController.dispose();
    _chatController.dispose();
    _settingsController.dispose();
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppearanceConfig>(
      valueListenable: _settingsController.appearanceListenable,
      builder: (context, cfg, _) {
        return MaterialApp(
          title: 'AI Companion (UI Preview)',
          debugShowCheckedModeBanner: false,
          theme: CompanionTheme.light(config: cfg),
          darkTheme: CompanionTheme.dark(config: cfg),
          themeMode: cfg.themeMode,
          themeAnimationDuration: Duration.zero,
          builder: (context, child) {
            final mq = MediaQuery.of(context);
            return MediaQuery(
              data: mq.copyWith(
                textScaler: TextScaler.linear(cfg.textSize.scaleFactor),
              ),
              child: child ?? const SizedBox.shrink(),
            );
          },
          home: DesktopShell(
            controller: _settingsController,
            coordinator: widget.coordinator,
            chatController: _chatController,
            profileController: _profileController,
            studioController: _studioController,
            memoryController: _memoryController,
            scheduleController: _scheduleController,
            clientSettings: _inMemorySettings,
            credentialStore: _credentialStore,
            shellAdapter: widget.shellAdapter,
            enableSchedulePolling: false,
          ),
        );
      },
    );
  }
}
