import 'package:hotkey_manager/hotkey_manager.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Manages global hotkey registration.
abstract interface class HotkeyService {
  /// Registers [hotKey] and replaces any existing binding for it.
  Future<void> register(HotKey hotKey, void Function() onPressed);

  /// Unregisters [hotKey] if it is registered.
  Future<void> unregister(HotKey hotKey);

  /// Temporarily unregisters all hotkeys while keeping bindings.
  Future<void> pause();

  /// Restores bindings paused by [pause].
  Future<void> resume();

  /// Clears all bindings and unregisters every hotkey.
  Future<void> unregisterAll();
}

class HotkeyManagerService implements HotkeyService {
  final Map<HotKey, void Function()> _bindings = {};
  bool _isPaused = false;

  @override
  Future<void> register(HotKey hotKey, void Function() onPressed) async {
    if (_bindings.remove(hotKey) != null && !_isPaused) {
      await hotKeyManager.unregister(hotKey);
    }
    _bindings[hotKey] = onPressed;
    if (!_isPaused) {
      await hotKeyManager.register(
        hotKey,
        keyDownHandler: (_) => onPressed(),
      );
    }
  }

  @override
  Future<void> unregister(HotKey hotKey) async {
    if (_bindings.remove(hotKey) == null) return;
    if (!_isPaused) {
      await hotKeyManager.unregister(hotKey);
    }
  }

  @override
  Future<void> pause() async {
    if (_isPaused) return;
    _isPaused = true;
    await hotKeyManager.unregisterAll();
  }

  @override
  Future<void> resume() async {
    if (!_isPaused) return;
    _isPaused = false;
    for (final entry in _bindings.entries) {
      await hotKeyManager.register(
        entry.key,
        keyDownHandler: (_) => entry.value(),
      );
    }
  }

  @override
  Future<void> unregisterAll() async {
    _bindings.clear();
    await hotKeyManager.unregisterAll();
  }
}

final hotkeyServiceProvider = Provider<HotkeyService>(
  (ref) => HotkeyManagerService(),
);
