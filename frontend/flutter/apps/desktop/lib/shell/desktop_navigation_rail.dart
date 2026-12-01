import 'dart:ui' show lerpDouble;

import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../controllers/desktop_settings_controller.dart';
import '../dialogs/desktop_shutdown_dialogs.dart';
import '../features/chat/desktop_chat_controller.dart';
import '../features/profiles/desktop_profile_controller.dart';
import '../features/settings/settings_section.dart';
import '../lifecycle/desktop_lifecycle_coordinator.dart';
import 'desktop_shortcuts_dialog.dart';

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
    this.onOpenShortcutsDialog,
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
  final VoidCallback? onOpenShortcutsDialog;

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
    final borderColor = ext?.surfaceGlassBorder ??
        (isDark
            ? CompanionColors.darkSurfaceGlassBorder
            : CompanionColors.lightSurfaceGlassBorder);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(end: isCollapsed ? 0.0 : 1.0),
      duration: railAnimDuration,
      curve: CompanionMotion.easeOut,
      builder: (context, expandProgress, _) {
        final railWidth = lerpDouble(72.0, 240.0, expandProgress)!;
        final headerShowLabels = expandProgress >= 0.35;
        final headerLabelOpacity =
            ((expandProgress - 0.35) / 0.65).clamp(0.0, 1.0);

        return SizedBox(
          width: railWidth,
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
                      horizontal:
                          lerpDouble(6.0, CompanionSpacing.md, expandProgress)!,
                      vertical: CompanionSpacing.md,
                    ),
                    child: Row(
                      mainAxisAlignment: headerShowLabels
                          ? MainAxisAlignment.spaceBetween
                          : MainAxisAlignment.center,
                      children: [
                        if (headerShowLabels) ...[
                          Container(
                            width: 28,
                            height: 28,
                            decoration: BoxDecoration(
                              color:
                                  (ext?.accent ?? CompanionColors.lightAccent)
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
                            child: ClipRect(
                              child: Opacity(
                                opacity: headerLabelOpacity,
                                child: Text(
                                  'AI Companion',
                                  style:
                                      CompanionTypography.titleSmall.copyWith(
                                    color: ext?.textPrimary,
                                    fontWeight: FontWeight.w700,
                                  ),
                                  maxLines: 1,
                                  softWrap: false,
                                  overflow: TextOverflow.clip,
                                ),
                              ),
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

                // Navigation Destinations
                Expanded(
                  child: ListView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: CompanionSpacing.md,
                    ),
                    children: DesktopNavDestination.values.map((destination) {
                      final isSelected =
                          controller.currentDestination == destination;
                      return _DesktopNavTile(
                        destination: destination,
                        isSelected: isSelected,
                        isCollapsed: isCollapsed,
                        expandProgress: expandProgress,
                        onTap: () => controller.requestDestination(destination),
                      );
                    }).toList(),
                  ),
                ),

                const Divider(height: 1),

                // Rail Footer: Live Runtime Status & Power Actions
                _buildFooter(context, ext, isDark, expandProgress),
              ],
            ),
          ),
        ),
        );
      },
    );
  }

  Widget _buildFooter(
    BuildContext context,
    CompanionThemeExtension? ext,
    bool isDark,
    double expandProgress,
  ) {
    final isTrayAvailable = coordinator?.isTrayAvailable ?? false;

    if (expandProgress < 0.50) {
      final compactOpacity =
          ((0.50 - expandProgress) / 0.50).clamp(0.0, 1.0);
      return ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 58),
        child: Center(
          child: Opacity(
            opacity: compactOpacity,
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: CompanionSpacing.sm,
                vertical: CompanionSpacing.sm,
              ),
              child: _buildPowerMenuButton(context, ext, isDark, isTrayAvailable),
            ),
          ),
        ),
      );
    }

    final expandedOpacity =
        ((expandProgress - 0.50) / 0.50).clamp(0.0, 1.0);
    final accent = ext?.accent ?? CompanionColors.lightAccent;
    final openShortcuts =
        onOpenShortcutsDialog ?? () => showDesktopShortcutsDialog(context);

    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 62),
      child: Center(
        child: Opacity(
          opacity: expandedOpacity,
          child: Padding(
            padding: const EdgeInsets.all(CompanionSpacing.md),
            child: Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withValues(alpha: 0.03)
                    : Colors.black.withValues(alpha: 0.02),
                borderRadius: CompanionRadius.borderMd,
                border: Border.all(
                  color: ext?.borderSubtle ?? Colors.transparent,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Tooltip(
                      message: 'Keyboard & Mouse Shortcuts (Ctrl+/)',
                      child: InkWell(
                        key: const Key('rail_shortcuts_button'),
                        onTap: openShortcuts,
                        borderRadius: CompanionRadius.borderSm,
                        child: Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          child: Row(
                            children: [
                              Icon(
                                LucideIcons.keyboard,
                                size: 15,
                                color: accent,
                              ),
                              const SizedBox(width: CompanionSpacing.xs),
                              Expanded(
                                child: Text(
                                  'Shortcuts',
                                  style: CompanionTypography.caption.copyWith(
                                    color: ext?.textSecondary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                              ),
                              const SizedBox(width: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 5,
                                  vertical: 1,
                                ),
                                decoration: BoxDecoration(
                                  borderRadius: CompanionRadius.borderSm,
                                  border: Border.all(
                                    color: ext?.borderSubtle ?? Colors.transparent,
                                  ),
                                ),
                                child: Text(
                                  '?',
                                  style: CompanionTypography.caption.copyWith(
                                    fontFamily: 'Consolas, monospace',
                                    color: ext?.textMuted,
                                    fontSize: 10,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  _buildPowerMenuButton(context, ext, isDark, isTrayAvailable),
                ],
              ),
            ),
          ),
        ),
      ),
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
    required this.expandProgress,
    required this.onTap,
  });

  final DesktopNavDestination destination;
  final bool isSelected;
  final bool isCollapsed;
  final double expandProgress;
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

    final isSelected = widget.isSelected;
    final isCollapsed = widget.isCollapsed;
    final expandProgress = widget.expandProgress;
    final destination = widget.destination;
    final accent = ext?.accent ?? CompanionColors.lightAccent;

    // Use a single consistent NeumorphicSurface widget across all 4 states so
    // layout height never shifts on hover/press (no 2px vertical jump) and
    // surface decorations interpolate smoothly.
    final NeumorphicSurfaceType surfaceType;
    final Color? backgroundColor;
    final Color borderColor;
    final List<BoxShadow> outerShadows;
    final List<CompanionInnerShadow> innerShadows;
    final Color contentColor;
    final FontWeight fontWeight;

    if (isSelected) {
      surfaceType = NeumorphicSurfaceType.raised;
      backgroundColor = null;
      outerShadows = isDark
          ? (_isHovered
              ? CompanionShadows.darkNavEmbossedHover
              : CompanionShadows.darkNavEmbossed)
          : (_isHovered
              ? CompanionShadows.lightNavEmbossedHover
              : CompanionShadows.lightNavEmbossed);
      innerShadows = const [];
      borderColor = _isFocused
          ? accent
          : (isDark
              ? CompanionColors.darkBorderHighlight
              : CompanionColors.lightBorderHighlight);
      contentColor = accent;
      fontWeight = FontWeight.w600;
    } else if (_isPressed) {
      surfaceType = NeumorphicSurfaceType.pressed;
      backgroundColor = null;
      outerShadows = const [];
      innerShadows = isDark
          ? CompanionInnerShadows.darkNavPressed
          : CompanionInnerShadows.lightNavPressed;
      borderColor = _isFocused
          ? accent
          : (ext?.borderSubtle ?? Colors.transparent);
      contentColor = ext?.textPrimary ?? CompanionColors.lightTextPrimary;
      fontWeight = FontWeight.w500;
    } else if (_isHovered) {
      surfaceType = NeumorphicSurfaceType.recessed;
      backgroundColor = null;
      outerShadows = const [];
      innerShadows = isDark
          ? CompanionInnerShadows.darkNavInset
          : CompanionInnerShadows.lightNavInset;
      borderColor = _isFocused
          ? accent
          : (ext?.borderSubtle ?? Colors.transparent);
      contentColor = ext?.textPrimary ?? CompanionColors.lightTextPrimary;
      fontWeight = FontWeight.w500;
    } else {
      surfaceType = NeumorphicSurfaceType.flat;
      backgroundColor = Colors.transparent;
      outerShadows = const [];
      innerShadows = const [];
      borderColor = _isFocused ? accent : Colors.transparent;
      contentColor = _isFocused
          ? (ext?.textPrimary ?? CompanionColors.lightTextPrimary)
          : (ext?.textSecondary ?? CompanionColors.lightTextSecondary);
      fontWeight = FontWeight.w400;
    }

    final tileSurface = NeumorphicSurface(
      surfaceType: surfaceType,
      backgroundColor: backgroundColor,
      borderRadius: CompanionRadius.borderMd,
      borderWidth: _isFocused ? 2.0 : 1.0,
      borderColor: borderColor,
      outerShadows: outerShadows,
      innerShadows: innerShadows,
      padding: EdgeInsets.symmetric(
        horizontal: lerpDouble(17.5, 14.0, expandProgress)!,
        vertical: 10,
      ),
      margin: const EdgeInsets.symmetric(vertical: 2),
      child: _buildTileContent(
        ext,
        expandProgress,
        contentColor,
        fontWeight,
      ),
    );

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
    double expandProgress,
    Color contentColor,
    FontWeight fontWeight,
  ) {
    final destination = widget.destination;
    final isSelected = widget.isSelected;
    final labelOpacity = ((expandProgress - 0.30) / 0.70).clamp(0.0, 1.0);

    return Row(
      children: [
        Icon(
          isSelected ? destination.activeIcon : destination.icon,
          size: 19,
          color: contentColor,
        ),
        if (expandProgress > 0.01)
          Expanded(
            child: ClipRect(
              child: Opacity(
                opacity: labelOpacity,
                child: Padding(
                  padding: const EdgeInsets.only(left: CompanionSpacing.md),
                  child: Text(
                    destination.label,
                    style: CompanionTypography.bodyMedium.copyWith(
                      color: isSelected ? ext?.textPrimary : contentColor,
                      fontWeight: fontWeight,
                    ),
                    maxLines: 1,
                    softWrap: false,
                    overflow: TextOverflow.clip,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
