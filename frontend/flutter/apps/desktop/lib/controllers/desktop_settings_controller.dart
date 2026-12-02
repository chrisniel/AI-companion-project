import 'dart:async';
import 'dart:io';

import 'package:companion_core/companion_core.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../diagnostics/windows_storage_diagnostic_reader.dart';
import '../features/settings/settings_section.dart';
import '../platform/desktop_client_settings.dart';

const int kMaxWallpaperFileBytes = 20 * 1024 * 1024;
const Set<String> _kAllowedWallpaperExtensions = {
  '.png',
  '.jpg',
  '.jpeg',
  '.webp',
  '.bmp',
};

/// Validates a local custom wallpaper path and rejects UNC, relative, bad-extension,
/// missing, or oversized (`> 20 MiB`) paths to prevent SMB/NTLM leaks and OOM.
String? validateCustomWallpaperPath(String? rawPath) {
  if (rawPath == null) return null;
  final path = rawPath.trim();
  if (path.isEmpty) return null;
  if (path.startsWith(r'\\') || path.startsWith('//')) {
    return null;
  }

  final isWindowsAbs = RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(path);
  final isPosixAbs = path.startsWith('/') && !path.startsWith('//');
  if (!isWindowsAbs && !isPosixAbs) {
    return null;
  }

  final lower = path.toLowerCase();
  final hasAllowedExt = _kAllowedWallpaperExtensions.any(lower.endsWith);
  if (!hasAllowedExt) {
    return null;
  }

  final file = File(path);
  if (!file.existsSync()) {
    return null;
  }

  try {
    final len = file.lengthSync();
    if (len <= 0 || len > kMaxWallpaperFileBytes) {
      return null;
    }
  } catch (_) {
    return null;
  }

  return path;
}

/// Builds a bounded 1920px-wide [ImageProvider] for a validated local wallpaper path.
ImageProvider<Object>? buildValidatedWallpaperImageProvider(String? rawPath) {
  final validated = validateCustomWallpaperPath(rawPath);
  if (validated == null) return null;
  return ResizeImage(
    FileImage(File(validated)),
    width: 1920,
  );
}

/// Navigation destinations available within the desktop navigation rail.
enum DesktopNavDestination {
  home(
    label: 'Home',
    icon: LucideIcons.home,
    activeIcon: LucideIcons.home,
  ),
  chat(
    label: 'Chat',
    icon: LucideIcons.messageSquare,
    activeIcon: LucideIcons.messageSquare,
  ),
  schedule(
    label: 'Schedule',
    icon: LucideIcons.calendar,
    activeIcon: LucideIcons.calendar,
  ),
  memory(
    label: 'Memory',
    icon: LucideIcons.brain,
    activeIcon: LucideIcons.brain,
  ),
  studio(
    label: 'Studio',
    icon: LucideIcons.sparkles,
    activeIcon: LucideIcons.sparkles,
  ),
  settings(
    label: 'Settings',
    icon: LucideIcons.settings,
    activeIcon: LucideIcons.settings,
  );

