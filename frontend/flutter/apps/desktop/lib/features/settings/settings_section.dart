import 'package:companion_design/companion_design.dart';
import 'package:flutter/material.dart';

/// Categorized settings sections mirrored across Web and Flutter Desktop.
enum SettingsSectionId {
  appearance,
  general,
  notifications,
  profiles,
  runtime,
  storage,
  voice,
  tools,
  health,
  network,
}

/// Truthful availability status for a settings section.
enum SettingsSectionStatus {
  available,
  planned,
}

/// Metadata describing one categorized settings section.
@immutable
class SettingsSectionMeta {
  const SettingsSectionMeta({
    required this.id,
    required this.label,
    required this.description,
    required this.icon,
    required this.status,
    this.milestoneHint,
    this.plannedSummary,
    this.keywords = const <String>[],
  });

  final SettingsSectionId id;
  final String label;
  final String description;
  final IconData icon;
  final SettingsSectionStatus status;
  final String? milestoneHint;
  final String? plannedSummary;
  final List<String> keywords;
}

/// Ordered catalog of Desktop settings sections (active first, then planned).
const List<SettingsSectionMeta> kSettingsSections = <SettingsSectionMeta>[
  SettingsSectionMeta(
    id: SettingsSectionId.appearance,
    label: 'Appearance',
    description: 'Theme, wallpaper, glass & motion',
    icon: LucideIcons.palette,
    status: SettingsSectionStatus.available,
    keywords: <String>[
      'theme',
      'dark',
      'light',
      'system',
      'accent',
      'color',
      'wallpaper',
      'background',
      'glass',
      'blur',
      'opacity',
      'density',
      'animation',
      'motion',
      'intensity',
    ],
  ),
  SettingsSectionMeta(
    id: SettingsSectionId.general,
    label: 'General & Lifecycle',
    description: 'Window bounds, tray & startup',
    icon: LucideIcons.slidersHorizontal,
    status: SettingsSectionStatus.available,
    keywords: <String>['window', 'tray', 'close', 'exit', 'startup', 'lifecycle'],
  ),
  SettingsSectionMeta(
    id: SettingsSectionId.notifications,
    label: 'Notifications & Quiet Hours',
    description: 'Alert sound & quiet schedule',
    icon: LucideIcons.bell,
    status: SettingsSectionStatus.available,
    keywords: <String>['quiet', 'dnd', 'sound', 'chime', 'alarm', 'reminder'],
  ),
  SettingsSectionMeta(
    id: SettingsSectionId.profiles,
    label: 'Profiles & Privacy',
    description: 'Profile access & device lock',
    icon: LucideIcons.userCheck,
    status: SettingsSectionStatus.available,
    keywords: <String>['profile', 'pin', 'lock', 'privacy', 'access', 'pairing'],
  ),
  SettingsSectionMeta(
    id: SettingsSectionId.runtime,
    label: 'AI & Models',
    description: 'Active model, library & connection',
    icon: LucideIcons.cpu,
    status: SettingsSectionStatus.available,
    keywords: <String>['model', 'llm', 'vram', 'dpapi', 'token', 'url', 'pid', 'server'],
  ),
  SettingsSectionMeta(
    id: SettingsSectionId.storage,
    label: 'Storage & Folders',
    description: 'Library folder, disk usage & logs',
    icon: LucideIcons.hardDrive,
    status: SettingsSectionStatus.available,
    keywords: <String>['storage', 'diagnostics', 'bootstrap', 'cache', 'logs', 'paths'],
  ),
  SettingsSectionMeta(
    id: SettingsSectionId.voice,
    label: 'Voice & Audio',
    description: 'Mic, speaker, speech & shortcuts',
    icon: LucideIcons.mic,
    status: SettingsSectionStatus.available,
    keywords: <String>['voice', 'mic', 'audio', 'stt', 'tts', 'barge-in', 'whisper', 'shortcut'],
  ),
  SettingsSectionMeta(
    id: SettingsSectionId.tools,
    label: 'Tools & Safety',
    description: 'Permissions, web & activity log',
    icon: LucideIcons.shieldCheck,
    status: SettingsSectionStatus.available,
    keywords: <String>['tools', 'd9', 'safety', 'kill switch', 'web', 'permissions'],
  ),
  SettingsSectionMeta(
    id: SettingsSectionId.health,
    label: 'Performance & Gaming',
    description: 'Low-impact mode, game list & capacity',
    icon: LucideIcons.gauge,
    status: SettingsSectionStatus.available,
    keywords: <String>[
      'performance',
      'gaming',
      'low-impact',
      'eco',
      'vram',
      'ram',
      'cooldown',
      'health',
      'resources',
    ],
  ),
  SettingsSectionMeta(
    id: SettingsSectionId.network,
    label: 'Network & Mesh',
    description: 'Local network & companion sync',
    icon: LucideIcons.globe,
    status: SettingsSectionStatus.planned,
    milestoneHint: 'Coming Soon',
    plannedSummary:
        'Connect trusted devices on your local network and sync with your mobile companion securely.',
    keywords: <String>['network', 'mesh', 'tailscale', 'lan', 'remote', 'mobile'],
  ),
];

