import 'package:dogear/core/theme/theme.dart';
import 'package:dogear/features/settings/presentation/settings_page.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'support/fakes.dart';

void main() {
  testWidgets('SettingsPage renders settings content with fake platform services', (
    tester,
  ) async {
    final harness = TestHarness();
    addTearDown(harness.dispose);

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: harness.container,
        child: MaterialApp(
          theme: buildAppTheme(Brightness.light),
          home: const SettingsPage(),
        ),
      ),
    );
    await tester.pump();

    expect(find.text('DogEar Settings'), findsOneWidget);
    expect(find.text('Running Active'), findsOneWidget);
    expect(find.text('Pinned Windows: 0'), findsOneWidget);
    expect(find.text('Pin Active Window'), findsOneWidget);
    expect(find.text('Dog Ear Color'), findsOneWidget);
    expect(find.text('Close to Tray'), findsOneWidget);
    expect(find.text('Show Tray Icon'), findsOneWidget);
    expect(find.text('Autostart'), findsOneWidget);
  });
}
