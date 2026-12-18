import 'dart:ui' show Color;

import 'package:dogear/features/settings/data/preferences_repository.dart';
import 'package:dogear/features/settings/domain/user_preferences_state.dart';
import 'package:dogear/platform/autostart_service.dart';
import 'package:dogear/platform/hotkey_service.dart';
import 'package:dogear/platform/overlay_service.dart';
import 'package:dogear/platform/preferences_store.dart';
import 'package:dogear/platform/providers.dart';
import 'package:dogear/platform/tray_service.dart';
import 'package:dogear/platform/window_service.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hotkey_manager/hotkey_manager.dart';

class FakePreferencesStore implements PreferencesStore {
  final Map<String, Map<String, dynamic>> data = {};
  bool failWrites = false;

  @override
  Future<Map<String, dynamic>?> readJson(String key) async => data[key];

  @override
  Future<void> writeJson(String key, Map<String, dynamic> value) async {
    if (failWrites) throw Exception('write failed');
    data[key] = Map<String, dynamic>.from(value);
  }
}

class FakeHotkeyService implements HotkeyService {
  final List<HotKey> registered = [];
  final List<HotKey> unregistered = [];
  final Map<HotKey, void Function()> bindings = {};
  HotKey? failOnRegister;

  @override
  Future<void> register(HotKey hotKey, void Function() onPressed) async {
    if (failOnRegister == hotKey) throw Exception('register failed');
    registered.add(hotKey);
    bindings[hotKey] = onPressed;
  }

  @override
  Future<void> unregister(HotKey hotKey) async {
    unregistered.add(hotKey);
    bindings.remove(hotKey);
  }

  @override
  Future<void> pause() async {}

  @override
  Future<void> resume() async {}

  @override
  Future<void> unregisterAll() async {
    bindings.clear();
  }
}

class FakeTrayService implements TrayService {
  bool initialized = false;
  bool visible = false;
  bool failSetVisible = false;
  final List<bool> visibilityCalls = [];
  Future<void> Function()? onShow;
  Future<void> Function()? onHide;
  Future<void> Function()? onExit;

  @override
  Future<void> initialize({
    required Future<void> Function() onShow,
    required Future<void> Function() onHide,
    required Future<void> Function() onExit,
  }) async {
    initialized = true;
    this.onShow = onShow;
    this.onHide = onHide;
    this.onExit = onExit;
  }

  @override
  Future<void> setVisible(bool visible) async {
    if (failSetVisible) throw Exception('setVisible failed');
    visibilityCalls.add(visible);
    this.visible = visible;
  }
}

class FakeAutostartService implements AutostartService {
  bool enabled = false;
  bool succeed = true;
  final List<bool> calls = [];

  @override
  Future<bool> isEnabled() async => enabled;

  @override
  Future<bool> setEnabled(bool enabled) async {
    calls.add(enabled);
    if (!succeed) return false;
    this.enabled = enabled;
    return true;
  }
}

class FakeOverlayService implements OverlayService {
  @override
  void Function(int targetHandle)? onTargetDestroyed;

  int nextOverlayHandle = 500;
  bool failAdd = false;
  bool disposed = false;
  final List<int> added = [];
  final List<int> removed = [];
  final List<Color> colors = [];

  @override
  int addOverlay(int targetHandle) {
    added.add(targetHandle);
    return failAdd ? 0 : nextOverlayHandle++;
  }

  @override
  bool removeOverlay(int targetHandle) {
    removed.add(targetHandle);
    return true;
  }

  @override
  void updateColor(Color color) {
    colors.add(color);
  }

  @override
  void dispose() {
    disposed = true;
  }
}

class FakeWindowService implements WindowService {
  @override
  int foregroundWindowHandle = 10;

  @override
  int activeWindowHandle = 10;

  ToggleTopmostResult nextToggle = const ToggleTopmostResult(
    windowHandle: 100,
    shouldTopmost: true,
    isSuccess: true,
  );
  String? processName = 'notepad.exe';
  bool docked = false;
  final List<int> foregroundCalls = [];

  @override
  bool isWindowDocked(int windowHandle) => docked;

  @override
  String? getProcessName(int windowHandle) => processName;

  @override
  bool setForegroundWindow(int windowHandle) {
    foregroundCalls.add(windowHandle);
    return true;
  }

  @override
  bool setTopmost(int windowHandle, bool topmost) => true;

  @override
  ToggleTopmostResult toggleUnderCursorTopmost() => nextToggle;
}

class TestHarness {
  TestHarness({UserPreferencesState? initial}) {
    container = ProviderContainer(
      overrides: [
        initialPreferencesProvider.overrideWithValue(
          initial ?? UserPreferencesState.initialize(),
        ),
        preferencesStoreProvider.overrideWithValue(store),
        hotkeyServiceProvider.overrideWithValue(hotkeys),
        trayServiceProvider.overrideWithValue(tray),
        autostartServiceProvider.overrideWithValue(autostart),
        windowServiceProvider.overrideWithValue(windows),
        overlayServiceProvider.overrideWithValue(overlay),
      ],
    );
  }

  final FakePreferencesStore store = FakePreferencesStore();
  final FakeHotkeyService hotkeys = FakeHotkeyService();
  final FakeTrayService tray = FakeTrayService();
  final FakeAutostartService autostart = FakeAutostartService();
  final FakeOverlayService overlay = FakeOverlayService();
  final FakeWindowService windows = FakeWindowService();
  late final ProviderContainer container;

  void dispose() => container.dispose();
}
