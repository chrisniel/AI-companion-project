import 'dart:async';
import 'dart:io';

import 'package:companion_api/companion_api.dart';
import 'package:companion_core/companion_core.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:tray_manager/tray_manager.dart';

import 'controllers/desktop_settings_controller.dart';
import 'coordinator/desktop_runtime_coordinator.dart';
import 'features/chat/desktop_chat_controller.dart';
import 'features/profiles/desktop_profile_controller.dart';
import 'features/studio/desktop_studio_controller.dart';
import 'harness/preview_ui_harness.dart';
import 'harness/visual_evidence_runner.dart';
import 'lifecycle/desktop_lifecycle_coordinator.dart';
import 'lifecycle/live_desktop_adapters.dart';
import 'platform/desktop_client_settings.dart';
import 'platform/host_admin_secret_store.dart';
import 'platform/windows_dpapi_credential_store.dart';
import 'shell/desktop_shell.dart';

void main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();
  LucideIcons.forceCompileTimeTreeShaking();

  final isFlutterTest = Platform.environment.containsKey('FLUTTER_TEST');
  final desktopSettingsStore = DesktopClientSettings();
  AppearanceConfig hydratedAppearance = isFlutterTest
      ? const AppearanceConfig()
      : await desktopSettingsStore.readAppearanceConfig();

  bool initialRailCollapsed = false;
  DesktopNavDestination initialDestination = DesktopNavDestination.home;
  bool initialScrollDiagnostics = false;
  Size? initialSize;

  if (kDebugMode) {
    ThemeMode? overrideMode;
    AccentPreset? overridePreset;
    if (args.contains('--theme-light')) {
      overrideMode = ThemeMode.light;
    } else if (args.contains('--theme-dark')) {
      overrideMode = ThemeMode.dark;
    }
    if (args.contains('--accent-amethyst')) {
      overridePreset = AccentPreset.amethystViolet;
    } else if (args.contains('--accent-oceansky')) {
      overridePreset = AccentPreset.oceanSky;
    }
    if (overrideMode != null || overridePreset != null) {
      hydratedAppearance = hydratedAppearance.copyWith(
        themeMode: overrideMode,
        accentPreset: overridePreset,
        clearCustomAccentColor: overridePreset != null,
      );
    }
    if (args.contains('--rail-collapsed')) {
      initialRailCollapsed = true;
    }
    if (args.contains('--nav-settings')) {
      initialDestination = DesktopNavDestination.settings;
    } else if (args.contains('--nav-chat')) {
      initialDestination = DesktopNavDestination.chat;
    } else if (args.contains('--nav-studio')) {
      initialDestination = DesktopNavDestination.studio;
    }
    if (args.contains('--scroll-diagnostics')) {
      initialScrollDiagnostics = true;
    }
    if (args.contains('--size-1024x640')) {
      initialSize = const Size(1024, 640);
    }
  }

  final coordinator = DesktopLifecycleCoordinator(
    windowAdapter: const LiveDesktopWindowAdapter(),
    trayAdapter: const LiveDesktopTrayAdapter(),
    onExitRequested: () async {
      exit(0);
    },
  );

  final isVisualEvidenceMode =
      kDebugMode && args.contains('--capture-visual-evidence');
  final isPreviewUiMode = !kReleaseMode && args.contains('--preview-ui');
  final startMinimizedToTray =
      args.contains('--minimized-to-tray') || args.contains('--autostart');
  final coordinatorInit = coordinator.initialize(
    initialWindowSize: initialSize,
    showImmediately: !startMinimizedToTray,
    maximizeOnStart: initialSize == null && !isVisualEvidenceMode,
  );

  await coordinatorInit;

  if (isVisualEvidenceMode) {
    final outputDirArg = args.firstWhere(
      (a) => a.startsWith('--output-dir='),
      orElse: () =>
          '--output-dir=${Platform.environment['TEMP']}\\ai_companion_visual_review',
    );
    final outputDir = outputDirArg.substring('--output-dir='.length);
    Directory(outputDir).createSync(recursive: true);

    runApp(
      VisualEvidenceCaptureApp(
        outputDirectory: outputDir,
        coordinator: coordinator,
      ),
    );
    return;
  }

  if (isPreviewUiMode) {
    runApp(
      PreviewUiApp(
        coordinator: coordinator,
        initialAppearanceConfig: hydratedAppearance,
        initialDestination: initialDestination,
      ),
    );
    return;
  }

  final settingsController = DesktopSettingsController(
    initialAppearanceConfig: hydratedAppearance,
    clientSettings: isFlutterTest ? null : desktopSettingsStore,
    initialRailCollapsed: initialRailCollapsed,
    initialDestination: initialDestination,
    initialScrollToDiagnostics: initialScrollDiagnostics,
  );

  runApp(
    AiCompanionDesktopApp(
      coordinator: coordinator,
      settingsController: settingsController,
      clientSettings: isFlutterTest ? null : desktopSettingsStore,
      startMinimizedToTray: startMinimizedToTray,
    ),
  );

  // Automated native test harness restricted strictly to debug mode
  if (kDebugMode) {
    if (args.contains('--test-graceful-exit')) {
      Future<void>.delayed(const Duration(milliseconds: 1500), () async {
        await coordinator.handleExitRequested();
      });
    } else if (args.contains('--test-tray-exit')) {
      Future<void>.delayed(const Duration(milliseconds: 1500), () async {
        coordinator.onTrayMenuItemClick(MenuItem(key: 'exit'));
      });
    }
  }
}

