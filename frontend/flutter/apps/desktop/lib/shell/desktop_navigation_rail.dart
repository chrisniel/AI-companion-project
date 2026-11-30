import 'package:companion_core/companion_core.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/desktop_settings_controller.dart';
import '../dialogs/desktop_shutdown_dialogs.dart';
import '../features/chat/desktop_chat_controller.dart';
import '../features/profiles/desktop_profile_controller.dart';
import '../features/profiles/profile_selector_header.dart';
import '../features/settings/settings_section.dart';
import '../lifecycle/desktop_lifecycle_coordinator.dart';

enum _RailPowerAction {
  hideToTray,
  lifecycleSettings,
  exitCompanion,
}

class DesktopNavigationRail extends StatelessWidget {
  const DesktopNavigationRail({
    super.key,
    required this.controller,
    this.coordinator,
    this.profileController,
    this.isRuntimeConnected,
    this.connectionStatus,
    this.showHeader = false,
    this.onHideToTrayRequested,
    this.onExitRequested,
    this.onOpenLifecycleSettings,
  });

  final DesktopSettingsController controller;
  final DesktopLifecycleCoordinator? coordinator;
  final DesktopProfileController? profileController;
  final bool? isRuntimeConnected;
  final RuntimeConnectionStatus? connectionStatus;
  final bool showHeader;
  final VoidCallback? onHideToTrayRequested;
  final VoidCallback? onExitRequested;
  final VoidCallback? onOpenLifecycleSettings;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final lowImpactYield = controller.lowImpactVisualYield;
    final railAnimDuration = lowImpactYield
        ? Duration.zero
        : CompanionMotion.resolve(
            CompanionMotion.slow,
            preference: controller.animationPreference,
            disableAnimations: disableAnimations,
          );
    final isCollapsed = controller.isRailCollapsed;
    final borderColor = ext?.surfaceGlassBorder ??
        (isDark
            ? CompanionColors.darkSurfaceGlassBorder
            : CompanionColors.lightSurfaceGlassBorder);

