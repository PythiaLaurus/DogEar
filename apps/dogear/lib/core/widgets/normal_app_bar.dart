import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

import '../../app/app_window_controller.dart';
import '../theme/theme.dart';

class WindowButtons extends ConsumerWidget {
  const WindowButtons({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final brightness = Theme.of(context).brightness;
    final windowStatus = ref.watch(appWindowControllerProvider);
    final windowController = ref.read(appWindowControllerProvider.notifier);
    final isMaximized = windowStatus == AppWindowStatus.maximized;

    return SizedBox(
      width: 138,
      child: Row(
        children: [
          WindowCaptionButton.minimize(
            brightness: brightness,
            onPressed: () => unawaited(windowController.minimize()),
          ),
          if (isMaximized)
            WindowCaptionButton.unmaximize(
              brightness: brightness,
              onPressed: () => unawaited(windowController.toggleMaximize()),
            )
          else
            WindowCaptionButton.maximize(
              brightness: brightness,
              onPressed: () => unawaited(windowController.toggleMaximize()),
            ),
          WindowCaptionButton.close(
            brightness: brightness,
            onPressed: () => unawaited(windowController.requestClose()),
          ),
        ],
      ),
    );
  }
}

class NormalAppBar extends StatelessWidget implements PreferredSizeWidget {
  const NormalAppBar({
    super.key,
    this.height = 46,
    this.title,
    this.titlePadding,
  });

  final double height;
  final Widget? title;
  final EdgeInsetsGeometry? titlePadding;

  @override
  Size get preferredSize => Size.fromHeight(height);

  @override
  Widget build(BuildContext context) {
    final color = context.appColors.primary;

    return Container(
      color: color,
      height: height,
      child: Stack(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: Padding(
              padding: titlePadding ?? const EdgeInsets.only(left: 20),
              child: title ?? const SizedBox(),
            ),
          ),
          Positioned.fill(child: DragToMoveArea(child: const SizedBox())),
          const Positioned(
            top: 0,
            right: 0,
            bottom: 0,
            child: WindowButtons(),
          ),
        ],
      ),
    );
  }
}
