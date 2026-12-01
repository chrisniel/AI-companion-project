import 'dart:io';
import 'dart:ui' as ui;

import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../controllers/desktop_settings_controller.dart';
import '../features/chat/desktop_chat_controller.dart';
import '../features/memory/desktop_memory_controller.dart';
import '../features/profiles/desktop_profile_controller.dart';
import '../features/schedule/desktop_schedule_controller.dart';
import '../features/studio/desktop_studio_controller.dart';
import '../lifecycle/desktop_lifecycle_coordinator.dart';
import '../platform/windows_toast_adapter.dart';
import '../shell/desktop_shell.dart';
import 'preview_ui_harness.dart';

class VisualEvidenceViewSpec {
  const VisualEvidenceViewSpec({
    required this.fileName,
    required this.width,
    required this.height,
    required this.themeMode,
    required this.accentPreset,
    required this.destination,
    this.railCollapsed = false,
    this.scrollToDiagnostics = false,
    this.textSizePreset = TextSizePreset.medium,
    this.studioEditMode = false,
    required this.description,
  });

  final String fileName;
  final double width;
  final double height;
  final ThemeMode themeMode;
  final AccentPreset accentPreset;
  final DesktopNavDestination destination;
  final bool railCollapsed;
  final bool scrollToDiagnostics;
  final TextSizePreset textSizePreset;
  final bool studioEditMode;
  final String description;
}

const List<VisualEvidenceViewSpec> kVisualReviewSpecs = [
  VisualEvidenceViewSpec(
    fileName: '01_dark_home_1280x800.png',
    width: 1280,
    height: 800,
    themeMode: ThemeMode.dark,
    accentPreset: AccentPreset.oceanSky,
    destination: DesktopNavDestination.home,
    description: 'Dark theme, Home Dashboard 2x2 grid + Hero + Quick Actions + GlobalAskPill, 1280x800',
  ),
  VisualEvidenceViewSpec(
    fileName: '02_light_home_1280x800.png',
    width: 1280,
    height: 800,
    themeMode: ThemeMode.light,
    accentPreset: AccentPreset.oceanSky,
    destination: DesktopNavDestination.home,
    description: 'Light theme, Home Dashboard, 1280x800',
  ),
  VisualEvidenceViewSpec(
    fileName: '03_dark_home_1024x640.png',
    width: 1024,
    height: 640,
    themeMode: ThemeMode.dark,
    accentPreset: AccentPreset.oceanSky,
    destination: DesktopNavDestination.home,
    description: 'Dark theme, Home Dashboard minimum window width 1024x640',
  ),
  VisualEvidenceViewSpec(
    fileName: '04_dark_home_xxl_1024x640.png',
    width: 1024,
    height: 640,
    themeMode: ThemeMode.dark,
    accentPreset: AccentPreset.oceanSky,
    destination: DesktopNavDestination.home,
    textSizePreset: TextSizePreset.xxl,
    description: 'Dark theme, Home Dashboard with XXL (1.46x) Text Size & clamped 56px header at 1024x640',
  ),
  VisualEvidenceViewSpec(
    fileName: '05_dark_chat_1280x800.png',
    width: 1280,
    height: 800,
    themeMode: ThemeMode.dark,
    accentPreset: AccentPreset.oceanSky,
    destination: DesktopNavDestination.chat,
    description: 'Dark theme, Chat view with markdown code block scrollbar & Lucide chrome, 1280x800',
  ),
  VisualEvidenceViewSpec(
    fileName: '06_light_chat_xxl_1280x800.png',
    width: 1280,
    height: 800,
    themeMode: ThemeMode.light,
    accentPreset: AccentPreset.oceanSky,
    destination: DesktopNavDestination.chat,
    textSizePreset: TextSizePreset.xxl,
    description: 'Light theme, Chat view at XXL (1.46x) Text Size, 1280x800',
  ),
  VisualEvidenceViewSpec(
    fileName: '07_dark_studio_showcase_1600x900.png',
    width: 1600,
    height: 900,
    themeMode: ThemeMode.dark,
    accentPreset: AccentPreset.amethystViolet,
    destination: DesktopNavDestination.studio,
    studioEditMode: false,
    description: 'Dark theme, Studio Two-Mode Showcase Roster + HUD + Mood Halo + GlobalAskPill at 1600x900',
  ),
  VisualEvidenceViewSpec(
    fileName: '08_dark_studio_edit_1600x900.png',
    width: 1600,
    height: 900,
    themeMode: ThemeMode.dark,
    accentPreset: AccentPreset.amethystViolet,
    destination: DesktopNavDestination.studio,
    studioEditMode: true,
    description: 'Dark theme, Studio Edit Mode (1.18x camera zoom + Right Inspector + CompanionSlider x8) at 1600x900',
  ),
  VisualEvidenceViewSpec(
    fileName: '09_dark_settings_appearance_1280x800.png',
    width: 1280,
    height: 800,
    themeMode: ThemeMode.dark,
    accentPreset: AccentPreset.oceanSky,
    destination: DesktopNavDestination.settings,
    description: 'Dark theme, Settings 6-row sidebar & 4-tab Appearance with collapsed summary bar, 1280x800',
  ),
  VisualEvidenceViewSpec(
    fileName: '10_light_settings_system_1024x640_xxl.png',
    width: 1024,
    height: 640,
    themeMode: ThemeMode.light,
    accentPreset: AccentPreset.oceanSky,
    destination: DesktopNavDestination.settings,
    scrollToDiagnostics: true,
    textSizePreset: TextSizePreset.xxl,
    description: 'Light theme, Settings System & Performance / Storage at 1024x640 XXL (1.46x)',
  ),
  VisualEvidenceViewSpec(
    fileName: '11_dark_schedule_1280x800.png',
    width: 1280,
    height: 800,
    themeMode: ThemeMode.dark,
    accentPreset: AccentPreset.oceanSky,
    destination: DesktopNavDestination.schedule,
    description: 'Dark theme, Schedule workspace with Inline Quick-Add Task Bar & Lucide icons, 1280x800',
  ),
  VisualEvidenceViewSpec(
    fileName: '12_dark_memory_1024x640_xxl.png',
    width: 1024,
    height: 640,
    themeMode: ThemeMode.dark,
    accentPreset: AccentPreset.oceanSky,
    destination: DesktopNavDestination.memory,
    textSizePreset: TextSizePreset.xxl,
    description: 'Dark theme, Memory Control Center with text-first cards at 1024x640 XXL (1.46x)',
  ),
];

