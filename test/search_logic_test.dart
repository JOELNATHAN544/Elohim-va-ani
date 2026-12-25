import 'package:elohim_vaani/core/data/search.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ftsQueryFor', () {
    test('every word must match and the last one is a prefix', () {
      expect(ftsQueryFor('lord shepherd'), 'lord shepherd*');
      expect(ftsQueryFor('Shep'), 'shep*');
    });

    test('quotes make an exact phrase', () {
      expect(ftsQueryFor('"the Lord is"'), '"the lord is"');
    });

    test('nothing searchable gives null', () {
      expect(ftsQueryFor(''), isNull);
      expect(ftsQueryFor('   '), isNull);
      expect(ftsQueryFor('"* ()'), isNull);
    });

    test('search syntax typed by the user cannot get through', () {
      for (final evil in [
        'a OR b',
        'NEAR(a b)',
        'a -b',
        'col:x',
        '")(*',
        "o'brien",
      ]) {
        final q = ftsQueryFor(evil) ?? '';
        expect(q, isNot(contains('(')), reason: evil);
        expect(q, isNot(contains(':')), reason: evil);
        expect(q, isNot(contains('-')), reason: evil);
      }
      // OR and NEAR become ordinary lower-case words, not operators.
      expect(ftsQueryFor('a OR b'), 'a or b*');
    });

    test('keeps accented and non-Latin letters', () {
      expect(ftsQueryFor('Jésus'), 'jésus*');
      expect(ftsQueryFor('בָּרָא'), isNotNull);
    });
  });

  group('matchRanges', () {
    test('finds whole words and the last word as a prefix, ignoring case', () {
      const text = 'The Lord is my shepherd; I shall not want.';
      final r = matchRanges(text, ['lord', 'shep']);
      expect(
        [for (final (a, b) in r) text.substring(a, b)],
        ['Lord', 'shepherd'],
      );
    });

    test('only the last word is a prefix', () {
      const text = 'lordship and lord';
      final r = matchRanges(text, ['lord', 'x']);
      expect([for (final (a, b) in r) text.substring(a, b)], ['lord']);
    });

    test('matches ignoring accents, keeping the original letters', () {
      const text = 'Jésus pleura.';
      final r = matchRanges(text, ['jesus']);
      expect(text.substring(r.single.$1, r.single.$2), 'Jésus');
    });

    test('no words, no ranges', () {
      expect(matchRanges('anything', const []), isEmpty);
    });
  });

  group('parseReference', () {
    String? p(String s) => parseReference(s)?.toString();

    test('full names, abbreviations and numbered books', () {
      expect(p('John 3:16'), 'John 3:16');
      expect(p('john 3'), 'John 3');
      expect(p('jn 3:16'), 'John 3:16');
      expect(p('Ps 23'), 'Psalms 23');
      expect(p('psalm 23:1'), 'Psalms 23:1');
      expect(p('1 cor 13'), '1 Corinthians 13');
      expect(p('1cor 13:4'), '1 Corinthians 13:4');
      expect(p('2 Tim 3:16'), '2 Timothy 3:16');
      expect(p('rev 22:21'), 'Revelation 22:21');
      expect(p('song 2'), 'Song of Solomon 2');
    });

    test('a whole name wins over a longer one that starts with it', () {
      expect(p('John 1'), 'John 1');
      expect(p('Jude 1'), 'Jude 1');
    });

    test('rejects ambiguous, unknown, or impossible references', () {
      expect(p('j 3'), isNull);
      expect(p('ph 2'), isNull, reason: 'Philippians or Philemon');
      expect(p('Genesis 51'), isNull);
      expect(p('John 3:0'), isNull);
      expect(p('hello world'), isNull);
      expect(p('love'), isNull);
      expect(p('3'), isNull);
      expect(p('1 3'), isNull);
    });
  });
}
