import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'window_pinning_controller.dart';

/// Defers resolving the pinning controller until the hotkey is pressed.
final pinToggleProvider = Provider<void Function()>((ref) {
  return () =>
      ref.read(windowPinningControllerProvider.notifier).toggleUnderCursor();
});
