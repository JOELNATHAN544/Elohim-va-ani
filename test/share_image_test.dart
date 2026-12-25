import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:elohim_vaani/app/router.dart';
import 'package:elohim_vaani/core/backgrounds/verse_backgrounds.dart';
import 'package:elohim_vaani/core/clock.dart';
import 'package:elohim_vaani/core/services/share_service.dart';
import 'package:elohim_vaani/core/theme/app_theme.dart';
import 'package:elohim_vaani/features/share/verse_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart'
    show Key, Switch, Center, SizedBox, MaterialApp, Scaffold, Widget;
import 'package:share_plus/share_plus.dart';

import 'helpers/fake_bible_repository.dart';
import 'helpers/pump_app.dart';

class _FakeShare implements ShareService {
  final images = <({Uint8List png, String text})>[];
  final texts = <String>[];

  @override
  Future<void> shareText(String text) async => texts.add(text);

  @override
  Future<void> shareImage(Uint8List png, String text) async =>
      images.add((png: png, text: text));
}

(int, int) pngSize(Uint8List png) {
  final d = ByteData.sublistView(png);
  return (d.getUint32(16), d.getUint32(20));
}

const _pngSignature = [137, 80, 78, 71, 13, 10, 26, 10];

void main() {
  final repo = FakeBibleRepository(versesPerChapter: 200);
  group('daily backgrounds', () {
    test('the same date always gives the same picture, whatever the time', () {
      expect(
        backgroundIndexFor(DateTime(2027, 3, 4, 0, 1)),
        backgroundIndexFor(DateTime(2027, 3, 4, 23, 59)),
      );
    });

    test('the picture changes every day and cycles through all of them', () {
      final start = DateTime(2027, 1, 1);
      final seen = <int>{};
      for (var i = 0; i < verseBackgrounds.length; i++) {
        final today = backgroundIndexFor(start.add(Duration(days: i)));
        final tomorrow = backgroundIndexFor(start.add(Duration(days: i + 1)));
        expect(tomorrow, isNot(today));
        seen.add(today);
      }
      expect(seen, hasLength(verseBackgrounds.length));
    });

    test('every picture paints at square and story sizes', () {
      for (final bg in verseBackgrounds) {
        for (final size in const [ui.Size(360, 360), ui.Size(360, 640)]) {
          final recorder = ui.PictureRecorder();
          bg.paint(ui.Canvas(recorder), size);
          recorder.endRecording().dispose();
        }
      }
    });
  });

  group('daily verse screen', () {
    testWidgets('shows the picture card by default', (tester) async {
      await pumpApp(tester, location: AppRoutes.daily, repository: repo);
      expect(find.byType(VerseCard), findsOneWidget);
    });

    testWidgets('the Settings switch turns the picture off and keeps it off', (
      tester,
    ) async {
      await pumpApp(tester, location: AppRoutes.settings, repository: repo);
      final tile = find.byKey(const Key('background-switch'));
      await tester.scrollUntilVisible(tile, 200);
      expect(
        tester
            .widget<Switch>(
              find.descendant(of: tile, matching: find.byType(Switch)),
            )
            .value,
        isTrue,
      );
      await tester.tap(tile);
      await tester.pumpAndSettle();

      await tester.tap(find.text('Daily'));
      await tester.pumpAndSettle();
      expect(find.byType(VerseCard), findsNothing);
      expect(find.text('Share'), findsOneWidget);
    });

    testWidgets('starts with the picture off when the setting is off', (
      tester,
    ) async {
      await pumpApp(
        tester,
        location: AppRoutes.daily,
        repository: repo,
        prefs: {'verse_background': false},
      );
      expect(find.byType(VerseCard), findsNothing);
    });
  });

  group('share as image', () {
    Future<void> openImageEditor(WidgetTester tester) async {
      // A tall phone, so the whole editor is on screen.
      tester.view.physicalSize = const ui.Size(1200, 2600);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.reset);
      await tester.tap(find.text('Share'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Share as image'));
      await tester.pumpAndSettle();
    }

    /// Taps the share button and waits for the real (not fake-async) image
    /// encoding to finish.
    Future<void> shareNow(WidgetTester tester) async {
      await tester.runAsync(() async {
        await tester.tap(find.text('Share image'));
        await Future<void>.delayed(const Duration(milliseconds: 500));
      });
      await tester.pumpAndSettle();
    }

    testWidgets('sends a 1080 px square PNG with the verse as caption', (
      tester,
    ) async {
      final share = _FakeShare();
      await pumpApp(
        tester,
        location: AppRoutes.daily,
        repository: repo,
        overrides: [
          shareServiceProvider.overrideWithValue(share),
          clockProvider.overrideWithValue(() => DateTime(2027, 5, 17)),
        ],
      );
      await openImageEditor(tester);
      expect(find.byType(VerseCard), findsNWidgets(2)); // daily + preview
      await shareNow(tester);

      final sent = share.images.single;
      expect(sent.png.sublist(0, 8), _pngSignature);
      expect(pngSize(sent.png), (1080, 1080));
      expect(sent.text, contains('— '));
      expect(find.text('Share image'), findsNothing, reason: 'sheet closed');
    });

    testWidgets('Story size is 9:16', (tester) async {
      final share = _FakeShare();
      await pumpApp(
        tester,
        location: AppRoutes.daily,
        repository: repo,
        overrides: [shareServiceProvider.overrideWithValue(share)],
      );
      await openImageEditor(tester);
      await tester.tap(find.text('Story'));
      await tester.pumpAndSettle();
      await shareNow(tester);
      expect(pngSize(share.images.single.png), (1080, 1920));
    });

    testWidgets('plain styles work too', (tester) async {
      final share = _FakeShare();
      await pumpApp(
        tester,
        location: AppRoutes.daily,
        repository: repo,
        overrides: [shareServiceProvider.overrideWithValue(share)],
      );
      await openImageEditor(tester);
      await tester.tap(find.text('Paper'));
      await tester.pumpAndSettle();
      await shareNow(tester);
      expect(share.images, hasLength(1));
    });

    testWidgets('works from a selected verse in the reader', (tester) async {
      final share = _FakeShare();
      await pumpApp(
        tester,
        location: AppRoutes.chapter(43, 3),
        overrides: [shareServiceProvider.overrideWithValue(share)],
      );
      await tester.tap(find.textContaining('Text of 43:3:2'));
      await tester.pumpAndSettle();
      await openImageEditor(tester);
      await shareNow(tester);
      expect(share.images.single.text, 'BSB Text of 43:3:2\n— John 3:2 (BSB)');
    });

    testWidgets('a long passage shrinks to fit without overflow', (
      tester,
    ) async {
      await tester.pumpWidget(
        _host(
          VerseCard(
            text: List.filled(60, 'and he said unto them, Go ye').join(' '),
            reference: 'Test 1:1-60 (KJV)',
            aspectRatio: 1,
          ),
        ),
      );
      expect(tester.takeException(), isNull);
    });
  });

  group('SharePlusShareService temporary image', () {
    late Directory dir;
    setUp(
      () async => dir = await Directory.systemTemp.createTemp('share_test'),
    );
    tearDown(() => dir.delete(recursive: true));

    List<File> pngs() => dir.listSync().whereType<File>().toList();

    test('is removed once the share finished', () async {
      ShareParams? params;
      final service = SharePlusShareService(
        tempDir: () async => dir,
        share: (p) async {
          params = p;
          expect(pngs(), hasLength(1), reason: 'exists while sharing');
          return const ShareResult('', ShareResultStatus.success);
        },
      );
      await service.shareImage(Uint8List.fromList([1, 2, 3]), 'caption');
      expect(params!.files!.single.mimeType, 'image/png');
      expect(params!.text, 'caption');
      expect(pngs(), isEmpty);
    });

    test(
      'is kept while the platform cannot say, and cleaned on the next share',
      () async {
        final service = SharePlusShareService(
          tempDir: () async => dir,
          share: (_) async =>
              const ShareResult('', ShareResultStatus.unavailable),
        );
        await service.shareImage(Uint8List.fromList([1]), 'a');
        expect(pngs(), hasLength(1));
        await service.shareImage(Uint8List.fromList([2]), 'b');
        expect(pngs(), hasLength(1), reason: 'the first one was removed');
      },
    );

    test('is removed when sharing fails', () async {
      final service = SharePlusShareService(
        tempDir: () async => dir,
        share: (_) async => throw Exception('no share sheet'),
      );
      await expectLater(
        service.shareImage(Uint8List.fromList([1]), 'a'),
        throwsException,
      );
      expect(pngs(), isEmpty);
    });
  });
}

Widget _host(Widget child) => MaterialApp(
  theme: AppTheme.light,
  home: Scaffold(
    body: Center(child: SizedBox(width: 320, child: child)),
  ),
);
