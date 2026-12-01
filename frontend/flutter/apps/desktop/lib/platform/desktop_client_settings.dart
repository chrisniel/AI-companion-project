import 'dart:convert';
import 'dart:io';

import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

import 'desktop_audio_adapter.dart';

const int kMaxStudioMediaFileBytes = 20 * 1024 * 1024;
const Set<String> _kAllowedStaticStudioImageExtensions = {
  '.png',
  '.jpg',
  '.jpeg',
  '.webp',
  '.bmp',
};
const Set<String> _kAllowedStudioAvatarExtensions = {
  ..._kAllowedStaticStudioImageExtensions,
  '.gif',
};

/// Validates a local Studio custom image or animated GIF path, rejecting UNC,
/// relative, bad-extension, missing, or oversized (`> 20 MiB`) paths.
String? validateCustomStudioMediaPath(
  String? rawPath, {
  bool allowGif = true,
}) {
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
  final allowed =
      allowGif ? _kAllowedStudioAvatarExtensions : _kAllowedStaticStudioImageExtensions;
  if (!allowed.any(lower.endsWith)) {
    return null;
  }

  final file = File(path);
  if (!file.existsSync()) {
    return null;
  }

  try {
    final len = file.lengthSync();
    if (len <= 0 || len > kMaxStudioMediaFileBytes) {
      return null;
    }
  } catch (_) {
    return null;
  }

  return path;
}

/// Builds a bounded 1400px [ImageProvider] for static avatars or a raw [FileImage]
/// for `.gif` so animated GIF frames remain intact.
ImageProvider<Object>? buildValidatedStudioAvatarProvider(String? rawPath) {
  final validated = validateCustomStudioMediaPath(rawPath, allowGif: true);
  if (validated == null) return null;
  final file = File(validated);
  if (validated.toLowerCase().endsWith('.gif')) {
    return FileImage(file);
  }
  return ResizeImage(FileImage(file), width: 1400);
}

/// Builds a bounded 1920px [ImageProvider] for custom Studio backdrop photos.
ImageProvider<Object>? buildValidatedStudioBackdropProvider(String? rawPath) {
  final validated = validateCustomStudioMediaPath(rawPath, allowGif: false);
  if (validated == null) return null;
  return ResizeImage(FileImage(File(validated)), width: 1920);
}

/// Studio backdrop source mode persisted independently of app wallpaper.
enum StudioBackdropMode {
  preset('Preset'),
  custom('Custom Photo'),
  matchApp('Match App');

  const StudioBackdropMode(this.label);

  final String label;

  static StudioBackdropMode fromString(String? value) {
    return StudioBackdropMode.values.firstWhere(
      (m) => m.name == value,
      orElse: () => StudioBackdropMode.preset,
    );
  }
}

/// Local Studio appearance overrides persisted inside `client_settings.json`
/// without altering backend schemas.
@immutable
class StudioMediaConfig {
  final StudioBackdropMode backdropMode;
  final String backdropPresetName;
  final String? customBackdropPath;
  final double backdropDim;
  final Map<String, String> characterAvatarOverrides;
  final Map<String, String> characterIconOverrides;

  const StudioMediaConfig({
    this.backdropMode = StudioBackdropMode.preset,
    this.backdropPresetName = 'cozyStudio',
    this.customBackdropPath,
    this.backdropDim = 0.30,
    this.characterAvatarOverrides = const <String, String>{},
    this.characterIconOverrides = const <String, String>{},
  });

  factory StudioMediaConfig.fromJson(Map<String, dynamic>? json) {
    if (json == null) return const StudioMediaConfig();
    final dimNum = json['backdropDim'];
    final parsedOverrides = _parseStringMap(json['characterAvatarOverrides']);
    final parsedIconOverrides =
        _parseStringMap(json['characterIconOverrides']);
    final rawCustomBackdrop = json['customBackdropPath'] as String?;
    return StudioMediaConfig(
      backdropMode:
          StudioBackdropMode.fromString(json['backdropMode'] as String?),
      backdropPresetName:
          (json['backdropPresetName'] as String?)?.trim().isNotEmpty == true
              ? (json['backdropPresetName'] as String).trim()
              : 'cozyStudio',
      customBackdropPath: rawCustomBackdrop?.trim().isNotEmpty == true
          ? rawCustomBackdrop!.trim()
          : null,
      backdropDim:
          dimNum is num ? dimNum.toDouble().clamp(0.0, 0.75) : 0.30,
      characterAvatarOverrides: Map<String, String>.unmodifiable(parsedOverrides),
      characterIconOverrides:
          Map<String, String>.unmodifiable(parsedIconOverrides),
    );
  }

