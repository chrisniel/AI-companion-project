import 'dart:convert';
import 'dart:io';

import 'package:companion_design/companion_design.dart';

import 'desktop_audio_adapter.dart';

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
