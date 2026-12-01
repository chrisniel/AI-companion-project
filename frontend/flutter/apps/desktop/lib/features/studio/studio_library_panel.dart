import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

import 'desktop_studio_controller.dart';

/// Right-hand Character Roster panel displayed in Studio Showcase Mode (default).
///
/// Clicking any entry previews it cleanly on the center showcase stage; users
/// intentionally enter Customization / Creation mode via `Edit` or `+ New` /
/// `Create from Template`.
class StudioLibraryPanel extends StatelessWidget {
  const StudioLibraryPanel({
    super.key,
    required this.controller,
    required this.onSelectTemplate,
    required this.onCreateFromTemplate,
    required this.onSelectInstance,
    required this.onSelectNeutral,
    required this.onEnterEdit,
    required this.onActivateInstance,
    required this.onResetNeutral,
  });

  final DesktopStudioController controller;
  final ValueChanged<CharacterTemplateOut> onSelectTemplate;
  final ValueChanged<CharacterTemplateOut> onCreateFromTemplate;
  final ValueChanged<CharacterInstanceOut> onSelectInstance;
  final VoidCallback onSelectNeutral;
  final VoidCallback onEnterEdit;
  final ValueChanged<String> onActivateInstance;
  final VoidCallback onResetNeutral;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;

    final activeInstances = controller.instances
        .where((i) => i.status == 'active' && !i.isLegacyPlaceholder)
        .toList();
    final archivedInstances = controller.instances
        .where((i) => i.status == 'archived' || i.isLegacyPlaceholder)
        .toList();

