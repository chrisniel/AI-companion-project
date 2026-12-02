import 'package:companion_api/companion_api.dart';
import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

import 'desktop_memory_controller.dart';
import 'memory_edit_dialog.dart';

/// Top bar hosting search input, filter chips, 1-click clear, and "+ Add Memory" CTA.
class MemoryFilterBar extends StatefulWidget {
  const MemoryFilterBar({
    super.key,
    required this.controller,
  });

  final DesktopMemoryController controller;

  @override
  State<MemoryFilterBar> createState() => _MemoryFilterBarState();
}

class _MemoryFilterBarState extends State<MemoryFilterBar> {
  late final TextEditingController _searchController;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(
      text: widget.controller.searchQuery,
    );
  }

  @override
  void didUpdateWidget(covariant MemoryFilterBar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (_searchController.text != widget.controller.searchQuery) {
      _searchController.text = widget.controller.searchQuery;
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  bool _hasActiveFilters(DesktopMemoryController ctrl) {
    return ctrl.searchQuery.trim().isNotEmpty ||
        ctrl.selectedStatusFilter != 'all' ||
        ctrl.selectedScopeFilter != 'all' ||
        ctrl.selectedCategoryFilter != 'all';
  }

  void _clearAllFilters(DesktopMemoryController ctrl) {
    _searchController.clear();
    ctrl.setSearchQuery('');
    ctrl.setStatusFilter('all');
    ctrl.setScopeFilter('all');
    ctrl.setCategoryFilter('all');
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = widget.controller;
    final hasFilters = _hasActiveFilters(ctrl);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: CompanionSearchField(
                key: const Key('memory_search_field'),
                controller: _searchController,
                hintText: _searchHintForTier(ctrl.selectedTier),
                dense: true,
                onChanged: ctrl.setSearchQuery,
                onClear: ctrl.searchQuery.isNotEmpty
                    ? () {
                        _searchController.clear();
                        ctrl.setSearchQuery('');
                      }
                    : null,
              ),
            ),
            const SizedBox(width: CompanionSpacing.md),

            // Context-aware Add Button
            FilledButton.icon(
              key: const Key('add_memory_cta'),
              icon: const Icon(LucideIcons.plus, size: 18),
              label: Text(_addButtonLabel(ctrl.selectedTier)),
              style: FilledButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              ),
              onPressed: () async {
                final result = await showDialog<dynamic>(
                  context: context,
                  builder: (ctx) => MemoryEditDialog(
                    activeCharacterInstanceId: ctrl.activeCharacterInstanceId,
                    initialTier: ctrl.selectedTier,
                  ),
                );
                if (result is MemoryCreate) {
                  await ctrl.createMemory(result);
                }
              },
            ),
          ],
        ),
        const SizedBox(height: CompanionSpacing.sm),

        // Filter Pills Row + 1-click Clear Filters
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _buildFilterChipGroup(
                context,
                title: 'Status',
                selectedValue: ctrl.selectedStatusFilter,
                options: const [
                  ('all', 'All Status'),
                  ('verified', 'Verified'),
                  ('pending', 'Pending Review'),
                  ('conflicts', 'Conflicts'),
                ],
                onSelected: ctrl.setStatusFilter,
              ),
              const SizedBox(width: CompanionSpacing.md),
              _buildFilterChipGroup(
                context,
                title: 'Scope',
                selectedValue: ctrl.selectedScopeFilter,
                options: [
                  ('all', 'All Scopes'),
                  ('profile', 'Profile'),
                  if (ctrl.activeCharacterInstanceId != null)
                    ('character', 'Character'),
                ],
                onSelected: ctrl.setScopeFilter,
              ),
              const SizedBox(width: CompanionSpacing.md),
              _buildFilterChipGroup(
                context,
                title: 'Category',
                selectedValue: ctrl.selectedCategoryFilter,
                options: [
                  const ('all', 'All Categories'),
                  if (ctrl.selectedTier != 'short_term') ...[
                    const ('fact', 'Facts'),
                    const ('preference', 'Preferences'),
                  ],
                  if (ctrl.selectedTier == 'short_term')
                    const ('context', 'Context'),
                ],
                onSelected: ctrl.setCategoryFilter,
              ),
              if (hasFilters) ...[
                const SizedBox(width: CompanionSpacing.sm),
                ActionChip(
                  key: const Key('memory_clear_filters_button'),
                  avatar: const Icon(LucideIcons.x, size: 14),
                  label: const Text('Clear Filters'),
                  visualDensity: VisualDensity.compact,
                  onPressed: () => _clearAllFilters(ctrl),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  String _addButtonLabel(String tier) {
    switch (tier) {
      case 'knowledge':
        return 'Add Knowledge';
      case 'short_term':
        return 'Add Context';
      default:
        return 'Add Memory';
    }
  }

  Widget _buildFilterChipGroup(
    BuildContext context, {
    required String title,
    required String selectedValue,
    required List<(String, String)> options,
    required void Function(String) onSelected,
  }) {
    final ext = Theme.of(context).extension<CompanionThemeExtension>();

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: options.map((opt) {
        final isSelected = selectedValue == opt.$1;
        return Padding(
          padding: const EdgeInsets.only(right: 6),
          child: ChoiceChip(
            label: Text(opt.$2),
            selected: isSelected,
            visualDensity: VisualDensity.compact,
            labelStyle: CompanionTypography.caption.copyWith(
              color: isSelected ? Colors.white : ext?.textSecondary,
              fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
            ),
            selectedColor: ext?.accent ?? CompanionColors.lightAccent,
            onSelected: (_) => onSelected(opt.$1),
          ),
        );
      }).toList(),
    );
  }

  String _searchHintForTier(String tier) {
    return switch (tier) {
      'knowledge' => 'Search Knowledge...',
      'long_term' => 'Search Long-Term...',
      'short_term' => 'Search Short-Term...',
      _ => 'Search memories...',
    };
  }
}
