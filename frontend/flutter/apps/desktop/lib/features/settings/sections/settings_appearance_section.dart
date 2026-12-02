import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../controllers/desktop_settings_controller.dart';
import '../../../platform/windows_shell_adapter.dart';
import '../../../shell/companion_toast_overlay.dart';
import '../widgets/companion_color_wheel_picker.dart';
import '../widgets/settings_sub_tab_bar.dart';
import 'live_appearance_preview.dart';

enum _AppearanceSubTab { theme, backdrop, text, motion }

/// Full 8-section Web-parity Appearance & Visual Styling configuration view.
class SettingsAppearanceSection extends StatefulWidget {
  const SettingsAppearanceSection({
    super.key,
    required this.controller,
    this.shellAdapter,
  });

  final DesktopSettingsController controller;
  final DesktopShellAdapter? shellAdapter;

  @override
  State<SettingsAppearanceSection> createState() =>
      _SettingsAppearanceSectionState();
}

class _SettingsAppearanceSectionState extends State<SettingsAppearanceSection> {
  _AppearanceSubTab _activeTab = _AppearanceSubTab.theme;
  String _presetCategory = 'dark';
  bool _categoryInitialized = false;
  bool _customAccentExpanded = false;
  String? _imageErrorText;

  late final TextEditingController _accentHexController;
  late final TextEditingController _solidHexController;
  late final TextEditingController _gradPrimaryController;
  late final TextEditingController _gradSecondaryController;
  late final TextEditingController _gradTertiaryController;

  @override
  void initState() {
    super.initState();
    final cfg = widget.controller.appearanceConfig;
    _customAccentExpanded = cfg.customAccentColor != null;
    _accentHexController = TextEditingController(
      text: _toHex(cfg.customAccentColor ?? cfg.accentPreset.primary),
    );
    _solidHexController = TextEditingController(
      text: _toHex(cfg.backgroundSettings.solidColor),
    );
    _gradPrimaryController = TextEditingController(
      text: _toHex(cfg.backgroundSettings.gradientPrimary),
    );
    _gradSecondaryController = TextEditingController(
      text: _toHex(cfg.backgroundSettings.gradientSecondary),
    );
    _gradTertiaryController = TextEditingController(
      text: _toHex(cfg.backgroundSettings.gradientTertiary),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_categoryInitialized) {
      _presetCategory =
          Theme.of(context).brightness == Brightness.dark ? 'dark' : 'light';
      _categoryInitialized = true;
    }
  }

  @override
  void dispose() {
    _accentHexController.dispose();
    _solidHexController.dispose();
    _gradPrimaryController.dispose();
    _gradSecondaryController.dispose();
    _gradTertiaryController.dispose();
    super.dispose();
  }

  static String _toHex(Color color) {
    final rgb = color.toARGB32() & 0x00FFFFFF;
    return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
  }

  static Color? _parseHex(String raw) {
    var cleaned = raw.trim().toUpperCase();
    if (cleaned.startsWith('#')) {
      cleaned = cleaned.substring(1);
    }
    if (!RegExp(r'^[0-9A-F]{6}$').hasMatch(cleaned)) {
      return null;
    }
    return Color(int.parse('FF$cleaned', radix: 16));
  }

