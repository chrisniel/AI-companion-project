import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

import 'desktop_profile_controller.dart';
import 'profile_dialogs.dart';

class ProfileAccessCard extends StatelessWidget {
  const ProfileAccessCard({super.key, required this.controller});
  final DesktopProfileController controller;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final ext = Theme.of(context).extension<CompanionThemeExtension>();
          final accent = ext?.accent ?? CompanionColors.lightAccent;
          final warning = ext?.warning ?? CompanionColors.warning;
          final danger = ext?.danger ?? CompanionColors.danger;
          final active = controller.activeProfile;
          final isDefault = active?['is_default'] == true;
          final selected =
              controller.profiles.cast<Map<String, dynamic>?>().firstWhere(
                    (p) => p?['id'] == controller.selectedProfileId,
                    orElse: () => null,
                  );

          return SoftGlassPanel(
            padding: const EdgeInsets.all(CompanionSpacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Profile Access',
                      style: CompanionTypography.titleSmall.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Wrap(
                        alignment: WrapAlignment.end,
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          OutlinedButton.icon(
                            onPressed: controller.busy
                                ? null
                                : () =>
                                    showCreateProfileDialog(context, controller),
                            icon: const Icon(LucideIcons.plus, size: 16),
                            label: const Text('Create Profile'),
                          ),
                          if (controller.activeProfileId != null) ...[
                            OutlinedButton.icon(
                              onPressed: controller.busy
                                  ? null
                                  : () => showRenameProfileDialog(
                                        context,
                                        controller,
                                        profileId: controller.activeProfileId!,
                                        currentName:
                                            controller.activeProfileName ?? '',
                                        isDefault: isDefault,
                                      ),
                              icon: const Icon(LucideIcons.pencil, size: 16),
                              label: const Text('Rename Profile'),
                            ),
                            if (!isDefault)
                              OutlinedButton.icon(
                                onPressed: controller.busy
                                    ? null
                                    : () => showMoveToRecentlyDeletedDialog(
                                          context,
                                          controller,
                                          profileId:
                                              controller.activeProfileId!,
                                          profileName:
                                              controller.activeProfileName ??
                                                  '',
                                        ),
                                icon: const Icon(LucideIcons.trash2, size: 16),
                                label: const Text('Delete Profile'),
                              ),
                            TextButton.icon(
                              onPressed: controller.busy
                                  ? null
                                  : () => controller.lockActiveProfile(),
                              icon: const Icon(LucideIcons.logOut, size: 16),
                              label: const Text('Sign out'),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  'Choose which profile is active. PIN-protected profiles stay locked until unlocked on their device.',
                  style: CompanionTypography.bodySmall.copyWith(
                    color: ext?.textSecondary,
                  ),
                ),
                const SizedBox(height: 12),
                DropdownButton<String>(
                  value: controller.selectedProfileId,
                  isExpanded: true,
                  hint: const Text('Select Profile'),
                  items: controller.profiles
                      .map(
                        (p) => DropdownMenuItem<String>(
                          value: p['id'] as String,
                          enabled: p['status'] == 'active' &&
                              p['pin_protected'] != true,
                          child: Text(
                            '${p['name']}${p['is_default'] == true ? " (Personal / Default)" : ""}${p['pin_protected'] == true ? " (Locked)" : ""}',
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: controller.busy ? null : controller.select,
                ),
                const SizedBox(height: 12),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    FilledButton(
                      onPressed: controller.busy || !controller.canUseSelected
                          ? null
                          : controller.useSelected,
                      child: const Text('Use Profile'),
                    ),
                    TextButton(
                      onPressed: controller.busy ? null : controller.refresh,
                      child: const Text('Refresh requests'),
                    ),
                    if (selected != null &&
                        selected['id'] != controller.activeProfileId) ...[
                      OutlinedButton(
                        onPressed: controller.busy
                            ? null
                            : () => showRenameProfileDialog(
                                  context,
                                  controller,
                                  profileId: selected['id'] as String,
                                  currentName: selected['name'] as String,
                                  isDefault: selected['is_default'] == true,
                                ),
                        child: const Text('Rename Selected'),
                      ),
                      if (selected['is_default'] != true)
                        OutlinedButton(
                          onPressed: controller.busy
                              ? null
                              : () => showMoveToRecentlyDeletedDialog(
                                    context,
                                    controller,
                                    profileId: selected['id'] as String,
                                    profileName: selected['name'] as String,
                                  ),
                          child: const Text('Delete Selected'),
                        ),
                    ],
                  ],
                ),
                const SizedBox(height: 12),
                if (controller.activeProfileId != null) ...[
                  Wrap(
                    spacing: 8,
                    runSpacing: 6,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        'Active Profile: ${controller.activeProfileName ?? controller.activeProfileId}',
                        style: CompanionTypography.bodySmall.copyWith(
                          color: ext?.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      if (isDefault)
                        const CompanionBadge(
                          label: 'Personal / Default',
                          variant: CompanionBadgeVariant.accent,
                          size: CompanionBadgeSize.sm,
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                if (controller.deletedProfiles.isNotEmpty) ...[
                  const Divider(height: 24),
                  Row(
                    children: [
                      Icon(
                        LucideIcons.history,
                        size: 18,
                        color: ext?.textSecondary,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        'Recently Deleted (${controller.deletedProfiles.length})',
                        style: CompanionTypography.bodyMedium.copyWith(
                          color: ext?.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Text(
                    'Profiles remain recoverable for 30 days before permanent removal.',
                    style: CompanionTypography.caption.copyWith(
                      color: ext?.textSecondary,
                    ),
                  ),
                  const SizedBox(height: 8),
                  for (final dp in controller.deletedProfiles)
                    Container(
                      margin: const EdgeInsets.only(bottom: 8),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: ext?.surfaceRecessed ??
                            accent.withValues(alpha: 0.06),
                        borderRadius: CompanionRadius.borderSm,
                        border: Border.all(
                          color: ext?.borderSubtle ??
                              CompanionColors.lightBorderSubtle,
                        ),
                      ),
                      child: Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                dp['name']?.toString() ?? 'Profile',
                                style: CompanionTypography.bodySmall.copyWith(
                                  color: ext?.textPrimary,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 6,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  color: warning.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  DesktopProfileController
                                      .formatRemainingRecovery(
                                    dp['purge_after'],
                                  ),
                                  style: CompanionTypography.caption.copyWith(
                                    color: warning,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Wrap(
                            spacing: 4,
                            runSpacing: 4,
                            children: [
                              TextButton.icon(
                                onPressed: controller.busy
                                    ? null
                                    : () => controller
                                        .restoreProfile(dp['id'] as String),
                                icon: const Icon(
                                  LucideIcons.rotateCcw,
                                  size: 16,
                                ),
                                label: const Text('Restore'),
                              ),
                              TextButton.icon(
                                onPressed: controller.busy
                                    ? null
                                    : () => showPermanentDeleteProfileDialog(
                                          context,
                                          controller,
                                          profileId: dp['id'] as String,
                                          profileName: dp['name'] as String,
                                        ),
                                icon: Icon(
                                  LucideIcons.trash,
                                  size: 16,
                                  color: danger,
                                ),
                                label: Text(
                                  'Permanently Delete',
                                  style: TextStyle(color: danger),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
                Text(
                  'Browser sign-in requests — approve only sites you recognize.',
                  style: CompanionTypography.bodySmall.copyWith(
                    color: ext?.textSecondary,
                  ),
                ),
                for (final request in controller.requests)
                  ListTile(
                    title: Text(
                      '${request['origin']}',
                      style: CompanionTypography.bodySmall.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    subtitle: Text(
                      '${request['request_id']} • expires ${request['expires_at']}',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                      ),
                    ),
                    trailing: TextButton(
                      onPressed: controller.busy ||
                              controller.activeProfileId == null ||
                              controller.activeProfileId !=
                                  controller.selectedProfileId
                          ? null
                          : () => controller
                              .approve(request['request_id'] as String),
                      child: const Text('Approve request'),
                    ),
                  ),
                if (controller.error != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      controller.error!,
                      semanticsLabel: controller.error,
                      style: CompanionTypography.bodySmall.copyWith(
                        color: danger,
                      ),
                    ),
                  ),
              ],
            ),
          );
        },
      );
}
