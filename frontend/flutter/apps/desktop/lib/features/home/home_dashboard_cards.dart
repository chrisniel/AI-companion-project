import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

import '../../features/chat/desktop_chat_controller.dart';
import '../../features/memory/desktop_memory_controller.dart';
import '../../features/schedule/desktop_schedule_controller.dart';
import '../../shell/global_ask_pill.dart';

/// Modular Card #4 swap boundary so Health/Wellness telemetry can replace or
/// accompany Memory & Knowledge highlights in future milestones.
typedef HomeHighlightSlotBuilder = Widget Function(
  BuildContext context,
  CompanionThemeExtension? ext,
  Color accent,
);

/// Top hero banner displaying contextual greeting, truthful runtime/model badge,
/// and active companion avatar/mood identity.
class HomeHeroBannerCard extends StatelessWidget {
  const HomeHeroBannerCard({
    super.key,
    required this.profileName,
    required this.companionName,
    required this.isOnline,
    required this.activeModelName,
    required this.moodBadgeText,
    required this.avatarProvider,
    required this.onAskCompanion,
    this.now,
  });

  final String profileName;
  final String companionName;
  final bool isOnline;
  final String? activeModelName;
  final String? moodBadgeText;
  final ImageProvider<Object>? avatarProvider;
  final VoidCallback onAskCompanion;
  final DateTime? now;

  String _greetingText(DateTime dt) {
    final hour = dt.hour;
    if (hour < 12) return 'Good morning';
    if (hour < 18) return 'Good afternoon';
    return 'Good evening';
  }

  String _formattedDate(DateTime dt) {
    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];
    return '${weekdays[dt.weekday - 1]}, ${months[dt.month - 1]} ${dt.day}';
  }

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final effectiveNow = now ?? DateTime.now();
    final safeCompanion = resolveSafeCompanionDisplayName(companionName);

    final statusSentence = !isOnline
        ? '$safeCompanion is standing by. Local AI Runtime is currently offline.'
        : (activeModelName == null || activeModelName!.trim().isEmpty)
            ? '$safeCompanion is connected. Select or load a local model to begin chatting.'
            : '$safeCompanion is ready with $activeModelName.';

    return SoftGlassPanel(
      key: const Key('home_hero_banner_card'),
      elevated: true,
      borderRadius: CompanionRadius.borderXl,
      padding: const EdgeInsets.all(CompanionSpacing.lg),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final isWide = constraints.maxWidth >= 760;
          final greetingBlock = Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 6,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  CompanionBadge(
                    label: isOnline
                        ? 'Local AI Runtime Online'
                        : 'Local AI Runtime Offline',
                    variant: isOnline
                        ? CompanionBadgeVariant.success
                        : CompanionBadgeVariant.neutral,
                    size: CompanionBadgeSize.sm,
                    dot: true,
                  ),
                  Text(
                    _formattedDate(effectiveNow),
                    style: CompanionTypography.caption.copyWith(
                      fontFamily: 'Consolas, monospace',
                      color: ext?.textSecondary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: CompanionSpacing.sm),
              Text(
                '${_greetingText(effectiveNow)}, $profileName',
                style: CompanionTypography.titleLarge.copyWith(
                  fontSize: 28,
                  color: ext?.textPrimary,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                statusSentence,
                style: CompanionTypography.bodyMedium.copyWith(
                  color: ext?.textSecondary,
                ),
              ),
            ],
          );

          final companionChip = NeumorphicSurface(
            surfaceType: NeumorphicSurfaceType.raised,
            borderRadius: CompanionRadius.borderLg,
            padding: const EdgeInsets.symmetric(
              horizontal: CompanionSpacing.md,
              vertical: CompanionSpacing.sm,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                _CompanionAvatarThumb(
                  avatarProvider: avatarProvider,
                  accent: accent,
                ),
                const SizedBox(width: CompanionSpacing.sm),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        safeCompanion,
                        overflow: TextOverflow.ellipsis,
                        style: CompanionTypography.bodyMedium.copyWith(
                          color: ext?.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      if (moodBadgeText != null &&
                          moodBadgeText!.trim().isNotEmpty)
                        Text(
                          moodBadgeText!,
                          overflow: TextOverflow.ellipsis,
                          style: CompanionTypography.caption.copyWith(
                            color: ext?.textSecondary,
                          ),
                        )
                      else
                        Text(
                          isOnline ? 'Companion Active' : 'Offline Mode',
                          style: CompanionTypography.caption.copyWith(
                            color: ext?.textMuted,
                          ),
                        ),
                    ],
                  ),
                ),
                const SizedBox(width: CompanionSpacing.sm),
                CompanionButton(
                  size: CompanionButtonSize.sm,
                  variant: CompanionButtonVariant.primary,
                  onPressed: onAskCompanion,
                  child: const Text('Chat Now'),
                ),
              ],
            ),
          );

          if (!isWide) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                greetingBlock,
                const SizedBox(height: CompanionSpacing.md),
                companionChip,
              ],
            );
          }

          return Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(child: greetingBlock),
              const SizedBox(width: CompanionSpacing.lg),
              ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 380),
                child: companionChip,
              ),
            ],
          );
        },
      ),
    );
  }
}

