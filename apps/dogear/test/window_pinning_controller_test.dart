import 'dart:ui' show Color;

import 'package:dogear/features/settings/application/user_preferences.dart';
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
    expect(pinned.single.title, 'Test Window');
    expect(pinned.single.processName, 'code.exe');
    expect(pinned.single.executablePath, r'C:\Apps\code.exe');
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

  test(
    'destroyed target window is removed from state via overlay callback',
    () {
      final harness = TestHarness();
      addTearDown(harness.dispose);
      final controller = harness.container.read(
        windowPinningControllerProvider.notifier,
      );
      controller.toggleUnderCursor();
      expect(
        harness.container.read(windowPinningControllerProvider),
        hasLength(1),
      );

      harness.overlay.onTargetDestroyed!(100);

      expect(harness.container.read(windowPinningControllerProvider), isEmpty);
    },
  );

  test('updateOverlayColor forwards to overlay service', () {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    final controller = harness.container.read(
      windowPinningControllerProvider.notifier,
    );

    controller.updateOverlayColor(const Color(0xFF123456));

    expect(harness.overlay.colors, [const Color(0xFF123456)]);
  });

  test('unpinMany removes selected windows, overlays, and topmost state', () {
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.windows.processName = 'code.exe';
    final controller = harness.container.read(
      windowPinningControllerProvider.notifier,
    );

    harness.windows.nextToggle = const ToggleTopmostResult(
      windowHandle: 100,
      shouldTopmost: true,
      isSuccess: true,
    );
    controller.toggleUnderCursor();
    harness.windows.nextToggle = const ToggleTopmostResult(
      windowHandle: 200,
      shouldTopmost: true,
      isSuccess: true,
    );
    controller.toggleUnderCursor();
    expect(
      harness.container.read(windowPinningControllerProvider),
      hasLength(2),
    );

    controller.unpinMany(const [100, 200]);

    expect(harness.container.read(windowPinningControllerProvider), isEmpty);
    expect(harness.overlay.removed, [100, 200]);
    expect(
      harness.windows.topmostCalls,
      containsAll(const [
        (handle: 100, topmost: false),
        (handle: 200, topmost: false),
      ]),
    );
  });

  test(
    'auto-pin rules pin existing and newly shown matching windows',
    () async {
      final harness = TestHarness();
      addTearDown(harness.dispose);
      harness.windows.visibleWindows = [
        const WindowInfo(
          handle: 300,
          title: 'Notes',
          processName: 'notes.exe',
          executablePath: r'C:\Apps\Notes.exe',
        ),
      ];
      harness.container.read(windowPinningControllerProvider.notifier);

      await harness.container
          .read(userPreferencesControllerProvider.notifier)
          .addAutoPinApps(const [
            AutoPinApp(
              displayName: 'Notes',
              executablePath: 'c:/apps/notes.exe',
            ),
          ]);
      await Future<void>.delayed(Duration.zero);

      expect(
        harness.container
            .read(windowPinningControllerProvider)
            .map((w) => w.handle),
        [300],
      );
      expect(harness.overlay.added, [300]);
      expect(
        harness.windows.topmostCalls,
        contains((handle: 300, topmost: true)),
      );

      harness.windows.emitWindowShown(
        const WindowInfo(
          handle: 301,
          title: 'Notes — Second Window',
          processName: 'notes.exe',
          executablePath: r'C:\Apps\Notes.exe',
        ),
      );
      harness.windows.emitWindowShown(
        const WindowInfo(
          handle: 302,
          title: 'Other',
          processName: 'other.exe',
          executablePath: r'C:\Apps\Other.exe',
        ),
      );

      expect(
        harness.container
            .read(windowPinningControllerProvider)
            .map((w) => w.handle),
        [300, 301],
      );
      expect(harness.overlay.added, [300, 301]);
    },
  );
}
