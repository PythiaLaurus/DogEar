import 'package:material_ui/material_ui.dart';

import '../theme/theme.dart';

/// Rounded checkbox used by the dashboard lists.
class AppCheckbox extends StatelessWidget {
  const AppCheckbox({super.key, required this.value, this.size = 20});

  final bool value;
  final double size;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 140),
      curve: Curves.easeOut,
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: value ? colorScheme.primary : Colors.transparent,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: value ? colorScheme.primary : appColors.textDisabled,
          width: value ? 0 : 1.5,
        ),
      ),
      child: value
          ? Icon(
              Icons.check_rounded,
              size: size * 0.78,
              color: colorScheme.onPrimary,
            )
          : null,
    );
  }
}

/// Text button styled with the app accent color.
class PanelTextButton extends StatelessWidget {
  const PanelTextButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    final style = TextButton.styleFrom(
      foregroundColor: colorScheme.primary,
      disabledForegroundColor: appColors.textDisabled,
      textStyle: context.appTextStyles.bodySmall.copyWith(
        fontWeight: FontWeight.w600,
        height: 1.2,
        leadingDistribution: TextLeadingDistribution.even,
      ),
      visualDensity: VisualDensity.standard,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      minimumSize: const Size(0, 27),
      enabledMouseCursor: SystemMouseCursors.click,
      disabledMouseCursor: MouseCursor.defer,
      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      overlayColor: colorScheme.primary.withValues(alpha: 0.08),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
    );
    if (icon == null) {
      return TextButton(onPressed: onPressed, style: style, child: Text(label));
    }
    return TextButton.icon(
      onPressed: onPressed,
      style: style,
      icon: Icon(icon, size: 17),
      label: Text(label),
    );
  }
}

/// Empty-list placeholder styled consistently with panel lists.
class PanelEmptyState extends StatelessWidget {
  const PanelEmptyState({
    super.key,
    required this.icon,
    required this.title,
    required this.body,
  });

  final IconData icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final appColors = context.appColors;
    final styles = context.appTextStyles;

    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 48),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: colorScheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, size: 28, color: colorScheme.primary),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: styles.bodyLarge.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Text(
              body,
              style: styles.bodySmall.copyWith(color: appColors.textDisabled),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