  Future<void> _handlePickCustomImage() async {
    final adapter = widget.shellAdapter;
    if (adapter == null) {
      setState(() {
        _imageErrorText = 'File picker is unavailable in this session.';
      });
      return;
    }

    final picked = await adapter.pickImageFiles(
      title: 'Select Background Wallpaper Image',
      allowMultiple: false,
    );
    if (!mounted || picked.isEmpty) return;

    final chosenPath = picked.first;
    final validated = validateCustomWallpaperPath(chosenPath);
    if (validated == null) {
      setState(() {
        _imageErrorText =
            'Selected file must be a local .png, .jpg, .jpeg, .webp, or .bmp image under 20 MB.';
      });
      return;
    }

    setState(() => _imageErrorText = null);
    final current = widget.controller.backgroundSettings;
    widget.controller.updateBackgroundSettings(
      current.copyWith(
        type: BackgroundType.custom,
        customImagePath: validated,
        clearCustomSampleId: true,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ctrl = widget.controller;
    final cfg = ctrl.appearanceConfig;
    final bg = cfg.backgroundSettings;
    final glass = cfg.glassSettings;
    final accent = ext?.accent ?? CompanionColors.lightAccent;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        // 1. Top Appearance Sub-Tabs + Right-Aligned Reset to Defaults (Option A)
        Wrap(
          spacing: CompanionSpacing.md,
          runSpacing: CompanionSpacing.sm,
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            SettingsSubTabBar<_AppearanceSubTab>(
              selected: _activeTab,
              onChanged: (tab) => setState(() => _activeTab = tab),
              items: const [
                SettingsSubTabItem(
                  value: _AppearanceSubTab.theme,
                  label: 'Theme',
                  icon: LucideIcons.palette,
                  buttonKey: Key('appearance_tab_theme'),
                ),
                SettingsSubTabItem(
                  value: _AppearanceSubTab.backdrop,
                  label: 'Backdrop & Glass',
                  icon: LucideIcons.layers,
                  buttonKey: Key('appearance_tab_backdrop'),
                ),
                SettingsSubTabItem(
                  value: _AppearanceSubTab.text,
                  label: 'Text & Layout',
                  icon: LucideIcons.type,
                  buttonKey: Key('appearance_tab_text'),
                ),
                SettingsSubTabItem(
                  value: _AppearanceSubTab.motion,
                  label: 'Motion & Effects',
                  icon: LucideIcons.sparkles,
                  buttonKey: Key('appearance_tab_motion'),
                ),
              ],
            ),
            CompanionButton(
              key: const Key('appearance_reset_button'),
              variant: CompanionButtonVariant.ghost,
              size: CompanionButtonSize.sm,
              leftIcon: const Icon(LucideIcons.rotateCcw, size: 14),
              onPressed: () => _confirmResetAppearance(context, ctrl),
              child: const Text('Reset to Defaults'),
            ),
          ],
        ),
        const SizedBox(height: CompanionSpacing.md),

        // 2. Live Appearance & Glass Preview (collapsed 1-row summary bar by default)
        LiveAppearancePreview(controller: ctrl),
        const SizedBox(height: CompanionSpacing.lg),

        if (_activeTab == _AppearanceSubTab.theme) ...[
          // Color Mode Selection (System / Light / Dark)
          CompanionCard(
            variant: CompanionCardVariant.raised,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      isDark ? LucideIcons.moon : LucideIcons.sun,
                      size: 16,
                      color: accent,
                    ),
                    const SizedBox(width: CompanionSpacing.sm),
                    Expanded(
                      child: Text(
                        'Color Mode',
                        style: CompanionTypography.titleSmall.copyWith(
                          color: ext?.textPrimary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: CompanionSpacing.xs),
                Text(
                  'Switch between Light high-contrast neutrals, Dark OLED slate, or automatic OS synchronization.',
                  style: CompanionTypography.caption.copyWith(
                    color: ext?.textSecondary,
                  ),
                ),
                const SizedBox(height: CompanionSpacing.md),
                NeumorphicSegmentedControl<ThemeMode>(
                  selected: ctrl.themeMode,
                  onChanged: (mode) {
                    ctrl.setThemeMode(mode);
                    if (mode == ThemeMode.light) {
                      setState(() => _presetCategory = 'light');
                    } else if (mode == ThemeMode.dark) {
                      setState(() => _presetCategory = 'dark');
                    }
                  },
                  segments: const [
                    NeumorphicSegment(
                      value: ThemeMode.system,
                      label: 'System',
                      icon: LucideIcons.laptop,
                    ),
                    NeumorphicSegment(
                      value: ThemeMode.light,
                      label: 'Light',
                      icon: LucideIcons.sun,
                    ),
                    NeumorphicSegment(
                      value: ThemeMode.dark,
                      label: 'Dark',
                      icon: LucideIcons.moon,
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: CompanionSpacing.lg),
          _buildAccentSection(context, ext, isDark, ctrl, cfg, accent),
        ] else if (_activeTab == _AppearanceSubTab.backdrop) ...[
          _buildBackgroundSection(context, ext, isDark, ctrl, bg, accent),
          const SizedBox(height: CompanionSpacing.lg),
          _buildGlassSection(context, ext, isDark, ctrl, glass, accent),
        ] else if (_activeTab == _AppearanceSubTab.text) ...[
          _buildTextSizeSection(context, ext, ctrl, cfg, accent),
          const SizedBox(height: CompanionSpacing.lg),
          _buildDensitySection(context, ext, ctrl, cfg, accent),
        ] else ...[
          _buildEffectIntensitySection(context, ext, ctrl, cfg, accent),
          const SizedBox(height: CompanionSpacing.lg),
          _buildAnimationsSection(context, ext, ctrl, cfg, accent),
        ],
      ],
    );
  }

  Future<void> _confirmResetAppearance(
    BuildContext context,
    DesktopSettingsController ctrl,
  ) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Reset Appearance?'),
        content: const Text(
          'Restore theme, accent color, wallpaper, frosted glass, text size, and motion settings back to their defaults.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            key: const Key('appearance_reset_confirm_button'),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;
    ctrl.resetAppearanceSettings();
    final defaults = ctrl.appearanceConfig;
    _accentHexController.text = _toHex(
      defaults.customAccentColor ?? defaults.accentPreset.primary,
    );
    _solidHexController.text = _toHex(defaults.backgroundSettings.solidColor);
    _gradPrimaryController.text =
        _toHex(defaults.backgroundSettings.gradientPrimary);
    _gradSecondaryController.text =
        _toHex(defaults.backgroundSettings.gradientSecondary);
    _gradTertiaryController.text =
        _toHex(defaults.backgroundSettings.gradientTertiary);
    setState(() {
      _imageErrorText = null;
      _customAccentExpanded = false;
    });
    if (!context.mounted) return;
    CompanionToastScope.maybeOf(context)?.show(
      title: 'Appearance reset',
      message: 'Appearance settings restored to defaults.',
      severity: CompanionToastSeverity.success,
    );
  }

  Widget _buildBackgroundSection(
    BuildContext context,
    CompanionThemeExtension? ext,
    bool isDark,
    DesktopSettingsController ctrl,
    CompanionBackgroundSettings bg,
    Color accent,
  ) {
    final presets = _presetCategory == 'light'
        ? BuiltinBackgroundPreset.lightPresets
        : BuiltinBackgroundPreset.darkPresets;

    return CompanionCard(
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.image, size: 16, color: accent),
              const SizedBox(width: CompanionSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Application Background',
                      style: CompanionTypography.titleSmall.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Atmospheric canvas rendered behind frosted glass surfaces across all workspaces.',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              CompanionButton(
                variant: CompanionButtonVariant.ghost,
                size: CompanionButtonSize.sm,
                leftIcon: const Icon(LucideIcons.refreshCw),
                onPressed: () {
                  ctrl.resetBackgroundSettings(isDark: isDark);
                  setState(() => _imageErrorText = null);
                },
                child: const Text('Reset Background'),
              ),
            ],
          ),
          const SizedBox(height: CompanionSpacing.md),

          // Source tabs
          NeumorphicSegmentedControl<BackgroundType>(
            selected: bg.type,
            onChanged: (nextType) {
              ctrl.updateBackgroundSettings(bg.copyWith(type: nextType));
            },
            segments: const [
              NeumorphicSegment(
                value: BackgroundType.builtin,
                label: 'Built-in Presets',
                icon: LucideIcons.sparkles,
              ),
              NeumorphicSegment(
                value: BackgroundType.custom,
                label: 'Custom Image',
                icon: LucideIcons.upload,
              ),
              NeumorphicSegment(
                value: BackgroundType.gradient,
                label: 'Gradient',
                icon: LucideIcons.droplet,
              ),
              NeumorphicSegment(
                value: BackgroundType.solid,
                label: 'Solid Color',
                icon: LucideIcons.paintbrush,
              ),
            ],
          ),
          const SizedBox(height: CompanionSpacing.md),

          if (bg.type == BackgroundType.builtin) ...[
            // Light Presets vs Dark Presets sub-tabs (never bare Light/Dark!)
            NeumorphicSurface(
              surfaceType: NeumorphicSurfaceType.recessed,
              padding: const EdgeInsets.all(6),
              child: Row(
                children: [
                  Expanded(
                    child: NeumorphicButton(
                      size: CompanionButtonSize.sm == CompanionButtonSize.sm
                          ? NeumorphicButtonSize.sm
                          : NeumorphicButtonSize.md,
                      selected: _presetCategory == 'light',
                      icon: const Icon(LucideIcons.sun),
                      onPressed: () => setState(() => _presetCategory = 'light'),
                      child: const Text('Light Presets'),
                    ),
                  ),
                  const SizedBox(width: CompanionSpacing.xs),
                  Expanded(
                    child: NeumorphicButton(
                      size: NeumorphicButtonSize.sm,
                      selected: _presetCategory == 'dark',
                      icon: const Icon(LucideIcons.moon),
                      onPressed: () => setState(() => _presetCategory = 'dark'),
                      child: const Text('Dark Presets'),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: CompanionSpacing.md),
            _ResponsiveGrid(
              minItemWidth: 210,
              children: presets.map((preset) {
                final isSelected = _presetCategory == 'light'
                    ? bg.lightPresetId == preset
                    : bg.darkPresetId == preset;
                return _SelectionTile(
                  selected: isSelected,
                  accent: accent,
                  onTap: () => ctrl.setThemeBackgroundPreset(
                    isDark: _presetCategory == 'dark',
                    preset: preset,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: CompanionRadius.borderMd,
                        child: SizedBox(
                          height: 58,
                          width: double.infinity,
                          child: Stack(
                            fit: StackFit.expand,
                            children: [
                              CompanionBackgroundLayer(
                                settings: CompanionBackgroundSettings(
                                  type: BackgroundType.builtin,
                                  builtinId: preset,
                                  lightPresetId: preset,
                                  darkPresetId: preset,
                                  overlayOpacity: 0,
                                ),
                                lowImpactYield: true,
                              ),
                              Positioned(
                                left: 8,
                                bottom: 6,
                                child: Row(
                                  children: preset.swatchColors
                                      .map(
                                        (c) => Container(
                                          width: 9,
                                          height: 9,
                                          margin: const EdgeInsets.only(right: 4),
                                          decoration: BoxDecoration(
                                            color: c,
                                            shape: BoxShape.circle,
                                            border: Border.all(
                                              color: Colors.white54,
                                            ),
                                          ),
                                        ),
                                      )
                                      .toList(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: CompanionSpacing.sm),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              preset.label,
                              style: CompanionTypography.bodySmall.copyWith(
                                color: ext?.textPrimary,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                          if (isSelected)
                            Icon(LucideIcons.check, size: 14, color: accent),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        preset.description,
                        style: CompanionTypography.caption.copyWith(
                          color: ext?.textSecondary,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ] else if (bg.type == BackgroundType.custom) ...[
            Wrap(
              spacing: CompanionSpacing.sm,
              runSpacing: CompanionSpacing.sm,
              children: [
                CompanionButton(
                  variant: CompanionButtonVariant.secondary,
                  size: CompanionButtonSize.sm,
                  leftIcon: const Icon(LucideIcons.upload),
                  onPressed: _handlePickCustomImage,
                  child: const Text('Upload Image File'),
                ),
                if (bg.customImagePath != null)
                  CompanionButton(
                    variant: CompanionButtonVariant.ghost,
                    size: CompanionButtonSize.sm,
                    leftIcon: Icon(
                      LucideIcons.trash2,
                      color: ext?.danger ?? CompanionColors.danger,
                    ),
                    onPressed: () {
                      setState(() => _imageErrorText = null);
                      ctrl.updateBackgroundSettings(
                        bg.copyWith(clearCustomImagePath: true),
                      );
                    },
                    child: Text(
                      'Remove Image',
                      style: TextStyle(
                        color: ext?.danger ?? CompanionColors.danger,
                      ),
                    ),
                  ),
              ],
            ),
            if (bg.customImagePath != null) ...[
              const SizedBox(height: CompanionSpacing.xs),
              Text(
                'Active image: ${bg.customImagePath}',
                style: CompanionTypography.caption.copyWith(
                  color: ext?.textSecondary,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
            if (_imageErrorText != null) ...[
              const SizedBox(height: CompanionSpacing.xs),
              Text(
                _imageErrorText!,
                style: CompanionTypography.caption.copyWith(
                  color: ext?.danger ?? CompanionColors.danger,
                ),
              ),
            ],
            const SizedBox(height: CompanionSpacing.md),
            Text(
              'Curated Wallpaper Samples',
              style: CompanionTypography.bodySmall.copyWith(
                color: ext?.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: CompanionSpacing.sm),
            _ResponsiveGrid(
              minItemWidth: 210,
              children: SampleBackgroundPreset.values.map((sample) {
                final isSelected =
                    bg.customImagePath == null && bg.customSampleId == sample;
                return _SelectionTile(
                  selected: isSelected,
                  accent: accent,
                  onTap: () {
                    setState(() => _imageErrorText = null);
                    ctrl.updateBackgroundSettings(
                      bg.copyWith(
                        type: BackgroundType.custom,
                        clearCustomImagePath: true,
                        customSampleId: sample,
                      ),
                    );
                  },
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      ClipRRect(
                        borderRadius: CompanionRadius.borderSm,
                        child: SizedBox(
                          height: 52,
                          width: double.infinity,
                          child: CustomPaint(
                            painter: SampleWallpaperPainter(sample),
                          ),
                        ),
                      ),
                      const SizedBox(height: CompanionSpacing.xs),
                      Text(
                        sample.label,
                        style: CompanionTypography.bodySmall.copyWith(
                          color: ext?.textPrimary,
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                      Text(
                        sample.description,
                        style: CompanionTypography.caption.copyWith(
                          color: ext?.textMuted,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: CompanionSpacing.md),
            LayoutBuilder(
              builder: (context, constraints) {
                final fitCol = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Background Fit',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: CompanionSpacing.xs),
                    NeumorphicSegmentedControl<BackgroundFit>(
                      selected: bg.customFit,
                      onChanged: (fit) => ctrl.updateBackgroundSettings(
                        bg.copyWith(customFit: fit),
                      ),
                      segments: const [
                        NeumorphicSegment(
                          value: BackgroundFit.cover,
                          label: 'Cover',
                        ),
                        NeumorphicSegment(
                          value: BackgroundFit.contain,
                          label: 'Contain',
                        ),
                        NeumorphicSegment(
                          value: BackgroundFit.fill,
                          label: 'Stretch',
                        ),
                      ],
                    ),
                  ],
                );
                final posCol = Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Background Position',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: CompanionSpacing.xs),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: BackgroundPosition.values.map((pos) {
                        return NeumorphicButton(
                          size: NeumorphicButtonSize.sm,
                          selected: bg.customPosition == pos,
                          onPressed: () => ctrl.updateBackgroundSettings(
                            bg.copyWith(customPosition: pos),
                          ),
                          child: Text(pos.label),
                        );
                      }).toList(),
                    ),
                  ],
                );
                if (constraints.maxWidth < 520) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      fitCol,
                      const SizedBox(height: CompanionSpacing.md),
                      posCol,
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(child: fitCol),
                    const SizedBox(width: CompanionSpacing.md),
                    Expanded(child: posCol),
                  ],
                );
              },
            ),
          ] else if (bg.type == BackgroundType.gradient) ...[
            _ResponsiveGrid(
              minItemWidth: 210,
              children: [
                _ColorHexFieldCard(
                  label: 'Primary Stop',
                  color: bg.gradientPrimary,
                  controller: _gradPrimaryController,
                  onColorChanged: (c) => ctrl.updateBackgroundSettings(
                    bg.copyWith(gradientPrimary: c),
                  ),
                ),
                _ColorHexFieldCard(
                  label: 'Secondary Stop',
                  color: bg.gradientSecondary,
                  controller: _gradSecondaryController,
                  onColorChanged: (c) => ctrl.updateBackgroundSettings(
                    bg.copyWith(gradientSecondary: c),
                  ),
                ),
                _ColorHexFieldCard(
                  label: 'Tertiary Stop',
                  color: bg.gradientTertiary,
                  controller: _gradTertiaryController,
                  enabled: bg.hasTertiaryGradient,
                  trailing: CompanionToggle(
                    value: bg.hasTertiaryGradient,
                    onChanged: (enabled) => ctrl.updateBackgroundSettings(
                      bg.copyWith(hasTertiaryGradient: enabled),
                    ),
                  ),
                  onColorChanged: (c) => ctrl.updateBackgroundSettings(
                    bg.copyWith(gradientTertiary: c),
                  ),
                ),
              ],
            ),
            const SizedBox(height: CompanionSpacing.md),
            Text(
              'Gradient Direction',
              style: CompanionTypography.caption.copyWith(
                color: ext?.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: CompanionSpacing.xs),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: GradientDirection.values.map((dir) {
                return NeumorphicButton(
                  size: NeumorphicButtonSize.sm,
                  selected: bg.gradientDirection == dir,
                  onPressed: () => ctrl.updateBackgroundSettings(
                    bg.copyWith(gradientDirection: dir),
                  ),
                  child: Text(dir.label),
                );
              }).toList(),
            ),
          ] else ...[
            Text(
              'Theme-Tuned Solid Swatches',
              style: CompanionTypography.bodySmall.copyWith(
                color: ext?.textSecondary,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(height: CompanionSpacing.sm),
            _ResponsiveGrid(
              minItemWidth: 190,
              children: CompanionBackgroundSwatches.solidPresets.map((swatch) {
                final isSelected =
                    bg.solidColor.toARGB32() == swatch.color.toARGB32();
                return _SelectionTile(
                  selected: isSelected,
                  accent: accent,
                  onTap: () {
                    _solidHexController.text = _toHex(swatch.color);
                    ctrl.updateBackgroundSettings(
                      bg.copyWith(solidColor: swatch.color),
                    );
                  },
                  child: Row(
                    children: [
                      Container(
                        width: 22,
                        height: 22,
                        decoration: BoxDecoration(
                          color: swatch.color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: ext?.borderSubtle ?? Colors.black26,
                          ),
                        ),
                      ),
                      const SizedBox(width: CompanionSpacing.sm),
                      Expanded(
                        child: Text(
                          swatch.name,
                          style: CompanionTypography.bodySmall.copyWith(
                            color: ext?.textPrimary,
                            fontWeight:
                                isSelected ? FontWeight.w700 : FontWeight.w500,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: CompanionSpacing.md),
            Wrap(
              spacing: CompanionSpacing.sm,
              runSpacing: CompanionSpacing.sm,
              crossAxisAlignment: WrapCrossAlignment.end,
              children: [
                SizedBox(
                  width: 200,
                  child: CompanionTextField(
                    controller: _solidHexController,
                    labelText: 'Custom Solid Hex',
                    hintText: '#0B0F17',
                    onChanged: (raw) {
                      final parsed = _parseHex(raw);
                      if (parsed != null) {
                        ctrl.updateBackgroundSettings(
                          bg.copyWith(solidColor: parsed),
                        );
                      }
                    },
                  ),
                ),
                CompanionButton(
                  key: const Key('solid_color_wheel_button'),
                  variant: CompanionButtonVariant.secondary,
                  size: CompanionButtonSize.sm,
                  leftIcon: Container(
                    width: 14,
                    height: 14,
                    decoration: BoxDecoration(
                      color: bg.solidColor,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ext?.borderSubtle ?? Colors.white30,
                      ),
                    ),
                  ),
                  onPressed: () async {
                    final picked = await showCompanionColorWheelDialog(
                      context,
                      initialColor: bg.solidColor,
                      title: 'Pick Solid Background Color',
                    );
                    if (picked != null && mounted) {
                      _solidHexController.text = _toHex(picked);
                      ctrl.updateBackgroundSettings(
                        bg.copyWith(solidColor: picked),
                      );
                    }
                  },
                  child: const Text('Pick Color'),
                ),
              ],
            ),
          ],

          const SizedBox(height: CompanionSpacing.lg),
          const Divider(height: 1),
          const SizedBox(height: CompanionSpacing.md),
          Text(
            'BACKGROUND VISUAL ADJUSTMENTS',
            style: CompanionTypography.label.copyWith(color: accent),
          ),
          const SizedBox(height: CompanionSpacing.sm),
          _ResponsiveGrid(
            minItemWidth: 260,
            children: [
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.raised,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: CompanionSlider(
                  label: 'Background Brightness',
                  unit: '%',
                  min: 50,
                  max: 130,
                  step: 5,
                  value: bg.brightness.toDouble(),
                  onChanged: (v) => ctrl.updateBackgroundSettings(
                    bg.copyWith(brightness: v.round()),
                  ),
                ),
              ),
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.raised,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: CompanionSlider(
                  label: 'Background Saturation',
                  unit: '%',
                  min: 0,
                  max: 150,
                  step: 5,
                  value: bg.saturation.toDouble(),
                  onChanged: (v) => ctrl.updateBackgroundSettings(
                    bg.copyWith(saturation: v.round()),
                  ),
                ),
              ),
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.raised,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: CompanionSlider(
                  label: 'Wallpaper Pre-Blur',
                  unit: 'px',
                  min: 0,
                  max: 24,
                  step: 2,
                  value: bg.blur.toDouble(),
                  onChanged: (v) => ctrl.updateBackgroundSettings(
                    bg.copyWith(blur: v.round()),
                  ),
                ),
              ),
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.raised,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: CompanionSlider(
                  label: 'Overlay / Scrim Opacity',
                  unit: '%',
                  min: 0,
                  max: 80,
                  step: 5,
                  value: bg.overlayOpacity.toDouble(),
                  onChanged: (v) => ctrl.updateBackgroundSettings(
                    bg.copyWith(overlayOpacity: v.round()),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildGlassSection(
    BuildContext context,
    CompanionThemeExtension? ext,
    bool isDark,
    DesktopSettingsController ctrl,
    CompanionGlassSettings glass,
    Color accent,
  ) {
    final presets = [
      (
        id: GlassPreset.reduced,
        title: 'Reduced Frost',
        desc: 'Higher opacity, subtle 6px blur, minimal translucency.',
        metrics: '85% Opacity · 6px Blur · 90% Tint',
      ),
      (
        id: GlassPreset.normal,
        title: 'Balanced Soft Glass',
        desc: 'Approved frosted diffusion with 16px blur and sharp clarity.',
        metrics: '70% Opacity · 16px Blur · 80% Tint',
      ),
      (
        id: GlassPreset.enhanced,
        title: 'Enhanced (Glass)',
        desc: 'Deeper transparency, rich 24px blur, and chromatic glow.',
        metrics: '58% Opacity · 24px Blur · 70% Tint',
      ),
    ];

    return CompanionCard(
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.layers, size: 16, color: accent),
              const SizedBox(width: CompanionSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Glass Appearance & Frosted Diffusion',
                      style: CompanionTypography.titleSmall.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Fine-tune translucent surface opacity, blur radius, and through-glass saturation.',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              CompanionButton(
                variant: CompanionButtonVariant.ghost,
                size: CompanionButtonSize.sm,
                leftIcon: const Icon(LucideIcons.refreshCw),
                onPressed: ctrl.resetGlassSettings,
                child: const Text('Reset Glass Defaults'),
              ),
            ],
          ),
          const SizedBox(height: CompanionSpacing.md),
          _ResponsiveGrid(
            minItemWidth: 220,
            children: presets.map((item) {
              final selected = glass.preset == item.id;
              return _SelectionTile(
                selected: selected,
                accent: accent,
                onTap: () => ctrl.setGlassPreset(item.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            item.title,
                            style: CompanionTypography.bodySmall.copyWith(
                              color: ext?.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (selected)
                          Icon(LucideIcons.check, size: 14, color: accent),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      item.desc,
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                      ),
                    ),
                    const SizedBox(height: CompanionSpacing.sm),
                    Text(
                      item.metrics,
                      style: CompanionTypography.caption.copyWith(
                        color: accent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: CompanionSpacing.md),
          _ResponsiveGrid(
            minItemWidth: 260,
            children: [
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.raised,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: CompanionSlider(
                  label: 'Glass Surface Opacity',
                  unit: '%',
                  min: 40,
                  max: 95,
                  step: 5,
                  value: glass.transparency.toDouble(),
                  onChanged: (v) => ctrl.setGlassValue(transparency: v.round()),
                ),
              ),
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.raised,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: CompanionSlider(
                  label: 'Frosted Backdrop Blur',
                  unit: 'px',
                  min: 0,
                  max: 32,
                  step: 2,
                  value: glass.blur.toDouble(),
                  onChanged: (v) => ctrl.setGlassValue(blur: v.round()),
                ),
              ),
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.raised,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: CompanionSlider(
                  label: 'Glass Tint Strength',
                  unit: '%',
                  min: 20,
                  max: 100,
                  step: 5,
                  value: glass.tintStrength.toDouble(),
                  onChanged: (v) => ctrl.setGlassValue(tintStrength: v.round()),
                ),
              ),
              NeumorphicSurface(
                surfaceType: NeumorphicSurfaceType.raised,
                padding: const EdgeInsets.all(CompanionSpacing.md),
                child: CompanionSlider(
                  label: 'Through-Glass Saturation',
                  unit: '%',
                  min: 100,
                  max: 150,
                  step: 5,
                  value: glass.saturation.toDouble(),
                  onChanged: (v) => ctrl.setGlassValue(saturation: v.round()),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAccentSection(
    BuildContext context,
    CompanionThemeExtension? ext,
    bool isDark,
    DesktopSettingsController ctrl,
    AppearanceConfig cfg,
    Color accent,
  ) {
    return CompanionCard(
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Wrap(
            spacing: CompanionSpacing.md,
            runSpacing: CompanionSpacing.sm,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(LucideIcons.sparkles, size: 16, color: accent),
                  const SizedBox(width: CompanionSpacing.sm),
                  Flexible(
                    child: Text(
                      'Accent Color Preset',
                      style: CompanionTypography.titleSmall.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
              CompanionToggle(
                label: 'Custom Accent Color',
                value: _customAccentExpanded,
                onChanged: (enabled) {
                  setState(() => _customAccentExpanded = enabled);
                  if (!enabled) {
                    ctrl.setCustomAccentColor(null);
                  } else {
                    final parsed =
                        _parseHex(_accentHexController.text) ??
                            cfg.accentPreset.primary;
                    _accentHexController.text = _toHex(parsed);
                    ctrl.setCustomAccentColor(parsed);
                  }
                },
              ),
            ],
          ),
          const SizedBox(height: CompanionSpacing.md),
          if (_customAccentExpanded) ...[
            NeumorphicSurface(
              surfaceType: NeumorphicSurfaceType.recessed,
              padding: const EdgeInsets.all(CompanionSpacing.md),
              child: Wrap(
                spacing: CompanionSpacing.lg,
                runSpacing: CompanionSpacing.md,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  CompanionColorWheelPicker(
                    wheelKey: const Key('custom_accent_color_wheel'),
                    color: cfg.customAccentColor ?? cfg.accentPreset.primary,
                    wheelSize: 148,
                    onColorChanged: (picked) {
                      _accentHexController.text = _toHex(picked);
                      ctrl.setCustomAccentColor(picked);
                    },
                  ),
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 320),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Quick Swatches & Hex',
                          style: CompanionTypography.caption.copyWith(
                            color: ext?.textSecondary,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: CompanionSpacing.xs),
                        Wrap(
                          spacing: 8,
                          runSpacing: 8,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            for (final swatch
                                in CompanionBackgroundSwatches.customAccentSwatches)
                              InkWell(
                                onTap: () {
                                  _accentHexController.text = _toHex(swatch);
                                  ctrl.setCustomAccentColor(swatch);
                                },
                                borderRadius: CompanionRadius.borderFull,
                                child: Container(
                                  width: 26,
                                  height: 26,
                                  decoration: BoxDecoration(
                                    color: swatch,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: cfg.customAccentColor?.toARGB32() ==
                                              swatch.toARGB32()
                                          ? (ext?.textPrimary ?? Colors.white)
                                          : Colors.white30,
                                      width: 2,
                                    ),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: CompanionSpacing.md),
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                color: cfg.customAccentColor ??
                                    cfg.accentPreset.primary,
                                borderRadius: CompanionRadius.borderMd,
                                border: Border.all(
                                  color: ext?.borderSubtle ?? Colors.white24,
                                ),
                              ),
                            ),
                            const SizedBox(width: CompanionSpacing.sm),
                            SizedBox(
                              width: 156,
                              child: CompanionTextField(
                                key: const Key('custom_accent_hex_field'),
                                controller: _accentHexController,
                                hintText: '#2563EB',
                                onChanged: (raw) {
                                  final parsed = _parseHex(raw);
                                  if (parsed != null) {
                                    ctrl.setCustomAccentColor(parsed);
                                  }
                                },
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: CompanionSpacing.md),
          ],
          _ResponsiveGrid(
            minItemWidth: 230,
            children: AccentPreset.values.map((preset) {
              final isSelected =
                  cfg.customAccentColor == null && cfg.accentPreset == preset;
              final swatchColor = isDark ? preset.secondary : preset.primary;

              return _SelectionTile(
                selected: isSelected,
                accent: swatchColor,
                onTap: () {
                  setState(() => _customAccentExpanded = false);
                  ctrl.setAccentPreset(preset);
                },
                child: Row(
                  children: [
                    Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [preset.primary, preset.secondary],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),
                        shape: BoxShape.circle,
                      ),
                      child: isSelected
                          ? Icon(
                              LucideIcons.check,
                              size: 14,
                              color: CompanionColors.contrastForegroundFor(
                                swatchColor,
                              ),
                            )
                          : null,
                    ),
                    const SizedBox(width: CompanionSpacing.sm),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            preset.label,
                            style: CompanionTypography.bodySmall.copyWith(
                              color: ext?.textPrimary,
                              fontWeight: isSelected
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                          Text(
                            _toHex(swatchColor),
                            style: CompanionTypography.caption.copyWith(
                              color: ext?.textMuted,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildEffectIntensitySection(
    BuildContext context,
    CompanionThemeExtension? ext,
    DesktopSettingsController ctrl,
    AppearanceConfig cfg,
    Color accent,
  ) {
    final items = [
      (
        id: EffectIntensity.reduced,
        title: 'Reduced (Intensity)',
        desc: 'Subtle 4px blur, minimal shadows, and maximum performance.',
      ),
      (
        id: EffectIntensity.normal,
        title: 'Balanced (Default)',
        desc: 'Refined 16px Soft Glass with gentle physical shadows.',
      ),
      (
        id: EffectIntensity.enhanced,
        title: 'Enhanced Depth',
        desc: 'Deep 28px glassmorphism and pronounced tactile elevation.',
      ),
    ];

    return CompanionCard(
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.slidersHorizontal, size: 16, color: accent),
              const SizedBox(width: CompanionSpacing.sm),
              Expanded(
                child: Text(
                  'Tactile Effect Intensity',
                  style: CompanionTypography.titleSmall.copyWith(
                    color: ext?.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              CompanionBadge(
                label: cfg.effectIntensity.label,
                variant: CompanionBadgeVariant.accent,
                size: CompanionBadgeSize.sm,
              ),
            ],
          ),
          const SizedBox(height: CompanionSpacing.md),
          _ResponsiveGrid(
            minItemWidth: 220,
            children: items.map((opt) {
              final selected = cfg.effectIntensity == opt.id;
              return _SelectionTile(
                selected: selected,
                accent: accent,
                onTap: () => ctrl.setEffectIntensity(opt.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            opt.title,
                            style: CompanionTypography.bodySmall.copyWith(
                              color: ext?.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (selected)
                          Icon(LucideIcons.check, size: 14, color: accent),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      opt.desc,
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildAnimationsSection(
    BuildContext context,
    CompanionThemeExtension? ext,
    DesktopSettingsController ctrl,
    AppearanceConfig cfg,
    Color accent,
  ) {
    final items = [
      (
        id: AnimationPreference.fluid,
        title: 'Fluid (60 FPS)',
        desc: 'Smooth transitions, sidebar ease, and responsive hover states.',
      ),
      (
        id: AnimationPreference.reduced,
        title: 'Reduced Motion',
        desc: 'Short 100ms transitions with restrained UI movement.',
      ),
      (
        id: AnimationPreference.none,
        title: 'Instant (No Animations)',
        desc: 'Immediate state transitions for maximum accessibility.',
      ),
    ];

    return CompanionCard(
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.zap, size: 16, color: accent),
              const SizedBox(width: CompanionSpacing.sm),
              Expanded(
                child: Text(
                  'Animations & Motion Dynamics',
                  style: CompanionTypography.titleSmall.copyWith(
                    color: ext?.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: CompanionSpacing.md),
          _ResponsiveGrid(
            minItemWidth: 220,
            children: items.map((opt) {
              final selected = cfg.animationPreference == opt.id;
              return _SelectionTile(
                selected: selected,
                accent: accent,
                onTap: () => ctrl.setAnimationPreference(opt.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            opt.title,
                            style: CompanionTypography.bodySmall.copyWith(
                              color: ext?.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (selected)
                          Icon(LucideIcons.check, size: 14, color: accent),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      opt.desc,
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildDensitySection(
    BuildContext context,
    CompanionThemeExtension? ext,
    DesktopSettingsController ctrl,
    AppearanceConfig cfg,
    Color accent,
  ) {
    final items = [
      (
        id: InterfaceDensity.comfortable,
        title: 'Comfortable (Default)',
        desc: 'Spacious card padding and relaxed typographic breathing room.',
      ),
      (
        id: InterfaceDensity.compact,
        title: 'Compact Density',
        desc: 'Tighter spacing optimized for side-by-side multitasking.',
      ),
    ];

    return CompanionCard(
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.layoutGrid, size: 16, color: accent),
              const SizedBox(width: CompanionSpacing.sm),
              Expanded(
                child: Text(
                  'Interface Density',
                  style: CompanionTypography.titleSmall.copyWith(
                    color: ext?.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: CompanionSpacing.md),
          _ResponsiveGrid(
            minItemWidth: 260,
            children: items.map((opt) {
              final selected = cfg.interfaceDensity == opt.id;
              return _SelectionTile(
                selected: selected,
                accent: accent,
                onTap: () => ctrl.setInterfaceDensity(opt.id),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            opt.title,
                            style: CompanionTypography.bodySmall.copyWith(
                              color: ext?.textPrimary,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (selected)
                          Icon(LucideIcons.check, size: 14, color: accent),
                      ],
                    ),
                    const SizedBox(height: 4),
                    Text(
                      opt.desc,
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildTextSizeSection(
    BuildContext context,
    CompanionThemeExtension? ext,
    DesktopSettingsController ctrl,
    AppearanceConfig cfg,
    Color accent,
  ) {
    return CompanionCard(
      variant: CompanionCardVariant.raised,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(LucideIcons.type, size: 16, color: accent),
              const SizedBox(width: CompanionSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Text Size',
                      style: CompanionTypography.titleSmall.copyWith(
                        color: ext?.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    Text(
                      'Choose a comfortable reading preset across all workspaces (Ctrl+Plus / Ctrl+Minus / Ctrl+0).',
                      style: CompanionTypography.caption.copyWith(
                        color: ext?.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              CompanionBadge(
                label: cfg.textSize.label,
                variant: CompanionBadgeVariant.accent,
                size: CompanionBadgeSize.sm,
              ),
            ],
          ),
          const SizedBox(height: CompanionSpacing.md),
          Wrap(
            spacing: CompanionSpacing.sm,
            runSpacing: CompanionSpacing.sm,
            children: TextSizePreset.values.map((preset) {
              final selected = cfg.textSize == preset;
              return NeumorphicButton(
                key: Key('text_size_preset_${preset.name}'),
                size: NeumorphicButtonSize.sm,
                selected: selected,
                onPressed: () => ctrl.setTextSizePreset(preset),
                child: Text(preset.label),
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _SelectionTile extends StatefulWidget {
  const _SelectionTile({
    required this.selected,
    required this.accent,
    required this.onTap,
    required this.child,
  });

  final bool selected;
  final Color accent;
  final VoidCallback onTap;
  final Widget child;

  @override
  State<_SelectionTile> createState() => _SelectionTileState();
}

class _SelectionTileState extends State<_SelectionTile> {
  bool _focused = false;
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = (widget.selected || _focused)
        ? widget.accent
        : (_hovered
            ? widget.accent.withValues(alpha: 0.40)
            : (ext?.borderSubtle ?? CompanionColors.lightBorderSubtle));

    return Semantics(
      button: true,
      selected: widget.selected,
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
              widget.onTap();
              return null;
            },
          ),
        },
        child: GestureDetector(
          onTap: widget.onTap,
          behavior: HitTestBehavior.opaque,
          child: NeumorphicSurface(
            surfaceType: widget.selected
                ? NeumorphicSurfaceType.raised
                : NeumorphicSurfaceType.flat,
            outerShadows: widget.selected
                ? (isDark
                    ? CompanionShadows.darkNavEmbossed
                    : CompanionShadows.lightNavEmbossed)
                : const [],
            borderColor: borderColor,
            borderWidth: (widget.selected || _focused) ? 1.5 : 1.0,
            borderRadius: CompanionRadius.borderMd,
            padding: const EdgeInsets.all(CompanionSpacing.md),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class _ColorHexFieldCard extends StatelessWidget {
  const _ColorHexFieldCard({
    required this.label,
    required this.color,
    required this.controller,
    required this.onColorChanged,
    this.trailing,
    this.enabled = true,
  });

  final String label;
  final Color color;
  final TextEditingController controller;
  final ValueChanged<Color> onColorChanged;
  final Widget? trailing;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    return Opacity(
      opacity: enabled ? 1.0 : 0.45,
      child: NeumorphicSurface(
        surfaceType: NeumorphicSurfaceType.raised,
        padding: const EdgeInsets.all(CompanionSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                InkWell(
                  borderRadius: CompanionRadius.borderFull,
                  onTap: enabled
                      ? () async {
                          final picked = await showCompanionColorWheelDialog(
                            context,
                            initialColor: color,
                            title: 'Pick $label Color',
                          );
                          if (picked != null) {
                            controller.text =
                                _SettingsAppearanceSectionState._toHex(picked);
                            onColorChanged(picked);
                          }
                        }
                      : null,
                  child: Container(
                    width: 20,
                    height: 20,
                    decoration: BoxDecoration(
                      color: color,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: ext?.borderSubtle ?? Colors.black26,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: CompanionSpacing.xs),
                Expanded(
                  child: Text(
                    label,
                    style: CompanionTypography.bodySmall.copyWith(
                      color: ext?.textPrimary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (enabled)
                  IconButton(
                    icon: Icon(
                      LucideIcons.palette,
                      size: 14,
                      color: ext?.textMuted,
                    ),
                    tooltip: 'Pick color from wheel',
                    padding: EdgeInsets.zero,
                    constraints:
                        const BoxConstraints(minWidth: 26, minHeight: 26),
                    onPressed: () async {
                      final picked = await showCompanionColorWheelDialog(
                        context,
                        initialColor: color,
                        title: 'Pick $label Color',
                      );
                      if (picked != null) {
                        controller.text =
                            _SettingsAppearanceSectionState._toHex(picked);
                        onColorChanged(picked);
                      }
                    },
                  ),
                if (trailing != null) trailing!,
              ],
            ),
            const SizedBox(height: CompanionSpacing.sm),
            CompanionTextField(
              controller: controller,
              enabled: enabled,
              hintText: '#0F172A',
              onChanged: (raw) {
                final parsed = _SettingsAppearanceSectionState._parseHex(raw);
                if (parsed != null) onColorChanged(parsed);
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _ResponsiveGrid extends StatelessWidget {
  const _ResponsiveGrid({
    required this.minItemWidth,
    required this.children,
  });

  final double minItemWidth;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        const spacing = CompanionSpacing.md;
        final available = constraints.maxWidth.isFinite
            ? constraints.maxWidth
            : minItemWidth * 2;
        final columns = (available / (minItemWidth + spacing))
            .floor()
            .clamp(1, children.isEmpty ? 1 : children.length);
        final itemWidth = (available - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: children
              .map(
                (child) => SizedBox(
                  width: itemWidth,
                  child: child,
                ),
              )
              .toList(growable: false),
        );
      },
    );
  }
}
