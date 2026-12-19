import 'dart:ui' show Locale, PlatformDispatcher;

import 'package:flutter/widgets.dart';

import 'app_language.dart';

export 'app_language.dart';

/// Application strings for English and Simplified Chinese.
class AppLocalizations {
  const AppLocalizations(this.locale, this._messages);

  final Locale locale;
  final Map<String, String> _messages;

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static const List<Locale> supportedLocales = [Locale('en'), Locale('zh')];

  static AppLocalizations of(BuildContext context) {
    final value = Localizations.of<AppLocalizations>(context, AppLocalizations);
    return value ?? forLocale(const Locale('en'));
  }

  static AppLocalizations forLocale(Locale locale) =>
      locale.languageCode == 'zh' ? chinese : english;

  static AppLocalizations resolve(
    AppLanguage language, {
    Locale? systemLocale,
  }) {
    final locale =
        language.locale ?? systemLocale ?? PlatformDispatcher.instance.locale;
    return forLocale(locale);
  }

  String t(String key) => _messages[key] ?? key;

  static const AppLocalizations english = AppLocalizations(Locale('en'), {
    'tab.settings': 'Settings',
    'tab.pinned': 'Pinned',
    'tab.autoPin': 'Auto-pin',
    'category.shortcut': 'Shortcut',
    'category.appearance': 'Appearance',
    'category.system': 'System',
    'settings.shortcut.title': 'Pin Active Window',
    'settings.shortcut.description': 'Global hotkey to pin/unpin windows',
    'settings.dogEarColor.title': 'Dog Ear Color',
    'settings.dogEarColor.description':
        'Color of the overlay indicator and app accent',
    'settings.dogEarSize.title': 'Dog Ear Size',
    'settings.dogEarSize.description':
        'Size of the corner overlay indicator, scaled by window DPI',
    'settings.language.title': 'Language',
    'settings.language.description': 'Interface language',
    'settings.themeMode.title': 'App Theme',
    'settings.themeMode.description': '',
    'settings.closeToTray.title': 'Close to Tray',
    'settings.closeToTray.description':
        'Keep running in background when closed',
    'settings.showTrayIcon.title': 'Show Tray Icon',
    'settings.showTrayIcon.description': 'Show icon in system tray area',
    'settings.autostart.title': 'Autostart',
    'settings.autostart.description': 'Start automatically on system boot',
    'settings.resetUserPrefs.title': 'Reset all settings',
    'settings.resetUserPrefs.description': '',
    'language.system': 'System',
    'language.zh': '中文',
    'language.en': 'English',
    'theme.system': 'System',
    'theme.light': 'Light',
    'theme.dark': 'Dark',
    'shortcut.pressAnyKey': 'Press any key...',
    'shortcut.none': 'No Shortcut',
    'colorPicker.title': 'Pick Dog Ear Color',
    'colorPicker.done': 'Done',
    'colorPicker.hexLabel': 'HEX Color',
    'resetDialog.title': 'Reset all settings to default?',
    'resetDialog.confirm': 'Confirm',
    'resetDialog.cancel': 'Cancel',
    'pinned.emptyTitle': 'No pinned windows',
    'pinned.emptyBody': 'Pin a window with the global hotkey to see it here.',
    'pinned.unpin': 'Unpin',
    'pinned.autoPin': 'Auto-pin on launch',
    'pinned.handle': 'Handle',
    'pinned.process': 'Process',
    'pinned.executable': 'Executable',
    'selectAll': 'Select all',
    'clearSelection': 'Clear selection',
    'autoPin.emptyTitle': 'No auto-pin applications',
    'autoPin.emptyBody':
        'Add applications from the Pinned page or choose an application here.',
    'autoPin.add': 'Custom application',
    'autoPin.remove': 'Remove',
    'picker.title': 'Choose an application',
    'picker.searchHint': 'Search applications',
    'picker.choosePath': 'Choose executable path...',
    'picker.loading': 'Loading applications...',
    'picker.empty': 'No applications found',
    'picker.error': 'Could not load installed applications.',
    'picker.retry': 'Retry',
    'tray.open': 'Open panel',
    'tray.hide': 'Hide panel',
    'tray.exit': 'Exit',
  });

  static const AppLocalizations chinese = AppLocalizations(Locale('zh'), {
    'tab.settings': '设置',
    'tab.pinned': '已固定',
    'tab.autoPin': '自动固定',
    'category.shortcut': '快捷键',
    'category.appearance': '外观',
    'category.system': '系统',
    'settings.shortcut.title': '固定当前窗口',
    'settings.shortcut.description': '用于置顶或取消置顶窗口的全局快捷键',
    'settings.dogEarColor.title': '折角颜色',
    'settings.dogEarColor.description': '覆盖标记与应用主题的强调色',
    'settings.dogEarSize.title': '折角大小',
    'settings.dogEarSize.description': '覆盖标记的大小，随窗口 DPI 缩放',
    'settings.language.title': '语言',
    'settings.language.description': '界面显示语言',
    'settings.themeMode.title': '应用主题',
    'settings.themeMode.description': '',
    'settings.closeToTray.title': '关闭到托盘',
    'settings.closeToTray.description': '关闭窗口后继续在后台运行',
    'settings.showTrayIcon.title': '显示托盘图标',
    'settings.showTrayIcon.description': '在系统托盘中显示图标',
    'settings.autostart.title': '开机自启',
    'settings.autostart.description': '系统启动时自动运行',
    'settings.resetUserPrefs.title': '重置所有设置',
    'settings.resetUserPrefs.description': '',
    'language.system': '跟随系统',
    'language.zh': '中文',
    'language.en': 'English',
    'theme.system': '跟随系统',
    'theme.light': '浅色',
    'theme.dark': '深色',
    'shortcut.pressAnyKey': '请按下快捷键…',
    'shortcut.none': '未设置快捷键',
    'colorPicker.title': '选择折角颜色',
    'colorPicker.done': '完成',
    'colorPicker.hexLabel': 'HEX 颜色',
    'resetDialog.title': '将所有设置恢复为默认值？',
    'resetDialog.confirm': '确认',
    'resetDialog.cancel': '取消',
    'pinned.emptyTitle': '暂无已固定窗口',
    'pinned.emptyBody': '使用全局快捷键固定窗口后，会在这里显示。',
    'pinned.unpin': '取消置顶',
    'pinned.autoPin': '启动时自动固定',
    'pinned.handle': '句柄',
    'pinned.process': '进程',
    'pinned.executable': '可执行文件',
    'selectAll': '全选',
    'clearSelection': '取消全选',
    'autoPin.emptyTitle': '暂无自动固定应用',
    'autoPin.emptyBody': '可以从“已固定”页面添加，或在此处选择应用。',
    'autoPin.add': '自定义应用',
    'autoPin.remove': '移除',
    'picker.title': '选择应用',
    'picker.searchHint': '搜索应用',
    'picker.choosePath': '选择应用路径…',
    'picker.loading': '正在加载应用…',
    'picker.empty': '没有找到应用',
    'picker.error': '无法加载已安装的应用。',
    'picker.retry': '重试',
    'tray.open': '打开面板',
    'tray.hide': '隐藏面板',
    'tray.exit': '退出',
  });
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'zh';

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations.forLocale(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension L10nContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}
