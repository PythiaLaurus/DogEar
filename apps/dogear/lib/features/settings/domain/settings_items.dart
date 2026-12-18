import 'package:material_ui/material_ui.dart' show IconData, Icons;

enum SettingsCategory {
  shortcut(icon: Icons.keyboard, items: [SettingsItem.shortcut]),
  appearance(
    icon: Icons.palette,
    items: [SettingsItem.dogEarColor, SettingsItem.themeMode],
  ),
  system(
    icon: Icons.settings,
    items: [
      SettingsItem.closeToTray,
      SettingsItem.showTrayIcon,
      SettingsItem.autostart,
      SettingsItem.resetUserPrefs,
    ],
  );

  final IconData icon;
  final List<SettingsItem> items;

  String get title => name[0].toUpperCase() + name.substring(1);

  const SettingsCategory({required this.icon, required this.items});
}

enum SettingsItem {
  shortcut(
    function: 'Pin Active Window',
    description: 'Global hotkey to pin/unpin windows',
  ),
  dogEarColor(
    function: 'Dog Ear Color',
    description: 'Color of the overlay indicator',
  ),
  themeMode(function: 'App Theme', description: ''),
  closeToTray(
    function: 'Close to Tray',
    description: 'Keep running in background when closed',
  ),
  showTrayIcon(
    function: 'Show Tray Icon',
    description: 'Show icon in system tray area',
  ),
  autostart(
    function: 'Autostart',
    description: 'Start Dog Ear automatically on system boot',
  ),
  resetUserPrefs(function: 'Reset all settings', description: '');

  /// Function name.
  final String function;

  /// Description for the function.
  final String description;

  const SettingsItem({required this.function, required this.description});
}