class VisualEvidenceCaptureApp extends StatefulWidget {
  const VisualEvidenceCaptureApp({
    super.key,
    required this.outputDirectory,
    this.coordinator,
  });

  final String outputDirectory;
  final DesktopLifecycleCoordinator? coordinator;

  @override
  State<VisualEvidenceCaptureApp> createState() =>
      _VisualEvidenceCaptureAppState();
}

class _VisualEvidenceCaptureAppState extends State<VisualEvidenceCaptureApp> {
  final GlobalKey _boundaryKey = GlobalKey();
  int _currentIndex = 0;

  PreviewInMemoryClientSettings? _inMemorySettings;
  InMemoryCredentialStore? _credentialStore;
  PreviewOfflineCompanionClient? _client;
  DesktopSettingsController? _settingsController;
  DesktopChatController? _chatController;
  DesktopProfileController? _profileController;
  DesktopStudioController? _studioController;
  DesktopMemoryController? _memoryController;
  DesktopScheduleController? _scheduleController;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _startCaptureSequence();
    });
  }

  Future<void> _mountSpec(VisualEvidenceViewSpec spec) async {
    _disposeActiveControllers();

    final cfg = AppearanceConfig(
      themeMode: spec.themeMode,
      accentPreset: spec.accentPreset,
      textSize: spec.textSizePreset,
    );
    final settingsSink = PreviewInMemoryClientSettings(
      initialAppearanceConfig: cfg,
    );
    final credStore = InMemoryCredentialStore('preview-ui-token');
    final sessionStore = InMemoryCredentialStore('preview-ui-session');
    final client = PreviewOfflineCompanionClient(
      credentialStore: credStore,
      sessionStore: sessionStore,
    );
    final settingsController = DesktopSettingsController(
      initialThemeMode: spec.themeMode,
      initialAccentPreset: spec.accentPreset,
      initialAppearanceConfig: cfg,
      initialRailCollapsed: spec.railCollapsed,
      initialDestination: spec.destination,
      initialScrollToDiagnostics: spec.scrollToDiagnostics,
      clientSettings: settingsSink,
    );
    final chatController = DesktopChatController(client: client);
    chatController.updateModelStatus(client.seed.modelStatus);
    chatController.updateActiveCharacterState(
      client.seed.buildActiveCharacterState(),
    );

    final profileController = DesktopProfileController(
      chat: chatController,
      clientSettings: settingsSink,
    );
    profileController.profiles = <Map<String, dynamic>>[
      <String, dynamic>{
        'id': 'preview-default',
        'name': 'Chris',
        'is_default': true,
        'status': 'active',
        'pin_protected': false,
        'memory_extraction_enabled': true,
      },
    ];
    profileController.selectedProfileId = 'preview-default';
    profileController.activeProfileId = 'preview-default';

    final studioController = DesktopStudioController(
      chat: chatController,
      clientSettings: settingsSink,
    );
    final memoryController = DesktopMemoryController(
      client: client,
      profileId: 'preview-default',
      activeCharacterInstanceId: client.seed.activeCharacterId,
      initialExtractionEnabled: true,
    );
    final scheduleController = DesktopScheduleController(
      client: client,
      toastAdapter: NoOpDesktopToastAdapter(),
      profileId: 'preview-default',
      isConnected: true,
    );

    _inMemorySettings = settingsSink;
    _credentialStore = credStore;
    _client = client;
    _settingsController = settingsController;
    _chatController = chatController;
    _profileController = profileController;
    _studioController = studioController;
    _memoryController = memoryController;
    _scheduleController = scheduleController;

    await chatController.checkConnection();
    await Future.wait(<Future<void>>[
      studioController.loadStudioCatalog(),
      memoryController.loadMemories(),
      scheduleController.refreshAll(),
    ]);
    final initialTarget = studioController.activeState?.activeInstance ??
        (studioController.instances.isNotEmpty
            ? studioController.instances.first
            : null);
    if (initialTarget != null) {
      studioController.selectInstance(initialTarget);
    }
    if (spec.studioEditMode) {
      studioController.enterEditMode();
    }
  }

  void _disposeActiveControllers() {
    _scheduleController?.dispose();
    _memoryController?.dispose();
    _studioController?.dispose();
    _profileController?.dispose();
    _chatController?.dispose();
    _settingsController?.dispose();
    _client?.close();
    _scheduleController = null;
    _memoryController = null;
    _studioController = null;
    _profileController = null;
    _chatController = null;
    _settingsController = null;
    _client = null;
    _credentialStore = null;
    _inMemorySettings = null;
  }

  @override
  void dispose() {
    _disposeActiveControllers();
    super.dispose();
  }

  Future<void> _startCaptureSequence() async {
    await Directory(widget.outputDirectory).create(recursive: true);

    for (int i = 0; i < kVisualReviewSpecs.length; i++) {
      if (!mounted) return;
      final spec = kVisualReviewSpecs[i];
      await _mountSpec(spec);
      if (!mounted) return;

      setState(() {
        _currentIndex = i;
      });

      // Allow frames for layout, Cached Mica surface, scrollbars, and camera zoom.
      await Future<void>.delayed(const Duration(milliseconds: 700));
      await SchedulerBinding.instance.endOfFrame;

      try {
        final boundary = _boundaryKey.currentContext?.findRenderObject()
            as RenderRepaintBoundary?;
        if (boundary != null) {
          final image = await boundary.toImage(pixelRatio: 1.0);
          final byteData =
              await image.toByteData(format: ui.ImageByteFormat.png);
          if (byteData != null) {
            final filePath = '${widget.outputDirectory}\\${spec.fileName}';
            final file = File(filePath);
            await file.writeAsBytes(
              byteData.buffer.asUint8List(),
              flush: true,
            );
            debugPrint(
              'VISUAL_EVIDENCE_CAPTURED: ${spec.fileName} (${file.lengthSync()} bytes)',
            );
          }
        }
      } catch (e) {
        debugPrint('VISUAL_EVIDENCE_ERROR: ${spec.fileName}: $e');
      }
    }

    debugPrint('VISUAL_EVIDENCE_ALL_COMPLETE');
    await Future<void>.delayed(const Duration(milliseconds: 300));
    exit(0);
  }

  @override
  Widget build(BuildContext context) {
    final spec = kVisualReviewSpecs[_currentIndex];
    final controller = _settingsController;
    if (controller == null) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    return MaterialApp(
      key: ValueKey('app_${spec.fileName}'),
      debugShowCheckedModeBanner: false,
      theme: CompanionTheme.light(config: controller.appearanceConfig),
      darkTheme: CompanionTheme.dark(config: controller.appearanceConfig),
      themeMode: spec.themeMode,
      themeAnimationDuration: Duration.zero,
      builder: (context, child) {
        final mq = MediaQuery.of(context);
        return MediaQuery(
          data: mq.copyWith(
            textScaler: TextScaler.linear(spec.textSizePreset.scaleFactor),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
      home: Scaffold(
        backgroundColor: Colors.black,
        body: OverflowBox(
          alignment: Alignment.topLeft,
          minWidth: spec.width,
          maxWidth: spec.width,
          minHeight: spec.height,
          maxHeight: spec.height,
          child: RepaintBoundary(
            key: _boundaryKey,
            child: SizedBox(
              width: spec.width,
              height: spec.height,
              child: DesktopShell(
                key: ValueKey('shell_${spec.fileName}'),
                controller: controller,
                coordinator: widget.coordinator,
                chatController: _chatController,
                profileController: _profileController,
                studioController: _studioController,
                memoryController: _memoryController,
                scheduleController: _scheduleController,
                clientSettings: _inMemorySettings,
                credentialStore: _credentialStore,
                enableSchedulePolling: false,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
