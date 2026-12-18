import 'package:material_ui/material_ui.dart';

extension WidgetExtension on Widget {
  Padding padding({required EdgeInsetsGeometry padding}) =>
      Padding(padding: padding, child: this);

  MouseRegion mouseRegion({MouseCursor cursor = SystemMouseCursors.click}) =>
      MouseRegion(cursor: cursor, child: this);
}
