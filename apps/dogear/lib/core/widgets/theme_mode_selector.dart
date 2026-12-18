import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../features/settings/application/user_preferences.dart';
import '../theme/theme.dart';

class ThemeModeSelector extends ConsumerWidget {
  const ThemeModeSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = context.appColors;
    final appTextStyles = context.appTextStyles;
    final themeMode = ref.watch(
      userPreferencesControllerProvider.select((prefs) => prefs.themeMode),
    );

    return IntrinsicWidth(
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: CupertinoSlidingSegmentedControl<ThemeMode>(
          onValueChanged: (ThemeMode? newThemeMode) {
            if (newThemeMode == null) return;
            unawaited(
              ref
                  .read(userPreferencesControllerProvider.notifier)
                  .updateThemeMode(newThemeMode),
            );
          },
          groupValue: themeMode,
          thumbColor: appColors.background,
          backgroundColor: appColors.primary,
          children: {
            for (final mode in ThemeMode.values)
              mode: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 8,
                ),
                child: Text(
                  mode.name,
                  style: appTextStyles.body,
                ),
              ),
          },
        ),
      ),
    );
  }
}
