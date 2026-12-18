import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:window_manager/window_manager.dart';

import '../../app/app_window_controller.dart';

class WindowRoundedCorners extends ConsumerWidget {
  const WindowRoundedCorners({
    super.key,
    required this.child,
    this.radius = 10,
  });

  final Widget child;
  final double radius;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final windowStatus = ref.watch(appWindowControllerProvider);
    final isMaximized = windowStatus == AppWindowStatus.maximized;
    final isDocked = windowStatus == AppWindowStatus.docked;
    final isFullScreen = windowStatus == AppWindowStatus.fullScreen;
    final isFlush = isMaximized || isDocked || isFullScreen;

    return WindowResizableBorder(
      resizeEdgeSize: isDocked ? 8 : 14,
      resizeEdgeMargin: isDocked ? EdgeInsets.zero : const EdgeInsets.all(4),
      child: Container(
        clipBehavior: Clip.antiAliasWithSaveLayer,
        margin: isFlush ? null : const EdgeInsets.all(10),
        decoration: BoxDecoration(
          borderRadius: isFlush
              ? null
              : BorderRadius.all(Radius.circular(radius)),
          boxShadow: isFlush
              ? const []
              : [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.22),
                    blurRadius: 8,
                  ),
                ],
        ),
        child: child,
      ),
    );
  }
}

class WindowResizableBorder extends ConsumerWidget {
  const WindowResizableBorder({
    super.key,
    required this.child,
    this.resizeEdgeSize = 8,
    this.resizeEdgeMargin = EdgeInsets.zero,
  });

  final Widget child;
  final double resizeEdgeSize;
  final EdgeInsets resizeEdgeMargin;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final windowStatus = ref.watch(appWindowControllerProvider);
    final canResize =
        windowStatus != AppWindowStatus.maximized &&
        windowStatus != AppWindowStatus.fullScreen;

    return DragToResizeArea(
      resizeEdgeSize: resizeEdgeSize,
      resizeEdgeMargin: resizeEdgeMargin,
      enableResizeEdges: canResize
          ? const [
              ResizeEdge.topLeft,
              ResizeEdge.top,
              ResizeEdge.topRight,
              ResizeEdge.bottomLeft,
              ResizeEdge.bottom,
              ResizeEdge.bottomRight,
              ResizeEdge.left,
              ResizeEdge.right,
            ]
          : const [],
      child: child,
    );
  }
}
