import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../configs/app_config.dart';
import '../../../core/theme/theme.dart';
import '../../../core/widgets/normal_app_bar.dart';
import '../../window_pinning/application/window_pinning_controller.dart';
import 'widgets/user_preferences_body.dart';

class SettingsPage extends ConsumerWidget {
  const SettingsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appColors = context.appColors;
    final appTextStyles = context.appTextStyles;
    final pinnedCount = ref.watch(windowPinningControllerProvider).length;

    return Scaffold(
      backgroundColor: appColors.primary,
      appBar: NormalAppBar(
        title: Row(
          children: [
            Image.asset(AppConfig.iconPath, width: 22, height: 22),
            const SizedBox(width: 12),
            Text('DogEar Settings', style: appTextStyles.body.bold()),
          ],
        ),
      ),
      body: Material(
        color: appColors.background,
        child: ListView(
          padding: const EdgeInsets.all(24.0),
          children: [
            _StatusCard(pinnedCount: pinnedCount),
            const SizedBox(height: 24),
            const UserPreferencesBody(),
          ],
        ),
      ),
    );
  }
}

class _StatusCard extends StatelessWidget {
  const _StatusCard({required this.pinnedCount});

  final int pinnedCount;

  @override
  Widget build(BuildContext context) {
    final appTextStyles = context.appTextStyles;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Theme.of(
          context,
        ).colorScheme.primaryContainer.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.check_circle, color: Colors.green),
              const SizedBox(width: 8),
              Text('Running Active', style: appTextStyles.body.bold()),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'Pinned Windows: $pinnedCount',
            style: appTextStyles.body,
          ),
          const SizedBox(height: 8),
          Text(
            'Overlay indicators are managed natively.',
            style: appTextStyles.bodyExtraSmall.disabledColor(context),
          ),
        ],
      ),
    );
  }
}
