import 'dart:io';

import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

import '../../../lifecycle/desktop_lifecycle_coordinator.dart';
import '../../../platform/companion_error_formatter.dart';
import '../../../platform/desktop_client_settings.dart';
import '../../../platform/host_admin_secret_store.dart';
import '../../../platform/windows_dpapi_credential_store.dart';

/// General window bounds, system tray status, and standard-user startup lifecycle section.
class SettingsGeneralSection extends StatefulWidget {
  const SettingsGeneralSection({
    super.key,
    this.coordinator,
    this.client,
    this.clientSettings,
    this.credentialStore,
  });

  final DesktopLifecycleCoordinator? coordinator;
  final CompanionClient? client;
  final DesktopClientSettings? clientSettings;
  final CredentialStore? credentialStore;

  @override
  State<SettingsGeneralSection> createState() => _SettingsGeneralSectionState();
}

class _SettingsGeneralSectionState extends State<SettingsGeneralSection> {
  AutostartStatusOut? _autostartStatus;
  bool _isLoadingAutostart = false;
  bool _isUpdatingAutostart = false;
  bool _technicalDetailsExpanded = false;
  String? _autostartMessage;

  @override
  void initState() {
    super.initState();
    if (widget.client != null ||
        !Platform.environment.containsKey('FLUTTER_TEST')) {
      _loadAutostartStatus();
    }
  }

