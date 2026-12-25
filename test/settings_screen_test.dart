import 'package:elohim_vaani/app/router.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'helpers/pump_app.dart';

double previewSize(WidgetTester tester) =>
    tester.widget<Text>(find.byKey(const Key('font-preview'))).style!.fontSize!;

void main() {
  testWidgets('choosing dark mode applies it and persists', (tester) async {
    await pumpApp(tester, location: AppRoutes.settings);
    BuildContext ctx() => tester.element(find.byType(Scaffold).last);
    expect(Theme.of(ctx()).brightness, Brightness.light);

    await tester.tap(find.text('Dark'));
    await tester.pumpAndSettle();
    expect(Theme.of(ctx()).brightness, Brightness.dark);
    expect(
      (await SharedPreferences.getInstance()).getString('theme_mode'),
      'dark',
    );

    await tester.tap(find.text('Light'));
    await tester.pumpAndSettle();
    expect(Theme.of(ctx()).brightness, Brightness.light);
  });

  testWidgets('the font size slider changes the live preview and persists', (
    tester,
  ) async {
    await pumpApp(tester, location: AppRoutes.settings);
    final before = previewSize(tester);

    final slider = tester.widget<Slider>(find.byType(Slider));
    slider.onChanged!(1.6);
    await tester.pumpAndSettle();

    expect(previewSize(tester), closeTo(before * 1.6, 0.01));
    expect(
      (await SharedPreferences.getInstance()).getDouble('font_scale'),
      1.6,
    );
  });

  testWidgets('the saved font size is applied in the reader', (tester) async {
    await pumpApp(
      tester,
      location: AppRoutes.chapter(1, 1),
      prefs: {'font_scale': 1.6},
    );
    final text = tester.widget<Text>(
      find.textContaining('Text of 1:1:1').first,
    );
    expect(text.style!.fontSize, closeTo(18 * 1.6, 0.01));
  });

  testWidgets('the translation can be chosen in settings', (tester) async {
    await pumpApp(tester, location: AppRoutes.settings);
    expect(find.text('Berean Standard Bible'), findsOneWidget);
    await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
    await tester.pumpAndSettle();
    expect(find.text('English'), findsOneWidget);
    await tester.tap(find.text('King James Version'));
    await tester.pumpAndSettle();
    expect(
      (await SharedPreferences.getInstance()).getString('translation'),
      'KJV',
    );
  });

  testWidgets('there is no crash-report or analytics setting', (tester) async {
    await pumpApp(tester, location: AppRoutes.settings);
    await tester.scrollUntilVisible(find.text('Reminder time'), 300);
    expect(find.text('Daily verse reminder'), findsOneWidget);
    expect(find.textContaining('crash', findRichText: true), findsNothing);
    expect(find.text('Privacy'), findsNothing);
  });
}
