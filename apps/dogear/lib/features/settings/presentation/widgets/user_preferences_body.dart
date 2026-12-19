import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/color_picker/color_picker.dart';
import '../../../../core/widgets/shortcut_recorder.dart';
import '../../../../core/widgets/theme_mode_selector.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../../platform/hotkey_service.dart';
import '../../application/user_preferences.dart';
import 'dog_ear_size_selector.dart';
import 'language_selector.dart';

class UserPreferencesBody extends ConsumerStatefulWidget {
  const UserPreferencesBody({super.key});

  @override
  ConsumerState<UserPreferencesBody> createState() =>
      _UserPreferencesBodyState();
}

class _UserPreferencesBodyState extends ConsumerState<UserPreferencesBody> {
  Future<void> _pickColor(Color initialColor) async {
    final appColors = context.appColors;
    final appTextStyles = context.appTextStyles;
    final l10n = context.l10n;
    final prefsController = ref.read(
      userPreferencesControllerProvider.notifier,
    );

    var selectedColor = initialColor;

    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: false,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: appColors.background,
              titlePadding: const EdgeInsets.fromLTRB(30, 20, 20, 0),
              title: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(l10n.t('colorPicker.title'), style: appTextStyles.title),
                  IconButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    visualDensity: VisualDensity.compact,
                    mouseCursor: SystemMouseCursors.click,
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              contentPadding: const EdgeInsets.fromLTRB(0, 4, 0, 20),
              content: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ProColorPicker(
                  pickerColor: selectedColor,
                  onColorChanged: (color) {
                    setDialogState(() => selectedColor = color);
                    prefsController.previewDogEarColor(color.toARGB32());
                  },
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  style: ButtonStyle(
                    mouseCursor: const WidgetStatePropertyAll(
                      SystemMouseCursors.click,
                    ),
                  ),
                  child: Text(l10n.t('colorPicker.done')),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true) {
      await prefsController.updateDogEarColor(selectedColor.toARGB32());
    } else {
      prefsController.cancelDogEarColorPreview(initialColor.toARGB32());
    }
  }

