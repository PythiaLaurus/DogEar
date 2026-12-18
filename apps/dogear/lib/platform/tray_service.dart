import 'dart:async';
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tray_manager/tray_manager.dart';

import '../configs/app_config.dart';
import 'windows/windows_tray_icon.dart';

/// Picks the pre-rendered tray icon closest to the system small-icon metric.
int trayIconPngSizeFor(int systemSmallIconSize) {
  var best = TrayManagerService.trayPngSizes.first;
  for (final size in TrayManagerService.trayPngSizes) {
    if ((size - systemSmallIconSize).abs() <
        (best - systemSmallIconSize).abs()) {
      best = size;
    }
  }
  return best;
}

/// Owns the system tray icon, menu, and click callbacks.
abstract interface class TrayService {
  Future<void> initialize({
    required Future<void> Function() onShow,
    required Future<void> Function() onHide,
    required Future<void> Function() onExit,
  });

  Future<void> setVisible(bool visible);

  Future<void> setLabels({
    required String open,
    required String hide,
    required String exit,
  });

  void dispose();
}

class TrayManagerService implements TrayService {
  static const String iconPath = 'assets/system/tray_icon.ico';
  static const List<int> trayPngSizes = [
    16,
    20,
    24,
    28,
    32,
    36,
    40,
    44,
    48,
    56,
    64,
    72,
    80,
  ];

  TrayIcon? _trayIcon;
  Menu? _menu;
  ListenerId? _trayListenerId;
  MenuItem? _openItem;
  MenuItem? _hideItem;
  MenuItem? _exitItem;
  final List<({MenuItem item, ListenerId listenerId})> _menuItems = [];
  bool _initialized = false;

  @override
  Future<void> initialize({
    required Future<void> Function() onShow,
    required Future<void> Function() onHide,
    required Future<void> Function() onExit,
  }) async {
    if (_initialized) return;

    final trayIcon = TrayIcon.create();
    if (trayIcon == null) {
      throw StateError('Unable to create the system tray icon.');
    }

    try {
      final icon = _loadIcon();
      if (icon == null) {
        throw StateError('Unable to load the tray icon asset.');
      }
      trayIcon.icon = icon;
      trayIcon.setTooltip(AppConfig.appName);

      final menu = Menu.create();
      if (menu == null) {
        throw StateError('Unable to create the system tray menu.');
      }
      _openItem = _addMenuItem(menu, 'Open panel', onShow);
      _hideItem = _addMenuItem(menu, 'Hide panel', onHide);
      _exitItem = _addMenuItem(menu, 'Exit', onExit);

      trayIcon.setContextMenu(menu);
      trayIcon.setContextMenuTrigger(ContextMenuTrigger.rightClicked);

      _trayListenerId = trayIcon.addListener((event) {
        if (event is TrayIconClickedEvent) {
          unawaited(onShow());
        }
      });

      _trayIcon = trayIcon;
      _menu = menu;
      _initialized = true;
      trayIcon.setVisible(true);
    } catch (_) {
      dispose();
      rethrow;
    }
  }

  Image? _loadIcon() {
    if (Platform.isWindows) {
      final pngSize = trayIconPngSizeFor(systemTrayIconMetric());
      final icon = ImageAsset.fromAsset('assets/system/tray_icon_$pngSize.png');
      if (icon != null) return icon;
    }
    return ImageAsset.fromAsset(iconPath);
  }

  MenuItem _addMenuItem(
    Menu menu,
    String label,
    Future<void> Function() onPressed,
  ) {
    final item = MenuItem.createWithLabelAndType(label, MenuItemType.normal);
    if (item == null) {
      throw StateError('Unable to create the tray menu item: $label');
    }
    final listenerId = item.addListener((event) {
      if (event is MenuItemClickedEvent) {
        unawaited(onPressed());
      }
    });
    _menuItems.add((item: item, listenerId: listenerId));
    menu.addItem(item);
    return item;
  }

  @override
  Future<void> setVisible(bool visible) async {
    if (!_initialized) return;
    _trayIcon?.setVisible(visible);
  }

  @override
  Future<void> setLabels({
    required String open,
    required String hide,
    required String exit,
  }) async {
    _openItem?.label = open;
    _hideItem?.label = hide;
    _exitItem?.label = exit;
  }

  @override
  void dispose() {
    final trayIcon = _trayIcon;
    final trayListenerId = _trayListenerId;
    if (trayIcon != null && trayListenerId != null) {
      trayIcon.removeListener(trayListenerId);
    }
    trayIcon?.dispose();
    _trayIcon = null;
    _trayListenerId = null;

    for (final entry in _menuItems) {
      entry.item.removeListener(entry.listenerId);
      entry.item.dispose();
    }
    _menuItems.clear();
    _openItem = null;
    _hideItem = null;
    _exitItem = null;

    _menu?.dispose();
    _menu = null;
    _initialized = false;
  }
}

final trayServiceProvider = Provider<TrayService>((ref) {
  final service = TrayManagerService();
  ref.onDispose(service.dispose);
  return service;
});
