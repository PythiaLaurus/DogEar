import 'package:material_ui/material_ui.dart';

import 'app_text_styles.dart';

extension TextStyleExtension on TextStyle {
  TextStyle bold() => copyWith(fontWeight: FontWeight.bold);

  TextStyle disabledColor(BuildContext context) =>
      copyWith(color: context.appColors.textDisabled);

  TextStyle contextColor(BuildContext context) =>
      copyWith(color: Theme.of(context).colorScheme.primary);

  TextStyle alertColor() => copyWith(color: Colors.red);
}
