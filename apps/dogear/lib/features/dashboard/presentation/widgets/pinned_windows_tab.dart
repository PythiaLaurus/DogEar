import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../core/widgets/panel_widgets.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../settings/application/user_preferences.dart';
import '../../../window_pinning/application/window_pinning_controller.dart';
import '../../../window_pinning/domain/pinned_window.dart';

class PinnedWindowsTab extends ConsumerStatefulWidget {
  const PinnedWindowsTab({super.key});

  @override
  ConsumerState<PinnedWindowsTab> createState() => _PinnedWindowsTabState();
}

class _PinnedWindowsTabState extends ConsumerState<PinnedWindowsTab> {
  final Set<int> _selected = {};

  void _toggle(int handle) {
    setState(() {
      if (!_selected.remove(handle)) _selected.add(handle);
    });
  }

  Future<void> _autoPinSelected(List<PinnedWindow> pinned) async {
    final apps = <AutoPinApp>[];
    for (final window in pinned) {
      if (!_selected.contains(window.handle)) continue;
      final path = window.executablePath.trim();
      if (path.isEmpty) continue;
      final name = window.processName.trim().isNotEmpty
          ? appNameFromPath(window.processName)
          : appNameFromPath(path);
      apps.add(AutoPinApp(displayName: name, executablePath: path));
    }
    if (apps.isEmpty) {
      if (mounted) setState(_selected.clear);
      return;
    }
    await ref
        .read(userPreferencesControllerProvider.notifier)
        .addAutoPinApps(apps);
    if (mounted) setState(_selected.clear);
  }

  @override
  Widget build(BuildContext context) {
    final pinned = ref.watch(windowPinningControllerProvider);
    final l10n = context.l10n;
    final handles = pinned.map((window) => window.handle).toSet();
    _selected.retainWhere(handles.contains);
    final allSelected = pinned.isNotEmpty && _selected.length == pinned.length;
    final hasSelection = _selected.isNotEmpty;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 6),
          child: Row(
            children: [
              PanelTextButton(
                label: l10n.t(allSelected ? 'clearSelection' : 'selectAll'),
                onPressed: pinned.isEmpty
                    ? null
                    : () => setState(() {
                        if (allSelected) {
                          _selected.clear();
                        } else {
                          _selected.addAll(handles);
                        }
                      }),
              ),
              const Spacer(),
              PanelTextButton(
                label: l10n.t('pinned.unpin'),
                onPressed: hasSelection
                    ? () {
                        final controller = ref.read(
                          windowPinningControllerProvider.notifier,
                        );
                        controller.unpinMany(_selected.toList());
                        setState(_selected.clear);
                      }
                    : null,
              ),
              const SizedBox(width: 4),
              PanelTextButton(
                label: l10n.t('pinned.autoPin'),
                onPressed: hasSelection
                    ? () => unawaited(_autoPinSelected(pinned))
                    : null,
              ),
            ],
          ),
        ),
        Expanded(
          child: pinned.isEmpty
              ? PanelEmptyState(
                  icon: Icons.push_pin_outlined,
                  title: l10n.t('pinned.emptyTitle'),
                  body: l10n.t('pinned.emptyBody'),
                )
              : SelectionArea(
                  child: ListView.separated(
                    padding: const EdgeInsets.fromLTRB(20, 2, 20, 24),
                    itemCount: pinned.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 4),
                    itemBuilder: (context, index) {
                      final window = pinned[index];
                      return _PinnedWindowRow(
                        window: window,
                        selected: _selected.contains(window.handle),
                        onTap: () => _toggle(window.handle),
                      );
                    },
                  ),
                ),
        ),
      ],
    );
  }
}

class _PinnedWindowRow extends StatelessWidget {
  const _PinnedWindowRow({
    required this.window,
    required this.selected,
    required this.onTap,
  });

  final PinnedWindow window;
  final bool selected;
  final VoidCallback onTap;

  String _formatHandle(int handle) =>
      '0x${handle.toRadixString(16).toUpperCase().padLeft(8, '0')}';

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final styles = context.appTextStyles;
    final l10n = context.l10n;

    return Semantics(
      button: true,
      checked: selected,
      label: window.title,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(10),
          hoverColor: appColors.onHover,
          mouseCursor: SystemMouseCursors.click,
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 12),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: AppCheckbox(value: selected),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        window.title,
                        style: styles.bodyLarge.copyWith(
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Wrap(
                        spacing: 12,
                        runSpacing: 2,
                        children: [
                          Text(
                            '${l10n.t('pinned.handle')}: ${_formatHandle(window.handle)}',
                            style: styles.bodySmall.copyWith(
                              color: appColors.textDisabled,
                            ),
                          ),
                          if (window.processName.isNotEmpty)
                            Text(
                              '${l10n.t('pinned.process')}: ${window.processName}',
                              style: styles.bodySmall.copyWith(
                                color: appColors.textDisabled,
                              ),
                            ),
                        ],
                      ),
                      if (window.executablePath.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          '${l10n.t('pinned.executable')}: ${window.executablePath}',
                          style: styles.bodySmall.copyWith(
                            color: appColors.textDisabled,
                          ),
                        ),
                      ],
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
