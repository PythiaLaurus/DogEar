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
}

class TrayManagerService implements TrayService {
  static const String iconPath = 'assets/system/tray_icon.ico';

  bool _initialized = false;
  Future<void> Function()? _onShow;
  Future<void> Function()? _onHide;
  Future<void> Function()? _onExit;
  _TrayListener? _listener;

  @override
  Future<void> initialize({
    required Future<void> Function() onShow,
    required Future<void> Function() onHide,
    required Future<void> Function() onExit,
  }) async {
    _onShow = onShow;
    _onHide = onHide;
    _onExit = onExit;

    if (_initialized) return;

    _listener = _TrayListener(
      onShow: () => _onShow?.call(),
      onRightClick: () => trayManager.popUpContextMenu(),
    );
    trayManager.addListener(_listener!);
    await _applyIconAndMenu();
    _initialized = true;
  }

  @override
  Future<void> setVisible(bool visible) async {
    if (!_initialized) return;
    if (visible) {
      await _applyIconAndMenu();
    } else {
      await trayManager.destroy();
    }
  }

  Future<void> _applyIconAndMenu() async {
    await trayManager.setIcon(iconPath);
    await trayManager.setToolTip(AppConfig.appName);
    await trayManager.setContextMenu(
      Menu(
        items: [
          MenuItem(label: 'Open panel', onClick: (_) => _onShow?.call()),
          MenuItem(label: 'Hide panel', onClick: (_) => _onHide?.call()),
          MenuItem(label: 'Exit', onClick: (_) => _onExit?.call()),
        ],
      ),
    );
  }
}

class _TrayListener with TrayListener {
  _TrayListener({required this.onShow, required this.onRightClick});

  final void Function() onShow;
  final void Function() onRightClick;

  @override
  void onTrayIconMouseDown() => onShow();

  @override
  void onTrayIconRightMouseDown() => onRightClick();
}

final trayServiceProvider = Provider<TrayService>((ref) => TrayManagerService());