  @override
  void didUpdateWidget(covariant SettingsGeneralSection oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.client != oldWidget.client && widget.client != null) {
      _loadAutostartStatus();
    }
  }

  Future<CompanionClient> _resolveClient() async {
    if (widget.client != null) return widget.client!;
    final settings = widget.clientSettings ?? DesktopClientSettings();
    final url = await settings.readHostUrl();
    return CompanionClient(
      baseUrl: url.isNotEmpty ? url : 'http://127.0.0.1:8000',
      credentialStore: widget.credentialStore ?? WindowsDpapiCredentialStore(),
      hostAdminStore: HostAdminSecretStore(),
    );
  }

  String _formatError(Object e) => formatCompanionError(e);

  Future<void> _loadAutostartStatus() async {
    if (_isLoadingAutostart) return;
    setState(() {
      _isLoadingAutostart = true;
    });
    CompanionClient? client;
    try {
      client = await _resolveClient();
      final status = await client.getAutostartStatus();
      if (!mounted) return;
      setState(() {
        _autostartStatus = status;
        _isLoadingAutostart = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoadingAutostart = false;
        _autostartMessage = 'Unable to check Windows startup status: ${_formatError(e)}';
      });
    } finally {
      if (widget.client == null) {
        client?.close();
      }
    }
  }

  Future<void> _updateAutostart({
    required bool enabled,
    required bool minimizedToTray,
  }) async {
    if (_isUpdatingAutostart) return;
    setState(() {
      _isUpdatingAutostart = true;
      _autostartMessage = 'Updating Windows startup setting...';
    });
    CompanionClient? client;
    try {
      client = await _resolveClient();
      final updated = await client.updateAutostart(
        AutostartUpdateRequest(
          enabled: enabled,
          minimizedToTray: minimizedToTray,
        ),
      );
      if (!mounted) return;
      setState(() {
        _autostartStatus = updated;
        _isUpdatingAutostart = false;
        _autostartMessage = updated.enabled
            ? 'AI Companion will start automatically when you sign in to Windows.'
            : 'Windows login startup disabled.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isUpdatingAutostart = false;
        _autostartMessage = 'Failed to update startup setting: ${_formatError(e)}';
      });
    } finally {
      if (widget.client == null) {
        client?.close();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isTrayAvailable = widget.coordinator?.isTrayAvailable ?? false;
    final autostart = _autostartStatus;
    final supported = autostart?.supported ?? Platform.isWindows;
    final enabled = autostart?.enabled ?? false;
    final minimized = autostart?.minimizedToTray ?? true;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SoftGlassPanel(
          padding: const EdgeInsets.all(CompanionSpacing.xl),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.monitor, size: 20, color: ext?.accent),
                  const SizedBox(width: CompanionSpacing.sm),
                  Expanded(
                    child: Text(
                      'Window & Tray Lifecycle',
                      style: CompanionTypography.titleMedium
                          .copyWith(color: ext?.textPrimary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: CompanionSpacing.md),
              Text(
                'Default window size: 1280×800 (minimum 1024×640)',
                style: CompanionTypography.bodySmall
                    .copyWith(color: ext?.textSecondary),
              ),
              const SizedBox(height: CompanionSpacing.xs),
              Text(
                isTrayAvailable
                    ? 'System Tray: Active (closing the window minimizes to tray)'
                    : 'System Tray: Unavailable (closing the window exits the app)',
                style: CompanionTypography.bodySmall.copyWith(
                  color: isTrayAvailable
                      ? (ext?.success ?? CompanionColors.success)
                      : ext?.textSecondary,
                ),
              ),
              const SizedBox(height: CompanionSpacing.lg),
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.recessed,
                borderRadius: CompanionRadius.borderMd,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      LucideIcons.power,
                      size: 18,
                      color: ext?.accent,
                    ),
                    const SizedBox(width: CompanionSpacing.sm),
                    Expanded(
                      child: Text(
                        'Quick Tray & Exit Actions: Use the power button in the bottom-left navigation rail or the Windows System Tray menu to minimize to tray or shut down AI Companion from any screen.',
                        style: CompanionTypography.caption.copyWith(
                          color: ext?.textSecondary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: CompanionSpacing.lg),
        SoftGlassPanel(
          padding: const EdgeInsets.all(CompanionSpacing.lg),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.rocket, size: 18, color: ext?.accent),
                  const SizedBox(width: CompanionSpacing.sm),
                  Expanded(
                    child: Text(
                      'Windows Startup & Autostart',
                      style: CompanionTypography.bodyMedium.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: (enabled
                              ? (ext?.success ?? CompanionColors.success)
                              : ext?.accent ?? Colors.blue)
                          .withValues(alpha: 0.14),
                      borderRadius: CompanionRadius.borderSm,
                    ),
                    child: Text(
                      enabled ? 'ACTIVE' : 'OFF',
                      style: CompanionTypography.caption.copyWith(
                        color: enabled
                            ? (ext?.success ?? CompanionColors.success)
                            : ext?.accent,
                        fontSize: 10,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: CompanionSpacing.xs),
              Text(
                'Automatically start AI Companion when you sign in to Windows (no admin prompt). Exiting the app keeps it stopped.',
                style: CompanionTypography.caption.copyWith(
                  color: ext?.textSecondary,
                ),
              ),
              const SizedBox(height: CompanionSpacing.md),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Launch AI Companion at Windows Login',
                      style: CompanionTypography.bodySmall.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                  CompanionToggle(
                    key: const Key('autostart_enabled_switch'),
                    value: enabled,
                    disabled: !supported || _isUpdatingAutostart,
                    onChanged: (v) => _updateAutostart(
                      enabled: v,
                      minimizedToTray: minimized,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: CompanionSpacing.xs),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Start hidden in the system tray',
                      style: CompanionTypography.bodySmall.copyWith(
                        color: ext?.textSecondary,
                      ),
                    ),
                  ),
                  CompanionToggle(
                    key: const Key('autostart_minimized_switch'),
                    value: minimized,
                    disabled: !supported || _isUpdatingAutostart || !enabled,
                    onChanged: (v) => _updateAutostart(
                      enabled: enabled,
                      minimizedToTray: v,
                    ),
                  ),
                ],
              ),
              if (autostart?.command != null) ...[
                const SizedBox(height: CompanionSpacing.xs),
                InkWell(
                  borderRadius: BorderRadius.circular(CompanionRadius.sm),
                  onTap: () => setState(
                    () => _technicalDetailsExpanded = !_technicalDetailsExpanded,
                  ),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Text(
                          'Technical Details',
                          style: CompanionTypography.caption.copyWith(
                            color: ext?.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const Spacer(),
                        Icon(
                          _technicalDetailsExpanded
                              ? LucideIcons.chevronUp
                              : LucideIcons.chevronDown,
                          size: 15,
                          color: ext?.textMuted,
                        ),
                      ],
                    ),
                  ),
                ),
                if (_technicalDetailsExpanded) ...[
                  const SizedBox(height: 4),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: SelectableText(
                      'Startup command: ${autostart!.command}',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textMuted,
                        fontFamily: 'monospace',
                      ),
                    ),
                  ),
                ],
              ],
              if (_autostartMessage != null) ...[
                const SizedBox(height: CompanionSpacing.xs),
                Text(
                  _autostartMessage!,
                  style: CompanionTypography.caption
                      .copyWith(color: ext?.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
