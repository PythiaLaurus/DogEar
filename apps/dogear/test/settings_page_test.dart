import 'package:cupertino_ui/cupertino_ui.dart'
    show CupertinoSlidingSegmentedControl, GlobalCupertinoLocalizations;
import 'package:dogear/core/theme/theme.dart';
import 'package:dogear/core/widgets/color_picker/color_picker.dart';
import 'package:dogear/core/widgets/shortcut_recorder.dart';
import 'package:dogear/features/dashboard/presentation/dashboard_page.dart';
import 'package:dogear/features/dashboard/presentation/widgets/app_picker_dialog.dart';
import 'package:dogear/features/settings/application/user_preferences.dart';
import 'package:dogear/features/settings/data/preferences_repository.dart';
import 'package:dogear/features/settings/presentation/widgets/language_selector.dart';
import 'package:dogear/features/window_pinning/application/window_pinning_controller.dart';
import 'package:dogear/l10n/app_localizations.dart';
import 'package:dogear/platform/installed_apps_service.dart';
import 'package:dogear/platform/window_service.dart';
import 'package:flutter/gestures.dart' show PointerDeviceKind;
import 'package:flutter_localizations/flutter_localizations.dart'
    show GlobalWidgetsLocalizations;
import 'package:flutter/rendering.dart' show RendererBinding;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

class _LocalizedTestHost extends ConsumerWidget {
  const _LocalizedTestHost({required this.harness});

  final TestHarness harness;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final prefs = ref.watch(userPreferencesControllerProvider);
    final accent = Color(0xFF000000 | (prefs.dogEarColorArgb & 0xFFFFFF));

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildAppTheme(Brightness.light, accent),
      locale: prefs.language.locale ?? const Locale('en'),
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: const DashboardPage(),
    );
  }
}

Widget _testApp(TestHarness harness) => UncontrolledProviderScope(
  container: harness.container,
  child: _LocalizedTestHost(harness: harness),
);

Future<void> _useTallSurface(WidgetTester tester) async {
  await tester.binding.setSurfaceSize(const Size(800, 1100));
  addTearDown(() => tester.binding.setSurfaceSize(null));
}

