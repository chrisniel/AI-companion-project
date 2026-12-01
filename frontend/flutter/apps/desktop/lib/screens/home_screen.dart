import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../features/chat/desktop_chat_controller.dart';
import '../features/home/home_dashboard_cards.dart';
import '../features/memory/desktop_memory_controller.dart';
import '../features/profiles/desktop_profile_controller.dart';
import '../features/schedule/desktop_schedule_controller.dart';
import '../features/studio/character_stage_presenter.dart';
import '../features/studio/desktop_studio_controller.dart';
import '../platform/desktop_client_settings.dart';
import '../shell/global_ask_pill.dart';

/// Daily Companion Home Dashboard (Pass 2 of 3).
///
/// Wires live schedule, AI model/mood, performance policy, and memory state cleanly
/// with a modular [highlightSlotBuilder] for future Health/Wellness swap-in.
class HomeScreen extends StatelessWidget {
  const HomeScreen({
    super.key,
    this.chatController,
    this.scheduleController,
    this.memoryController,
    this.studioController,
    this.profileController,
    this.resourcePolicyListenable,
    this.highlightSlotBuilder,
    this.onNavigateToChat,
    this.onNavigateToSchedule,
    this.onNavigateToMemory,
    this.onNavigateToStudio,
    this.onNavigateToModelsSettings,
    this.onOpenNotifications,
    this.now,
  });

  final DesktopChatController? chatController;
  final DesktopScheduleController? scheduleController;
  final DesktopMemoryController? memoryController;
  final DesktopStudioController? studioController;
  final DesktopProfileController? profileController;
  final ValueListenable<ResourcePolicyStatusOut?>? resourcePolicyListenable;
  final HomeHighlightSlotBuilder? highlightSlotBuilder;
  final VoidCallback? onNavigateToChat;
  final VoidCallback? onNavigateToSchedule;
  final VoidCallback? onNavigateToMemory;
  final VoidCallback? onNavigateToStudio;
  final VoidCallback? onNavigateToModelsSettings;
  final VoidCallback? onOpenNotifications;
  final DateTime? now;

  String _resolveProfileName() {
    final active = profileController?.activeProfile;
    final fromProfile = active?['name'] as String?;
    if (fromProfile != null && fromProfile.trim().isNotEmpty) {
      return fromProfile.trim();
    }
    final fromChat = chatController?.authenticatedProfileName;
    if (fromChat != null && fromChat.trim().isNotEmpty) {
      return fromChat.trim();
    }
    return 'Local User';
  }

  ImageProvider<Object>? _resolveActiveAvatarProvider() {
    final activeInst = chatController?.activeCharacterState?.activeInstance;
    final studio = studioController;
    if (studio != null) {
      final path = CharacterStagePresenter.resolveAvatarPath(
        activeInst?.avatarAsset ?? 'neutral_avatar',
      );
      if (activeInst != null) {
        final override = studio.studioMediaConfig
            .characterAvatarOverrides[activeInst.id];
        if (override != null && override.isNotEmpty) {
          final custom = buildValidatedStudioAvatarProvider(override);
          if (custom != null) return custom;
        }
      }
      if (path != null) return AssetImage(path);
    }
    final fallbackPath = CharacterStagePresenter.resolveAvatarPath(
      activeInst?.avatarAsset ?? 'neutral_avatar',
    );
    return fallbackPath != null ? AssetImage(fallbackPath) : null;
  }

  @override
  Widget build(BuildContext context) {
    final listenables = <Listenable>[
      if (chatController != null) chatController!,
      if (scheduleController != null) scheduleController!,
      if (memoryController != null) memoryController!,
      if (studioController != null) studioController!,
      if (profileController != null) profileController!,
      if (resourcePolicyListenable != null) resourcePolicyListenable!,
    ];

    final merged = Listenable.merge(listenables);

    return ListenableBuilder(
      listenable: merged,
      builder: (context, _) {
        final ext = Theme.of(context).extension<CompanionThemeExtension>();
        final accent = ext?.accent ?? CompanionColors.lightAccent;
        final chat = chatController;
        final isOnline = chat?.isConnected ?? false;
        final companionName = resolveSafeCompanionDisplayName(
          isOnline
              ? chat?.getActiveProfileCharacterName()
              : (chat?.activeCharacterState?.activeInstance?.name ?? 'Companion'),
        );
        final activeModel =
            isOnline ? (chat?.modelStatus?.activeModel ?? chat?.activeModelName) : null;
        final moodBadge =
            chat?.activeCharacterState?.activeInstance?.moodBadgeText;

        final card1 = HomeNextUpCard(
          scheduleController: scheduleController,
          onOpenSchedule: onNavigateToSchedule ?? () {},
        );
        final card2 = HomeAiCompanionCard(
          chatController: chat,
          resourcePolicy: resourcePolicyListenable?.value,
          onOpenStudio: onNavigateToStudio ?? () {},
          onOpenRuntimeSettings: onNavigateToModelsSettings ?? () {},
        );
        final card3 = HomeTodayCard(
          scheduleController: scheduleController,
          onOpenSchedule: onNavigateToSchedule ?? () {},
          onOpenNotifications: onOpenNotifications ?? () {},
        );
        final card4 = highlightSlotBuilder != null
            ? highlightSlotBuilder!(context, ext, accent)
            : HomeMemoryHighlightsCard(
                memoryController: memoryController,
                onOpenMemory: onNavigateToMemory ?? () {},
              );

        return SingleChildScrollView(
          key: const Key('home_screen_scroll_view'),
          padding: const EdgeInsets.fromLTRB(
            CompanionSpacing.lg,
            CompanionSpacing.lg,
            CompanionSpacing.lg,
            kGlobalAskPillBottomInset,
          ),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 1280),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  HomeHeroBannerCard(
                    profileName: _resolveProfileName(),
                    companionName: companionName,
                    isOnline: isOnline,
                    activeModelName: activeModel,
                    moodBadgeText: moodBadge,
                    avatarProvider: _resolveActiveAvatarProvider(),
                    onAskCompanion: onNavigateToChat ?? () {},
                    now: now,
                  ),
                  const SizedBox(height: CompanionSpacing.lg),
                  LayoutBuilder(
                    builder: (context, constraints) {
                      final isTwoColumn = constraints.maxWidth >= 840;
                      if (!isTwoColumn) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            card1,
                            const SizedBox(height: CompanionSpacing.lg),
                            card2,
                            const SizedBox(height: CompanionSpacing.lg),
                            card3,
                            const SizedBox(height: CompanionSpacing.lg),
                            card4,
                          ],
                        );
                      }
                      return Column(
                        children: [
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: card1),
                                const SizedBox(width: CompanionSpacing.lg),
                                Expanded(child: card2),
                              ],
                            ),
                          ),
                          const SizedBox(height: CompanionSpacing.lg),
                          IntrinsicHeight(
                            child: Row(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(child: card3),
                                const SizedBox(width: CompanionSpacing.lg),
                                Expanded(child: card4),
                              ],
                            ),
                          ),
                        ],
                      );
                    },
                  ),
                  const SizedBox(height: CompanionSpacing.lg),
                  HomeQuickActionsStrip(
                    companionName: companionName,
                    onOpenChat: onNavigateToChat ?? () {},
                    onOpenSchedule: onNavigateToSchedule ?? () {},
                    onOpenMemory: onNavigateToMemory ?? () {},
                    onOpenStudio: onNavigateToStudio ?? () {},
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