    return AnimatedContainer(
      duration: railAnimDuration,
      curve: CompanionMotion.standard,
      width: isCollapsed ? 72 : 240,
      child: SoftGlassPanel(
        borderRadius: BorderRadius.zero,
        borderWidth: 0,
        lowImpactYield: lowImpactYield,
        padding: EdgeInsets.zero,
        child: DecoratedBox(
          decoration: BoxDecoration(
            border: Border(
              right: BorderSide(color: borderColor, width: 1.0),
            ),
          ),
          child: Column(
            children: [
              if (showHeader) ...[
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isCollapsed ? 6 : CompanionSpacing.md,
                    vertical: CompanionSpacing.md,
                  ),
                  child: Row(
                    mainAxisAlignment: isCollapsed
                        ? MainAxisAlignment.center
                        : MainAxisAlignment.spaceBetween,
                    children: [
                      if (!isCollapsed) ...[
                        Container(
                          width: 28,
                          height: 28,
                          decoration: BoxDecoration(
                            color: (ext?.accent ?? CompanionColors.lightAccent)
                                .withValues(alpha: 0.15),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            LucideIcons.sparkles,
                            size: 16,
                            color: ext?.accent ?? CompanionColors.lightAccent,
                          ),
                        ),
                        const SizedBox(width: CompanionSpacing.sm),
                        Expanded(
                          child: Text(
                            'AI Companion',
                            style: CompanionTypography.titleSmall.copyWith(
                              color: ext?.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      ],
                      IconButton(
                        icon: Icon(
                          isCollapsed
                              ? LucideIcons.chevronRight
                              : LucideIcons.chevronLeft,
                          size: 18,
                          color: ext?.textSecondary,
                        ),
                        tooltip: isCollapsed
                            ? 'Expand Navigation'
                            : 'Collapse Navigation',
                        onPressed: controller.toggleRailCollapsed,
                        splashRadius: 18,
                        padding: EdgeInsets.zero,
                        visualDensity: VisualDensity.compact,
                        constraints:
                            const BoxConstraints(minWidth: 32, minHeight: 32),
                      ),
                    ],
                  ),
                ),
                const Divider(height: 1),
              ],

              // Profile Selector Header preserved in rail
              if (profileController != null) ...[
                ProfileSelectorHeader(
                  controller: profileController!,
                  isCollapsed: isCollapsed,
                  onOpenSettings: () => controller.requestDestination(
                    DesktopNavDestination.settings,
                  ),
                ),
                const Divider(height: 1),
              ],

              // Navigation Destinations
              Expanded(
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    final compactTileMode = constraints.maxWidth < 130;
                    return ListView(
                      padding: EdgeInsets.symmetric(
                        horizontal: compactTileMode ? 6 : CompanionSpacing.sm,
                        vertical: CompanionSpacing.md,
                      ),
                      children: DesktopNavDestination.values.map((destination) {
                        final isSelected =
                            controller.currentDestination == destination;
                        return _DesktopNavTile(
                          destination: destination,
                          isSelected: isSelected,
                          isCollapsed: compactTileMode,
                          onTap: () => controller.requestDestination(destination),
                        );
                      }).toList(),
                    );
                  },
                ),
              ),

              const Divider(height: 1),

              // Rail Footer: Live Runtime Status & Power Actions
              _buildFooter(context, ext, isDark),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFooter(
    BuildContext context,
    CompanionThemeExtension? ext,
    bool isDark,
  ) {
    final isTrayAvailable = coordinator?.isTrayAvailable ?? false;
    final statusInfo = _resolveRuntimeFooterStatus(ext);

    return LayoutBuilder(
      builder: (context, constraints) {
        final compactFooter = constraints.maxWidth < 130;
        if (compactFooter) {
          return Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: CompanionSpacing.sm,
              vertical: CompanionSpacing.sm,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Tooltip(
                  message: statusInfo.label,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Container(
                      width: 10,
                      height: 10,
                      decoration: BoxDecoration(
                        color: statusInfo.color,
                        shape: BoxShape.circle,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: CompanionSpacing.xs),
                _buildPowerMenuButton(context, ext, isDark, isTrayAvailable),
              ],
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.all(CompanionSpacing.md),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : Colors.black.withValues(alpha: 0.02),
              borderRadius: CompanionRadius.borderMd,
              border: Border.all(color: ext?.borderSubtle ?? Colors.transparent),
            ),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: statusInfo.color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: CompanionSpacing.sm),
                Expanded(
                  child: Text(
                    statusInfo.label,
                    style: CompanionTypography.caption.copyWith(
                      color: ext?.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: CompanionSpacing.xs),
                _buildPowerMenuButton(context, ext, isDark, isTrayAvailable),
              ],
            ),
          ),
        );
      },
    );
  }

  ({String label, Color color}) _resolveRuntimeFooterStatus(
    CompanionThemeExtension? ext,
  ) {
    final connected = isRuntimeConnected == true ||
        connectionStatus == RuntimeConnectionStatus.connected;
    if (connected) {
      return (
        label: 'Runtime Connected',
        color: ext?.success ?? CompanionColors.success,
      );
    }

    final isConnecting = connectionStatus == RuntimeConnectionStatus.connecting ||
        connectionStatus == RuntimeConnectionStatus.reconnecting ||
        controller.runtimeProcessState?.status == RuntimeStatus.launching;
    if (isConnecting) {
      return (
        label: 'Connecting...',
        color: ext?.warning ?? CompanionColors.warning,
      );
    }

    if (connectionStatus == RuntimeConnectionStatus.unauthorized ||
        controller.runtimeProcessState?.status ==
            RuntimeStatus.reachableUnauthenticated) {
      return (
        label: 'Auth Required',
        color: ext?.warning ?? CompanionColors.warning,
      );
    }

    return (
      label: 'Runtime Offline',
      color: ext?.danger ?? CompanionColors.danger,
    );
  }

  Widget _buildPowerMenuButton(
    BuildContext context,
    CompanionThemeExtension? ext,
    bool isDark,
    bool isTrayAvailable,
  ) {
    final menuBg = ext?.surfaceElevated ??
        (isDark
            ? CompanionColors.darkSurfaceElevated
            : CompanionColors.lightSurfaceElevated);
    final dangerColor = ext?.danger ?? CompanionColors.danger;

    return PopupMenuButton<_RailPowerAction>(
      key: const Key('rail_power_menu_button'),
      tooltip: 'Window & Companion Actions',
      position: PopupMenuPosition.over,
      offset: const Offset(0, -8),
      color: menuBg,
      shape: RoundedRectangleBorder(
        borderRadius: CompanionRadius.borderMd,
        side: BorderSide(
          color: ext?.borderSubtle ?? (isDark ? Colors.white12 : Colors.black12),
        ),
      ),
      onSelected: (action) => _handlePowerAction(context, action, isTrayAvailable),
      itemBuilder: (popupContext) => <PopupMenuEntry<_RailPowerAction>>[
        PopupMenuItem<_RailPowerAction>(
          value: _RailPowerAction.hideToTray,
          enabled: isTrayAvailable,
          child: Row(
            children: [
              Icon(
                LucideIcons.panelBottomClose,
                size: 17,
                color: isTrayAvailable ? ext?.textPrimary : ext?.textMuted,
              ),
              const SizedBox(width: CompanionSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Minimize to System Tray',
                      style: CompanionTypography.bodySmall.copyWith(
                        color: isTrayAvailable ? ext?.textPrimary : ext?.textMuted,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      isTrayAvailable
                          ? 'Keep alarms & runtime active'
                          : 'System tray unavailable',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textMuted,
                        fontSize: 11,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        PopupMenuItem<_RailPowerAction>(
          value: _RailPowerAction.lifecycleSettings,
          child: Row(
            children: [
              Icon(
                LucideIcons.slidersHorizontal,
                size: 17,
                color: ext?.textPrimary,
              ),
              const SizedBox(width: CompanionSpacing.sm),
              Expanded(
                child: Text(
                  'Close & Startup Settings...',
                  style: CompanionTypography.bodySmall.copyWith(
                    color: ext?.textPrimary,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
        ),
        const PopupMenuDivider(height: 8),
        PopupMenuItem<_RailPowerAction>(
          value: _RailPowerAction.exitCompanion,
          child: Row(
            children: [
              Icon(
                LucideIcons.power,
                size: 17,
                color: dangerColor,
              ),
              const SizedBox(width: CompanionSpacing.sm),
              Expanded(
                child: Text(
                  'Exit Companion',
                  style: CompanionTypography.bodySmall.copyWith(
                    color: dangerColor,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: isDark
              ? Colors.white.withValues(alpha: 0.06)
              : Colors.black.withValues(alpha: 0.04),
          borderRadius: CompanionRadius.borderSm,
          border: Border.all(
            color: ext?.borderSubtle ??
                (isDark ? Colors.white12 : Colors.black12),
          ),
        ),
        child: Icon(
          LucideIcons.power,
          size: 16,
          color: ext?.textPrimary ?? (isDark ? Colors.white : Colors.black87),
        ),
      ),
    );
  }

  Future<void> _handlePowerAction(
    BuildContext context,
    _RailPowerAction action,
    bool isTrayAvailable,
  ) async {
    switch (action) {
      case _RailPowerAction.hideToTray:
        if (!isTrayAvailable) return;
        if (onHideToTrayRequested != null) {
          onHideToTrayRequested!();
        } else {
          await coordinator?.hideToTray();
        }
        return;
      case _RailPowerAction.lifecycleSettings:
        if (onOpenLifecycleSettings != null) {
          onOpenLifecycleSettings!();
        } else {
          await controller.requestOpenSettingsSection(
            SettingsSectionId.general,
          );
        }
        return;
      case _RailPowerAction.exitCompanion:
        if (onExitRequested != null) {
          onExitRequested!();
          return;
        }
        final confirmed =
            await DesktopShutdownDialogs.showExitConfirmationDialog(context);
        if (confirmed) {
          coordinator?.handleExitRequested();
        }
        return;
    }
  }
}

class _DesktopNavTile extends StatefulWidget {
  const _DesktopNavTile({
    required this.destination,
    required this.isSelected,
    required this.isCollapsed,
    required this.onTap,
  });

  final DesktopNavDestination destination;
  final bool isSelected;
  final bool isCollapsed;
  final VoidCallback onTap;

  @override
  State<_DesktopNavTile> createState() => _DesktopNavTileState();
}

class _DesktopNavTileState extends State<_DesktopNavTile> {
  bool _isHovered = false;
  bool _isPressed = false;
  bool _isFocused = false;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnimations = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    final duration = CompanionMotion.resolve(
      CompanionMotion.normal,
      preference: ext?.animationPreference ?? AnimationPreference.fluid,
      disableAnimations: disableAnimations,
    );

    final isSelected = widget.isSelected;
    final isCollapsed = widget.isCollapsed;
    final destination = widget.destination;
    final accent = ext?.accent ?? CompanionColors.lightAccent;

    Widget tileSurface;
    Color contentColor;

    if (isSelected) {
      final outerShadows = isDark
          ? (_isHovered
              ? CompanionShadows.darkNavEmbossedHover
              : CompanionShadows.darkNavEmbossed)
          : (_isHovered
              ? CompanionShadows.lightNavEmbossedHover
              : CompanionShadows.lightNavEmbossed);
      final borderColor = _isFocused
          ? accent
          : (isDark
              ? CompanionColors.darkBorderHighlight
              : CompanionColors.lightBorderHighlight);

      contentColor = accent;

      tileSurface = NeumorphicSurface(
        surfaceType: NeumorphicSurfaceType.raised,
        borderRadius: CompanionRadius.borderMd,
        borderWidth: _isFocused ? 2.0 : 1.0,
        borderColor: borderColor,
        outerShadows: outerShadows,
        padding: EdgeInsets.symmetric(
          horizontal: isCollapsed ? 10 : 14,
          vertical: 10,
        ),
        margin: const EdgeInsets.symmetric(vertical: 2),
        child: _buildTileContent(
          ext,
          isDark,
          isCollapsed,
          contentColor,
          FontWeight.w600,
        ),
      );
    } else if (_isPressed) {
      contentColor = ext?.textPrimary ?? CompanionColors.lightTextPrimary;

      tileSurface = NeumorphicSurface(
        surfaceType: NeumorphicSurfaceType.pressed,
        borderRadius: CompanionRadius.borderMd,
        borderWidth: _isFocused ? 2.0 : 1.0,
        borderColor: _isFocused ? accent : ext?.borderSubtle,
        innerShadows: isDark
            ? CompanionInnerShadows.darkNavPressed
            : CompanionInnerShadows.lightNavPressed,
        padding: EdgeInsets.symmetric(
          horizontal: isCollapsed ? 10 : 14,
          vertical: 10,
        ),
        margin: const EdgeInsets.symmetric(vertical: 2),
        child: _buildTileContent(
          ext,
          isDark,
          isCollapsed,
          contentColor,
          FontWeight.w500,
        ),
      );
    } else if (_isHovered) {
      contentColor = ext?.textPrimary ?? CompanionColors.lightTextPrimary;

      tileSurface = NeumorphicSurface(
        surfaceType: NeumorphicSurfaceType.recessed,
        borderRadius: CompanionRadius.borderMd,
        borderWidth: _isFocused ? 2.0 : 1.0,
        borderColor: _isFocused ? accent : ext?.borderSubtle,
        innerShadows: isDark
            ? CompanionInnerShadows.darkNavInset
            : CompanionInnerShadows.lightNavInset,
        padding: EdgeInsets.symmetric(
          horizontal: isCollapsed ? 10 : 14,
          vertical: 10,
        ),
        margin: const EdgeInsets.symmetric(vertical: 2),
        child: _buildTileContent(
          ext,
          isDark,
          isCollapsed,
          contentColor,
          FontWeight.w500,
        ),
      );
    } else {
      contentColor = _isFocused
          ? (ext?.textPrimary ?? CompanionColors.lightTextPrimary)
          : (ext?.textSecondary ?? CompanionColors.lightTextSecondary);

      tileSurface = AnimatedContainer(
        duration: duration,
        curve: CompanionMotion.easeOut,
        padding: EdgeInsets.symmetric(
          horizontal: isCollapsed ? 10 : 14,
          vertical: 10,
        ),
        margin: const EdgeInsets.symmetric(vertical: 2),
        decoration: BoxDecoration(
          borderRadius: CompanionRadius.borderMd,
          color: Colors.transparent,
          border: _isFocused
              ? Border.all(color: accent, width: 2.0)
              : Border.all(color: Colors.transparent, width: 1.0),
        ),
        child: _buildTileContent(
          ext,
          isDark,
          isCollapsed,
          contentColor,
          FontWeight.w400,
        ),
      );
    }

    Widget tile = FocusableActionDetector(
      mouseCursor: SystemMouseCursors.click,
      onShowHoverHighlight: (hovered) {
        if (_isHovered != hovered) {
          setState(() {
            _isHovered = hovered;
            if (!hovered) _isPressed = false;
          });
        }
      },
      onShowFocusHighlight: (focused) {
        if (_isFocused != focused) {
          setState(() => _isFocused = focused);
        }
      },
      shortcuts: const {
        SingleActivator(LogicalKeyboardKey.enter): ActivateIntent(),
        SingleActivator(LogicalKeyboardKey.space): ActivateIntent(),
      },
      actions: {
        ActivateIntent: CallbackAction<ActivateIntent>(
          onInvoke: (_) {
            widget.onTap();
            return null;
          },
        ),
      },
      child: Semantics(
        button: true,
        selected: isSelected,
        label: destination.label,
        child: Listener(
          onPointerDown: (_) => setState(() => _isPressed = true),
          onPointerUp: (_) => setState(() => _isPressed = false),
          onPointerCancel: (_) => setState(() => _isPressed = false),
          child: GestureDetector(
            onTap: widget.onTap,
            behavior: HitTestBehavior.opaque,
            child: tileSurface,
          ),
        ),
      ),
    );

    if (isCollapsed) {
      return Tooltip(
        message: destination.label,
        waitDuration: const Duration(milliseconds: 300),
        child: tile,
      );
    }

    return tile;
  }

  Widget _buildTileContent(
    CompanionThemeExtension? ext,
    bool isDark,
    bool isCollapsed,
    Color contentColor,
    FontWeight fontWeight,
  ) {
    final destination = widget.destination;
    final isSelected = widget.isSelected;

    return Row(
      mainAxisAlignment:
          isCollapsed ? MainAxisAlignment.center : MainAxisAlignment.start,
      children: [
        Icon(
          isSelected ? destination.activeIcon : destination.icon,
          size: 19,
          color: contentColor,
        ),
        if (!isCollapsed) ...[
          const SizedBox(width: CompanionSpacing.md),
          Expanded(
            child: Text(
              destination.label,
              style: CompanionTypography.bodyMedium.copyWith(
                color: isSelected ? ext?.textPrimary : contentColor,
                fontWeight: fontWeight,
              ),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
            ),
          ),
        ],
      ],
    );
  }
}
