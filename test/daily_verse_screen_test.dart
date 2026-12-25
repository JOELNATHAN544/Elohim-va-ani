import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/clock.dart';
import 'package:elohim_vaani/core/services/share_service.dart';
import 'package:elohim_vaani/features/daily_verse/daily_verse.dart';
import 'package:elohim_vaani/features/daily_verse/verse_list.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers/fake_bible_repository.dart';
import 'helpers/pump_app.dart';

class FakeShareService implements ShareService {
  final shared = <String>[];
  bool fail = false;

  @override
  Future<void> shareText(String text) async {
    if (fail) throw Exception('no share sheet');
    shared.add(text);
  }

  final images = <({Uint8List png, String text})>[];

  @override
  Future<void> shareImage(Uint8List png, String text) async {
    if (fail) throw Exception('no share sheet');
    images.add((png: png, text: text));
  }
}

/// A date whose verse is a run of several verses, and the following date.
DateTime dateWithRange() {
  for (var i = 0; i < dailyReferences.length; i++) {
    final d = DateTime(2027, 1, 1 + i);
    if (referenceForDate(d).isRange) return d;
  }
  throw StateError('no range in list');
}

String expectedLabel(DateTime date, [String translation = 'BSB']) =>
    '${referenceForDate(date).label} ($translation)';

void main() {
  final repo = FakeBibleRepository(versesPerChapter: 200);

  testWidgets("shows today's passage with its reference", (tester) async {
    final day = DateTime(2027, 5, 17, 9, 30);
    await pumpApp(
      tester,
      location: AppRoutes.daily,
      repository: repo,
      overrides: [clockProvider.overrideWithValue(() => day)],
    );
    expect(find.text(expectedLabel(day)), findsOneWidget);
    final ref = referenceForDate(day);
    expect(
      find.textContaining(
        'BSB Text of ${ref.book}:${ref.chapter}:${ref.firstVerse}',
      ),
      findsOneWidget,
    );
  });

  testWidgets('a run of verses is shown as one paragraph', (tester) async {
    final day = dateWithRange();
    await pumpApp(
      tester,
      location: AppRoutes.daily,
      repository: repo,
      overrides: [clockProvider.overrideWithValue(() => day)],
    );
    final ref = referenceForDate(day);
    final first = 'BSB Text of ${ref.book}:${ref.chapter}:${ref.firstVerse}';
    final last = 'BSB Text of ${ref.book}:${ref.chapter}:${ref.lastVerse}';
    final text = tester
        .widgetList<Text>(find.textContaining(first))
        .map((t) => t.data!)
        .first;
    expect(text, contains(last));
    expect(find.text(expectedLabel(day)), findsOneWidget);
  });

  testWidgets('the passage follows the selected translation', (tester) async {
    final day = DateTime(2027, 5, 17);
    await pumpApp(
      tester,
      location: AppRoutes.daily,
      repository: repo,
      prefs: {'translation': 'KJV'},
      overrides: [clockProvider.overrideWithValue(() => day)],
    );
    expect(find.text(expectedLabel(day, 'KJV')), findsOneWidget);
  });

  testWidgets('Copy puts the verse and reference on the clipboard', (
    tester,
  ) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );
    final day = DateTime(2027, 5, 17);
    await pumpApp(
      tester,
      location: AppRoutes.daily,
      repository: repo,
      overrides: [clockProvider.overrideWithValue(() => day)],
    );
    await tester.tap(find.text('Copy'));
    await tester.pumpAndSettle();
    expect(copied, endsWith('\n— ${expectedLabel(day)}'));
    expect(find.text('Copied'), findsOneWidget);
  });

  testWidgets('Share hands the text to the share sheet', (tester) async {
    final share = FakeShareService();
    final day = DateTime(2027, 5, 17);
    await pumpApp(
      tester,
      location: AppRoutes.daily,
      repository: repo,
      overrides: [
        clockProvider.overrideWithValue(() => day),
        shareServiceProvider.overrideWithValue(share),
      ],
    );
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share as text'));
    await tester.pumpAndSettle();
    expect(share.shared.single, endsWith('\n— ${expectedLabel(day)}'));
  });

  testWidgets('a failing share sheet shows a message instead of crashing', (
    tester,
  ) async {
    final share = FakeShareService()..fail = true;
    await pumpApp(
      tester,
      location: AppRoutes.daily,
      repository: repo,
      overrides: [shareServiceProvider.overrideWithValue(share)],
    );
    await tester.tap(find.text('Share'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Share as text'));
    await tester.pumpAndSettle();
    expect(find.text('Could not open the share sheet.'), findsOneWidget);
  });

  testWidgets('the verse changes at local midnight while the app is open', (
    tester,
  ) async {
    var now = DateTime(2027, 5, 17, 23, 0);
    await pumpApp(
      tester,
      location: AppRoutes.daily,
      repository: repo,
      overrides: [clockProvider.overrideWithValue(() => now)],
    );
    expect(find.text(expectedLabel(DateTime(2027, 5, 17))), findsOneWidget);

    // Time passes: the clock reads the next day and the midnight timer fires.
    now = DateTime(2027, 5, 18, 0, 0, 2);
    await tester.pump(const Duration(hours: 1, seconds: 5));
    await tester.pumpAndSettle();

    expect(find.text(expectedLabel(DateTime(2027, 5, 18))), findsOneWidget);
    expect(find.text(expectedLabel(DateTime(2027, 5, 17))), findsNothing);
  });

  testWidgets('the verse is refreshed when the app returns to the foreground', (
    tester,
  ) async {
    var now = DateTime(2027, 5, 17, 12);
    await pumpApp(
      tester,
      location: AppRoutes.daily,
      repository: repo,
      overrides: [clockProvider.overrideWithValue(() => now)],
    );
    expect(find.text(expectedLabel(DateTime(2027, 5, 17))), findsOneWidget);

    // The phone slept past midnight; the timer never got a chance to fire.
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    now = DateTime(2027, 5, 19, 7);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pumpAndSettle();

    expect(find.text(expectedLabel(DateTime(2027, 5, 19))), findsOneWidget);
  });

  testWidgets('a verse missing from the translation shows a message', (
    tester,
  ) async {
    await pumpApp(
      tester,
      location: AppRoutes.daily,
      repository: FakeBibleRepository(versesPerChapter: 0),
    );
    expect(
      find.textContaining('not available in this translation'),
      findsOneWidget,
    );
  });

  testWidgets('Read in context opens the chapter at the first verse', (
    tester,
  ) async {
    final day = DateTime(2027, 5, 17);
    final router = await pumpApp(
      tester,
      location: AppRoutes.daily,
      repository: repo,
      overrides: [clockProvider.overrideWithValue(() => day)],
    );
    await tester.tap(find.text('Read in context'));
    await tester.pumpAndSettle();
    final ref = referenceForDate(day);
    expect(
      router.state.uri.toString(),
      '/read/${ref.book}/${ref.chapter}?verse=${ref.firstVerse}',
    );
  });
}