  static Map<String, String> _parseStringMap(dynamic raw) {
    final out = <String, String>{};
    if (raw is Map) {
      raw.forEach((key, value) {
        if (key is String &&
            value is String &&
            key.trim().isNotEmpty &&
            value.trim().isNotEmpty) {
          out[key] = value.trim();
        }
      });
    }
    return out;
  }

  Map<String, dynamic> toJson() => {
        'backdropMode': backdropMode.name,
        'backdropPresetName': backdropPresetName,
        'customBackdropPath': customBackdropPath,
        'backdropDim': backdropDim.clamp(0.0, 0.75),
        'characterAvatarOverrides': characterAvatarOverrides,
        'characterIconOverrides': characterIconOverrides,
      };

  StudioMediaConfig copyWith({
    StudioBackdropMode? backdropMode,
    String? backdropPresetName,
    String? customBackdropPath,
    bool clearCustomBackdropPath = false,
    double? backdropDim,
    Map<String, String>? characterAvatarOverrides,
    Map<String, String>? characterIconOverrides,
  }) {
    return StudioMediaConfig(
      backdropMode: backdropMode ?? this.backdropMode,
      backdropPresetName: backdropPresetName ?? this.backdropPresetName,
      customBackdropPath: clearCustomBackdropPath
          ? null
          : (customBackdropPath ?? this.customBackdropPath),
      backdropDim: (backdropDim ?? this.backdropDim).clamp(0.0, 0.75),
      characterAvatarOverrides: Map<String, String>.unmodifiable(
        characterAvatarOverrides ?? this.characterAvatarOverrides,
      ),
      characterIconOverrides: Map<String, String>.unmodifiable(
        characterIconOverrides ?? this.characterIconOverrides,
      ),
    );
  }
}

/// Manages non-secret persistent desktop client settings on Windows.
///
/// Plaintext preferences (such as the runtime host URL) are persisted in
/// `%LOCALAPPDATA%\AI Companion\client_settings.json`.
/// Secret credentials (pairing tokens) are strictly stored separately in DPAPI.
class DesktopClientSettings {
  final String? customFilePath;

  DesktopClientSettings({this.customFilePath});

  String get _filePath {
    if (customFilePath != null) return customFilePath!;
    final envSettings = Platform.environment['COMPANION_CLIENT_SETTINGS_FILE'];
    if (envSettings != null && envSettings.trim().isNotEmpty) {
      return envSettings.trim();
    }
    final localAppData = Platform.environment['LOCALAPPDATA'];
    if (localAppData == null || localAppData.trim().isEmpty) {
      return 'client_settings.json';
    }
    return '$localAppData\\AI Companion\\client_settings.json';
  }

  /// Reads configured host URL from local client settings file, falling back to defaultValue.
  Future<String> readHostUrl({String defaultValue = 'http://127.0.0.1:8000'}) async {
    try {
      final file = File(_filePath);
      if (!await file.exists()) {
        return defaultValue;
      }
      final content = await file.readAsString();
      final dynamic decoded = jsonDecode(content);
      if (decoded is Map && decoded['hostUrl'] is String) {
        final url = (decoded['hostUrl'] as String).trim();
        return url.isNotEmpty ? url : defaultValue;
      }
      return defaultValue;
    } catch (_) {
      return defaultValue;
    }
  }

  /// Persists configured host URL into local client settings file.
  Future<void> writeHostUrl(String hostUrl) async {
    final file = File(_filePath);
    await file.parent.create(recursive: true);

    Map<String, dynamic> data = {};
    try {
      if (await file.exists()) {
        final content = await file.readAsString();
        final dynamic decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic>) {
          data = Map<String, dynamic>.from(decoded);
        }
      }
    } catch (_) {}

    data['hostUrl'] = hostUrl.trim();
    data['updatedAt'] = DateTime.now().toUtc().toIso8601String();

