import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'overlay_service.dart';
import 'window_service.dart';
import 'windows/native_window_bridge.dart';
import 'windows/windows_overlay_service.dart';
import 'windows/windows_window_service.dart';

final windowServiceProvider = Provider<WindowService>(
  (ref) => WindowsWindowService(NativeWindowBridge()),
);

final overlayServiceProvider = Provider<OverlayService>((ref) {
  final service = WindowsOverlayService(NativeWindowBridge());
  ref.onDispose(service.dispose);
  return service;
});
