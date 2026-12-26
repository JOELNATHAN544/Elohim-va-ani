import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/features/settings/credits_screen.dart';
import 'package:flutter/widgets.dart' show Key, Offset, Scrollable;
import 'package:flutter_test/flutter_test.dart';

import 'helpers/pump_app.dart';

void main() {
  testWidgets('settings lead to the credits, which name every source', (
    tester,
  ) async {
    final router = await pumpApp(tester, location: AppRoutes.settings);
    await tester.dragUntilVisible(
      find.byKey(const Key('credits-tile')),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    await tester.tap(find.byKey(const Key('credits-tile')));
    await tester.pumpAndSettle();
    expect(router.state.uri.path, AppRoutes.credits);
    expect(find.text('Credits and licences'), findsWidgets);
    expect(find.text('Bible texts'), findsOneWidget);
    await tester.dragUntilVisible(
      find.text('Open Scriptures Hebrew Bible'),
      find.byType(Scrollable).first,
      const Offset(0, -200),
    );
    expect(find.text('Hebrew'), findsOneWidget);
    expect(find.text('Open Scriptures Hebrew Bible'), findsOneWidget);
  });

  test('the Hebrew credit carries the attribution CC BY 4.0 asks for', () {
    final oshb = hebrewCredits.firstWhere(
      (c) => c.name.contains('Open Scriptures'),
    );
    expect(oshb.detail, contains('CC BY 4.0'));
    expect(oshb.detail, contains('https://github.com/openscriptures/morphhb'));
    expect(oshb.detail, contains('converted'));
  });

  test('every credit names its licence', () {
    for (final c in [...bibleTextCredits, ...hebrewCredits, ...fontCredits]) {
      expect(
        c.detail,
        matches(
          RegExp('public domain|CC0|CC BY|Open Font', caseSensitive: false),
        ),
        reason: c.name,
      );
    }
  });
}
