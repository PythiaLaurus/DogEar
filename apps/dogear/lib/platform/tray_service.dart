import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:tray_manager/tray_manager.dart';

import '../configs/app_config.dart';

/// Owns the system tray icon, menu, and click callbacks.
abstract interface class TrayService {
  Future<void> initialize({
    required Future<void> Function() onShow,
    required Future<void> Function() onHide,
    required Future<void> Function() onExit,
  });

  Future<void> setVisible(bool visible);

  void dispose();
}

class TrayManagerService implements TrayService {
  static const String iconPath = 'assets/system/tray_icon.ico';

  TrayIcon? _trayIcon;
  Menu? _menu;
  ListenerId? _trayListenerId;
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
      final icon = ImageAsset.fromAsset(iconPath);
      if (icon == null) {
        throw StateError('Unable to load the tray icon asset: $iconPath');
      }
      trayIcon.icon = icon;
      trayIcon.setTooltip(AppConfig.appName);

      final menu = Menu.create();
      if (menu == null) {
        throw StateError('Unable to create the system tray menu.');
      }
      _addMenuItem(menu, 'Open panel', onShow);
      _addMenuItem(menu, 'Hide panel', onHide);
      _addMenuItem(menu, 'Exit', onExit);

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

  void _addMenuItem(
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
  }

  @override
  Future<void> setVisible(bool visible) async {
    if (!_initialized) return;
    _trayIcon?.setVisible(visible);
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