    await file.writeAsString(jsonEncode(data), flush: true);
  }

  /// Reads locally cached selected model identifier.
  Future<String?> readSelectedModel() async {
    try {
      final file = File(_filePath);
      if (!file.existsSync()) {
        return null;
      }
      final content = await file.readAsString();
      final dynamic decoded = jsonDecode(content);
      if (decoded is Map && decoded['selectedModel'] is String) {
        final m = (decoded['selectedModel'] as String).trim();
        return m.isNotEmpty ? m : null;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Caches selected model identifier into client settings file.
  Future<void> writeSelectedModel(String modelIdentifier) async {
    final file = File(_filePath);
    await file.parent.create(recursive: true);

    Map<String, dynamic> data = {};
    try {
      if (await file.exists()) {
        final content = await file.readAsString();
        final dynamic decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic>) {
          data = Map<String, dynamic>.from(decoded);
        }
      }
    } catch (_) {}

    data['selectedModel'] = modelIdentifier.trim();
    data['updatedAt'] = DateTime.now().toUtc().toIso8601String();

    await file.writeAsString(jsonEncode(data), flush: true);
  }

  /// Reads conversation text zoom level (clamped between 0.8 and 1.6), falling back to defaultValue.
  Future<double> readChatZoomLevel({double defaultValue = 1.0}) async {
    try {
      final file = File(_filePath);
      if (!await file.exists()) {
        return defaultValue;
      }
      final content = await file.readAsString();
      final dynamic decoded = jsonDecode(content);
      if (decoded is Map && decoded['chatZoomLevel'] is num) {
        final zoom = (decoded['chatZoomLevel'] as num).toDouble();
        return zoom.clamp(0.8, 1.6);
      }
      return defaultValue;
    } catch (_) {
      return defaultValue;
    }
  }

  /// Persists conversation text zoom level (clamped between 0.8 and 1.6).
  Future<void> writeChatZoomLevel(double zoomLevel) async {
    final file = File(_filePath);
    await file.parent.create(recursive: true);

    Map<String, dynamic> data = {};
    try {
      if (await file.exists()) {
        final content = await file.readAsString();
        final dynamic decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic>) {
          data = Map<String, dynamic>.from(decoded);
        }
      }
    } catch (_) {}

    data['chatZoomLevel'] = zoomLevel.clamp(0.8, 1.6);
    data['updatedAt'] = DateTime.now().toUtc().toIso8601String();

    await file.writeAsString(jsonEncode(data), flush: true);
  }

  /// Reads locally cached selected profile identifier.
  Future<String?> readSelectedProfileId() async {
    try {
      final file = File(_filePath);
      if (!await file.exists()) {
        return null;
      }
      final content = await file.readAsString();
      final dynamic decoded = jsonDecode(content);
      if (decoded is Map && decoded['selectedProfileId'] is String) {
        final id = (decoded['selectedProfileId'] as String).trim();
        return id.isNotEmpty ? id : null;
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Caches selected profile identifier into client settings file (null removes it).
  Future<void> writeSelectedProfileId(String? profileId) async {
    final file = File(_filePath);
    await file.parent.create(recursive: true);

    Map<String, dynamic> data = {};
    try {
      if (await file.exists()) {
        final content = await file.readAsString();
        final dynamic decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic>) {
          data = Map<String, dynamic>.from(decoded);
        }
      }
    } catch (_) {}

    final trimmed = profileId?.trim();
    if (trimmed == null || trimmed.isEmpty) {
      data.remove('selectedProfileId');
    } else {
      data['selectedProfileId'] = trimmed;
    }
    data['updatedAt'] = DateTime.now().toUtc().toIso8601String();

    await file.writeAsString(jsonEncode(data), flush: true);
  }

  /// Reads locally cached selected profile session expiry.
  Future<DateTime?> readSelectedProfileSessionExpiry() async {
    try {
      final file = File(_filePath);
      if (!await file.exists()) {
        return null;
      }
      final content = await file.readAsString();
      final dynamic decoded = jsonDecode(content);
      if (decoded is Map && decoded['selectedProfileSessionExpiry'] is String) {
        final raw = (decoded['selectedProfileSessionExpiry'] as String).trim();
        if (raw.isNotEmpty) {
          final parsed = DateTime.tryParse(raw);
          return parsed?.isUtc == true ? parsed : parsed?.toUtc();
        }
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  /// Caches selected profile session expiry into client settings file (null removes it).
  Future<void> writeSelectedProfileSessionExpiry(DateTime? expiresAt) async {
    final file = File(_filePath);
    await file.parent.create(recursive: true);

    Map<String, dynamic> data = {};
    try {
      if (await file.exists()) {
        final content = await file.readAsString();
        final dynamic decoded = jsonDecode(content);
        if (decoded is Map<String, dynamic>) {
          data = Map<String, dynamic>.from(decoded);
        }
      }
    } catch (_) {}

    if (expiresAt == null) {
      data.remove('selectedProfileSessionExpiry');
    } else {
      data['selectedProfileSessionExpiry'] = expiresAt.toUtc().toIso8601String();
    }
    data['updatedAt'] = DateTime.now().toUtc().toIso8601String();

    await file.writeAsString(jsonEncode(data), flush: true);
  }

  /// Reads whether the user explicitly signed out / locked profile access.
  Future<bool> readProfileExplicitlyLocked() async {
    try {
      final file = File(_filePath);
      if (!await file.exists()) {
        return false;
      }
      final content = await file.readAsString();
      final dynamic decoded = jsonDecode(content);
      if (decoded is Map && decoded['profileExplicitlyLocked'] is bool) {
        return decoded['profileExplicitlyLocked'] as bool;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Persists whether the user explicitly signed out / locked profile access.
  Future<void> writeProfileExplicitlyLocked(bool locked) async {
    await _updateJson((data) {
      data['profileExplicitlyLocked'] = locked;
    });
  }

  /// Reads device-local Windows audio device IDs and mute preference.
  Future<VoiceHardwarePrefs> readVoiceHardwarePrefs() async {
    final data = await _readJsonMap();
    final raw = data['voiceHardwarePrefs'];
    if (raw is Map<String, dynamic>) {
      return VoiceHardwarePrefs.fromJson(raw);
    }
    if (raw is Map) {
      return VoiceHardwarePrefs.fromJson(Map<String, dynamic>.from(raw));
    }
    return const VoiceHardwarePrefs();
  }

  /// Persists device-local Windows audio device IDs and mute preference.
  Future<void> writeVoiceHardwarePrefs(VoiceHardwarePrefs prefs) async {
    await _updateJson((data) {
      data['voiceHardwarePrefs'] = prefs.toJson();
    });
  }

  /// Reads customizable Desktop voice keyboard shortcuts.
  Future<VoiceShortcutConfig> readVoiceShortcuts() async {
    final data = await _readJsonMap();
    final raw = data['voiceShortcuts'];
    if (raw is Map<String, dynamic>) {
      return VoiceShortcutConfig.fromJson(raw);
    }
    if (raw is Map) {
      return VoiceShortcutConfig.fromJson(Map<String, dynamic>.from(raw));
    }
    return VoiceShortcutConfig.defaults();
  }

  /// Persists customizable Desktop voice keyboard shortcuts.
  Future<void> writeVoiceShortcuts(VoiceShortcutConfig shortcuts) async {
    await _updateJson((data) {
      data['voiceShortcuts'] = shortcuts.toJson();
    });
  }

  /// Reads persistent Web-parity visual appearance configuration.
  Future<AppearanceConfig> readAppearanceConfig() async {
    final data = await _readJsonMap();
    final raw = data['appearance'];
    if (raw is Map<String, dynamic>) {
      return AppearanceConfig.fromJson(raw);
    }
    if (raw is Map) {
      return AppearanceConfig.fromJson(Map<String, dynamic>.from(raw));
    }
    return const AppearanceConfig();
  }

  /// Persists Web-parity visual appearance configuration alongside existing keys.
  Future<void> writeAppearanceConfig(AppearanceConfig config) async {
    await _updateJson((data) {
      data['appearance'] = config.toJson();
    });
  }

  /// Reads independent Character Studio media & backdrop configuration.
  Future<StudioMediaConfig> readStudioMediaConfig() async {
    final data = await _readJsonMap();
    final raw = data['studioMedia'];
    if (raw is Map<String, dynamic>) {
      return StudioMediaConfig.fromJson(raw);
    }
    if (raw is Map) {
      return StudioMediaConfig.fromJson(Map<String, dynamic>.from(raw));
    }
    return const StudioMediaConfig();
  }

  /// Persists independent Character Studio media & backdrop configuration.
  Future<void> writeStudioMediaConfig(StudioMediaConfig config) async {
    await _updateJson((data) {
      data['studioMedia'] = config.toJson();
    });
  }

  Future<Map<String, dynamic>> _readJsonMap() async {
    try {
      final file = File(_filePath);
      if (!await file.exists()) {
        return <String, dynamic>{};
      }
      final content = await file.readAsString();
      final dynamic decoded = jsonDecode(content);
      if (decoded is Map<String, dynamic>) {
        return Map<String, dynamic>.from(decoded);
      }
      if (decoded is Map) {
        return Map<String, dynamic>.from(decoded);
      }
    } catch (_) {}
    return <String, dynamic>{};
  }

  Future<void> _updateJson(void Function(Map<String, dynamic>) mutate) async {
    final file = File(_filePath);
    await file.parent.create(recursive: true);
    final data = await _readJsonMap();
    mutate(data);
    data['updatedAt'] = DateTime.now().toUtc().toIso8601String();
    await file.writeAsString(jsonEncode(data), flush: true);
  }

  /// Deletes client settings file.
  Future<void> deleteSettings() async {
    try {
      final file = File(_filePath);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {}
  }
}
