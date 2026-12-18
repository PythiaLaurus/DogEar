import 'dart:ui' show Color;

import 'package:dogear/features/window_pinning/application/window_pinning_controller.dart';
import 'package:dogear/platform/window_service.dart';
import 'package:flutter_test/flutter_test.dart';

import 'support/fakes.dart';

void main() {
  test('toggle pins window, creates overlay and stores process name', () {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.windows.nextToggle = const ToggleTopmostResult(
      windowHandle: 100,
      shouldTopmost: true,
      isSuccess: true,
    );
    harness.windows.processName = 'code.exe';
    final controller = harness.container.read(
      windowPinningControllerProvider.notifier,
    );

    controller.toggleUnderCursor();

    final pinned = harness.container.read(windowPinningControllerProvider);
    expect(pinned, hasLength(1));
    expect(pinned.single.handle, 100);
    expect(pinned.single.processName, 'code.exe');
    expect(harness.overlay.added, [100]);
  });

  test('toggle unpins window, removes overlay and restores foreground', () {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      windowPinningControllerProvider.notifier,
    );
    harness.windows.nextToggle = const ToggleTopmostResult(
      windowHandle: 100,
      shouldTopmost: true,
      isSuccess: true,
    );
    controller.toggleUnderCursor();

    harness.windows.foregroundWindowHandle = 77;
    harness.windows.nextToggle = const ToggleTopmostResult(
      windowHandle: 100,
      shouldTopmost: false,
      isSuccess: true,
    );
    controller.toggleUnderCursor();

    expect(harness.container.read(windowPinningControllerProvider), isEmpty);
    expect(harness.overlay.removed, [100]);
    expect(harness.windows.foregroundCalls, [77]);
  });

  test('toggle failure leaves state untouched', () {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.windows.nextToggle = const ToggleTopmostResult(
      windowHandle: 100,
      shouldTopmost: true,
      isSuccess: false,
    );
    final controller = harness.container.read(
      windowPinningControllerProvider.notifier,
    );

    controller.toggleUnderCursor();

    expect(harness.container.read(windowPinningControllerProvider), isEmpty);
    expect(harness.overlay.added, isEmpty);
  });

  test('overlay creation failure does not add pinned window', () {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.overlay.failAdd = true;
    final controller = harness.container.read(
      windowPinningControllerProvider.notifier,
    );

    controller.toggleUnderCursor();

    expect(harness.container.read(windowPinningControllerProvider), isEmpty);
  });

  test('destroyed target window is removed from state via overlay callback', () {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      windowPinningControllerProvider.notifier,
    );
    controller.toggleUnderCursor();
    expect(harness.container.read(windowPinningControllerProvider), hasLength(1));

    harness.overlay.onTargetDestroyed!(100);

    expect(harness.container.read(windowPinningControllerProvider), isEmpty);
  });

  test('updateOverlayColor forwards to overlay service', () {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      windowPinningControllerProvider.notifier,
    );

    controller.updateOverlayColor(const Color(0xFF123456));

    expect(harness.overlay.colors, [const Color(0xFF123456)]);
  });
}