  const DesktopNavDestination({
    required this.label,
    required this.icon,
    required this.activeIcon,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
}

/// Controller managing UI preferences, full Web-parity appearance config,
/// navigation, and diagnostic state.
class DesktopSettingsController extends ChangeNotifier {
  DesktopSettingsController({
    ThemeMode initialThemeMode = ThemeMode.system,
    AccentPreset initialAccentPreset = AccentPreset.oceanSky,
    AppearanceConfig? initialAppearanceConfig,
    DesktopClientSettings? clientSettings,
    bool initialRailCollapsed = false,
    DesktopNavDestination initialDestination = DesktopNavDestination.home,
    SettingsSectionId initialSettingsSection = SettingsSectionId.appearance,
    bool initialScrollToDiagnostics = false,
    StorageDiagnosticReader? diagnosticReader,
    RuntimeProcessState? initialRuntimeProcessState,
    RuntimeLockfileData? initialRuntimeLockfileData,
  })  : _appearanceConfig = initialAppearanceConfig ??
            AppearanceConfig(
              themeMode: initialThemeMode,
              accentPreset: initialAccentPreset,
            ),
        _clientSettings = clientSettings,
        _isRailCollapsed = initialRailCollapsed,
        _currentDestination = initialDestination,
        _selectedSettingsSection = initialScrollToDiagnostics
            ? SettingsSectionId.storage
            : initialSettingsSection,
        _scrollToDiagnostics = initialScrollToDiagnostics,
        _diagnosticReader = diagnosticReader ?? WindowsStorageDiagnosticReader(),
        _runtimeProcessState = initialRuntimeProcessState,
        _runtimeLockfileData = initialRuntimeLockfileData;

  AppearanceConfig _appearanceConfig;
  late final ValueNotifier<AppearanceConfig> _appearanceNotifier =
      ValueNotifier<AppearanceConfig>(_appearanceConfig);
  DesktopClientSettings? _clientSettings;
  Timer? _persistDebounce;
  bool _lowImpactVisualYield = false;
  bool _isRailCollapsed;
  DesktopNavDestination _currentDestination;
  SettingsSectionId _selectedSettingsSection;
  bool _scrollToDiagnostics;
  final StorageDiagnosticReader _diagnosticReader;
  RuntimeProcessState? _runtimeProcessState;
  RuntimeLockfileData? _runtimeLockfileData;
  int _storageRevision = 0;

  AppearanceConfig get appearanceConfig => _appearanceConfig;
  ValueListenable<AppearanceConfig> get appearanceListenable =>
      _appearanceNotifier;
  ThemeMode get themeMode => _appearanceConfig.themeMode;
  AccentPreset get accentPreset => _appearanceConfig.accentPreset;
  Color? get customAccentColor => _appearanceConfig.customAccentColor;
  EffectIntensity get effectIntensity => _appearanceConfig.effectIntensity;
  InterfaceDensity get interfaceDensity => _appearanceConfig.interfaceDensity;
  TextSizePreset get textSize => _appearanceConfig.textSize;
  AnimationPreference get animationPreference =>
      _appearanceConfig.animationPreference;
  CompanionGlassSettings get glassSettings => _appearanceConfig.glassSettings;
  CompanionBackgroundSettings get backgroundSettings =>
      _appearanceConfig.backgroundSettings;
  bool get lowImpactVisualYield => _lowImpactVisualYield;

  bool get isRailCollapsed => _isRailCollapsed;
  DesktopNavDestination get currentDestination => _currentDestination;
  SettingsSectionId get selectedSettingsSection => _selectedSettingsSection;
  bool get scrollToDiagnostics => _scrollToDiagnostics;
  StorageDiagnosticReader get diagnosticReader => _diagnosticReader;
  RuntimeProcessState? get runtimeProcessState => _runtimeProcessState;
  RuntimeLockfileData? get runtimeLockfileData => _runtimeLockfileData;
  int get storageRevision => _storageRevision;

  void attachClientSettings(DesktopClientSettings? settings) {
    _clientSettings = settings;
  }

  void _updateAppearance(AppearanceConfig next, {bool persist = true}) {
    if (_appearanceConfig == next) return;
    _appearanceConfig = next;
    _appearanceNotifier.value = next;
    notifyListeners();
    if (persist && _clientSettings != null) {
      _persistDebounce?.cancel();
      _persistDebounce = Timer(const Duration(milliseconds: 200), () {
        final sink = _clientSettings;
        if (sink != null) {
          unawaited(sink.writeAppearanceConfig(_appearanceConfig));
        }
      });
    }
  }

  /// Resolves validated bounded `ImageProvider` for custom wallpaper mode (or null).
  ImageProvider<Object>? resolveCustomWallpaperImageProvider() {
    if (_appearanceConfig.backgroundSettings.type != BackgroundType.custom) {
      return null;
    }
    return buildValidatedWallpaperImageProvider(
      _appearanceConfig.backgroundSettings.customImagePath,
    );
  }

  void setLowImpactVisualYield(bool active) {
    if (_lowImpactVisualYield == active) return;
    _lowImpactVisualYield = active;
    notifyListeners();
  }

  /// Broadcasts storage root relocations so Model / Inbox sections drop stale paths.
  void notifyStorageChanged() {
    _storageRevision++;
    notifyListeners();
  }

  void updateRuntimeState(
    RuntimeProcessState state, [
    RuntimeLockfileData? lockfileData,
  ]) {
    _runtimeProcessState = state;
    if (state.supervisionMode == SupervisionMode.remoteHost) {
      _runtimeLockfileData = null;
    } else if (lockfileData != null) {
      _runtimeLockfileData = lockfileData;
    }
    notifyListeners();
  }

  void setScrollToDiagnostics(bool scroll) {
    final sectionChanged =
        scroll && _selectedSettingsSection != SettingsSectionId.storage;
    if (sectionChanged) {
      _selectedSettingsSection = SettingsSectionId.storage;
    }
    if (_scrollToDiagnostics != scroll || sectionChanged) {
      _scrollToDiagnostics = scroll;
      notifyListeners();
    }
  }

  /// Selects an active category tab inside [SettingsScreen].
  void setSettingsSection(SettingsSectionId section) {
    if (_selectedSettingsSection != section) {
      _selectedSettingsSection = section;
      notifyListeners();
    }
  }

  /// Switches to [DesktopNavDestination.settings] and focuses [section].
  void openSettingsSection(SettingsSectionId section) {
    final destChanged = _currentDestination != DesktopNavDestination.settings;
    final sectionChanged = _selectedSettingsSection != section;
    if (!destChanged && !sectionChanged) return;
    _currentDestination = DesktopNavDestination.settings;
    _selectedSettingsSection = section;
    notifyListeners();
  }

  /// Switches to [DesktopNavDestination.settings] via [navigationGuard] and
  /// focuses [section] when allowed.
  Future<bool> requestOpenSettingsSection(SettingsSectionId section) async {
    final allowed = await requestDestination(DesktopNavDestination.settings);
    if (!allowed) return false;
    setSettingsSection(section);
    return true;
  }

  void setThemeMode(ThemeMode mode) {
    _updateAppearance(_appearanceConfig.copyWith(themeMode: mode));
  }

  void setAccentPreset(AccentPreset preset) {
    _updateAppearance(
      _appearanceConfig.copyWith(
        accentPreset: preset,
        clearCustomAccentColor: true,
      ),
    );
  }

  void setCustomAccentColor(Color? color) {
    if (color == null) {
      _updateAppearance(
        _appearanceConfig.copyWith(clearCustomAccentColor: true),
      );
    } else {
      _updateAppearance(
        _appearanceConfig.copyWith(customAccentColor: color),
      );
    }
  }

  void setEffectIntensity(EffectIntensity intensity) {
    _updateAppearance(_appearanceConfig.withEffectIntensity(intensity));
  }

  void setInterfaceDensity(InterfaceDensity density) {
    _updateAppearance(_appearanceConfig.copyWith(interfaceDensity: density));
  }

  void setTextSizePreset(TextSizePreset preset) {
    _updateAppearance(_appearanceConfig.copyWith(textSize: preset));
  }

  void stepTextSize(int delta) {
    const values = TextSizePreset.values;
    final nextIdx =
        (_appearanceConfig.textSize.index + delta).clamp(0, values.length - 1);
    setTextSizePreset(values[nextIdx]);
  }

  void resetTextSize() {
    setTextSizePreset(TextSizePreset.medium);
  }

  void setAnimationPreference(AnimationPreference preference) {
    _updateAppearance(
      _appearanceConfig.copyWith(animationPreference: preference),
    );
  }

  void setGlassPreset(GlassPreset preset) {
    _updateAppearance(
      _appearanceConfig.copyWith(
        glassSettings: CompanionGlassSettings.forPreset(preset),
      ),
    );
  }

  void setGlassValue({
    int? transparency,
    int? blur,
    int? tintStrength,
    int? saturation,
  }) {
    _updateAppearance(
      _appearanceConfig.withGlassValue(
        transparency: transparency,
        blur: blur,
        tintStrength: tintStrength,
        saturation: saturation,
      ),
    );
  }

  void resetGlassSettings() {
    _updateAppearance(
      _appearanceConfig.copyWith(
        glassSettings: const CompanionGlassSettings(),
      ),
    );
  }

  void updateBackgroundSettings(CompanionBackgroundSettings nextBackground) {
    _updateAppearance(
      _appearanceConfig.copyWith(backgroundSettings: nextBackground),
    );
  }

  void setThemeBackgroundPreset({
    required bool isDark,
    required BuiltinBackgroundPreset preset,
  }) {
    final current = _appearanceConfig.backgroundSettings;
    _updateAppearance(
      _appearanceConfig.copyWith(
        backgroundSettings: current.copyWith(
          type: BackgroundType.builtin,
          builtinId: preset,
          lightPresetId: isDark ? current.lightPresetId : preset,
          darkPresetId: isDark ? preset : current.darkPresetId,
        ),
      ),
    );
  }

  void resetBackgroundSettings({bool isDark = true}) {
    _updateAppearance(
      _appearanceConfig.copyWith(
        backgroundSettings: CompanionBackgroundSettings(
          builtinId: isDark
              ? BuiltinBackgroundPreset.midnightAurora
              : BuiltinBackgroundPreset.auroraMist,
          overlayOpacity: isDark ? 25 : 20,
        ),
      ),
    );
  }

  /// Resets all appearance preferences (theme, accent, background, glass, text, motion) to defaults.
  void resetAppearanceSettings() {
    _updateAppearance(const AppearanceConfig());
  }

  void toggleRailCollapsed() {
    _isRailCollapsed = !_isRailCollapsed;
    notifyListeners();
  }

  void setRailCollapsed(bool collapsed) {
    if (_isRailCollapsed != collapsed) {
      _isRailCollapsed = collapsed;
      notifyListeners();
    }
  }

  Future<bool> Function(DesktopNavDestination from, DesktopNavDestination to)?
      navigationGuard;

  Future<bool> requestDestination(DesktopNavDestination destination) async {
    if (_currentDestination == destination) return true;
    if (navigationGuard != null) {
      final allowed = await navigationGuard!(_currentDestination, destination);
      if (!allowed) return false;
    }
    setDestination(destination);
    return true;
  }

  void setDestination(DesktopNavDestination destination) {
    if (_currentDestination != destination) {
      _currentDestination = destination;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _persistDebounce?.cancel();
    _persistDebounce = null;
    _appearanceNotifier.dispose();
    super.dispose();
  }
}