/// Consolidated 6-row sidebar categories for calm Settings navigation.
enum SettingsCategoryId {
  general,
  appearance,
  aiModels,
  systemPerformance,
  voice,
  tools,
}

/// Metadata for a top-level consolidated Settings sidebar category.
@immutable
class SettingsCategoryMeta {
  const SettingsCategoryMeta({
    required this.id,
    required this.label,
    required this.description,
    required this.icon,
    required this.primarySection,
    required this.sections,
  });

  final SettingsCategoryId id;
  final String label;
  final String description;
  final IconData icon;
  final SettingsSectionId primarySection;
  final List<SettingsSectionId> sections;
}

/// Six airy top-level categories grouping all 10 [SettingsSectionId] views.
const List<SettingsCategoryMeta> kSettingsCategories = <SettingsCategoryMeta>[
  SettingsCategoryMeta(
    id: SettingsCategoryId.general,
    label: 'General',
    description: 'Startup, alerts & profiles',
    icon: LucideIcons.slidersHorizontal,
    primarySection: SettingsSectionId.general,
    sections: <SettingsSectionId>[
      SettingsSectionId.general,
      SettingsSectionId.notifications,
      SettingsSectionId.profiles,
    ],
  ),
  SettingsCategoryMeta(
    id: SettingsCategoryId.appearance,
    label: 'Appearance',
    description: 'Theme, glass, text & motion',
    icon: LucideIcons.palette,
    primarySection: SettingsSectionId.appearance,
    sections: <SettingsSectionId>[SettingsSectionId.appearance],
  ),
  SettingsCategoryMeta(
    id: SettingsCategoryId.aiModels,
    label: 'AI & Models',
    description: 'Active model, library & connection',
    icon: LucideIcons.cpu,
    primarySection: SettingsSectionId.runtime,
    sections: <SettingsSectionId>[SettingsSectionId.runtime],
  ),
  SettingsCategoryMeta(
    id: SettingsCategoryId.systemPerformance,
    label: 'System & Performance',
    description: 'Resources, storage & network',
    icon: LucideIcons.gauge,
    primarySection: SettingsSectionId.health,
    sections: <SettingsSectionId>[
      SettingsSectionId.health,
      SettingsSectionId.storage,
      SettingsSectionId.network,
    ],
  ),
  SettingsCategoryMeta(
    id: SettingsCategoryId.voice,
    label: 'Voice & Audio',
    description: 'Mic, speaker, speech & shortcuts',
    icon: LucideIcons.mic,
    primarySection: SettingsSectionId.voice,
    sections: <SettingsSectionId>[SettingsSectionId.voice],
  ),
  SettingsCategoryMeta(
    id: SettingsCategoryId.tools,
    label: 'Tools & Safety',
    description: 'Permissions, web & activity log',
    icon: LucideIcons.shieldCheck,
    primarySection: SettingsSectionId.tools,
    sections: <SettingsSectionId>[SettingsSectionId.tools],
  ),
];

/// Resolves the owning consolidated category for any [SettingsSectionId].
SettingsCategoryMeta settingsCategoryForSection(SettingsSectionId id) {
  for (final cat in kSettingsCategories) {
    if (cat.sections.contains(id)) return cat;
  }
  return kSettingsCategories.first;
}

/// Filters consolidated sidebar categories by [query] using [filterSettingsSections].
List<SettingsCategoryMeta> filterSettingsCategories(String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) {
    return kSettingsCategories;
  }
  final matchedIds = filterSettingsSections(query).map((s) => s.id).toSet();
  return kSettingsCategories.where((cat) {
    if (cat.label.toLowerCase().contains(normalized) ||
        cat.description.toLowerCase().contains(normalized)) {
      return true;
    }
    return cat.sections.any(matchedIds.contains);
  }).toList(growable: false);
}

/// Returns canonical metadata for a given [SettingsSectionId].
SettingsSectionMeta settingsSectionMetaFor(SettingsSectionId id) {
  return kSettingsSections.firstWhere((meta) => meta.id == id);
}

/// Filters settings sections by [query] across label, description, milestone, and keywords.
List<SettingsSectionMeta> filterSettingsSections(String query) {
  final normalized = query.trim().toLowerCase();
  if (normalized.isEmpty) {
    return kSettingsSections;
  }
  return kSettingsSections.where((section) {
    if (section.label.toLowerCase().contains(normalized)) return true;
    if (section.description.toLowerCase().contains(normalized)) return true;
    if (section.milestoneHint != null &&
        section.milestoneHint!.toLowerCase().contains(normalized)) {
      return true;
    }
    return section.keywords.any((kw) => kw.toLowerCase().contains(normalized));
  }).toList(growable: false);
}
