import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../configs/app_config.dart';
import '../core/theme/theme.dart';
import '../core/widgets/custom_window_frame.dart';
import '../features/settings/application/user_preferences.dart';
import '../features/settings/presentation/settings_page.dart';
import 'app_startup.dart';
import 'app_window_controller.dart';

class DogEarApp extends ConsumerStatefulWidget {
  const DogEarApp({super.key});

  @override
  ConsumerState<DogEarApp> createState() => _DogEarAppState();
}

class _DogEarAppState extends ConsumerState<DogEarApp> {
  @override
  void initState() {
    super.initState();
    Future.microtask(
      () => ref.read(appStartupProvider.notifier).initialize(),
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appWindowControllerProvider);
    final themeMode = ref.watch(
      userPreferencesControllerProvider.select((prefs) => prefs.themeMode),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppConfig.appName,
      theme: buildAppTheme(Brightness.light),
      darkTheme: buildAppTheme(Brightness.dark),
      themeMode: themeMode,
      builder: (context, child) {
        return WindowRoundedCorners(child: child!);
      },
      home: const SettingsPage(),
    );
  }
}
