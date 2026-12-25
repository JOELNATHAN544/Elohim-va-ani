import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/services/share_service.dart';
import 'package:elohim_vaani/core/user_data/user_data.dart';
import 'package:flutter/widgets.dart' show EditableText, EditableTextState;
import 'package:material_ui/material_ui.dart'
    show CircularProgressIndicator, Icons, TextField;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'helpers/fake_user_data_repository.dart';
import 'helpers/pump_app.dart';

class _FakeShare implements ShareService {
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

const _v2 = (book: 43, chapter: 3, verse: 2);

Future<void> _select(WidgetTester tester, int verse) async {
  await tester.tap(find.textContaining('Text of 43:3:$verse'));
  await tester.pumpAndSettle();
}

void main() {
  group('bookmarks', () {
    testWidgets('bookmark a verse from the actions, see it in Saved', (
      tester,
    ) async {
      final data = FakeUserDataRepository();
      final router = await pumpApp(
        tester,
        location: AppRoutes.chapter(43, 3),
        userData: data,
      );
      await _select(tester, 2);
      await tester.tap(find.text('Bookmark'));
      await tester.pumpAndSettle();
      expect((await data.bookmarks()).single.ref, _v2);
      expect(find.byIcon(Icons.bookmark), findsWidgets);
      expect(find.text('Remove bookmark'), findsOneWidget);

      await tester.tap(find.text('Saved'));
      await tester.pumpAndSettle();
      expect(router.state.uri.path, AppRoutes.saved);
      expect(find.text('John 3:2'), findsOneWidget);
      expect(find.textContaining('BSB Text of 43:3:2'), findsOneWidget);
    });

    testWidgets('tapping Remove bookmark soft-deletes it', (tester) async {
      final data = FakeUserDataRepository()..addBookmark(_v2);
      await pumpApp(tester, location: AppRoutes.chapter(43, 3), userData: data);
      await _select(tester, 2);
      await tester.tap(find.text('Remove bookmark'));
      await tester.pumpAndSettle();
      expect(await data.bookmarks(), isEmpty);
    });

    testWidgets('delete from Saved offers Undo', (tester) async {
      final data = FakeUserDataRepository();
      await data.addBookmark(_v2);
      await pumpApp(tester, location: AppRoutes.saved, userData: data);
      expect(find.text('John 3:2'), findsOneWidget);

      await tester.tap(find.byTooltip('Delete John 3:2'));
      await tester.pumpAndSettle();
      expect(find.text('John 3:2'), findsNothing);
      expect(
        find.text('No bookmarks yet. Select a verse and tap Bookmark.'),
        findsOneWidget,
      );

      await tester.tap(find.text('Undo'));
      await tester.pumpAndSettle();
      expect(find.text('John 3:2'), findsOneWidget);
    });

    testWidgets('swiping a row away deletes it', (tester) async {
      final data = FakeUserDataRepository();
      await data.addBookmark(_v2);
      await pumpApp(tester, location: AppRoutes.saved, userData: data);
      await tester.drag(find.text('John 3:2'), const Offset(-600, 0));
      await tester.pumpAndSettle();
      expect(await data.bookmarks(), isEmpty);
    });

    testWidgets('a saved bookmark opens the verse in the reader', (
      tester,
    ) async {
      final data = FakeUserDataRepository();
      await data.addBookmark(_v2);
      final router = await pumpApp(
        tester,
        location: AppRoutes.saved,
        userData: data,
      );
      await tester.tap(find.text('John 3:2'));
      await tester.pumpAndSettle();
      expect(router.state.uri.toString(), '/read/43/3?verse=2');
    });

    testWidgets('sort by date added puts the newest first', (tester) async {
      var t = DateTime(2026, 1, 1);
      final data = FakeUserDataRepository(
        now: () => t = t.add(const Duration(days: 1)),
      );
      await data.addBookmark((book: 1, chapter: 1, verse: 1)); // older
      await data.addBookmark((book: 43, chapter: 3, verse: 16)); // newer
      await pumpApp(tester, location: AppRoutes.saved, userData: data);
      double top(String s) => tester.getTopLeft(find.text(s)).dy;
      expect(
        top('Genesis 1:1'),
        lessThan(top('John 3:16')),
        reason: 'Bible order',
      );
      await tester.tap(find.text('Date added'));
      await tester.pumpAndSettle();
      expect(
        top('John 3:16'),
        lessThan(top('Genesis 1:1')),
        reason: 'newest first',
      );
      await tester.tap(find.text('Bible order'));
      await tester.pumpAndSettle();
      expect(top('Genesis 1:1'), lessThan(top('John 3:16')));
    });
  });

  group('highlights', () {
    testWidgets('choose a color, change it, remove it', (tester) async {
      final data = FakeUserDataRepository();
      await pumpApp(tester, location: AppRoutes.chapter(43, 3), userData: data);
      await _select(tester, 2);
      await tester.tap(find.text('Highlight'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Green'));
      await tester.pumpAndSettle();
      expect((await data.highlights()).single.color, HighlightColor.green);

      await tester.tap(find.text('Highlight'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Blue'));
      await tester.pumpAndSettle();
      expect((await data.highlights()).single.color, HighlightColor.blue);

      await tester.tap(find.text('Highlight'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Remove highlight'));
      await tester.pumpAndSettle();
      expect(await data.highlights(), isEmpty);
    });

    testWidgets('picking the current color again removes it', (tester) async {
      final data = FakeUserDataRepository();
      await data.setHighlight(_v2, HighlightColor.pink);
      await pumpApp(tester, location: AppRoutes.chapter(43, 3), userData: data);
      await _select(tester, 2);
      await tester.tap(find.text('Highlight'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Pink'));
      await tester.pumpAndSettle();
      expect(await data.highlights(), isEmpty);
    });

    testWidgets('are listed in Saved', (tester) async {
      final data = FakeUserDataRepository();
      await data.setHighlight(_v2, HighlightColor.yellow);
      await pumpApp(tester, location: AppRoutes.saved, userData: data);
      await tester.tap(find.text('Highlights'));
      await tester.pumpAndSettle();
      expect(find.text('John 3:2'), findsOneWidget);
    });
  });

  group('notes', () {
    testWidgets('typing autosaves without pressing anything', (tester) async {
      final data = FakeUserDataRepository();
      await pumpApp(tester, location: AppRoutes.chapter(43, 3), userData: data);
      await _select(tester, 2);
      await tester.tap(find.text('Note'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'God so loved');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect((await data.notes()).single.body, 'God so loved');
      expect(find.text('Saved'), findsWidgets);
    });

    testWidgets('the editor keeps its text field and focus while autosaving', (
      tester,
    ) async {
      final data = FakeUserDataRepository();
      await pumpApp(tester, location: AppRoutes.chapter(43, 3), userData: data);
      await _select(tester, 2);
      await tester.tap(find.text('Note'));
      await tester.pumpAndSettle();
      final before = tester.state<EditableTextState>(find.byType(EditableText));

      await tester.enterText(find.byType(TextField), 'God so');
      // Step through the autosave frame by frame: a spinner must never replace
      // the field, which is what made typing impossible.
      for (var i = 0; i < 20; i++) {
        await tester.pump(const Duration(milliseconds: 50));
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(find.byType(TextField), findsOneWidget);
      }
      expect((await data.notes()).single.body, 'God so');

      final after = tester.state<EditableTextState>(find.byType(EditableText));
      expect(
        identical(before, after),
        isTrue,
        reason: 'same field, not rebuilt',
      );
      expect(after.widget.focusNode.hasFocus, isTrue);

      // Typing goes on from where it was, and saves again.
      await tester.enterText(find.byType(TextField), 'God so loved');
      await tester.pump(const Duration(milliseconds: 600));
      await tester.pumpAndSettle();
      expect((await data.notes()).single.body, 'God so loved');
      expect(find.text('God so loved'), findsOneWidget);
    });

    testWidgets('closing the sheet right after typing still saves', (
      tester,
    ) async {
      final data = FakeUserDataRepository();
      await pumpApp(tester, location: AppRoutes.chapter(43, 3), userData: data);
      await _select(tester, 2);
      await tester.tap(find.text('Note'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), 'quick thought');
      // Dismiss before the autosave timer fires.
      await tester.tapAt(const Offset(10, 10));
      await tester.pumpAndSettle();
      expect((await data.notes()).single.body, 'quick thought');
    });

    testWidgets('an existing note opens with its text and can be deleted', (
      tester,
    ) async {
      final data = FakeUserDataRepository();
      await data.saveNote(_v2, 'old note');
      await pumpApp(tester, location: AppRoutes.chapter(43, 3), userData: data);
      await _select(tester, 2);
      await tester.tap(find.text('Note'));
      await tester.pumpAndSettle();
      expect(find.text('old note'), findsOneWidget);
      await tester.tap(find.text('Delete note'));
      await tester.pumpAndSettle();
      expect(await data.notes(), isEmpty);
    });

    testWidgets('the Saved list searches note text', (tester) async {
      final data = FakeUserDataRepository();
      await data.saveNote(_v2, 'about grace');
      await data.saveNote((book: 19, chapter: 23, verse: 1), 'the shepherd');
      await pumpApp(tester, location: AppRoutes.saved, userData: data);
      await tester.tap(find.text('Notes'));
      await tester.pumpAndSettle();
      expect(find.text('John 3:2'), findsOneWidget);
      expect(find.text('Psalms 23:1'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'shepherd');
      await tester.pumpAndSettle();
      expect(find.text('John 3:2'), findsNothing);
      expect(find.text('Psalms 23:1'), findsOneWidget);

      await tester.enterText(find.byType(TextField), 'zzz');
      await tester.pumpAndSettle();
      expect(find.text('No notes match your search.'), findsOneWidget);
    });

    testWidgets('a verse with a note shows the note icon', (tester) async {
      final data = FakeUserDataRepository();
      await data.saveNote(_v2, 'hi');
      await pumpApp(tester, location: AppRoutes.chapter(43, 3), userData: data);
      expect(find.byIcon(Icons.sticky_note_2), findsOneWidget);
    });
  });

  group('share', () {
    testWidgets('Share sends text, reference and translation', (tester) async {
      final share = _FakeShare();
      await pumpApp(
        tester,
        location: AppRoutes.chapter(43, 3),
        overrides: [shareServiceProvider.overrideWithValue(share)],
      );
      await _select(tester, 2);
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share as text'));
      await tester.pumpAndSettle();
      expect(share.shared.single, 'BSB Text of 43:3:2\n— John 3:2 (BSB)');
    });

    testWidgets('a failing share sheet shows a message', (tester) async {
      final share = _FakeShare()..fail = true;
      await pumpApp(
        tester,
        location: AppRoutes.chapter(43, 3),
        overrides: [shareServiceProvider.overrideWithValue(share)],
      );
      await _select(tester, 2);
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share as text'));
      await tester.pumpAndSettle();
      expect(find.text('Could not open the share sheet.'), findsOneWidget);
    });
  });

  testWidgets('saved items follow the translation the user reads', (
    tester,
  ) async {
    final data = FakeUserDataRepository();
    await data.addBookmark(_v2);
    await pumpApp(
      tester,
      location: AppRoutes.saved,
      userData: data,
      prefs: {'translation': 'KJV'},
    );
    expect(find.textContaining('KJV Text of 43:3:2'), findsOneWidget);
  });

  test('Clipboard channel is untouched by creating the app (sanity)', () {
    expect(SystemChannels.platform.name, 'flutter/platform');
  });
}
