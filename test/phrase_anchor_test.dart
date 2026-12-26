import 'package:elohim_vaani/core/user_data/phrase_anchor.dart';
import 'package:elohim_vaani/core/user_data/user_data.dart';
import 'package:elohim_vaani/features/reader/phrase_sheet.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

PhraseHighlight phrase(
  int start,
  int end,
  String quote, {
  String translation = 'BSB',
  HighlightColor color = HighlightColor.yellow,
  int order = 0,
}) => PhraseHighlight(
  id: 'p$order',
  book: 43,
  chapter: 3,
  verse: 16,
  translation: translation,
  start: start,
  end: end,
  quote: quote,
  color: color,
  createdAt: DateTime.utc(2026, 1, 1, 0, 0, order),
);

void main() {
  const text = 'For God so loved the world';

  group('placePhrase', () {
    test('uses the saved range while the words there are unchanged', () {
      expect(placePhrase(phrase(4, 7, 'God'), text, translation: 'BSB'), (
        4,
        7,
      ));
    });

    test('finds the words again if the text moved', () {
      expect(
        placePhrase(
          phrase(0, 3, 'God'),
          'Behold, for God so loved',
          translation: 'BSB',
        ),
        (12, 15),
      );
    });

    test('drops a phrase whose words are gone', () {
      expect(
        placePhrase(
          phrase(4, 7, 'God'),
          'For the Lord so loved',
          translation: 'BSB',
        ),
        isNull,
      );
    });

    test('drops a phrase whose words now appear twice, rather than guess', () {
      expect(
        placePhrase(
          phrase(5, 7, 'so'),
          'so loved, so given',
          translation: 'BSB',
        ),
        isNull,
      );
    });

    test('never places a phrase from another translation', () {
      expect(
        placePhrase(
          phrase(4, 7, 'God', translation: 'KJV'),
          text,
          translation: 'BSB',
        ),
        isNull,
      );
    });

    test('bad ranges and empty quotes are safe', () {
      expect(placePhrase(phrase(-1, 3, 'For'), text, translation: 'BSB'), (
        0,
        3,
      ));
      expect(
        placePhrase(phrase(50, 60, 'zzz'), text, translation: 'BSB'),
        isNull,
      );
      expect(placePhrase(phrase(0, 0, ''), text, translation: 'BSB'), isNull);
    });
  });

  group('segmentVerse', () {
    test('a verse with no phrases is one plain piece', () {
      expect(segmentVerse(text, const [], translation: 'BSB'), [
        (text: text, color: null),
      ]);
    });

    test('cuts the verse around highlighted words', () {
      final s = segmentVerse(text, [
        phrase(4, 7, 'God', color: HighlightColor.blue),
      ], translation: 'BSB');
      expect(s.map((e) => e.text), ['For ', 'God', ' so loved the world']);
      expect(s.map((e) => e.color), [null, HighlightColor.blue, null]);
      expect(s.map((e) => e.text).join(), text);
    });

    test('the later phrase wins where two overlap', () {
      final s = segmentVerse(text, [
        phrase(0, 7, 'For God', color: HighlightColor.yellow, order: 1),
        phrase(4, 10, 'God so', color: HighlightColor.pink, order: 2),
      ], translation: 'BSB');
      expect(s.map((e) => e.text).join(), text);
      expect(
        s.firstWhere((e) => e.text.contains('God')).color,
        HighlightColor.pink,
      );
    });

    test('phrases that cannot be placed are left out', () {
      final s = segmentVerse(text, [
        phrase(4, 7, 'God', translation: 'KJV'),
      ], translation: 'BSB');
      expect(s, [(text: text, color: null)]);
    });
  });

  group('trimmedRange', () {
    test('drops spaces at both ends of the selection', () {
      expect(
        trimmedRange(text, const TextSelection(baseOffset: 3, extentOffset: 8)),
        (4, 7),
      );
    });

    test('works for a backwards selection and clamps to the text', () {
      expect(
        trimmedRange(
          text,
          const TextSelection(baseOffset: 99, extentOffset: 22),
        ),
        (22, 26),
      );
    });

    test('nothing, or only spaces, gives null', () {
      expect(
        trimmedRange(text, const TextSelection.collapsed(offset: 4)),
        isNull,
      );
      expect(
        trimmedRange(text, const TextSelection(baseOffset: 3, extentOffset: 4)),
        isNull,
      );
      expect(
        trimmedRange(text, const TextSelection.collapsed(offset: -1)),
        isNull,
      );
    });
  });
}
