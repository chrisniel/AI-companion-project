import 'dart:async';
import 'dart:ui' show lerpDouble;

import 'package:companion_api/companion_api.dart';
import 'package:companion_core/companion_core.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/desktop_settings_controller.dart';
import '../features/chat/desktop_chat_controller.dart';
import '../features/profiles/desktop_profile_controller.dart';
import '../features/profiles/profile_dialogs.dart';
import '../features/schedule/desktop_schedule_controller.dart';
import '../features/settings/settings_section.dart';
import '../features/tools/desktop_tool_policy_controller.dart';
import '../features/voice/desktop_voice_controller.dart';

/// Unified `56px` glass Top Header Bar aligned with `frontend/web/src/components/layout/Header.tsx`.
///
/// Preserves all existing Desktop shell safety controls (`shell_top_utility_strip`,
/// `shell_kill_switch_button`, `shell_mic_privacy_indicator`, `shell_mic_muted_indicator`,
/// `shell_notification_bell_button`, and `'Collapse Navigation'`/`'Expand Navigation'` tooltips).
class DesktopTopHeader extends StatelessWidget {
  const DesktopTopHeader({
    super.key,
    required this.controller,
    this.chatController,
    this.profileController,
    this.scheduleController,
    this.toolPolicyController,
    this.voiceController,
    this.resourcePolicy,
    this.onResourceModeSelected,
    this.onToggleNotificationDrawer,
    this.activeProfileName,
  });

  final DesktopSettingsController controller;
  final DesktopChatController? chatController;
  final DesktopProfileController? profileController;
  final DesktopScheduleController? scheduleController;
  final DesktopToolPolicyController? toolPolicyController;
  final DesktopVoiceController? voiceController;
  final ResourcePolicyStatusOut? resourcePolicy;
  final Future<void> Function(String mode)? onResourceModeSelected;
  final VoidCallback? onToggleNotificationDrawer;
  final String? activeProfileName;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final lowImpactYield = controller.lowImpactVisualYield;
    final railAnimDuration = lowImpactYield
        ? Duration.zero
        : CompanionMotion.resolve(
            CompanionMotion.normal,
            preference: controller.animationPreference,
            disableAnimations: disableAnimations,
          );
    final isCollapsed = controller.isRailCollapsed;
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final borderColor = ext?.surfaceGlassBorder ??
        (isDark
            ? CompanionColors.darkSurfaceGlassBorder
            : CompanionColors.lightSurfaceGlassBorder);

