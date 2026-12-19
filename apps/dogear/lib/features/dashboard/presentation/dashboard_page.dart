import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../configs/app_config.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/normal_app_bar.dart';
import '../../../l10n/app_localizations.dart';
import 'widgets/auto_pin_tab.dart';
import 'widgets/pinned_windows_tab.dart';
import 'widgets/settings_tab.dart';

enum DashboardTab {
  settings(icon: Icons.tune_rounded),
  pinned(icon: Icons.push_pin_rounded),
  autoPin(icon: Icons.playlist_add_check_rounded);

  final IconData icon;

  const DashboardTab({required this.icon});
}

class DashboardPage extends ConsumerStatefulWidget {
  const DashboardPage({super.key});

  @override
  ConsumerState<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends ConsumerState<DashboardPage> {
  DashboardTab _tab = DashboardTab.settings;

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final appTextStyles = context.appTextStyles;

    return Scaffold(
      backgroundColor: appColors.primary,
      appBar: NormalAppBar(
        title: Row(
          children: [
            Image.asset(AppConfig.iconPath, width: 22, height: 22),
            const SizedBox(width: 12),
            Text(AppConfig.appName, style: appTextStyles.body.bold()),
          ],
        ),
      ),
      body: Material(
        color: appColors.background,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              child: _DashboardTabBar(
                selected: _tab,
                onChanged: (tab) => setState(() => _tab = tab),
              ),
            ),
            const SizedBox(height: 14),
            Expanded(
              child: switch (_tab) {
                DashboardTab.settings => const SettingsTab(),
                DashboardTab.pinned => const PinnedWindowsTab(),
                DashboardTab.autoPin => const AutoPinTab(),
              },
            ),
          ],
        ),
      ),
    );
  }
}

class _DashboardTabBar extends StatelessWidget {
  const _DashboardTabBar({required this.selected, required this.onChanged});

  final DashboardTab selected;
  final ValueChanged<DashboardTab> onChanged;

  @override
  Widget build(BuildContext context) {
    final appColors = context.appColors;
    final styles = context.appTextStyles;
    final l10n = context.l10n;
    final accent = Theme.of(context).colorScheme.primary;

    return SizedBox(
      width: double.infinity,
      child: MouseRegion(
        cursor: SystemMouseCursors.click,
        child: CupertinoSlidingSegmentedControl<DashboardTab>(
          groupValue: selected,
          thumbColor: appColors.background,
          backgroundColor: appColors.primary,
          onValueChanged: (tab) {
            if (tab != null) onChanged(tab);
          },
          children: {
            for (final tab in DashboardTab.values)
              tab: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 8,
                  vertical: 10,
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      tab.icon,
                      size: 17,
                      color: tab == selected ? accent : appColors.textPrimary,
                    ),
                    const SizedBox(width: 6),
                    Flexible(
                      child: Text(
                        l10n.t('tab.${tab.name}'),
                        overflow: TextOverflow.ellipsis,
                        style: styles.body.copyWith(
                          fontWeight: tab == selected
                              ? FontWeight.w600
                              : FontWeight.normal,
                          color: tab == selected
                              ? accent
                              : appColors.textPrimary,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          },
        ),
      ),
    );
  }
}