class AiCompanionDesktopApp extends StatefulWidget {
  const AiCompanionDesktopApp({
    super.key,
    this.coordinator,
    this.settingsController,
    this.chatController,
    this.profileController,
    this.runtimeCoordinator,
    this.credentialStore,
    this.clientSettings,
    this.startMinimizedToTray = false,
  });

  final DesktopLifecycleCoordinator? coordinator;
  final DesktopSettingsController? settingsController;
  final DesktopChatController? chatController;
  final DesktopProfileController? profileController;
  final DesktopRuntimeCoordinator? runtimeCoordinator;
  final CredentialStore? credentialStore;
  final DesktopClientSettings? clientSettings;
  final bool startMinimizedToTray;

  @override
  State<AiCompanionDesktopApp> createState() => _AiCompanionDesktopAppState();
}

class _AiCompanionDesktopAppState extends State<AiCompanionDesktopApp> {
  late final DesktopSettingsController _controller;
  bool _ownsSettingsController = false;
  late final DesktopChatController _chatController;
  DesktopProfileController? _profileController;
  DesktopStudioController? _studioController;
  DesktopRuntimeCoordinator? _runtimeCoordinator;
  StreamSubscription<RuntimeProcessState>? _runtimeSubscription;
  bool _ownsRuntimeCoordinator = false;

  bool get _isFlutterTest => Platform.environment.containsKey('FLUTTER_TEST');

  DesktopClientSettings get _effectiveClientSettings =>
      widget.clientSettings ?? DesktopClientSettings();

  @override
  void initState() {
    super.initState();
    if (widget.settingsController != null) {
      _controller = widget.settingsController!;
    } else {
      _controller = DesktopSettingsController(
        clientSettings: _isFlutterTest ? null : widget.clientSettings,
      );
      _ownsSettingsController = true;
    }

    final store = widget.credentialStore ?? WindowsDpapiCredentialStore();
    const defaultHostUrl = String.fromEnvironment(
      'COMPANION_HOST_URL',
      defaultValue: 'http://127.0.0.1:8000',
    );

    if (widget.chatController != null) {
      _chatController = widget.chatController!;
      _profileController = widget.profileController ??
          DesktopProfileController(
            chat: _chatController,
            clientSettings: _isFlutterTest && widget.clientSettings == null
                ? null
                : _effectiveClientSettings,
          );
    } else {
      final client = CompanionClient(
        baseUrl: defaultHostUrl,
        credentialStore: store,
        hostAdminStore: HostAdminSecretStore(),
        sessionStore: ['127.0.0.1', 'localhost', '::1']
                .contains(Uri.parse(defaultHostUrl).host)
            ? WindowsDpapiCredentialStore(slot: DesktopCredentialSlot.profileSession)
            : InMemoryCredentialStore(),
      );
      _chatController = DesktopChatController(client: client);
      _profileController = widget.profileController ??
          DesktopProfileController(
            chat: _chatController,
            clientSettings: _isFlutterTest && widget.clientSettings == null
                ? null
                : _effectiveClientSettings,
          );
    }

    _studioController = DesktopStudioController(
      chat: _chatController,
      clientSettings: _isFlutterTest && widget.clientSettings == null
          ? null
          : _effectiveClientSettings,
    );
    _initializeRuntime(defaultHostUrl, store);
  }

