import 'dart:async';

import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:cupertino_ui/cupertino_ui.dart'
    show GlobalCupertinoLocalizations;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../configs/app_config.dart';
import '../core/theme/theme.dart';
import '../features/dashboard/presentation/dashboard_page.dart';
import '../features/settings/application/user_preferences.dart';
import '../l10n/app_localizations.dart';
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
    Future.microtask(() => ref.read(appStartupProvider.notifier).initialize());
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(appWindowControllerProvider);
    final themeMode = ref.watch(
      userPreferencesControllerProvider.select((prefs) => prefs.themeMode),
    );
    final language = ref.watch(
      userPreferencesControllerProvider.select((prefs) => prefs.language),
    );
    final colorArgb = ref.watch(
      userPreferencesControllerProvider.select(
        (prefs) => prefs.dogEarColorArgb,
      ),
    );
    final accent = Color(0xFF000000 | (colorArgb & 0xFFFFFF));

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: AppConfig.appName,
      theme: buildAppTheme(Brightness.light, accent),
      darkTheme: buildAppTheme(Brightness.dark, accent),
      themeMode: themeMode,
      locale: language.locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const DashboardPage(),
    );
  }
}
