import 'dart:async';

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

    return SegmentedButton<ThemeMode>(
      showSelectedIcon: false,
      style: ButtonStyle(
        backgroundColor: WidgetStateProperty.resolveWith(
          (states) => states.contains(WidgetState.selected)
              ? appColors.background
              : appColors.primary,
        ),
        foregroundColor: WidgetStatePropertyAll(appColors.textPrimary),
        textStyle: WidgetStatePropertyAll(appTextStyles.body),
        side: const WidgetStatePropertyAll(BorderSide.none),
        visualDensity: VisualDensity.compact,
      ),
      segments: [
        for (final mode in ThemeMode.values)
          ButtonSegment<ThemeMode>(
            value: mode,
            label: Text(mode.name),
          ),
      ],
      selected: {themeMode},
      onSelectionChanged: (selection) {
        unawaited(
          ref
              .read(userPreferencesControllerProvider.notifier)
              .updateThemeMode(selection.first),
        );
      },
    );
  }
}
