import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_single_instance/flutter_single_instance.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

import 'app/app.dart';
import 'configs/app_config.dart';
import 'features/settings/data/preferences_repository.dart';
import 'platform/preferences_store.dart';

Future<void> main(List<String> args) async {
  WidgetsFlutterBinding.ensureInitialized();

  final appInstance = FlutterSingleInstance();
  if (!await appInstance.isFirstInstance()) {
    await appInstance.focus();
    exit(0);
  }

  final isSilent = args.contains(AppConfig.argSilent);
  final window = WindowManager.instance.getCurrent();
  if (window != null) {
    window
      ..title = AppConfig.appName
      ..titleBarStyle = TitleBarStyle.hidden
      ..isWindowControlButtonsVisible = false
      ..minimumSize = const Size(500, 670).toNative()
      ..setSize(const Size(500, 730).toNative(), false)
      ..center();
  }

  if (isSilent) {
    // The Flutter runner shows its window after the first frame. Intercept
    // that automatic show once so autostart launches stay hidden; later
    // tray/panel show calls run with the hook removed.
    WindowManager.instance.setWillShowHook((windowId) {
      WindowManager.instance.setWillShowHook(null);
    });
  }

  FlutterSingleInstance.onFocus = (_) {
    final window = WindowManager.instance.getCurrent();
    window?.show();
    window?.focus();
  };

  final store = SharedPreferencesStore();
  final initialPreferences = await PreferencesRepository(store).load();

  runApp(
    ProviderScope(
      overrides: [
        preferencesStoreProvider.overrideWithValue(store),
        initialPreferencesProvider.overrideWithValue(initialPreferences),
      ],
      child: const DogEarApp(),
    ),
  );
}
