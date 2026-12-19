import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/theme.dart';
import '../../../../platform/overlay_metrics.dart';
import '../../application/user_preferences.dart';

/// Compact slider for adjusting the logical size of the dog ear overlay.
class DogEarSizeSelector extends ConsumerWidget {
  const DogEarSizeSelector({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final size = ref.watch(
      userPreferencesControllerProvider.select((prefs) => prefs.dogEarSize),
    );
    final controller = ref.read(userPreferencesControllerProvider.notifier);
    final appTextStyles = context.appTextStyles;
    final accent = Theme.of(context).colorScheme.primary;
    final value = clampOverlayLogicalSize(size);

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        MouseRegion(
          cursor: SystemMouseCursors.click,
          child: SizedBox(
            width: 120,
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 4,
                activeTrackColor: accent,
                inactiveTrackColor: accent.withValues(alpha: 0.16),
                thumbColor: accent,
                overlayColor: accent.withValues(alpha: 0.12),
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 7),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 14),
                trackShape: const RoundedRectSliderTrackShape(),
                tickMarkShape: SliderTickMarkShape.noTickMark,
                showValueIndicator: ShowValueIndicator.never,
              ),
              child: Slider(
                value: value.toDouble(),
                min: UserPrefsDefaults.dogEarSizeMin.toDouble(),
                max: UserPrefsDefaults.dogEarSizeMax.toDouble(),
                divisions:
                    UserPrefsDefaults.dogEarSizeMax -
                    UserPrefsDefaults.dogEarSizeMin,
                semanticFormatterCallback: (value) => '${value.round()}',
                onChanged: (value) =>
                    controller.previewDogEarSize(value.round()),
                onChangeEnd: (value) =>
                    unawaited(controller.updateDogEarSize(value.round())),
              ),
            ),
          ),
        ),
        const SizedBox(width: 6),
        SizedBox(
          width: 26,
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: appTextStyles.control.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}
