import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

/// Shows a sleek modal glass reference card of keyboard & mouse shortcuts.
Future<void> showDesktopShortcutsDialog(BuildContext context) {
  return showDialog<void>(
    context: context,
    barrierDismissible: true,
    builder: (dialogContext) => const _DesktopShortcutsDialog(),
  );
}

class _ShortcutItem {
  const _ShortcutItem(this.label, this.keys);

  final String label;
  final String keys;
}

class _DesktopShortcutsDialog extends StatelessWidget {
  const _DesktopShortcutsDialog();

  static const _navigationShortcuts = <_ShortcutItem>[
    _ShortcutItem('Switch Workspaces', 'Ctrl + 1–6'),
    _ShortcutItem('Jump to Ask Chat', '/'),
    _ShortcutItem('Focus Search (Memory / Settings)', 'Ctrl + F'),
    _ShortcutItem('New Conversation', 'Ctrl + N'),
    _ShortcutItem('Collapse / Expand Sidebar', 'Ctrl + B'),
    _ShortcutItem('Chat History Drawer', 'Ctrl + H'),
    _ShortcutItem('Open Settings', 'Ctrl + ,'),
    _ShortcutItem('Toggle Shortcuts Help', 'Ctrl + /'),
    _ShortcutItem('Dismiss Dialog / Drawer / Edit', 'Esc'),
  ];

  static const _zoomShortcuts = <_ShortcutItem>[
    _ShortcutItem('App Text Size (S–XXL)', 'Ctrl + + / - / 0'),
    _ShortcutItem('Chat Transcript Zoom', 'Ctrl + Wheel'),
    _ShortcutItem('Studio Stage Zoom', 'Scroll Wheel'),
    _ShortcutItem('Studio Stage Pan', 'Drag (L / M / R)'),
  ];

  static const _scrollShortcuts = <_ShortcutItem>[
    _ShortcutItem('Browser Auto-Scroll', 'Mid-Click / Drag'),
    _ShortcutItem('Cancel Auto-Scroll', 'Click / Esc'),
    _ShortcutItem('Horizontal Scroll (Code)', 'Shift + Wheel'),
  ];

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final accent = ext?.accent ?? CompanionColors.lightAccent;

    return Dialog(
      key: const Key('desktop_shortcuts_dialog'),
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.all(24),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SoftGlassPanel(
          elevated: true,
          borderRadius: CompanionRadius.borderXl,
          padding: const EdgeInsets.all(CompanionSpacing.lg),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: CompanionRadius.borderMd,
                    ),
                    child: Icon(
                      LucideIcons.keyboard,
                      size: 18,
                      color: accent,
                    ),
                  ),
                  const SizedBox(width: CompanionSpacing.sm),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'Keyboard & Mouse Shortcuts',
                          style: CompanionTypography.titleMedium.copyWith(
                            color: ext?.textPrimary,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          'Quick controls across navigation, reading, and Character Studio.',
                          style: CompanionTypography.caption.copyWith(
                            color: ext?.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    key: const Key('desktop_shortcuts_close_button'),
                    tooltip: 'Close',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(LucideIcons.x, size: 17),
                    visualDensity: VisualDensity.compact,
                  ),
                ],
              ),
              const SizedBox(height: CompanionSpacing.md),
              const Divider(height: 1),
              const SizedBox(height: CompanionSpacing.md),
              Flexible(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxHeight: 420),
                  child: SingleChildScrollView(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _buildSection(context, ext, 'Navigation', _navigationShortcuts),
                        const SizedBox(height: CompanionSpacing.md),
                        _buildSection(context, ext, 'Reading & Studio Zoom', _zoomShortcuts),
                        const SizedBox(height: CompanionSpacing.md),
                        _buildSection(context, ext, 'Scrolling & Mouse', _scrollShortcuts),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(height: CompanionSpacing.md),
              Align(
                alignment: Alignment.centerRight,
                child: CompanionButton(
                  size: CompanionButtonSize.sm,
                  variant: CompanionButtonVariant.secondary,
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Done'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildSection(
    BuildContext context,
    CompanionThemeExtension? ext,
    String title,
    List<_ShortcutItem> items,
  ) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title.toUpperCase(),
          style: CompanionTypography.caption.copyWith(
            color: ext?.textMuted,
            fontWeight: FontWeight.w700,
            letterSpacing: 0.7,
            fontSize: 10.5,
          ),
        ),
        const SizedBox(height: CompanionSpacing.xs),
        Container(
          decoration: BoxDecoration(
            color: isDark
                ? Colors.white.withValues(alpha: 0.03)
                : Colors.black.withValues(alpha: 0.02),
            borderRadius: CompanionRadius.borderMd,
            border: Border.all(color: ext?.borderSubtle ?? Colors.transparent),
          ),
          child: Column(
            children: [
              for (var i = 0; i < items.length; i++) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(
                    horizontal: CompanionSpacing.md,
                    vertical: 8,
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          items[i].label,
                          style: CompanionTypography.bodySmall.copyWith(
                            color: ext?.textPrimary,
                          ),
                        ),
                      ),
                      const SizedBox(width: CompanionSpacing.sm),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 8,
                          vertical: 3,
                        ),
                        decoration: BoxDecoration(
                          color: isDark
                              ? Colors.white.withValues(alpha: 0.06)
                              : Colors.black.withValues(alpha: 0.05),
                          borderRadius: CompanionRadius.borderSm,
                          border: Border.all(
                            color: ext?.borderSubtle ?? Colors.transparent,
                          ),
                        ),
                        child: Text(
                          items[i].keys,
                          style: CompanionTypography.caption.copyWith(
                            fontFamily: 'Consolas, monospace',
                            color: ext?.textPrimary,
                            fontWeight: FontWeight.w600,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                if (i < items.length - 1) const Divider(height: 1),
              ],
            ],
          ),
        ),
      ],
    );
  }
}