  Future<void> _resetUserPrefs() async {
    final appColors = context.appColors;
    final appTextStyles = context.appTextStyles;
    final l10n = context.l10n;

    final confirmed = await showDialog<bool>(
      context: context,
      useRootNavigator: false,
      builder: (dialogContext) {
        return AlertDialog(
          titlePadding: const EdgeInsets.fromLTRB(40, 40, 40, 30),
          backgroundColor: appColors.background,
          title: Text(
            l10n.t('resetDialog.title'),
            style: appTextStyles.title,
            textAlign: TextAlign.center,
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ButtonStyle(
                visualDensity: VisualDensity.comfortable,
                mouseCursor: const WidgetStatePropertyAll(
                  SystemMouseCursors.click,
                ),
              ),
              child: Text(
                l10n.t('resetDialog.confirm'),
                style: appTextStyles.bodyLarge.alertColor(),
              ),
            ),
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              style: ButtonStyle(
                mouseCursor: const WidgetStatePropertyAll(
                  SystemMouseCursors.click,
                ),
              ),
              child: Text(
                l10n.t('resetDialog.cancel'),
                style: appTextStyles.bodyLarge.contextColor(context),
              ),
            ),
          ],
        );
      },
    );

    if (confirmed == true) {
      await ref
          .read(userPreferencesControllerProvider.notifier)
          .resetToDefaults();
    }
  }

  @override
  Widget build(BuildContext context) {
    final prefs = ref.watch(userPreferencesControllerProvider);
    final l10n = context.l10n;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        for (final category in SettingsCategory.values) ...[
          _SectionHeader(
            title: l10n.t('category.${category.name}'),
            icon: category.icon,
          ),
          const SizedBox(height: 6),
          for (final item in category.items) _buildItem(context, item, prefs),
          const SizedBox(height: 24),
        ],
      ],
    );
  }

  Widget _buildItem(
    BuildContext context,
    SettingsItem item,
    UserPreferencesState prefs,
  ) {
    final controller = ref.read(userPreferencesControllerProvider.notifier);
    final l10n = context.l10n;

    switch (item) {
      case SettingsItem.shortcut:
        return _preferenceTile(
          context,
          item: item,
          trailing: ShortcutRecorder(
            hotkeyDisplayed: prefs.shortcut,
            onValidRecord: controller.updateShortcut,
            onEnter: () => ref.read(hotkeyServiceProvider).pause(),
            onExit: () => ref.read(hotkeyServiceProvider).resume(),
          ).mouseRegion(),
        );
      case SettingsItem.dogEarColor:
        final color = Color(prefs.dogEarColorArgb);
        return _preferenceTile(
          context,
          item: item,
          contentPadding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
          trailing: GestureDetector(
            onTap: () => _pickColor(color),
            child: ColorSwatchCircle(color: color, radius: 20),
          ).mouseRegion(),
        );
      case SettingsItem.dogEarSize:
        return _preferenceTile(
          context,
          item: item,
          contentPadding: const EdgeInsets.fromLTRB(12, 0, 8, 0),
          trailing: const DogEarSizeSelector(),
        );
      case SettingsItem.language:
        return ListTile(
          title: Text(
            l10n.t('settings.language.title'),
            style: context.appTextStyles.bodyLarge,
          ),
          subtitle: Text(
            l10n.t('settings.language.description'),
            style: context.appTextStyles.body,
          ),
          trailing: const LanguageSelector(),
        );
      case SettingsItem.themeMode:
        return Column(
          children: [
            const SizedBox(height: 8),
            ListTile(
              title: Text(
                l10n.t('settings.themeMode.title'),
                style: context.appTextStyles.bodyLarge,
              ),
              trailing: const ThemeModeSelector(),
            ),
          ],
        );
      case SettingsItem.closeToTray:
        return _switchTile(
          context,
          item: item,
          value: prefs.closeToTray,
          onChanged: (value) {
            unawaited(controller.updateCloseToTray(value));
          },
        );
      case SettingsItem.showTrayIcon:
        return _switchTile(
          context,
          item: item,
          value: prefs.showTrayIcon,
          onChanged: (value) {
            unawaited(controller.updateShowTrayIcon(value));
          },
        );
      case SettingsItem.autostart:
        return _switchTile(
          context,
          item: item,
          value: prefs.autostart,
          onChanged: (value) {
            unawaited(controller.updateAutostart(value));
          },
        );
      case SettingsItem.resetUserPrefs:
        return _resetButton(context, item);
    }
  }

  Widget _preferenceTile(
    BuildContext context, {
    required SettingsItem item,
    required Widget trailing,
    EdgeInsetsGeometry? contentPadding,
  }) {
    final appTextStyles = context.appTextStyles;
    final l10n = context.l10n;
    return ListTile(
      contentPadding: contentPadding,
      title: Text(
        l10n.t('settings.${item.name}.title'),
        style: appTextStyles.bodyLarge,
      ),
      subtitle: Text(
        l10n.t('settings.${item.name}.description'),
        style: appTextStyles.body,
      ),
      trailing: trailing,
    );
  }

  Widget _switchTile(
    BuildContext context, {
    required SettingsItem item,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final appTextStyles = context.appTextStyles;
    final l10n = context.l10n;
    return SwitchListTile(
      title: Text(
        l10n.t('settings.${item.name}.title'),
        style: appTextStyles.bodyLarge,
      ),
      subtitle: Text(
        l10n.t('settings.${item.name}.description'),
        style: appTextStyles.body,
      ),
      value: value,
      onChanged: onChanged,
      overlayColor: const WidgetStatePropertyAll(Colors.transparent),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(8)),
      ),
      trackOutlineColor: const WidgetStatePropertyAll(Colors.transparent),
    );
  }

  Widget _resetButton(BuildContext context, SettingsItem item) {
    final appColors = context.appColors;
    final appTextStyles = context.appTextStyles;
    final l10n = context.l10n;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              onPressed: _resetUserPrefs,
              style: ButtonStyle(
                visualDensity: const VisualDensity(
                  horizontal: -4,
                  vertical: -4,
                ),
                foregroundColor: appColors.stateResolved(
                  hoverColor: Colors.red,
                  normalColor: Theme.of(context).colorScheme.primary,
                ),
                textStyle: WidgetStatePropertyAll(appTextStyles.bodySmall),
                overlayColor: const WidgetStatePropertyAll(Colors.transparent),
                mouseCursor: const WidgetStatePropertyAll(
                  SystemMouseCursors.click,
                ),
              ),
              child: Text(l10n.t('settings.${item.name}.title')),
            ),
          ],
        ),
      ],
    );
  }
}

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({required this.title, required this.icon});

  final String title;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, size: 20, color: Theme.of(context).colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: context.appTextStyles.body.copyWith(
            fontWeight: FontWeight.bold,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      ],
    );
  }
}
