import 'dart:convert';
import 'dart:io';

import 'package:elohim_vaani/core/backgrounds/photo_backgrounds.dart';
import 'package:elohim_vaani/core/backgrounds/verse_backgrounds.dart';
import 'package:elohim_vaani/core/theme/app_theme.dart';
import 'package:elohim_vaani/features/share/verse_card.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

// A 1x1 PNG.
final _png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNkYPhfDwAChwGA60e6kgAAAABJRU5ErkJggg==',
);

void main() {
  test('without photos the drawn pictures are used', () {
    if (photoBackgrounds.isEmpty) {
      expect(verseBackgrounds, same(drawnBackgrounds));
    } else {
      expect(verseBackgrounds, same(photoBackgrounds));
    }
    expect(verseBackgrounds, isNotEmpty);
  });

  test('every listed photo exists, is small enough, and has a credit', () {
    for (final bg in photoBackgrounds) {
      final file = File(bg.name);
      expect(file.existsSync(), isTrue, reason: bg.name);
      expect(file.lengthSync(), lessThan(600 * 1024), reason: bg.name);
      expect(bg.credit, isNotNull);
      expect(bg.credit!.split(',').length, greaterThanOrEqualTo(3));
    }
    final credits = File('assets/backgrounds/CREDITS.md').readAsStringSync();
    for (final bg in photoBackgrounds) {
      expect(credits, contains(bg.name.split('/').last));
    }
  });

  testWidgets('a photo background is drawn as an image behind the verse', (
    tester,
  ) async {
    final photo = VerseBackground.photo('test', MemoryImage(_png));
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: VerseCard(text: 'The Lord is my shepherd', background: photo),
        ),
      ),
    );
    await tester.pump();
    expect(find.byType(Image), findsOneWidget);
    expect(find.text('The Lord is my shepherd'), findsOneWidget);
  });

  testWidgets('a drawn background has no image', (tester) async {
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Scaffold(
          body: VerseCard(
            text: 'The Lord is my shepherd',
            background: drawnBackgrounds.first,
          ),
        ),
      ),
    );
    expect(find.byType(Image), findsNothing);
  });
}
