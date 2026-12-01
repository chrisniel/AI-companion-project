import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

import '../../tools/desktop_tool_policy_controller.dart';
import '../widgets/settings_sub_tab_bar.dart';

enum _ToolsSubTab { permissions, web, activity }

/// Settings -> Tools & Safety: D9 policy tiers, Kill Switch, Web provider config, and redacted audit ledger.
class SettingsToolsSection extends StatefulWidget {
  const SettingsToolsSection({
    super.key,
    this.toolPolicyController,
  });

  final DesktopToolPolicyController? toolPolicyController;

  @override
  State<SettingsToolsSection> createState() => _SettingsToolsSectionState();
}

class _SettingsToolsSectionState extends State<SettingsToolsSection> {
  _ToolsSubTab _activeTab = _ToolsSubTab.permissions;
  final TextEditingController _searxngUrlController = TextEditingController();
  final TextEditingController _apiKeyController = TextEditingController();
  String? _draftWeatherProvider;
  String? _draftWebSearchProvider;
  String? _syncedUpdatedAt;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      widget.toolPolicyController?.refreshAll();
    });
  }

  @override
  void dispose() {
    _searxngUrlController.dispose();
    _apiKeyController.dispose();
    super.dispose();
  }

  void _syncDrafts(ToolPolicyOut? policy) {
    if (policy == null) return;
    final stamp = '${policy.profileId}:${policy.updatedAt}:${policy.webSearchProvider}:${policy.weatherProvider}';
    if (_syncedUpdatedAt == stamp) return;
    _syncedUpdatedAt = stamp;
    _draftWeatherProvider = policy.weatherProvider;
    _draftWebSearchProvider = policy.webSearchProvider;
    _searxngUrlController.text = policy.searxngBaseUrl ?? '';
  }

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final ctrl = widget.toolPolicyController;

    if (ctrl == null) {
      return SoftGlassPanel(
        padding: const EdgeInsets.all(CompanionSpacing.lg),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Tools & Safety Controls',
              style: CompanionTypography.titleMedium.copyWith(color: ext?.textPrimary),
            ),
            const SizedBox(height: CompanionSpacing.sm),
            Text(
              'Connect to the local AI engine to manage tool permissions, web search providers, and the emergency kill switch.',
              style: CompanionTypography.bodySmall.copyWith(color: ext?.textSecondary),
            ),
          ],
        ),
      );
    }

    return ListenableBuilder(
      listenable: ctrl,
      builder: (context, _) {
        final policy = ctrl.policy;
        _syncDrafts(policy);
        final killed = ctrl.globalKillSwitch;
        final searchProvider = _draftWebSearchProvider ?? policy?.webSearchProvider ?? 'public_search';
        final weatherProvider = _draftWeatherProvider ?? policy?.weatherProvider ?? 'open_meteo';

        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (ctrl.error != null) ...[
              Container(
                padding: const EdgeInsets.all(CompanionSpacing.md),
                decoration: BoxDecoration(
                  color: (ext?.danger ?? CompanionColors.danger).withValues(alpha: 0.12),
                  borderRadius: CompanionRadius.borderSm,
                  border: Border.all(
                    color: (ext?.danger ?? CompanionColors.danger).withValues(alpha: 0.35),
                  ),
                ),
                child: Text(
                  ctrl.error!,
                  style: CompanionTypography.bodySmall.copyWith(
                    color: ext?.danger ?? CompanionColors.danger,
                  ),
                ),
              ),
              const SizedBox(height: CompanionSpacing.md),
            ],
            if (ctrl.statusMessage != null) ...[
              Container(
                padding: const EdgeInsets.all(CompanionSpacing.md),
                decoration: BoxDecoration(
                  color: (ext?.accent ?? CompanionColors.lightAccent).withValues(alpha: 0.12),
                  borderRadius: CompanionRadius.borderSm,
                ),
                child: Text(
                  ctrl.statusMessage!,
                  style: CompanionTypography.bodySmall.copyWith(color: ext?.accent),
                ),
              ),
              const SizedBox(height: CompanionSpacing.md),
            ],

            SettingsSubTabBar<_ToolsSubTab>(
              selected: _activeTab,
              onChanged: (tab) => setState(() => _activeTab = tab),
              items: const [
                SettingsSubTabItem(
                  value: _ToolsSubTab.permissions,
                  label: 'Permissions',
                  icon: LucideIcons.shieldCheck,
                  buttonKey: Key('tools_tab_permissions'),
                ),
                SettingsSubTabItem(
                  value: _ToolsSubTab.web,
                  label: 'Web & Search',
                  icon: LucideIcons.globe,
                  buttonKey: Key('tools_tab_web'),
                ),
                SettingsSubTabItem(
                  value: _ToolsSubTab.activity,
                  label: 'Activity Log',
                  icon: LucideIcons.history,
                  buttonKey: Key('tools_tab_activity'),
                ),
              ],
            ),
            const SizedBox(height: CompanionSpacing.lg),

            IndexedStack(
              index: _activeTab.index,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // 1. Emergency Global Tool Kill Switch
                    SoftGlassPanel(
                      padding: const EdgeInsets.all(CompanionSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Icon(
                                killed ? LucideIcons.shieldAlert : LucideIcons.shieldCheck,
                                color: killed
                                    ? (ext?.danger ?? CompanionColors.danger)
                                    : (ext?.accent ?? CompanionColors.lightAccent),
                              ),
                              const SizedBox(width: CompanionSpacing.sm),
                              Expanded(
                                child: Text(
                                  'Emergency Global Tool Kill Switch',
                                  style: CompanionTypography.titleMedium.copyWith(color: ext?.textPrimary),
                                ),
                              ),
                              FilledButton.tonal(
                                key: const Key('tools_kill_switch_toggle_button'),
                                style: FilledButton.styleFrom(
                                  backgroundColor: killed
                                      ? (ext?.accent ?? CompanionColors.lightAccent).withValues(alpha: 0.15)
                                      : (ext?.danger ?? CompanionColors.danger).withValues(alpha: 0.15),
                                  foregroundColor: killed
                                      ? (ext?.accent ?? CompanionColors.lightAccent)
                                      : (ext?.danger ?? CompanionColors.danger),
                                ),
                                onPressed: ctrl.isSaving
                                    ? null
                                    : () async {
                                        if (killed) {
                                          await ctrl.toggleKillSwitch(
                                            enabled: false,
                                            reason: 'host_admin_reset',
                                          );
                                        } else {
                                          await ctrl.toggleKillSwitch(
                                            enabled: true,
                                            reason: 'user_settings_emergency_stop',
                                          );
                                        }
                                      },
                                child: Text(killed ? 'Disengage (Host Admin)' : 'Engage Kill Switch'),
                              ),
                            ],
                          ),
                          const SizedBox(height: CompanionSpacing.xs),
                          Text(
                            killed
                                ? 'ACTIVE: All tool actions and pending confirmations are currently paused.'
                                : 'Ready: Approved tools run according to your permissions below. Turning this on stops all tool actions immediately.',
                            style: CompanionTypography.bodySmall.copyWith(color: ext?.textSecondary),
                          ),
                          if (killed && !ctrl.hasHostAdmin) ...[
                            const SizedBox(height: CompanionSpacing.xs),
                            Text(
                              'Host Admin permission is required to turn the kill switch off.',
                              style: CompanionTypography.caption.copyWith(
                                color: ext?.warning ?? CompanionColors.warning,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: CompanionSpacing.lg),

                    // 2. Action Permissions
                    SoftGlassPanel(
                      padding: const EdgeInsets.all(CompanionSpacing.lg),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              Text(
                                'Action Permissions',
                                style: CompanionTypography.titleMedium.copyWith(color: ext?.textPrimary),
                              ),
                              IconButton(
                                key: const Key('tools_refresh_button'),
                                tooltip: 'Refresh permissions and activity log',
                                onPressed: ctrl.isLoading ? null : () => ctrl.refreshAll(),
                                icon: const Icon(LucideIcons.refreshCw, size: 18),
                              ),
                            ],
                          ),
                          const SizedBox(height: CompanionSpacing.xs),
                          Text(
                            'Control when your companion can check information or make changes for you. Deletions always ask before running.',
                            style: CompanionTypography.bodySmall.copyWith(color: ext?.textSecondary),
                          ),
                          const SizedBox(height: CompanionSpacing.md),
                          if (policy == null)
                            Text(
                              ctrl.isLoading
                                  ? 'Loading profile permissions...'
                                  : 'Sign in to an active profile to customize tool permissions.',
                              style: CompanionTypography.bodySmall.copyWith(color: ext?.textMuted),
                            )
                          else ...[
                            _PolicyDropdownRow(
                              rowKey: const Key('policy_risk0_dropdown'),
                              title: 'Read-Only & Web Lookups',
                              subtitle: 'Viewing tasks, reminders, weather, and web search results',
                              value: policy.risk0Policy,
                              options: const ['allow', 'confirm', 'deny'],
                              labelBuilder: _policyLabel,
                              enabled: !ctrl.isSaving,
                              onChanged: (v) => ctrl.updatePolicy(ToolPolicyUpdate(risk0Policy: v)),
                            ),
                            const Divider(height: CompanionSpacing.lg),
                            _PolicyDropdownRow(
                              rowKey: const Key('policy_risk1_explicit_dropdown'),
                              title: 'Changes You Ask For',
                              subtitle: 'Creating or updating tasks and reminders when you ask',
                              value: policy.risk1ExplicitPolicy,
                              options: const ['allow', 'confirm', 'deny'],
                              labelBuilder: _policyLabel,
                              enabled: !ctrl.isSaving,
                              onChanged: (v) => ctrl.updatePolicy(ToolPolicyUpdate(risk1ExplicitPolicy: v)),
                            ),
                            const Divider(height: CompanionSpacing.lg),
                            _PolicyDropdownRow(
                              rowKey: const Key('policy_risk1_suggested_dropdown'),
                              title: 'Companion Suggestions',
                              subtitle: 'Proactive actions suggested by your companion',
                              value: policy.risk1SuggestedPolicy,
                              options: const ['confirm', 'deny'],
                              labelBuilder: _policyLabel,
                              enabled: !ctrl.isSaving,
                              onChanged: (v) => ctrl.updatePolicy(ToolPolicyUpdate(risk1SuggestedPolicy: v)),
                            ),
                            const Divider(height: CompanionSpacing.lg),
                            _PolicyDropdownRow(
                              rowKey: const Key('policy_risk2_dropdown'),
                              title: 'Deletions & Removals',
                              subtitle: 'Deleting tasks, reminders, or alarms (never runs automatically)',
                              value: policy.risk2Policy,
                              options: const ['confirm', 'deny'],
                              labelBuilder: _policyLabel,
                              enabled: !ctrl.isSaving,
                              onChanged: (v) => ctrl.updatePolicy(ToolPolicyUpdate(risk2Policy: v)),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),

                // Tab 2: Web & Search Providers
                SoftGlassPanel(
                  padding: const EdgeInsets.all(CompanionSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Web & Weather Lookup',
                        style: CompanionTypography.titleMedium.copyWith(color: ext?.textPrimary),
                      ),
                      const SizedBox(height: CompanionSpacing.xs),
                      Text(
                        'Choose how your companion checks live weather and web search results (requires Host Admin permission to save).',
                        style: CompanionTypography.bodySmall.copyWith(color: ext?.textSecondary),
                      ),
                      const SizedBox(height: CompanionSpacing.md),
                      _PolicyDropdownRow(
                        rowKey: const Key('web_weather_provider_dropdown'),
                        title: 'Weather Provider',
                        subtitle: 'Open-Meteo works out of the box with no API key',
                        value: weatherProvider,
                        options: const ['open_meteo', 'disabled'],
                        labelBuilder: _providerLabel,
                        enabled: ctrl.hasHostAdmin && !ctrl.isSaving,
                        onChanged: (v) => setState(() => _draftWeatherProvider = v),
                      ),
                      const SizedBox(height: CompanionSpacing.md),
                      _PolicyDropdownRow(
                        rowKey: const Key('web_search_provider_dropdown'),
                        title: 'Web Search Provider',
                        subtitle: 'Free public search, your own SearXNG instance, or an optional API key',
                        value: searchProvider,
                        options: const ['public_search', 'searxng', 'tavily', 'brave', 'disabled'],
                        labelBuilder: _providerLabel,
                        enabled: ctrl.hasHostAdmin && !ctrl.isSaving,
                        onChanged: (v) => setState(() => _draftWebSearchProvider = v),
                      ),
                      if (searchProvider == 'searxng') ...[
                        const SizedBox(height: CompanionSpacing.md),
                        TextField(
                          key: const Key('web_searxng_url_input'),
                          controller: _searxngUrlController,
                          enabled: ctrl.hasHostAdmin && !ctrl.isSaving,
                          decoration: const InputDecoration(
                            labelText: 'SearXNG Base URL',
                            hintText: 'http://127.0.0.1:8888',
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                      if (searchProvider == 'tavily' || searchProvider == 'brave') ...[
                        const SizedBox(height: CompanionSpacing.md),
                        TextField(
                          key: const Key('web_search_api_key_input'),
                          controller: _apiKeyController,
                          obscureText: true,
                          enabled: ctrl.hasHostAdmin && !ctrl.isSaving,
                          decoration: InputDecoration(
                            labelText: '${_providerLabel(searchProvider)} API Key',
                            hintText: (policy?.searchApiKeyConfigured ?? false)
                                ? '•••••••• (saved securely on this PC)'
                                : 'Enter optional search API key',
                            border: const OutlineInputBorder(),
                          ),
                        ),
                        if (policy?.searchApiKeyConfigured ?? false) ...[
                          const SizedBox(height: CompanionSpacing.sm),
                          TextButton.icon(
                            key: const Key('web_clear_api_key_button'),
                            onPressed: ctrl.hasHostAdmin && !ctrl.isSaving
                                ? () => ctrl.clearWebApiKey()
                                : null,
                            icon: const Icon(LucideIcons.trash2, size: 16),
                            label: const Text('Clear Stored API Key'),
                          ),
                        ],
                      ],
                      const SizedBox(height: CompanionSpacing.md),
                      Row(
                        children: [
                          FilledButton(
                            key: const Key('web_save_config_button'),
                            onPressed: ctrl.hasHostAdmin && !ctrl.isSaving
                                ? () async {
                                    final keyText = _apiKeyController.text.trim();
                                    final ok = await ctrl.updateWebConfig(
                                      WebConfigUpdateRequest(
                                        weatherProvider: weatherProvider,
                                        webSearchProvider: searchProvider,
                                        searxngBaseUrl: searchProvider == 'searxng'
                                            ? _searxngUrlController.text.trim()
                                            : null,
                                        searchApiKey: keyText.isNotEmpty ? keyText : null,
                                      ),
                                    );
                                    if (ok && mounted) {
                                      _apiKeyController.clear();
                                    }
                                  }
                                : null,
                            child: const Text('Save Web Settings'),
                          ),
                          if (!ctrl.hasHostAdmin) ...[
                            const SizedBox(width: CompanionSpacing.md),
                            Expanded(
                              child: Text(
                                'Read-only: Host Admin permission unavailable.',
                                style: CompanionTypography.caption.copyWith(color: ext?.textMuted),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),

                // Tab 3: Activity Log
                SoftGlassPanel(
                  padding: const EdgeInsets.all(CompanionSpacing.lg),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Recent Activity Log',
                        style: CompanionTypography.titleMedium.copyWith(color: ext?.textPrimary),
                      ),
                      const SizedBox(height: CompanionSpacing.xs),
                      Text(
                        'System shell commands and arbitrary file writes are always blocked for your safety.',
                        style: CompanionTypography.caption.copyWith(color: ext?.textMuted),
                      ),
                      const SizedBox(height: CompanionSpacing.md),
                      if (ctrl.auditLogs.isEmpty)
                        Text(
                          'No tool actions logged for this profile yet.',
                          style: CompanionTypography.bodySmall.copyWith(color: ext?.textSecondary),
                        )
                      else
                        Column(
                          children: ctrl.auditLogs.take(15).map((entry) {
                            return Padding(
                              padding: const EdgeInsets.only(bottom: CompanionSpacing.sm),
                              child: Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                    decoration: BoxDecoration(
                                      color: (entry.outcomeStatus == 'killed' || entry.decision == 'DENY'
                                              ? (ext?.danger ?? CompanionColors.danger)
                                              : (ext?.accent ?? CompanionColors.lightAccent))
                                          .withValues(alpha: 0.14),
                                      borderRadius: CompanionRadius.borderFull,
                                    ),
                                    child: Text(
                                      entry.outcomeStatus,
                                      style: CompanionTypography.caption.copyWith(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: CompanionSpacing.sm),
                                  Expanded(
                                    child: Text(
                                      '${entry.toolName}'
                                      '${entry.sourceDomains.isNotEmpty ? ' · ${entry.sourceDomains.join(', ')}' : ''}',
                                      style: CompanionTypography.bodySmall.copyWith(color: ext?.textPrimary),
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }).toList(),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }

  static String _policyLabel(String value) {
    return switch (value) {
      'allow' => 'Allow',
      'confirm' => 'Ask First',
      'deny' => 'Block',
      _ => value,
    };
  }

  static String _providerLabel(String value) {
    return switch (value) {
      'open_meteo' => 'Open-Meteo',
      'public_search' => 'Public Search',
      'searxng' => 'SearXNG',
      'tavily' => 'Tavily',
      'brave' => 'Brave',
      'disabled' => 'Off',
      _ => value,
    };
  }
}

class _PolicyDropdownRow extends StatelessWidget {
  const _PolicyDropdownRow({
    required this.rowKey,
    required this.title,
    required this.subtitle,
    required this.value,
    required this.options,
    required this.enabled,
    required this.onChanged,
    this.labelBuilder,
  });

  final Key rowKey;
  final String title;
  final String subtitle;
  final String value;
  final List<String> options;
  final bool enabled;
  final ValueChanged<String> onChanged;
  final String Function(String)? labelBuilder;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final effectiveValue = options.contains(value) ? value : options.first;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: CompanionTypography.bodyMedium.copyWith(color: ext?.textPrimary)),
              const SizedBox(height: 2),
              Text(subtitle, style: CompanionTypography.caption.copyWith(color: ext?.textMuted)),
            ],
          ),
        ),
        const SizedBox(width: CompanionSpacing.md),
        DropdownButton<String>(
          key: rowKey,
          value: effectiveValue,
          onChanged: enabled
              ? (next) {
                  if (next != null) onChanged(next);
                }
              : null,
          items: options
              .map(
                (opt) => DropdownMenuItem<String>(
                  value: opt,
                  child: Text(labelBuilder?.call(opt) ?? opt),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}