    return SoftGlassPanel(
      key: const Key('shell_top_utility_strip'),
      height: 56,
      borderRadius: BorderRadius.zero,
      borderWidth: 0,
      lowImpactYield: lowImpactYield,
      padding: EdgeInsets.zero,
      child: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            bottom: BorderSide(color: borderColor, width: 1.0),
          ),
        ),
        child: MediaQuery.withClampedTextScaling(
          maxScaleFactor: 1.15,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final totalWidth = constraints.maxWidth;
              final showBrandSubtitle = totalWidth >= 900;

            return Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. Left: Brand + Synced 240 <-> 72 Rail Collapse Trigger
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: isCollapsed ? 0.0 : 1.0),
                  duration: railAnimDuration,
                  curve: CompanionMotion.easeOut,
                  builder: (context, expandProgress, _) {
                    final leftWidth = lerpDouble(72.0, 240.0, expandProgress)!;
                    final outerPadX = lerpDouble(
                      6.0,
                      CompanionSpacing.md,
                      expandProgress,
                    )!;
                    return Container(
                      width: leftWidth,
                      decoration: BoxDecoration(
                        border: Border(
                          right: BorderSide(color: borderColor, width: 1.0),
                        ),
                      ),
                      padding: EdgeInsets.symmetric(horizontal: outerPadX),
                      child: _BrandCollapseButton(
                        isCollapsed: isCollapsed,
                        expandProgress: expandProgress,
                        showSubtitle: showBrandSubtitle,
                        accent: accent,
                        onPrimary: Theme.of(context).colorScheme.onPrimary,
                        ext: ext,
                        onPressed: controller.toggleRailCollapsed,
                      ),
                    );
                  },
                ),

                // 2. Right / Middle Interactive Telemetry & Safety Controls
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, innerConstraints) {
                      final innerWidth = innerConstraints.maxWidth;
                      final hasVoiceChip = voiceController != null &&
                          (voiceController!.isMicCapturing ||
                              voiceController!.isAudioMuted);
                      final hasQuietChip = scheduleController != null &&
                          scheduleController!.quietHours.quietHoursEnabled;
                      final hasKillChip = toolPolicyController != null;
                      final hasBellChip = scheduleController != null;
                      final heavyRightCount = (hasVoiceChip ? 1 : 0) +
                          (hasQuietChip ? 1 : 0) +
                          (hasKillChip ? 1 : 0) +
                          (hasBellChip ? 1 : 0);

                      final showPerfPill =
                          innerWidth >= (heavyRightCount >= 2 ? 1060 : 760);
                      final showRuntimeText =
                          innerWidth >= (heavyRightCount >= 2 ? 780 : 620);
                      final showProfileName =
                          innerWidth >= (heavyRightCount >= 2 ? 1160 : 920);
                      final showQuietHoursLabel =
                          innerWidth >= (heavyRightCount >= 2 ? 1060 : 840);
                      final compactRightActions =
                          innerWidth < (heavyRightCount >= 3 ? 1060 : 860);
                      final showMicActiveLabel = innerWidth >= 460;

                      return Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: CompanionSpacing.md,
                        ),
                        child: Row(
                          children: [
                            // Center-left: Model & Performance Pills
                            Expanded(
                              child: Align(
                                alignment: Alignment.centerLeft,
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Flexible(
                                      child: _ModelPill(
                                        chatController: chatController,
                                        ext: ext,
                                        accent: accent,
                                        onTap: () => controller
                                            .requestOpenSettingsSection(
                                          SettingsSectionId.runtime,
                                        ),
                                      ),
                                    ),
                                    if (showPerfPill) ...[
                                      const SizedBox(width: CompanionSpacing.sm),
                                      Flexible(
                                        child: _PerformanceModePill(
                                          resourcePolicy: resourcePolicy,
                                          isConnected:
                                              chatController?.isConnected ??
                                                  false,
                                          ext: ext,
                                          accent: accent,
                                          onModeSelected: onResourceModeSelected,
                                          onOpenPerformanceSettings: () =>
                                              controller
                                                  .requestOpenSettingsSection(
                                            SettingsSectionId.health,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              ),
                            ),

                            const SizedBox(width: CompanionSpacing.sm),

                            // Right Utility Cluster
                            Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                if (hasQuietChip)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      right: CompanionSpacing.xs,
                                    ),
                                    child: _QuietHoursPill(
                                      ctrl: scheduleController!,
                                      showLabel: showQuietHoursLabel,
                                      ext: ext,
                                    ),
                                  ),
                                if (hasVoiceChip)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      right: CompanionSpacing.xs,
                                    ),
                                    child: _MicPrivacyPill(
                                      voiceCtrl: voiceController!,
                                      showActiveLabel: showMicActiveLabel,
                                      showMutedLabel: !compactRightActions,
                                      ext: ext,
                                    ),
                                  ),
                                if (hasKillChip)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      right: CompanionSpacing.xs,
                                    ),
                                    child: _KillSwitchButton(
                                      controller: controller,
                                      toolCtrl: toolPolicyController!,
                                      compact: compactRightActions,
                                      ext: ext,
                                    ),
                                  ),
                                if (hasBellChip)
                                  Padding(
                                    padding: const EdgeInsets.only(
                                      right: CompanionSpacing.xs,
                                    ),
                                    child: _AlertsBellButton(
                                      ctrl: scheduleController!,
                                      compact: compactRightActions,
                                      onPressed: onToggleNotificationDrawer,
                                      ext: ext,
                                    ),
                                  ),
                                _RuntimeStatusPill(
                                  chatController: chatController,
                                  runtimeProcessState:
                                      controller.runtimeProcessState,
                                  showLabel: showRuntimeText,
                                  ext: ext,
                                ),
                                const SizedBox(width: CompanionSpacing.xs),
                                _ThemeToggleButton(
                                  isDark: isDark,
                                  ext: ext,
                                  onToggle: () {
                                    controller.setThemeMode(
                                      isDark ? ThemeMode.light : ThemeMode.dark,
                                    );
                                  },
                                ),
                                const SizedBox(width: CompanionSpacing.xs),
                                _ProfileChip(
                                  profileName: activeProfileName ??
                                      scheduleController?.profileId ??
                                      'Local User',
                                  showName: showProfileName,
                                  accent: accent,
                                  onPrimary:
                                      Theme.of(context).colorScheme.onPrimary,
                                  ext: ext,
                                  profileController: profileController,
                                  onOpenProfilesSettings: () => controller
                                      .requestOpenSettingsSection(
                                    SettingsSectionId.profiles,
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ),
              ],
            );
          },
        ),
        ),
      ),
    );
  }
}