    return SoftGlassPanel(
      padding: const EdgeInsets.symmetric(horizontal: 14.0, vertical: 14.0),
      borderRadius: CompanionRadius.borderXl,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Header + "+ New" quick create action
          Row(
            children: [
              Icon(LucideIcons.users, size: 18, color: accent),
              const SizedBox(width: 8.0),
              Expanded(
                child: Text(
                  'Character Roster',
                  style: CompanionTypography.titleMedium.copyWith(
                    color: ext?.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              if (controller.templates.isNotEmpty)
                CompanionButton(
                  key: const Key('studio_roster_new_button'),
                  size: CompanionButtonSize.sm,
                  variant: CompanionButtonVariant.secondary,
                  leftIcon: const Icon(LucideIcons.plus),
                  onPressed: controller.isMutating
                      ? null
                      : () => onCreateFromTemplate(controller.templates.first),
                  child: const Text('New'),
                ),
            ],
          ),
          const SizedBox(height: 12.0),

          // Scrollable roster list
          Expanded(
            child: ListView(
              children: [
                // 1. MY CHARACTERS (INSTANCES)
                _buildSectionHeader(
                  context,
                  'My Characters (${activeInstances.length})',
                ),
                const SizedBox(height: 6.0),
                if (activeInstances.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 8.0,
                      horizontal: 4.0,
                    ),
                    child: Text(
                      'No custom characters yet. Select a template below to preview or create one.',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                      ),
                    ),
                  )
                else
                  ...activeInstances.map((inst) {
                    final isSelected = !controller.isNeutralSelected &&
                        controller.draft != null &&
                        !controller.draft!.isNew &&
                        controller.draft!.instanceId == inst.id;
                    final isActive = controller.activeInstanceId == inst.id;
                    return _buildItemCard(
                      context: context,
                      title: inst.name,
                      subtitle: inst.summary.isNotEmpty
                          ? inst.summary
                          : (inst.presetId ?? 'Custom'),
                      badge: isActive
                          ? 'Active in Chat'
                          : (inst.presetId != null
                              ? _formatPresetLabel(inst.presetId!)
                              : null),
                      badgeIsSuccess: isActive,
                      icon: LucideIcons.sparkles,
                      avatarProvider: controller.resolveCharacterIconProvider(
                        instanceId: inst.id,
                        fallbackAsset: inst.avatarAsset,
                      ),
                      isSelected: isSelected,
                      onTap: () => onSelectInstance(inst),
                    );
                  }),

                const SizedBox(height: 14.0),

                // 2. SYSTEM FALLBACK
                _buildSectionHeader(context, 'Built-in Default'),
                const SizedBox(height: 6.0),
                _buildItemCard(
                  context: context,
                  title: controller.neutral?.name ?? 'Neutral Assistant',
                  subtitle: controller.neutral?.summary ??
                      'Unmodulated impartial assistant',
                  badge: controller.isNeutralActive ? 'Active in Chat' : null,
                  badgeIsSuccess: controller.isNeutralActive,
                  icon: LucideIcons.shield,
                  isSelected: controller.isNeutralSelected,
                  onTap: onSelectNeutral,
                ),

                const SizedBox(height: 14.0),

                // 3. STARTER TEMPLATES (Preview-first in Showcase Mode)
                _buildSectionHeader(context, 'Starter Templates'),
                const SizedBox(height: 6.0),
                ...controller.templates.map((tmpl) {
                  final isSelected = !controller.isNeutralSelected &&
                      controller.draft != null &&
                      controller.draft!.isNew &&
                      controller.draft!.sourceTemplateId == tmpl.id;
                  return _buildItemCard(
                    context: context,
                    title: tmpl.name,
                    subtitle: tmpl.summary,
                    badge: tmpl.defaultPresetId != null
                        ? _formatPresetLabel(tmpl.defaultPresetId!)
                        : null,
                    icon: LucideIcons.user,
                    isSelected: isSelected,
                    onTap: () => onSelectTemplate(tmpl),
                  );
                }),

                const SizedBox(height: 14.0),

                // 4. ARCHIVED / LEGACY SECTION
                InkWell(
                  onTap: controller.toggleShowArchived,
                  borderRadius: CompanionRadius.borderMd,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: 6.0,
                      horizontal: 4.0,
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Expanded(
                          child: Text(
                            'Archived / Legacy (${archivedInstances.length})',
                            style: CompanionTypography.caption.copyWith(
                              color: ext?.textSecondary,
                              fontWeight: FontWeight.w600,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        Icon(
                          controller.showArchived
                              ? LucideIcons.chevronUp
                              : LucideIcons.chevronDown,
                          size: 16,
                          color: ext?.textSecondary,
                        ),
                      ],
                    ),
                  ),
                ),
                if (controller.showArchived) ...[
                  const SizedBox(height: 6.0),
                  if (archivedInstances.isEmpty)
                    Padding(
                      padding: const EdgeInsets.all(8.0),
                      child: Text(
                        'No archived characters.',
                        style: CompanionTypography.caption.copyWith(
                          color: ext?.textSecondary,
                        ),
                      ),
                    )
                  else
                    ...archivedInstances.map((inst) {
                      final isSelected = !controller.isNeutralSelected &&
                          controller.draft != null &&
                          !controller.draft!.isNew &&
                          controller.draft!.instanceId == inst.id;
                      return _buildItemCard(
                        context: context,
                        title: inst.name,
                        subtitle: inst.isLegacyPlaceholder
                            ? 'Historical placeholder'
                            : 'Archived',
                        badge: inst.isLegacyPlaceholder ? 'Legacy' : 'Archived',
                        icon: LucideIcons.archive,
                        isSelected: isSelected,
                        onTap: () => onSelectInstance(inst),
                      );
                    }),
                ],
              ],
            ),
          ),

          const SizedBox(height: 10.0),

          // Pinned Contextual Roster Actions Footer
          _buildRosterFooter(context, ext),
        ],
      ),
    );
  }

  Widget _buildRosterFooter(
    BuildContext context,
    CompanionThemeExtension? ext,
  ) {
    final isReady =
        controller.sessionStatus == StudioSessionStatus.authenticatedReady;
    final canMutate = !controller.isMutating && isReady;

    if (controller.isNeutralSelected) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          NeumorphicButton(
            key: const Key('studio_roster_activate_neutral_button'),
            onPressed: (controller.isNeutralActive || !canMutate)
                ? null
                : onResetNeutral,
            icon: const Icon(LucideIcons.shieldCheck, size: 15),
            child: Text(
              controller.isNeutralActive
                  ? 'Active in Chat'
                  : 'Set Active in Chat',
            ),
          ),
          const SizedBox(height: 4.0),
          Text(
            'System baseline cannot be modified (D11 read-only).',
            style: CompanionTypography.caption.copyWith(
              color: ext?.textMuted,
              fontSize: 10.5,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      );
    }

    final draft = controller.draft;
    if (draft == null) {
      return const SizedBox.shrink();
    }

    if (draft.isNew) {
      final matchingTemplate = controller.templates
          .where((t) => t.id == draft.sourceTemplateId)
          .firstOrNull;
      return NeumorphicButton(
        key: const Key('studio_create_from_template_button'),
        onPressed: (canMutate && matchingTemplate != null)
            ? () => onCreateFromTemplate(matchingTemplate)
            : null,
        icon: const Icon(LucideIcons.plus, size: 15),
        child: const Text('Create from Template'),
      );
    }

    if (draft.isLegacyPlaceholder) {
      return NeumorphicButton(
        key: const Key('studio_roster_inspect_legacy_button'),
        onPressed: onEnterEdit,
        icon: const Icon(LucideIcons.eye, size: 15),
        child: const Text('Inspect Details (Read-Only)'),
      );
    }

    final isActive =
        draft.instanceId != null && draft.instanceId == controller.activeInstanceId;

    return Row(
      children: [
        Expanded(
          child: NeumorphicButton(
            key: const Key('studio_roster_edit_button'),
            onPressed: onEnterEdit,
            icon: const Icon(LucideIcons.pencil, size: 15),
            child: const Text('Edit'),
          ),
        ),
        if (draft.instanceId != null) ...[
          const SizedBox(width: 8.0),
          Expanded(
            child: NeumorphicButton(
              key: const Key('studio_roster_set_active_button'),
              selected: isActive,
              onPressed: (!canMutate || isActive)
                  ? null
                  : () => onActivateInstance(draft.instanceId!),
              icon: Icon(
                isActive ? LucideIcons.check : LucideIcons.sparkles,
                size: 15,
              ),
              child: Text(isActive ? 'Active in Chat' : 'Set Active'),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildSectionHeader(BuildContext context, String title) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    return Text(
      title,
      style: CompanionTypography.caption.copyWith(
        color: ext?.textSecondary,
        fontWeight: FontWeight.w600,
        letterSpacing: 0.5,
      ),
    );
  }

  Widget _buildItemCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    String? badge,
    bool badgeIsSuccess = false,
    required IconData icon,
    ImageProvider<Object>? avatarProvider,
    required bool isSelected,
    required VoidCallback onTap,
  }) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = ext?.accent ?? CompanionColors.lightAccent;

    final baseBg = isDark
        ? (ext?.surfaceElevated ?? const Color(0xFF1E293B))
            .withValues(alpha: 0.72)
        : (ext?.surfaceRecessed ?? const Color(0xFFF1F5F9))
            .withValues(alpha: 0.85);

    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: Material(
        color: isSelected ? accent.withValues(alpha: 0.16) : baseBg,
        borderRadius: CompanionRadius.borderMd,
        child: InkWell(
          onTap: onTap,
          borderRadius: CompanionRadius.borderMd,
          child: Container(
            padding: const EdgeInsets.symmetric(
              horizontal: 10.0,
              vertical: 8.0,
            ),
            decoration: BoxDecoration(
              borderRadius: CompanionRadius.borderMd,
              border: Border.all(
                color: isSelected
                    ? accent
                    : (ext?.borderSubtle ?? Colors.transparent),
                width: isSelected ? 1.5 : 1.0,
              ),
            ),
            child: Row(
              children: [
                if (avatarProvider != null)
                  Container(
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isSelected
                            ? accent
                            : (ext?.borderSubtle ?? Colors.transparent),
                      ),
                    ),
                    child: ClipOval(
                      child: Image(
                        image: avatarProvider,
                        width: 24,
                        height: 24,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Icon(
                          icon,
                          size: 14,
                          color: isSelected ? accent : ext?.textSecondary,
                        ),
                      ),
                    ),
                  )
                else
                  Icon(
                    icon,
                    size: 18,
                    color: isSelected ? accent : ext?.textSecondary,
                  ),
                const SizedBox(width: 8.0),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: CompanionTypography.bodyMedium.copyWith(
                                color: ext?.textPrimary,
                                fontWeight: isSelected
                                    ? FontWeight.w600
                                    : FontWeight.w500,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (badge != null) ...[
                            const SizedBox(width: 6.0),
                            CompanionBadge(
                              label: badge,
                              variant: badgeIsSuccess
                                  ? CompanionBadgeVariant.success
                                  : CompanionBadgeVariant.accent,
                              size: CompanionBadgeSize.sm,
                            ),
                          ],
                        ],
                      ),
                      if (subtitle.isNotEmpty)
                        Text(
                          subtitle,
                          style: CompanionTypography.caption.copyWith(
                            color: ext?.textSecondary,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  static String _formatPresetLabel(String id) {
    switch (id) {
      case 'warm_companion':
        return 'Warm';
      case 'playful':
      case 'playful_banter':
        return 'Playful';
      case 'formal_advisor':
        return 'Advisor';
      case 'tsundere':
        return 'Tsundere';
      case 'kuudere':
        return 'Kuudere';
      case 'dandere':
        return 'Dandere';
      case 'yandere':
        return 'Yandere';
      case 'custom':
        return 'Custom';
      default:
        return id;
    }
  }
}
