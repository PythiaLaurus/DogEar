import 'dart:async';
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
  await windowManager.ensureInitialized();

  final appInstance = FlutterSingleInstance();
  if (!await appInstance.isFirstInstance()) {
    await appInstance.focus();
    exit(0);
  }

  FlutterSingleInstance.onFocus = (_) {
    unawaited(windowManager.show());
    unawaited(windowManager.focus());
  };

  final store = SharedPreferencesStore();
  final initialPreferences = await PreferencesRepository(store).load();
  final isSilent = args.contains(AppConfig.argSilent);

  final windowReady = windowManager.waitUntilReadyToShow(
    const WindowOptions(
      size: Size(500, 730),
      minimumSize: Size(500, 670),
      title: AppConfig.appName,
      center: true,
      backgroundColor: Colors.transparent,
      skipTaskbar: false,
      titleBarStyle: TitleBarStyle.hidden,
    ),
    () async {
      await windowManager.setAsFrameless();
      if (isSilent) {
        await windowManager.hide();
      } else {
        await windowManager.show();
        await windowManager.focus();
      }
    },
  );

  runApp(
    ProviderScope(
      overrides: [
        preferencesStoreProvider.overrideWithValue(store),
        initialPreferencesProvider.overrideWithValue(initialPreferences),
      ],
      child: const DogEarApp(),
    ),
  );

  await windowReady;
}