class _BrandCollapseButton extends StatefulWidget {
  const _BrandCollapseButton({
    required this.isCollapsed,
    required this.expandProgress,
    required this.showSubtitle,
    required this.accent,
    required this.onPrimary,
    required this.ext,
    required this.onPressed,
  });

  final bool isCollapsed;
  final double expandProgress;
  final bool showSubtitle;
  final Color accent;
  final Color onPrimary;
  final CompanionThemeExtension? ext;
  final VoidCallback onPressed;

  @override
  State<_BrandCollapseButton> createState() => _BrandCollapseButtonState();
}

class _BrandCollapseButtonState extends State<_BrandCollapseButton> {
  bool _hovered = false;
  bool _focused = false;

  @override
  Widget build(BuildContext context) {
    final tooltip =
        widget.isCollapsed ? 'Expand Navigation' : 'Collapse Navigation';
    final expandProgress = widget.expandProgress;
    final labelOpacity = ((expandProgress - 0.35) / 0.65).clamp(0.0, 1.0);
    final showCollapseIcon = expandProgress >= 0.35;

    return Tooltip(
      message: tooltip,
      child: FocusableActionDetector(
        mouseCursor: SystemMouseCursors.click,
        onShowHoverHighlight: (v) {
          if (_hovered != v) setState(() => _hovered = v);
        },
        onShowFocusHighlight: (v) {
          if (_focused != v) setState(() => _focused = v);
        },
        shortcuts: const {
          SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
          SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
        },
        actions: {
          ActivateIntent: CallbackAction<ActivateIntent>(
            onInvoke: (_) {
              widget.onPressed();
              return null;
            },
          ),
        },
        child: Semantics(
          button: true,
          label: tooltip,
          child: GestureDetector(
            onTap: widget.onPressed,
            behavior: HitTestBehavior.opaque,
            child: Container(
              margin: const EdgeInsets.symmetric(vertical: 6),
              padding: EdgeInsets.symmetric(
                horizontal: lerpDouble(0.0, 8.0, expandProgress)!,
              ),
              decoration: BoxDecoration(
                borderRadius: CompanionRadius.borderMd,
                color: _hovered
                    ? (widget.ext?.surfaceSecondary ??
                            CompanionColors.lightSurfaceSecondary)
                        .withValues(alpha: 0.45)
                    : Colors.transparent,
                border: _focused
                    ? Border.all(color: widget.accent, width: 1.5)
                    : null,
              ),
              child: Row(
                mainAxisAlignment: expandProgress > 0.05
                    ? MainAxisAlignment.start
                    : MainAxisAlignment.center,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: widget.accent,
                      borderRadius: CompanionRadius.borderMd,
                      boxShadow: widget.ext?.accentGlowShadowSm ?? const [],
                    ),
                    child: Icon(
                      LucideIcons.cpu,
                      size: 16,
                      color: widget.onPrimary,
                    ),
                  ),
                  if (expandProgress > 0.05) ...[
                    Expanded(
                      child: ClipRect(
                        child: Opacity(
                          opacity: labelOpacity,
                          child: Padding(
                            padding: const EdgeInsets.only(
                              left: CompanionSpacing.sm,
                            ),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'AI Companion',
                                  style: CompanionTypography.bodySmall.copyWith(
                                    color: widget.ext?.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.clip,
                                ),
                                if (widget.showSubtitle)
                                  Text(
                                    'Desktop Control Center',
                                    style:
                                        CompanionTypography.caption.copyWith(
                                      color: widget.ext?.textSecondary,
                                      fontSize: 10,
                                    ),
                                    maxLines: 1,
                                    softWrap: false,
                                    overflow: TextOverflow.clip,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                  if (showCollapseIcon)
                    Opacity(
                      opacity: labelOpacity,
                      child: Icon(
                        LucideIcons.panelLeftClose,
                        size: 15,
                        color: widget.ext?.textMuted,
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ModelPill extends StatelessWidget {
  const _ModelPill({
    required this.chatController,
    required this.ext,
    required this.accent,
    required this.onTap,
  });

  final DesktopChatController? chatController;
  final CompanionThemeExtension? ext;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final connected = chatController?.isConnected ?? false;
    final modelName = chatController?.activeModelName;
    final runtimeState = chatController?.modelStatus?.runtimeState;
    final label = !connected
        ? 'Runtime Offline'
        : (modelName != null && modelName.isNotEmpty)
            ? (runtimeState == 'MODEL_SLEEPING'
                ? '$modelName (Sleeping)'
                : modelName)
            : 'No Model Loaded';

    return Tooltip(
      message: 'Active Model: $label — open AI Runtime & Models',
      child: InkWell(
        onTap: onTap,
        borderRadius: CompanionRadius.borderMd,
        child: NeumorphicSurface(
          surfaceType: NeumorphicSurfaceType.raised,
          borderRadius: CompanionRadius.borderMd,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 190),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.cpu, size: 14, color: accent),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    label,
                    style: CompanionTypography.caption.copyWith(
                      color: ext?.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _PerformanceModePill extends StatelessWidget {
  const _PerformanceModePill({
    required this.resourcePolicy,
    required this.isConnected,
    required this.ext,
    required this.accent,
    required this.onModeSelected,
    required this.onOpenPerformanceSettings,
  });

  final ResourcePolicyStatusOut? resourcePolicy;
  final bool isConnected;
  final CompanionThemeExtension? ext;
  final Color accent;
  final Future<void> Function(String mode)? onModeSelected;
  final VoidCallback onOpenPerformanceSettings;

  @override
  Widget build(BuildContext context) {
    final requested = resourcePolicy?.requestedMode;
    final lowImpact = resourcePolicy?.lowImpactActive ?? false;
    final label = !isConnected || resourcePolicy == null
        ? 'Performance'
        : switch (requested) {
            'low_impact' => 'Low-Impact',
            'auto' => lowImpact ? 'Auto · Gaming' : 'Auto',
            _ => 'Normal',
          };

    final iconData = lowImpact ? LucideIcons.leaf : LucideIcons.gauge;
    final iconColor =
        lowImpact ? (ext?.success ?? CompanionColors.success) : accent;

    final pillChild = NeumorphicSurface(
      surfaceType: NeumorphicSurfaceType.raised,
      borderRadius: CompanionRadius.borderMd,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(iconData, size: 14, color: iconColor),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: CompanionTypography.caption.copyWith(
                color: ext?.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 4),
          Icon(LucideIcons.chevronDown, size: 12, color: ext?.textMuted),
        ],
      ),
    );

    if (!isConnected || onModeSelected == null) {
      return Tooltip(
        message: 'Performance & Gaming Mode Settings',
        child: InkWell(
          onTap: onOpenPerformanceSettings,
          borderRadius: CompanionRadius.borderMd,
          child: pillChild,
        ),
      );
    }

    return PopupMenuButton<String>(
      tooltip: 'Switch Performance Mode',
      onSelected: (mode) => unawaited(onModeSelected!(mode)),
      itemBuilder: (ctx) => const [
        PopupMenuItem(value: 'auto', child: Text('Auto (Gaming Aware)')),
        PopupMenuItem(value: 'normal', child: Text('Normal Performance')),
        PopupMenuItem(value: 'low_impact', child: Text('Low-Impact Mode')),
      ],
      child: pillChild,
    );
  }
}

class _QuietHoursPill extends StatelessWidget {
  const _QuietHoursPill({
    required this.ctrl,
    required this.showLabel,
    required this.ext,
  });

  final DesktopScheduleController ctrl;
  final bool showLabel;
  final CompanionThemeExtension? ext;

  @override
  Widget build(BuildContext context) {
    final text = showLabel
        ? 'Quiet ${ctrl.quietHours.quietHoursStart}-${ctrl.quietHours.quietHoursEnd}'
        : 'Quiet';

    return Tooltip(
      message:
          'Quiet Hours ${ctrl.quietHours.quietHoursStart}-${ctrl.quietHours.quietHoursEnd}',
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: (ext?.textMuted ?? CompanionColors.lightTextMuted)
              .withValues(alpha: 0.12),
          borderRadius: CompanionRadius.borderFull,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.moonStar, size: 13, color: ext?.textSecondary),
            const SizedBox(width: 4),
            Text(
              text,
              style: CompanionTypography.caption.copyWith(
                color: ext?.textSecondary,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MicPrivacyPill extends StatelessWidget {
  const _MicPrivacyPill({
    required this.voiceCtrl,
    required this.showActiveLabel,
    required this.showMutedLabel,
    required this.ext,
  });

  final DesktopVoiceController voiceCtrl;
  final bool showActiveLabel;
  final bool showMutedLabel;
  final CompanionThemeExtension? ext;

  @override
  Widget build(BuildContext context) {
    final warning = ext?.warning ?? CompanionColors.warning;
    if (voiceCtrl.isMicCapturing) {
      return Tooltip(
        message: 'Microphone is active — click to mute',
        child: InkWell(
          key: const Key('shell_mic_privacy_indicator'),
          borderRadius: CompanionRadius.borderFull,
          onTap: () => unawaited(voiceCtrl.setMuted(true)),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: warning.withValues(alpha: 0.16),
              borderRadius: CompanionRadius.borderFull,
              border: Border.all(color: warning.withValues(alpha: 0.60)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(LucideIcons.mic, size: 13, color: warning),
                if (showActiveLabel) ...[
                  const SizedBox(width: 4),
                  Text(
                    'Mic Active',
                    style: CompanionTypography.caption.copyWith(
                      color: warning,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Tooltip(
      message: 'Audio & mic muted — click to unmute',
      child: InkWell(
        key: const Key('shell_mic_muted_indicator'),
        borderRadius: CompanionRadius.borderFull,
        onTap: () => unawaited(voiceCtrl.setMuted(false)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: warning.withValues(alpha: 0.12),
            borderRadius: CompanionRadius.borderFull,
            border: Border.all(color: warning.withValues(alpha: 0.45)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(LucideIcons.micOff, size: 13, color: warning),
              if (showMutedLabel) ...[
                const SizedBox(width: 4),
                Text(
                  'Audio Muted · Unmute',
                  style: CompanionTypography.caption.copyWith(
                    color: warning,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _KillSwitchButton extends StatelessWidget {
  const _KillSwitchButton({
    required this.controller,
    required this.toolCtrl,
    required this.compact,
    required this.ext,
  });

  final DesktopSettingsController controller;
  final DesktopToolPolicyController toolCtrl;
  final bool compact;
  final CompanionThemeExtension? ext;

  @override
  Widget build(BuildContext context) {
    final killed = toolCtrl.globalKillSwitch;
    final danger = ext?.danger ?? CompanionColors.danger;
    final accent = ext?.accent ?? CompanionColors.lightAccent;

    return Tooltip(
      message: killed ? 'Tools KILLED — open Tool Policy' : 'Stop All Tools',
      child: OutlinedButton.icon(
        key: const Key('shell_kill_switch_button'),
        style: OutlinedButton.styleFrom(
          foregroundColor: killed ? danger : ext?.textPrimary,
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: 6),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          side: BorderSide(
            color: killed
                ? danger
                : (ext?.borderSubtle ?? CompanionColors.lightBorderSubtle),
          ),
        ),
        onPressed: toolCtrl.isSaving
            ? null
            : () async {
                if (killed) {
                  await controller.requestOpenSettingsSection(
                    SettingsSectionId.tools,
                  );
                } else {
                  await toolCtrl.toggleKillSwitch(
                    enabled: true,
                    reason: 'shell_top_bar_emergency',
                  );
                }
              },
        icon: Icon(
          killed ? LucideIcons.shieldAlert : LucideIcons.shield,
          size: 14,
          color: killed ? danger : accent,
        ),
        label: Text(
          killed
              ? (compact ? 'KILLED' : 'Tools KILLED')
              : (compact ? 'Stop' : 'Stop Tools'),
          style: CompanionTypography.caption.copyWith(
            color: killed ? danger : ext?.textPrimary,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }
}

class _AlertsBellButton extends StatelessWidget {
  const _AlertsBellButton({
    required this.ctrl,
    required this.compact,
    required this.onPressed,
    required this.ext,
  });

  final DesktopScheduleController ctrl;
  final bool compact;
  final VoidCallback? onPressed;
  final CompanionThemeExtension? ext;

  @override
  Widget build(BuildContext context) {
    final totalAttention = ctrl.unreadCount + ctrl.missedCount;
    final hasUnread = ctrl.unreadCount > 0;
    final hasMissedOnly = !hasUnread && ctrl.missedCount > 0;
    final bellColor = hasUnread
        ? (ext?.accent ?? CompanionColors.lightAccent)
        : hasMissedOnly
            ? (ext?.warning ?? CompanionColors.warning)
            : ext?.textSecondary;
    final badgeText = hasUnread
        ? (compact ? '(${ctrl.unreadCount})' : 'Alerts (${ctrl.unreadCount})')
        : hasMissedOnly
            ? (compact
                ? '(${ctrl.missedCount})'
                : 'Alerts (${ctrl.missedCount} missed)')
            : (compact ? '' : 'Alerts');

    return Tooltip(
      message: 'Notifications & Alerts',
      child: OutlinedButton(
        key: const Key('shell_notification_bell_button'),
        style: OutlinedButton.styleFrom(
          padding: EdgeInsets.symmetric(horizontal: compact ? 8 : 10, vertical: 6),
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          side: BorderSide(
            color: hasUnread
                ? (ext?.accent ?? CompanionColors.lightAccent).withValues(alpha: 0.5)
                : (ext?.borderSubtle ?? CompanionColors.lightBorderSubtle),
          ),
        ),
        onPressed: onPressed,
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              totalAttention > 0 ? LucideIcons.bellRing : LucideIcons.bell,
              size: 14,
              color: bellColor,
            ),
            if (badgeText.isNotEmpty) ...[
              const SizedBox(width: 5),
              Text(
                badgeText,
                style: CompanionTypography.caption.copyWith(
                  color: hasUnread ? ext?.accent : ext?.textPrimary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _RuntimeStatusPill extends StatelessWidget {
  const _RuntimeStatusPill({
    required this.chatController,
    required this.runtimeProcessState,
    required this.showLabel,
    required this.ext,
  });

  final DesktopChatController? chatController;
  final RuntimeProcessState? runtimeProcessState;
  final bool showLabel;
  final CompanionThemeExtension? ext;

  @override
  Widget build(BuildContext context) {
    final status = chatController?.connectionStatus;
    final isConnected = status == RuntimeConnectionStatus.connected;
    final isConnecting = status == RuntimeConnectionStatus.connecting ||
        status == RuntimeConnectionStatus.reconnecting ||
        (runtimeProcessState?.status == RuntimeStatus.launching);
    final isUnauthorized = status == RuntimeConnectionStatus.unauthorized ||
        runtimeProcessState?.status == RuntimeStatus.reachableUnauthenticated;

    final Color dotColor;
    final String statusText;
    if (isConnected) {
      dotColor = ext?.success ?? CompanionColors.success;
      statusText = 'Connected';
    } else if (isConnecting) {
      dotColor = ext?.warning ?? CompanionColors.warning;
      statusText = 'Connecting...';
    } else if (isUnauthorized) {
      dotColor = ext?.warning ?? CompanionColors.warning;
      statusText = 'Auth Required';
    } else {
      dotColor = ext?.danger ?? CompanionColors.danger;
      statusText = 'Offline';
    }

    return Tooltip(
      message: 'Runtime $statusText',
      child: NeumorphicSurface(
        surfaceType: NeumorphicSurfaceType.recessed,
        borderRadius: CompanionRadius.borderMd,
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 7,
              height: 7,
              decoration: BoxDecoration(
                color: dotColor,
                shape: BoxShape.circle,
              ),
            ),
            if (showLabel) ...[
              const SizedBox(width: 6),
              Text(
                statusText,
                style: CompanionTypography.caption.copyWith(
                  color: isConnected ? dotColor : ext?.textSecondary,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ThemeToggleButton extends StatelessWidget {
  const _ThemeToggleButton({
    required this.isDark,
    required this.ext,
    required this.onToggle,
  });

  final bool isDark;
  final CompanionThemeExtension? ext;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final tooltip = isDark ? 'Switch to light mode' : 'Switch to dark mode';

    return Tooltip(
      message: tooltip,
      child: InkWell(
        key: const Key('shell_theme_toggle_button'),
        onTap: onToggle,
        borderRadius: CompanionRadius.borderMd,
        child: NeumorphicSurface(
          surfaceType: NeumorphicSurfaceType.raised,
          width: 32,
          height: 32,
          borderRadius: CompanionRadius.borderMd,
          child: Icon(
            isDark ? LucideIcons.moon : LucideIcons.sun,
            size: 15,
            color: isDark ? const Color(0xFF38BDF8) : const Color(0xFFF59E0B),
          ),
        ),
      ),
    );
  }
}

class _ProfileChip extends StatelessWidget {
  const _ProfileChip({
    required this.profileName,
    required this.showName,
    required this.accent,
    required this.onPrimary,
    required this.ext,
    required this.profileController,
    required this.onOpenProfilesSettings,
  });

  final String profileName;
  final bool showName;
  final Color accent;
  final Color onPrimary;
  final CompanionThemeExtension? ext;
  final DesktopProfileController? profileController;
  final VoidCallback onOpenProfilesSettings;

  @override
  Widget build(BuildContext context) {
    final initial =
        profileName.trim().isEmpty ? 'U' : profileName.trim()[0].toUpperCase();
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final chipBody = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: accent,
            borderRadius: CompanionRadius.borderMd,
          ),
          alignment: Alignment.center,
          child: Text(
            initial,
            style: CompanionTypography.caption.copyWith(
              color: onPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (showName) ...[
          const SizedBox(width: 6),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 96),
            child: Text(
              profileName,
              style: CompanionTypography.caption.copyWith(
                color: ext?.textPrimary,
                fontWeight: FontWeight.w600,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );

    if (profileController == null) {
      return Tooltip(
        message: 'Active Profile: $profileName',
        child: InkWell(
          key: const Key('shell_profile_chip'),
          onTap: onOpenProfilesSettings,
          borderRadius: CompanionRadius.borderMd,
          child: chipBody,
        ),
      );
    }

    final ctrl = profileController!;
    final active = ctrl.activeProfile;
    final isDefault = active?['is_default'] == true;

    return PopupMenuButton<String>(
      key: const Key('shell_profile_chip'),
      tooltip: 'Switch or manage Profile ($profileName)',
      constraints: const BoxConstraints(minWidth: 260, maxWidth: 360),
      offset: const Offset(0, 44),
      color: ext?.surfaceElevated ??
          (isDark
              ? CompanionColors.darkSurfaceElevated
              : CompanionColors.lightSurfaceElevated),
      shape: RoundedRectangleBorder(
        borderRadius: CompanionRadius.borderMd,
        side: BorderSide(
          color: ext?.borderSubtle ??
              (isDark ? Colors.white12 : Colors.black12),
        ),
      ),
      onSelected: (action) async {
        if (action == '__create__') {
          await showCreateProfileDialog(context, ctrl);
        } else if (action == '__rename__') {
          if (ctrl.activeProfileId != null) {
            await showRenameProfileDialog(
              context,
              ctrl,
              profileId: ctrl.activeProfileId!,
              currentName: ctrl.activeProfileName ?? '',
              isDefault: isDefault,
            );
          }
        } else if (action == '__sign_out__') {
          await ctrl.lockActiveProfile();
        } else if (action == '__settings__') {
          onOpenProfilesSettings();
        } else {
          await ctrl.switchToProfile(action);
        }
      },
      itemBuilder: (_) {
        final items = <PopupMenuEntry<String>>[
          const PopupMenuItem<String>(
            enabled: false,
            height: 28,
            child: Text(
              'PROFILES',
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
                letterSpacing: 0.8,
              ),
            ),
          ),
        ];

        for (final p in ctrl.profiles) {
          final id = p['id'] as String;
          final name = p['name'] as String;
          final isDef = p['is_default'] == true;
          final isPin = p['pin_protected'] == true;
          final isActive = id == ctrl.activeProfileId;

          items.add(
            PopupMenuItem<String>(
              value: id,
              enabled: !isPin && !ctrl.busy,
              child: Row(
                children: [
                  Icon(
                    isActive
                        ? Icons.check_circle_rounded
                        : Icons.person_outline_rounded,
                    size: 16,
                    color: isActive
                        ? accent
                        : (isPin ? Colors.grey : ext?.textSecondary),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isDef ? '$name (Personal / Default)' : name,
                      style: TextStyle(
                        fontWeight:
                            isActive ? FontWeight.bold : FontWeight.normal,
                        color: isPin ? Colors.grey : null,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  if (isPin) ...[
                    const SizedBox(width: 4),
                    const Text(
                      '(Locked - PIN)',
                      style: TextStyle(fontSize: 10, color: Colors.grey),
                    ),
                  ],
                ],
              ),
            ),
          );
        }

        items.add(const PopupMenuDivider());
        items.add(
          const PopupMenuItem<String>(
            value: '__create__',
            child: Row(
              children: [
                Icon(Icons.add_rounded, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Create New Profile...',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );

        if (ctrl.activeProfileId != null) {
          items.add(
            const PopupMenuItem<String>(
              value: '__rename__',
              child: Row(
                children: [
                  Icon(Icons.edit_outlined, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Rename Current Profile...',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          );
          items.add(
            const PopupMenuItem<String>(
              value: '__sign_out__',
              child: Row(
                children: [
                  Icon(Icons.logout_rounded, size: 16),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Sign out',
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ),
          );
        }

        items.add(
          const PopupMenuItem<String>(
            value: '__settings__',
            child: Row(
              children: [
                Icon(Icons.settings_outlined, size: 16),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Manage Profiles in Settings...',
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
        );

        return items;
      },
      child: chipBody,
    );
  }
}