class _CompanionAvatarThumb extends StatelessWidget {
  const _CompanionAvatarThumb({
    required this.avatarProvider,
    required this.accent,
  });

  final ImageProvider<Object>? avatarProvider;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final fallbackIcon = Container(
      width: 42,
      height: 42,
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.16),
        borderRadius: CompanionRadius.borderMd,
      ),
      child: Icon(LucideIcons.sparkles, size: 20, color: accent),
    );

    if (avatarProvider == null) return fallbackIcon;
    return ClipRRect(
      borderRadius: CompanionRadius.borderMd,
      child: SizedBox(
        width: 42,
        height: 42,
        child: Image(
          image: avatarProvider!,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => fallbackIcon,
        ),
      ),
    );
  }
}

/// Card #1 — Live Next Upcoming reminder, alarm, or routine.
class HomeNextUpCard extends StatelessWidget {
  const HomeNextUpCard({
    super.key,
    required this.scheduleController,
    required this.onOpenSchedule,
  });

  final DesktopScheduleController? scheduleController;
  final VoidCallback onOpenSchedule;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final ctrl = scheduleController;
    final nextItem = _resolveNextUpcoming(ctrl);

    return CompanionCard(
      key: const Key('home_next_up_card'),
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.clock, size: 16, color: accent),
                  const SizedBox(width: CompanionSpacing.xs),
                  Expanded(
                    child: Text(
                      'Next Up',
                      style: CompanionTypography.titleSmall.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (nextItem != null)
                    CompanionBadge(
                      label: nextItem.kindLabel,
                      variant: CompanionBadgeVariant.accent,
                      size: CompanionBadgeSize.sm,
                    ),
                ],
              ),
              const SizedBox(height: CompanionSpacing.md),
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.recessed,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: nextItem == null
                    ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            ctrl?.isConnected == true
                                ? 'No upcoming reminders or alarms'
                                : 'Schedule sync standing by',
                            style: CompanionTypography.titleMedium.copyWith(
                              fontSize: 18,
                              color: ext?.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            ctrl?.isConnected == true
                                ? 'Add a reminder, alarm, or daily routine to see what comes next.'
                                : 'Connect Local AI Runtime to synchronize upcoming reminders and alarms.',
                            style: CompanionTypography.caption.copyWith(
                              color: ext?.textSecondary,
                            ),
                          ),
                        ],
                      )
                    : Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            nextItem.title,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: CompanionTypography.titleMedium.copyWith(
                              fontSize: 18,
                              color: ext?.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            nextItem.whenLabel,
                            style: CompanionTypography.caption.copyWith(
                              fontFamily: 'Consolas, monospace',
                              color: accent,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
              ),
            ],
          ),
          const SizedBox(height: CompanionSpacing.md),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8.0,
            runSpacing: 6.0,
            children: [
              Text(
                '${ctrl?.reminders.length ?? 0} reminders · ${ctrl?.alarms.where((a) => a.enabled).length ?? 0} alarms',
                style: CompanionTypography.caption.copyWith(
                  color: ext?.textMuted,
                ),
              ),
              CompanionButton(
                size: CompanionButtonSize.sm,
                variant: CompanionButtonVariant.ghost,
                rightIcon: const Icon(LucideIcons.chevronRight),
                onPressed: onOpenSchedule,
                child: const Text('Open Schedule'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  ({String kindLabel, String title, String whenLabel})? _resolveNextUpcoming(
    DesktopScheduleController? ctrl,
  ) {
    if (ctrl == null) return null;
    final candidates =
        <({DateTime? sortAt, String kindLabel, String title, String whenLabel})>[];

    for (final r in ctrl.reminders) {
      if (r.status == 'completed' || r.status == 'dismissed') continue;
      final dt = parseServerUtcDateTime(r.snoozedUntil ?? r.scheduledAt);
      candidates.add((
        sortAt: dt,
        kindLabel: 'Reminder',
        title: r.title,
        whenLabel: dt != null ? formatDateTime12h(dt) : r.scheduledAt,
      ));
    }
    for (final a in ctrl.alarms) {
      if (!a.enabled) continue;
      final dt = parseServerUtcDateTime(a.snoozedUntil ?? a.scheduledAt);
      candidates.add((
        sortAt: dt,
        kindLabel: 'Alarm',
        title: a.label.isNotEmpty ? a.label : 'Alarm',
        whenLabel: dt != null ? formatDateTime12h(dt) : formatHhMm12h(a.timeOfDay),
      ));
    }
    for (final rt in ctrl.routines) {
      if (!rt.enabled) continue;
      final dt = parseServerUtcDateTime(rt.nextRunAt);
      candidates.add((
        sortAt: dt,
        kindLabel: 'Routine',
        title: rt.title,
        whenLabel: dt != null ? formatDateTime12h(dt) : formatHhMm12h(rt.timeOfDay),
      ));
    }
    if (candidates.isEmpty) return null;
    candidates.sort((a, b) {
      if (a.sortAt == null && b.sortAt == null) return 0;
      if (a.sortAt == null) return 1;
      if (b.sortAt == null) return -1;
      return a.sortAt!.compareTo(b.sortAt!);
    });
    final first = candidates.first;
    return (
      kindLabel: first.kindLabel,
      title: first.title,
      whenLabel: first.whenLabel,
    );
  }
}

/// Card #2 — Live AI Companion model, provider, mood, and performance status.
class HomeAiCompanionCard extends StatelessWidget {
  const HomeAiCompanionCard({
    super.key,
    required this.chatController,
    required this.resourcePolicy,
    required this.onOpenStudio,
    required this.onOpenRuntimeSettings,
  });

  final DesktopChatController? chatController;
  final ResourcePolicyStatusOut? resourcePolicy;
  final VoidCallback onOpenStudio;
  final VoidCallback onOpenRuntimeSettings;

  String _performanceLabel(ResourcePolicyStatusOut? status, bool connected) {
    if (!connected || status == null) return 'Standby';
    return switch (status.requestedMode) {
      'low_impact' => 'Low-Impact',
      'auto' => status.lowImpactActive ? 'Auto · Gaming' : 'Auto',
      _ => 'Normal',
    };
  }

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final chat = chatController;
    final connected = chat?.isConnected ?? false;
    final modelStatus = chat?.modelStatus;
    final activeModel = connected
        ? (modelStatus?.activeModel ?? chat?.activeModelName)
        : null;
    final provider = connected &&
            modelStatus != null &&
            modelStatus.provider.trim().isNotEmpty
        ? modelStatus.provider
        : 'Not connected';
    final perfLabel = _performanceLabel(resourcePolicy, connected);
    final mood = chat?.activeCharacterState?.activeInstance?.moodBadgeText;

    return CompanionCard(
      key: const Key('home_ai_companion_card'),
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.bot, size: 16, color: accent),
                  const SizedBox(width: CompanionSpacing.xs),
                  Expanded(
                    child: Text(
                      'AI Companion',
                      style: CompanionTypography.titleSmall.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  CompanionBadge(
                    label: perfLabel,
                    variant: (resourcePolicy?.lowImpactActive ?? false)
                        ? CompanionBadgeVariant.success
                        : CompanionBadgeVariant.neutral,
                    size: CompanionBadgeSize.sm,
                  ),
                ],
              ),
              const SizedBox(height: CompanionSpacing.md),
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.recessed,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      activeModel?.isNotEmpty == true
                          ? activeModel!
                          : (connected ? 'No model loaded' : 'Runtime offline'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: CompanionTypography.titleMedium.copyWith(
                        fontSize: 18,
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Provider: $provider${mood != null ? " · Mood: $mood" : ""}',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: CompanionSpacing.md),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8.0,
            runSpacing: 6.0,
            children: [
              CompanionButton(
                size: CompanionButtonSize.sm,
                variant: CompanionButtonVariant.ghost,
                onPressed: onOpenRuntimeSettings,
                child: const Text('Runtime & Models'),
              ),
              CompanionButton(
                size: CompanionButtonSize.sm,
                variant: CompanionButtonVariant.ghost,
                rightIcon: const Icon(LucideIcons.chevronRight),
                onPressed: onOpenStudio,
                child: const Text('Open Studio'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card #3 — Today's pending tasks, Quiet Hours state, and unread inbox count.
class HomeTodayCard extends StatelessWidget {
  const HomeTodayCard({
    super.key,
    required this.scheduleController,
    required this.onOpenSchedule,
    required this.onOpenNotifications,
  });

  final DesktopScheduleController? scheduleController;
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenNotifications;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final ctrl = scheduleController;
    final openTasks = ctrl?.tasks
            .where((t) => !t.isDeleted && t.status != 'completed')
            .toList() ??
        const <TaskResponse>[];
    final unread = ctrl?.unreadCount ?? 0;
    final qh = ctrl?.quietHours;
    final qhSummary = (qh?.quietHoursEnabled ?? false)
        ? '${formatHhMm12h(qh!.quietHoursStart)} – ${formatHhMm12h(qh.quietHoursEnd)}'
        : 'Off';

    return CompanionCard(
      key: const Key('home_today_card'),
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.calendar, size: 16, color: accent),
                  const SizedBox(width: CompanionSpacing.xs),
                  Expanded(
                    child: Text(
                      'Today',
                      style: CompanionTypography.titleSmall.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  CompanionBadge(
                    label: unread > 0 ? '$unread unread' : 'All caught up',
                    variant: unread > 0
                        ? CompanionBadgeVariant.warning
                        : CompanionBadgeVariant.neutral,
                    size: CompanionBadgeSize.sm,
                  ),
                ],
              ),
              const SizedBox(height: CompanionSpacing.md),
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.recessed,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      openTasks.isEmpty
                          ? 'No pending tasks today'
                          : '${openTasks.length} pending task${openTasks.length == 1 ? "" : "s"}',
                      style: CompanionTypography.titleMedium.copyWith(
                        fontSize: 18,
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Quiet Hours: $qhSummary · ${ctrl?.routines.where((r) => r.enabled).length ?? 0} active routines',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: CompanionSpacing.md),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8.0,
            runSpacing: 6.0,
            children: [
              CompanionButton(
                size: CompanionButtonSize.sm,
                variant: CompanionButtonVariant.ghost,
                onPressed: onOpenNotifications,
                child: const Text('Open Alerts'),
              ),
              CompanionButton(
                size: CompanionButtonSize.sm,
                variant: CompanionButtonVariant.ghost,
                rightIcon: const Icon(LucideIcons.chevronRight),
                onPressed: onOpenSchedule,
                child: const Text('View Tasks'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Card #4 — Live Memory & Knowledge Highlights rendered inside [HomeHighlightSlot].
class HomeMemoryHighlightsCard extends StatelessWidget {
  const HomeMemoryHighlightsCard({
    super.key,
    required this.memoryController,
    required this.onOpenMemory,
  });

  final DesktopMemoryController? memoryController;
  final VoidCallback onOpenMemory;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final ctrl = memoryController;
    final knowledge = ctrl?.knowledgeCount ?? 0;
    final longTerm = ctrl?.longTermCount ?? 0;
    final shortTerm = ctrl?.shortTermCount ?? 0;
    final conflicts = ctrl?.activeConflicts.length ?? 0;

    return CompanionCard(
      key: const Key('home_memory_highlights_card'),
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(LucideIcons.brain, size: 16, color: accent),
                  const SizedBox(width: CompanionSpacing.xs),
                  Expanded(
                    child: Text(
                      'Memory & Knowledge',
                      style: CompanionTypography.titleSmall.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  if (conflicts > 0)
                    CompanionBadge(
                      label: '$conflicts conflict${conflicts == 1 ? "" : "s"}',
                      variant: CompanionBadgeVariant.warning,
                      size: CompanionBadgeSize.sm,
                    )
                  else
                    CompanionBadge(
                      label: (ctrl?.memoryExtractionEnabled ?? true)
                          ? 'Auto-Memory On'
                          : 'Paused',
                      variant: CompanionBadgeVariant.neutral,
                      size: CompanionBadgeSize.sm,
                    ),
                ],
              ),
              const SizedBox(height: CompanionSpacing.md),
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.recessed,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _MemoryTierStat(
                      label: 'Knowledge',
                      count: knowledge,
                      ext: ext,
                    ),
                    _MemoryTierStat(
                      label: 'Long-Term',
                      count: longTerm,
                      ext: ext,
                    ),
                    _MemoryTierStat(
                      label: 'Context',
                      count: shortTerm,
                      ext: ext,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: CompanionSpacing.md),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 8.0,
            runSpacing: 6.0,
            children: [
              Text(
                '${knowledge + longTerm + shortTerm} stored entries',
                style: CompanionTypography.caption.copyWith(
                  color: ext?.textMuted,
                ),
              ),
              CompanionButton(
                size: CompanionButtonSize.sm,
                variant: CompanionButtonVariant.ghost,
                rightIcon: const Icon(LucideIcons.chevronRight),
                onPressed: onOpenMemory,
                child: const Text('Browse Memory'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MemoryTierStat extends StatelessWidget {
  const _MemoryTierStat({
    required this.label,
    required this.count,
    required this.ext,
  });

  final String label;
  final int count;
  final CompanionThemeExtension? ext;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$count',
          style: CompanionTypography.metricValue.copyWith(
            fontSize: 26,
            color: ext?.textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: CompanionTypography.caption.copyWith(
            color: ext?.textSecondary,
          ),
        ),
      ],
    );
  }
}

/// Quick navigation strip offering direct consumer workspace shortcuts.
class HomeQuickActionsStrip extends StatelessWidget {
  const HomeQuickActionsStrip({
    super.key,
    required this.companionName,
    required this.onOpenChat,
    required this.onOpenSchedule,
    required this.onOpenMemory,
    required this.onOpenStudio,
  });

  final String companionName;
  final VoidCallback onOpenChat;
  final VoidCallback onOpenSchedule;
  final VoidCallback onOpenMemory;
  final VoidCallback onOpenStudio;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final safeName = resolveSafeCompanionDisplayName(companionName);

    return CompanionCard(
      key: const Key('home_quick_actions_strip'),
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Quick Actions',
            style: CompanionTypography.titleSmall.copyWith(
              color: ext?.textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: CompanionSpacing.md),
          Wrap(
            spacing: CompanionSpacing.sm,
            runSpacing: CompanionSpacing.sm,
            children: [
              CompanionButton(
                variant: CompanionButtonVariant.primary,
                leftIcon: const Icon(LucideIcons.messageSquare),
                onPressed: onOpenChat,
                child: Text('Ask $safeName'),
              ),
              CompanionButton(
                variant: CompanionButtonVariant.secondary,
                leftIcon: const Icon(LucideIcons.calendar),
                onPressed: onOpenSchedule,
                child: const Text('Schedule Workspace'),
              ),
              CompanionButton(
                variant: CompanionButtonVariant.secondary,
                leftIcon: const Icon(LucideIcons.brain),
                onPressed: onOpenMemory,
                child: const Text('Memory Center'),
              ),
              CompanionButton(
                variant: CompanionButtonVariant.secondary,
                leftIcon: const Icon(LucideIcons.sparkles),
                onPressed: onOpenStudio,
                child: const Text('Character Studio'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
