import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/panel_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../settings/application/user_preferences.dart';
import 'app_picker_dialog.dart';

class AutoPinTab extends ConsumerStatefulWidget {
  const AutoPinTab({super.key});

  @override
  ConsumerState<AutoPinTab> createState() => _AutoPinTabState();
}

class _AutoPinTabState extends ConsumerState<AutoPinTab> {
  final Set<String> _selected = {};

  Future<void> _addApplication() async {
    final app = await showDialog<AutoPinApp>(
      context: context,
      barrierDismissible: false,
      useRootNavigator: false,
      builder: (_) => const AppPickerDialog(),
    );
    if (!mounted || app == null) return;
    await ref.read(userPreferencesControllerProvider.notifier).addAutoPinApps([
      app,
    ]);
  }

  Future<void> _removeSelected() async {
    final selected = _selected.toList(growable: false);
    if (selected.isEmpty) return;
    await ref
        .read(userPreferencesControllerProvider.notifier)
        .removeAutoPinApps(selected);
    if (mounted) setState(_selected.clear);
  }

  @override
  Widget build(BuildContext context) {
    final apps = ref.watch(
      userPreferencesControllerProvider.select((prefs) => prefs.autoPinApps),
    );
    final l10n = context.l10n;
    final keys = apps
        .map((app) => normalizeExecutablePath(app.executablePath))
        .toSet();
    _selected.retainWhere(keys.contains);
    final allSelected = apps.isNotEmpty && _selected.length == apps.length;
    final hasSelection = _selected.isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
          child: Row(
            children: [
              PanelTextButton(
                label: l10n.t(allSelected ? 'clearSelection' : 'selectAll'),
                onPressed: apps.isEmpty
                    ? null
                    : () => setState(() {
                        if (allSelected) {
                          _selected.clear();
                        } else {
                          _selected.addAll(keys);
                        }
                      }),
              ),
              const Spacer(),
              PanelTextButton(
                icon: Icons.add_rounded,
                label: l10n.t('autoPin.add'),
                onPressed: () => unawaited(_addApplication()),
              ),
              const SizedBox(width: 4),
              PanelTextButton(
                label: l10n.t('autoPin.remove'),
                onPressed: hasSelection
                    ? () => unawaited(_removeSelected())
                    : null,
              ),
            ],
          ),
        ),
        Expanded(
          child: apps.isEmpty
              ? PanelEmptyState(
                  icon: Icons.playlist_add_check_rounded,
                  title: l10n.t('autoPin.emptyTitle'),
                  body: l10n.t('autoPin.emptyBody'),
                )
              : SelectionArea(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                    itemCount: apps.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final app = apps[index];
                      final key = normalizeExecutablePath(app.executablePath);
                      return _AutoPinRow(
                        app: app,
                        selected: _selected.contains(key),
                        onTap: () => setState(() {
                          if (!_selected.remove(key)) _selected.add(key);
                        }),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _AutoPinRow extends StatelessWidget {
  const _AutoPinRow({
    required this.app,
    required this.selected,
    required this.onTap,
  });

  final AutoPinApp app;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final styles = context.appTextStyles;
    final accent = Theme.of(context).colorScheme.primary;
    final trimmed = app.displayName.trim();
    final initial = trimmed.isEmpty
        ? '?'
        : trimmed.substring(0, 1).toUpperCase();

    return Semantics(
      button: true,
      checked: selected,
      label: app.displayName,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          hoverColor: appColors.onHover,
          mouseCursor: SystemMouseCursors.click,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
            child: Row(
              children: [
                AppCheckbox(value: selected),
                const SizedBox(width: 12),
                Container(
                  width: 32,
                  height: 32,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    initial,
                    style: styles.bodyLarge.copyWith(
                      color: accent,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        app.displayName,
                        style: styles.bodyLarge.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        app.executablePath,
                        style: styles.bodySmall.copyWith(
                          color: appColors.textDisabled,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
