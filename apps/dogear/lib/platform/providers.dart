import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'file_dialog_service.dart';
import 'installed_apps_service.dart';
import 'overlay_service.dart';
import 'window_service.dart';
import 'windows/native_window_bridge.dart';
import 'windows/windows_file_dialog_service.dart';
import 'windows/windows_installed_apps_service.dart';
import 'windows/windows_overlay_service.dart';
import 'windows/windows_window_service.dart';

final windowServiceProvider = Provider<WindowService>((ref) {
  final service = WindowsWindowService(NativeWindowBridge());
  ref.onDispose(service.dispose);
  return service;
});

final overlayServiceProvider = Provider<OverlayService>((ref) {
  final service = WindowsOverlayService(NativeWindowBridge());
  ref.onDispose(service.dispose);
  return service;
});

final installedAppsServiceProvider = Provider<InstalledAppsService>(
  (ref) => WindowsInstalledAppsService(),
);

final fileDialogServiceProvider = Provider<FileDialogService>(
  (ref) => WindowsFileDialogService(),
);
