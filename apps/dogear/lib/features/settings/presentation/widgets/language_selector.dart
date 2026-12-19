import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../application/user_preferences.dart';

/// Dropdown language picker that scales to additional interface languages.
class LanguageSelector extends ConsumerWidget {
  const LanguageSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = context.appColors;
    final appTextStyles = context.appTextStyles;
    final l10n = context.l10n;
    final language = ref.watch(
      userPreferencesControllerProvider.select((prefs) => prefs.language),
    );
    final controller = ref.read(userPreferencesControllerProvider.notifier);
    final accent = Theme.of(context).colorScheme.primary;

    return PopupMenuButton<AppLanguage>(
      tooltip: '',
      borderRadius: BorderRadius.circular(10),
      position: PopupMenuPosition.under,
      color: appColors.background,
      surfaceTintColor: Colors.transparent,
      elevation: 3,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: appColors.onHover),
      ),
      onSelected: (next) {
        if (next == language) return;
        unawaited(controller.updateLanguage(next));
      },
      itemBuilder: (context) => [
        for (final option in AppLanguage.values)
          PopupMenuItem<AppLanguage>(
            value: option,
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SizedBox(
                    width: 22,
                    child: option == language
                        ? Icon(Icons.check_rounded, size: 18, color: accent)
                        : null,
                  ),
                  const SizedBox(width: 6),
                  Text(
                    l10n.t('language.${option.name}'),
                    style: appTextStyles.control.copyWith(
                      fontWeight: option == language
                          ? FontWeight.w600
                          : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
          decoration: BoxDecoration(
            color: appColors.primary,
            borderRadius: BorderRadius.circular(10),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.t('language.${language.name}'),
                style: appTextStyles.control,
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.expand_more_rounded,
                size: 18,
                color: appColors.textPrimary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