void main() {
  testWidgets('Dashboard renders settings tab and switches between all tabs', (
    tester,
  ) async {
    await _useTallSurface(tester);
    final harness = TestHarness();
    addTearDown(harness.dispose);

    await tester.pumpWidget(_testApp(harness));
    await tester.pumpAndSettle();

    expect(find.text('DogEar'), findsOneWidget);
    expect(find.text('DogEar Panel'), findsNothing);
    expect(find.text('Pin Active Window'), findsOneWidget);
    expect(find.text('Dog Ear Color'), findsOneWidget);
    expect(find.text('Language'), findsOneWidget);
    expect(find.text('Autostart'), findsOneWidget);

    await tester.tap(find.text('Pinned'));
    await tester.pumpAndSettle();
    expect(find.text('No pinned windows'), findsOneWidget);

    await tester.tap(find.text('Auto-pin'));
    await tester.pumpAndSettle();
    expect(find.text('No auto-pin applications'), findsOneWidget);
    expect(find.text('Custom application'), findsOneWidget);

    await tester.tap(find.text('Settings'));
    await tester.pumpAndSettle();
    expect(find.text('Pin Active Window'), findsOneWidget);
  });

  testWidgets(
    'language choice updates UI strings and tray labels immediately',
    (tester) async {
      await _useTallSurface(tester);
      final harness = TestHarness();
      addTearDown(harness.dispose);

      await tester.pumpWidget(_testApp(harness));
      await tester.pumpAndSettle();

      await tester.tap(find.byType(LanguageSelector));
      await tester.pumpAndSettle();
      await tester.tap(find.text('中文'));
      await tester.pumpAndSettle();

      expect(find.text('设置'), findsOneWidget);
      expect(find.text('已固定'), findsOneWidget);
      expect(find.text('自动固定'), findsOneWidget);
      expect(find.text('折角颜色'), findsOneWidget);
      expect(find.text('狗耳颜色'), findsNothing);
      expect(find.text('语言'), findsOneWidget);
      expect(find.text('DogEar'), findsOneWidget);
      expect(harness.tray.openLabel, '打开面板');
      expect(
        harness.store.data[PreferencesRepository.storageKey]!['language'],
        'zh',
      );

      await tester.tap(find.byType(LanguageSelector));
      await tester.pumpAndSettle();
      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(find.text('Settings'), findsOneWidget);
      expect(find.text('Dog Ear Color'), findsOneWidget);
      expect(find.text('DogEar'), findsOneWidget);
      expect(harness.tray.openLabel, 'Open panel');
      expect(
        harness.store.data[PreferencesRepository.storageKey]!['language'],
        'en',
      );
    },
  );

  testWidgets('language dropdown matches theme and shortcut control metrics', (
    tester,
  ) async {
    await _useTallSurface(tester);
    final harness = TestHarness();
    addTearDown(harness.dispose);

    await tester.pumpWidget(_testApp(harness));
    await tester.pumpAndSettle();

    final shortcut = find.byType(ShortcutRecorder);
    final shortcutBox = find
        .descendant(of: shortcut, matching: find.byType(Container))
        .first;
    final themeControl = find.byType(
      CupertinoSlidingSegmentedControl<ThemeMode>,
    );
    final language = find.byType(LanguageSelector);
    final languageBox = find
        .descendant(of: language, matching: find.byType(Container))
        .first;
    final shortcutText = find
        .descendant(of: shortcut, matching: find.byType(Text))
        .first;
    final languageText = find
        .descendant(of: language, matching: find.byType(Text))
        .first;
    final languageArrow = find.descendant(
      of: language,
      matching: find.byIcon(Icons.expand_more_rounded),
    );

    expect(tester.getSize(shortcutBox).height, moreOrLessEquals(40));
    expect(tester.getSize(themeControl).height, moreOrLessEquals(40));
    expect(tester.getSize(languageBox).height, moreOrLessEquals(40));
    expect(
      tester.getRect(shortcutText).left - tester.getRect(shortcutBox).left,
      moreOrLessEquals(12),
    );
    // The trailing arrow makes the right side feel wider, so the language
    // button uses a slightly larger left inset than right inset.
    expect(
      tester.getRect(languageText).left - tester.getRect(languageBox).left,
      moreOrLessEquals(14),
    );
    expect(
      tester.getRect(languageBox).right - tester.getRect(languageArrow).right,
      moreOrLessEquals(10),
    );
  });

  testWidgets('panel text buttons center labels and expose click cursor', (
    tester,
  ) async {
    await _useTallSurface(tester);
    final harness = TestHarness();
    addTearDown(harness.dispose);

    await tester.pumpWidget(_testApp(harness));
    await tester.pumpAndSettle();

    final popup = tester.widget<PopupMenuButton<AppLanguage>>(
      find.descendant(
        of: find.byType(LanguageSelector),
        matching: find.byType(PopupMenuButton<AppLanguage>),
      ),
    );
    expect(popup.borderRadius, BorderRadius.circular(10));
    final popupInkWell = tester.widget<InkWell>(
      find
          .descendant(
            of: find.byType(PopupMenuButton<AppLanguage>),
            matching: find.byType(InkWell),
          )
          .first,
    );
    expect(popupInkWell.borderRadius, BorderRadius.circular(10));

    await tester.tap(find.text('Auto-pin'));
    await tester.pumpAndSettle();

    final button = tester.widget<TextButton>(
      find.widgetWithText(TextButton, 'Custom application'),
    );
    final style = button.style!;
    expect(
      style.padding?.resolve(const <WidgetState>{}),
      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
    );
    expect(style.visualDensity, VisualDensity.standard);
    expect(
      style.mouseCursor?.resolve(const <WidgetState>{}),
      SystemMouseCursors.click,
    );
    expect(
      style.mouseCursor?.resolve(const {WidgetState.disabled}),
      MouseCursor.defer,
    );
    final textStyle = style.textStyle!.resolve(const <WidgetState>{})!;
    expect(textStyle.height, 1.2);
    expect(textStyle.leadingDistribution, TextLeadingDistribution.even);
    expect(
      tester
          .getSize(find.widgetWithText(TextButton, 'Custom application'))
          .height,
      moreOrLessEquals(27),
    );
  });

  testWidgets('new interactive controls expose the click cursor', (
    tester,
  ) async {
    await _useTallSurface(tester);
    final harness = TestHarness(
      initial: UserPreferencesState.initialize().copyWith(
        autoPinApps: const [
          AutoPinApp(
            displayName: 'Notes',
            executablePath: r'C:\Apps\Notes.exe',
          ),
        ],
      ),
    );
    addTearDown(harness.dispose);
    harness.installedApps.apps = const [
      InstalledApp(name: 'Alpha App', executablePath: r'C:\Apps\alpha.exe'),
    ];
    harness.windows.nextToggle = const ToggleTopmostResult(
      windowHandle: 100,
      shouldTopmost: true,
      isSuccess: true,
    );
    harness.container
        .read(windowPinningControllerProvider.notifier)
        .toggleUnderCursor();

    await tester.pumpWidget(_testApp(harness));
    await tester.pumpAndSettle();

    final gesture = await tester.createGesture(kind: PointerDeviceKind.mouse);
    await gesture.addPointer(location: const Offset(1, 1));
    addTearDown(gesture.removePointer);

    Future<void> expectClickCursor(Finder target) async {
      await gesture.moveTo(tester.getCenter(target));
      await tester.pump();
      expect(
        RendererBinding.instance.mouseTracker.debugDeviceActiveCursor(1),
        SystemMouseCursors.click,
        reason: 'Expected click cursor over $target',
      );
    }

    await expectClickCursor(find.text('Pinned'));
    await expectClickCursor(find.text('Light'));
    await expectClickCursor(find.byType(LanguageSelector));

    await tester.tap(find.byType(LanguageSelector));
    await tester.pumpAndSettle();
    await expectClickCursor(find.text('中文'));
    await tester.tap(find.text('中文'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(LanguageSelector));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Pinned'));
    await tester.pumpAndSettle();
    await expectClickCursor(find.text('Test Window'));
    await expectClickCursor(find.text('Select all'));

    await tester.tap(find.text('Auto-pin'));
    await tester.pumpAndSettle();
    await expectClickCursor(find.text('Notes'));
    await expectClickCursor(find.text('Custom application'));

    await tester.tap(find.text('Custom application'));
    await tester.pumpAndSettle();
    await expectClickCursor(find.text('Alpha App'));
    await expectClickCursor(find.text('Choose executable path...'));
  });

  testWidgets('pinned tab selection drives unpin and auto-pin actions', (
    tester,
  ) async {
    await _useTallSurface(tester);
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.windows
      ..processName = 'code.exe'
      ..nextToggle = const ToggleTopmostResult(
        windowHandle: 100,
        shouldTopmost: true,
        isSuccess: true,
      );
    harness.container
        .read(windowPinningControllerProvider.notifier)
        .toggleUnderCursor();

    await tester.pumpWidget(_testApp(harness));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pinned'));
    await tester.pumpAndSettle();

    expect(find.text('Test Window'), findsOneWidget);
    expect(find.textContaining('0x00000064'), findsOneWidget);
    expect(find.textContaining('code.exe'), findsNWidgets(2));
    expect(find.textContaining(r'C:\Apps\code.exe'), findsOneWidget);

    TextButton actionButton(String label) =>
        tester.widget<TextButton>(find.widgetWithText(TextButton, label));

    expect(actionButton('Unpin').onPressed, isNull);
    expect(actionButton('Auto-pin on launch').onPressed, isNull);

    await tester.tap(find.text('Select all'));
    await tester.pump();
    expect(actionButton('Unpin').onPressed, isNotNull);
    expect(actionButton('Auto-pin on launch').onPressed, isNotNull);
    expect(find.text('Clear selection'), findsOneWidget);

    await tester.tap(find.widgetWithText(TextButton, 'Auto-pin on launch'));
    await tester.pumpAndSettle();

    final apps = harness.container
        .read(userPreferencesControllerProvider)
        .autoPinApps;
    expect(apps, hasLength(1));
    expect(apps.single.displayName, 'code');
    expect(apps.single.executablePath, r'C:\Apps\code.exe');

    await tester.tap(find.text('Select all'));
    await tester.pump();
    await tester.tap(find.widgetWithText(TextButton, 'Unpin'));
    await tester.pumpAndSettle();

    expect(harness.container.read(windowPinningControllerProvider), isEmpty);
    expect(harness.overlay.removed, contains(100));
    expect(find.text('No pinned windows'), findsOneWidget);
  });

  testWidgets(
    'auto-pin picker searches installed apps, adds, removes, and picks a path',
    (tester) async {
      await _useTallSurface(tester);
      final harness = TestHarness();
      addTearDown(harness.dispose);
      harness.installedApps.apps = const [
        InstalledApp(name: 'Alpha App', executablePath: r'C:\Apps\alpha.exe'),
        InstalledApp(name: 'Beta Tool', executablePath: r'C:\Apps\beta.exe'),
      ];

      await tester.pumpWidget(_testApp(harness));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Auto-pin'));
      await tester.pumpAndSettle();

      expect(find.text('No auto-pin applications'), findsOneWidget);
      TextButton namedButton(String label) =>
          tester.widget<TextButton>(find.widgetWithText(TextButton, label));
      expect(namedButton('Remove').onPressed, isNull);

      await tester.tap(find.text('Custom application'));
      await tester.pumpAndSettle();
      expect(find.text('Choose an application'), findsOneWidget);
      expect(find.text('Alpha App'), findsOneWidget);
      expect(find.text('Beta Tool'), findsOneWidget);
      expect(
        find.descendant(
          of: find.byType(AppPickerDialog),
          matching: find.byType(Divider),
        ),
        findsNothing,
      );
      final dialogSurface = find
          .descendant(
            of: find.byType(AppPickerDialog),
            matching: find.byType(Material),
          )
          .first;
      final dialogRect = tester.getRect(dialogSurface);
      final appListFinder = find.descendant(
        of: find.byType(AppPickerDialog),
        matching: find.byType(ListView),
      );
      final searchRect = tester.getRect(
        find.descendant(
          of: find.byType(AppPickerDialog),
          matching: find.byType(TextField),
        ),
      );
      final choosePathRect = tester.getRect(
        find.descendant(
          of: find.byType(AppPickerDialog),
          matching: find.text('Choose executable path...'),
        ),
      );
      final appListRect = tester.getRect(appListFinder);
      expect(choosePathRect.top - searchRect.bottom, moreOrLessEquals(16.5));
      expect(appListRect.top - choosePathRect.bottom, moreOrLessEquals(7.5));
      expect(appListRect.top - searchRect.bottom, moreOrLessEquals(38));
      expect(appListRect.bottom, moreOrLessEquals(dialogRect.bottom));

      await tester.tapAt(const Offset(4, 4));
      await tester.pumpAndSettle();
      expect(find.text('Choose an application'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'beta');
      await tester.pumpAndSettle();
      expect(find.text('Alpha App'), findsNothing);
      expect(find.text('Beta Tool'), findsOneWidget);

      await tester.tap(find.text('Beta Tool'));
      await tester.pumpAndSettle();

      expect(find.text('Choose an application'), findsNothing);
      expect(find.text('Beta Tool'), findsOneWidget);
      var apps = harness.container
          .read(userPreferencesControllerProvider)
          .autoPinApps;
      expect(apps.single.displayName, 'Beta Tool');
      expect(apps.single.executablePath, r'C:\Apps\beta.exe');
      expect(namedButton('Remove').onPressed, isNull);

      await tester.tap(find.text('Select all'));
      await tester.pump();
      expect(namedButton('Remove').onPressed, isNotNull);
      await tester.tap(find.widgetWithText(TextButton, 'Remove'));
      await tester.pumpAndSettle();
      expect(find.text('No auto-pin applications'), findsOneWidget);
      expect(
        harness.container.read(userPreferencesControllerProvider).autoPinApps,
        isEmpty,
      );

      harness.fileDialog.nextPath = r'D:\Tools\gamma.exe';
      await tester.tap(find.text('Custom application'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Choose executable path...'));
      await tester.pumpAndSettle();

      expect(find.text('Choose an application'), findsNothing);
      apps = harness.container
          .read(userPreferencesControllerProvider)
          .autoPinApps;
      expect(apps.single.displayName, 'gamma');
      expect(apps.single.executablePath, r'D:\Tools\gamma.exe');
      expect(find.text('gamma'), findsOneWidget);
    },
  );

  testWidgets('auto-pin picker shows load failure and retries', (tester) async {
    await _useTallSurface(tester);
    final harness = TestHarness();
    addTearDown(harness.dispose);
    harness.installedApps.shouldFail = true;

    await tester.pumpWidget(_testApp(harness));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Auto-pin'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Custom application'));
    await tester.pumpAndSettle();

    expect(find.text('Could not load installed applications.'), findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    harness.installedApps
      ..shouldFail = false
      ..apps = const [
        InstalledApp(name: 'Alpha App', executablePath: r'C:\Apps\alpha.exe'),
      ];
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Alpha App'), findsOneWidget);
  });

  testWidgets('color picker previews app accent live and cancel restores it', (
    tester,
  ) async {
    await _useTallSurface(tester);
    final harness = TestHarness();
    addTearDown(harness.dispose);
    const original = Color(UserPrefsDefaults.dogEarColorArgbDefault);
    const preview = Color(0xFF00AA88);
    const confirmed = Color(0xFF2266DD);

    await tester.pumpWidget(_testApp(harness));
    await tester.pumpAndSettle();
    expect(
      Theme.of(
        tester.element(find.text('Pin Active Window')),
      ).colorScheme.primary,
      original,
    );

    await tester.tap(find.byType(ColorSwatchCircle));
    await tester.pumpAndSettle();
    expect(find.text('Pick Dog Ear Color'), findsOneWidget);

    await tester.tapAt(const Offset(4, 4));
    await tester.pumpAndSettle();
    expect(find.text('Pick Dog Ear Color'), findsOneWidget);

    final controller = harness.container.read(
      userPreferencesControllerProvider.notifier,
    );
    controller.previewDogEarColor(preview.toARGB32());
    await tester.pumpAndSettle();

    expect(
      Theme.of(
        tester.element(find.text('Pick Dog Ear Color')),
      ).colorScheme.primary,
      preview,
    );
    expect(harness.overlay.colors.last, preview);
    expect(harness.store.data, isEmpty);

    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();

    expect(find.text('Pick Dog Ear Color'), findsNothing);
    expect(
      Theme.of(
        tester.element(find.text('Pin Active Window')),
      ).colorScheme.primary,
      original,
    );
    expect(harness.overlay.colors.last, original);
    expect(harness.store.data, isEmpty);
    expect(
      harness.container.read(userPreferencesControllerProvider).dogEarColorArgb,
      UserPrefsDefaults.dogEarColorArgbDefault,
    );

    await tester.tap(find.byType(ColorSwatchCircle));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.descendant(
        of: find.byType(HexInputField),
        matching: find.byType(TextField),
      ),
      '#2266DD',
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(
      harness.store.data[PreferencesRepository.storageKey]!['dogEarColorArgb'],
      confirmed.toARGB32(),
    );
    expect(
      Theme.of(
        tester.element(find.text('Pin Active Window')),
      ).colorScheme.primary,
      confirmed,
    );
  });
}
