import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../controllers/desktop_settings_controller.dart';
import '../features/chat/desktop_chat_controller.dart';
import '../features/profiles/desktop_profile_controller.dart';
import '../features/schedule/desktop_schedule_controller.dart';
import '../lifecycle/desktop_lifecycle_coordinator.dart';
import '../platform/desktop_client_settings.dart';
import '../platform/windows_shell_adapter.dart';
import '../platform/windows_toast_adapter.dart';
import '../shell/desktop_shell.dart';

/// Isolated in-memory client settings sink used exclusively by [PreviewUiApp]
/// so live `--preview-ui` inspection never mutates `%LOCALAPPDATA%\AI Companion\client_settings.json`.
class PreviewInMemoryClientSettings extends DesktopClientSettings {
  PreviewInMemoryClientSettings({
    AppearanceConfig initialAppearanceConfig = const AppearanceConfig(),
  }) : _appearanceConfig = initialAppearanceConfig;

  AppearanceConfig _appearanceConfig;
  String _hostUrl = 'http://127.0.0.1:8000';
  String? _selectedModel = 'Qwen3-VL 4B Instruct';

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
  Future<AppearanceConfig> readAppearanceConfig() async => _appearanceConfig;

  @override
  Future<void> writeAppearanceConfig(AppearanceConfig config) async {
    _appearanceConfig = config;
  }
}

/// Lightweight debug-only backend-free shell harness (`--preview-ui`) for live
/// UI/UX inspection on Windows without Python, llama.cpp, STT, or TTS running.
class PreviewUiApp extends StatefulWidget {
  const PreviewUiApp({
    super.key,
    this.coordinator,
    this.initialAppearanceConfig = const AppearanceConfig(),
    this.initialDestination = DesktopNavDestination.chat,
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
  late final CompanionClient _client;
  late final DesktopSettingsController _settingsController;
  late final DesktopChatController _chatController;
  late final DesktopProfileController _profileController;
  late final DesktopScheduleController _scheduleController;

  @override
  void initState() {
    super.initState();
    assert(kDebugMode, 'PreviewUiApp is strictly restricted to debug builds.');

    _inMemorySettings = PreviewInMemoryClientSettings(
      initialAppearanceConfig: widget.initialAppearanceConfig,
    );
    _credentialStore = InMemoryCredentialStore('preview-ui-token');
    _client = CompanionClient(credentialStore: _credentialStore);

    _settingsController = DesktopSettingsController(
      initialAppearanceConfig: widget.initialAppearanceConfig,
      clientSettings: _inMemorySettings,
      initialDestination: widget.initialDestination,
    );

    _chatController = DesktopChatController(client: _client);
    _chatController.updateModelStatus(
      const ModelStatusResponse(
        provider: 'llama.cpp',
        runtimeState: 'MODEL_READY',
        activeModel: 'Qwen3-VL 4B Instruct',
        selectedModel: 'Qwen3-VL 4B Instruct',
        modelLoaded: true,
        modelResident: true,
      ),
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
      },
    ];
    _profileController.selectedProfileId = 'preview-default';
    _profileController.activeProfileId = 'preview-default';

    _scheduleController = DesktopScheduleController(
      client: _client,
      toastAdapter: NoOpDesktopToastAdapter(),
      profileId: 'preview-default',
      isConnected: false,
    );
  }

  @override
  void dispose() {
    _scheduleController.dispose();
    _profileController.dispose();
    _chatController.dispose();
    _settingsController.dispose();
    _client.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: _settingsController,
      builder: (context, _) {
        return MaterialApp(
          title: 'AI Companion (UI Preview)',
          debugShowCheckedModeBanner: false,
          theme: CompanionTheme.light(
            config: _settingsController.appearanceConfig,
          ),
          darkTheme: CompanionTheme.dark(
            config: _settingsController.appearanceConfig,
          ),
          themeMode: _settingsController.themeMode,
          themeAnimationDuration: Duration.zero,
          home: DesktopShell(
            controller: _settingsController,
            coordinator: widget.coordinator,
            chatController: _chatController,
            profileController: _profileController,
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