  void _initializeRuntime(String defaultHostUrl, CredentialStore store) {
    if (widget.runtimeCoordinator != null) {
      _runtimeCoordinator = widget.runtimeCoordinator!;
      _ownsRuntimeCoordinator = false;
      _wireRuntimeCoordinator();
    } else {
      if (_isFlutterTest && widget.clientSettings == null) {
        return;
      }
      _ownsRuntimeCoordinator = true;
      _effectiveClientSettings
          .readHostUrl(defaultValue: defaultHostUrl)
          .then((host) {
        if (!mounted) return;
        if (host != defaultHostUrl && widget.chatController == null) {
          _chatController.updateConfiguration(
            baseUrl: host,
            restoreSavedSession: true,
          );
        }
        _runtimeCoordinator = DesktopRuntimeCoordinator(
          baseUrl: host,
          credentialStore: store,
          hostAdminStore: HostAdminSecretStore(),
        );
        _wireRuntimeCoordinator();
      });
    }
  }

  void _wireRuntimeCoordinator() {
    if (_runtimeCoordinator == null) return;
    final rc = _runtimeCoordinator!;

    _controller.updateRuntimeState(rc.currentState, rc.activeRuntimeInfo);
    widget.coordinator?.updateRuntimeStatus(rc.currentState);

    _runtimeSubscription = rc.stateStream.listen((state) {
      if (!mounted) return;
      _controller.updateRuntimeState(state, rc.activeRuntimeInfo);
      widget.coordinator?.updateRuntimeStatus(state);
      if (state.isOperational ||
          state.status == RuntimeStatus.reachableUnauthenticated) {
        if (_profileController != null) {
          _profileController!.refresh(initializeDefault: true);
        } else {
          _chatController.checkConnection();
        }
      }
    });

    try {
      widget.coordinator?.onWindowRestored = _handleWindowRestored;
    } on UnimplementedError {
      // Minimal Fake coordinators in widget tests may omit optional callbacks.
    }

    final startupTimeout = widget.startMinimizedToTray
        ? const Duration(seconds: 60)
        : const Duration(seconds: 30);
    unawaited(rc.ensureRuntimeReady(timeout: startupTimeout));
  }

  void _handleWindowRestored() {
    if (!mounted) return;
    final rc = _runtimeCoordinator;
    if (rc == null || !rc.isLocalLoopback) return;
    final status = rc.currentState.status;
    if (status == RuntimeStatus.startupTimeout ||
        status == RuntimeStatus.dormant ||
        status == RuntimeStatus.stopped ||
        status == RuntimeStatus.unreachable) {
      unawaited(rc.ensureRuntimeReady(timeout: const Duration(seconds: 30)));
    }
  }

  @override
  void dispose() {
    try {
      widget.coordinator?.onWindowRestored = null;
    } on UnimplementedError {
      // Minimal Fake coordinators in widget tests may omit optional callbacks.
    }
    _studioController?.dispose();
    _profileController?.dispose();
    if (_ownsSettingsController) {
      _controller.dispose();
    }
    _runtimeSubscription?.cancel();
    if (_ownsRuntimeCoordinator) {
      _runtimeCoordinator?.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<AppearanceConfig>(
      valueListenable: _controller.appearanceListenable,
      builder: (context, cfg, _) {
        return MaterialApp(
          title: 'AI Companion',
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
            controller: _controller,
            coordinator: widget.coordinator,
            chatController: _chatController,
            profileController: _profileController,
            studioController: _studioController,
            runtimeCoordinator: _runtimeCoordinator,
            clientSettings: _isFlutterTest && widget.clientSettings == null
                ? null
                : _effectiveClientSettings,
            credentialStore: widget.credentialStore,
          ),
        );
      },
    );
  }
}
