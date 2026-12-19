import 'package:material_ui/material_ui.dart' show IconData, Icons;

enum SettingsCategory {
  shortcut(icon: Icons.keyboard, items: [SettingsItem.shortcut]),
  appearance(
    icon: Icons.palette,
    items: [
      SettingsItem.dogEarColor,
      SettingsItem.dogEarSize,
      SettingsItem.themeMode,
    ],
  ),
  system(
    icon: Icons.settings,
    items: [
      SettingsItem.language,
      SettingsItem.closeToTray,
      SettingsItem.showTrayIcon,
      SettingsItem.autostart,
      SettingsItem.resetUserPrefs,
    ],
  );

  final IconData icon;
  final List<SettingsItem> items;

  const SettingsCategory({required this.icon, required this.items});
}

enum SettingsItem {
  shortcut,
  dogEarColor,
  dogEarSize,
  language,
  themeMode,
  closeToTray,
  showTrayIcon,
  autostart,
  resetUserPrefs,
}
