import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

import 'settings_section.dart';

/// Left category sidebar (or compact horizontal strip) for [SettingsScreen].
///
/// Renders 6 consolidated consumer-friendly categories without badge clutter,
/// routing deep links and search matches cleanly to their owning sub-tab.
class SettingsSidebar extends StatelessWidget {
  const SettingsSidebar({
    super.key,
    required this.selectedSection,
    required this.searchController,
    required this.searchQuery,
    required this.onSearchChanged,
    required this.onClearSearch,
    required this.onSectionSelected,
    this.searchFocusNode,
    this.compact = false,
  });

  final SettingsSectionId selectedSection;
  final TextEditingController searchController;
  final String searchQuery;
  final ValueChanged<String> onSearchChanged;
  final VoidCallback onClearSearch;
  final ValueChanged<SettingsSectionId> onSectionSelected;
  final FocusNode? searchFocusNode;
  final bool compact;

  SettingsSectionId _resolveTargetSection(SettingsCategoryMeta category) {
    final trimmed = searchQuery.trim();
    if (trimmed.isNotEmpty) {
      final matched = filterSettingsSections(trimmed).map((s) => s.id).toSet();
      for (final id in category.sections) {
        if (matched.contains(id)) return id;
      }
    }
    if (category.sections.contains(selectedSection)) {
      return selectedSection;
    }
    return category.primarySection;
  }

  @override
  Widget build(BuildContext context) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final filtered = filterSettingsCategories(searchQuery);
    final activeCategory = settingsCategoryForSection(selectedSection);

    if (compact) {
      return Padding(
        padding: const EdgeInsets.only(bottom: CompanionSpacing.md),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildSearchField(),
            const SizedBox(height: CompanionSpacing.sm),
            if (filtered.isEmpty)
              _buildEmptySearchCompact(ext)
            else
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: filtered
                      .map(
                        (cat) => _buildCompactChip(
                          cat,
                          activeCategory.id == cat.id,
                          ext,
                          isDark,
                        ),
                      )
                      .toList(growable: false),
                ),
              ),
          ],
        ),
      );
    }

    return SoftGlassPanel(
      padding: const EdgeInsets.all(CompanionSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _buildSearchField(),
          const SizedBox(height: CompanionSpacing.md),
          Text(
            'CATEGORIES',
            style: CompanionTypography.caption.copyWith(
              color: ext?.textMuted,
              letterSpacing: 0.8,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: CompanionSpacing.xs),
          Expanded(
            child: filtered.isEmpty
                ? _buildEmptySearchExpanded(ext)
                : ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 6),
                    itemBuilder: (_, index) {
                      final cat = filtered[index];
                      return _buildSidebarTile(
                        cat,
                        activeCategory.id == cat.id,
                        ext,
                        isDark,
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    return CompanionSearchField(
      key: const Key('settings_search_input'),
      controller: searchController,
      focusNode: searchFocusNode,
      hintText: 'Search settings...',
      shortcutHint: 'Ctrl+F',
      dense: true,
      onChanged: onSearchChanged,
      onClear: searchQuery.trim().isNotEmpty ? onClearSearch : null,
    );
  }

  Widget _buildSidebarTile(
    SettingsCategoryMeta cat,
    bool isSelected,
    CompanionThemeExtension? ext,
    bool isDark,
  ) {
    final accent = ext?.accent ?? CompanionColors.lightAccent;

    return InkWell(
      key: Key('settings_nav_${cat.primarySection.name}'),
      borderRadius: CompanionRadius.borderMd,
      onTap: () => onSectionSelected(_resolveTargetSection(cat)),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: CompanionSpacing.sm,
          vertical: 10,
        ),
        decoration: BoxDecoration(
          color: isSelected
              ? accent.withValues(alpha: isDark ? 0.22 : 0.14)
              : Colors.transparent,
          borderRadius: CompanionRadius.borderMd,
          border: Border.all(
            color: isSelected
                ? accent.withValues(alpha: 0.45)
                : (ext?.borderSubtle ?? Colors.transparent)
                    .withValues(alpha: 0.25),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(
                cat.icon,
                size: 17,
                color: isSelected ? accent : ext?.textSecondary,
              ),
            ),
            const SizedBox(width: CompanionSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    cat.label,
                    style: CompanionTypography.bodySmall.copyWith(
                      color: isSelected ? ext?.textPrimary : ext?.textSecondary,
                      fontWeight:
                          isSelected ? FontWeight.w700 : FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 2),
                  Text(
                    cat.description,
                    style: CompanionTypography.caption.copyWith(
                      color: ext?.textMuted,
                      fontSize: 11,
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
    );
  }

  Widget _buildCompactChip(
    SettingsCategoryMeta cat,
    bool isSelected,
    CompanionThemeExtension? ext,
    bool isDark,
  ) {
    final accent = ext?.accent ?? CompanionColors.lightAccent;

    return Padding(
      padding: const EdgeInsets.only(right: CompanionSpacing.xs),
      child: InkWell(
        key: Key('settings_nav_${cat.primarySection.name}'),
        borderRadius: CompanionRadius.borderFull,
        onTap: () => onSectionSelected(_resolveTargetSection(cat)),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isSelected
                ? accent.withValues(alpha: isDark ? 0.24 : 0.14)
                : (isDark
                    ? Colors.white.withValues(alpha: 0.05)
                    : Colors.black.withValues(alpha: 0.04)),
            borderRadius: CompanionRadius.borderFull,
            border: Border.all(
              color: isSelected
                  ? accent
                  : (ext?.borderSubtle ?? Colors.transparent),
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                cat.icon,
                size: 14,
                color: isSelected ? accent : ext?.textSecondary,
              ),
              const SizedBox(width: 5),
              Text(
                cat.label,
                style: CompanionTypography.caption.copyWith(
                  color: isSelected ? ext?.textPrimary : ext?.textSecondary,
                  fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEmptySearchExpanded(CompanionThemeExtension? ext) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(CompanionSpacing.md),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(LucideIcons.searchX, size: 28, color: ext?.textMuted),
            const SizedBox(height: CompanionSpacing.sm),
            Text(
              'No matching settings categories',
              style: CompanionTypography.bodySmall.copyWith(
                color: ext?.textSecondary,
                fontWeight: FontWeight.w600,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: CompanionSpacing.xs),
            TextButton(
              key: const Key('settings_search_clear_button'),
              onPressed: onClearSearch,
              child: const Text('Clear search'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptySearchCompact(CompanionThemeExtension? ext) {
    return Row(
      children: [
        Expanded(
          child: Text(
            'No matching settings categories',
            style: CompanionTypography.caption.copyWith(color: ext?.textSecondary),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        TextButton(
          key: const Key('settings_search_clear_button'),
          onPressed: onClearSearch,
          child: const Text('Clear search'),
        ),
      ],
    );
  }
}
