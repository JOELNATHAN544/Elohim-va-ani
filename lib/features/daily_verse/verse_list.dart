import '../../core/data/books.dart';
import '../../core/data/languages.dart';

/// A verse, or a short run of verses, in one chapter.
class DailyReference {
  const DailyReference(
    this.book,
    this.chapter,
    this.firstVerse, [
    int? lastVerse,
  ]) : lastVerse = lastVerse ?? firstVerse;

  final int book;
  final int chapter;
  final int firstVerse;
  final int lastVerse;

  bool get isRange => lastVerse > firstVerse;

  /// For example `John 3:16` or `Psalms 23:1-3`.
  String get label => labelIn(BibleLanguage.en);

  /// The same, with the book named in [language] (`Juan 3:16`).
  String labelIn(BibleLanguage language) =>
      '${bookName(book, language)} $chapter:$firstVerse${isRange ? '-$lastVerse' : ''}';

  @override
  bool operator ==(Object other) =>
      other is DailyReference &&
      other.book == book &&
      other.chapter == chapter &&
      other.firstVerse == firstVerse &&
      other.lastVerse == lastVerse;

  @override
  int get hashCode => Object.hash(book, chapter, firstVerse, lastVerse);

  @override
  String toString() => label;
}

/// The curated verses shown on the "verse of the day" screen and in the daily
/// reminder.
///
/// Selection rules:
/// * public-domain translations only, so every entry must exist in OEB and KJV
///   (enforced by `test/daily_verse_list_test.dart`)
/// * one verse or a run of at most four verses, so it fits a notification
/// * a mix of Old and New Testament, with Psalms, Proverbs, Isaiah and the
///   Gospels most represented, and themes of trust, peace, love, guidance,
///   gratitude and hope
/// * no duplicates
///
/// The verse for a date is `list[daysSinceEpoch % list.length]`, so **any**
/// change to the list (adding, removing or reordering) changes the verse on
/// most dates. That is accepted: the list only changes in an app release, the
/// app and the scheduled reminders both recompute from the installed list, and
/// `test/daily_verse_list_test.dart` pins a few dates to literal references so
/// a change to the list is a deliberate edit of those expected values.
const List<DailyReference> dailyReferences = [
  DailyReference(1, 1, 1), // Genesis 1:1
  DailyReference(1, 1, 27), // Genesis 1:27
  DailyReference(1, 1, 31), // Genesis 1:31
  DailyReference(1, 2, 18), // Genesis 2:18
  DailyReference(1, 8, 22), // Genesis 8:22
  DailyReference(1, 9, 13), // Genesis 9:13
  DailyReference(1, 12, 2, 3), // Genesis 12:2-3
  DailyReference(1, 15, 1), // Genesis 15:1
  DailyReference(1, 16, 13), // Genesis 16:13
  DailyReference(1, 28, 15), // Genesis 28:15
  DailyReference(1, 28, 16), // Genesis 28:16
  DailyReference(1, 39, 2), // Genesis 39:2
  DailyReference(1, 50, 20), // Genesis 50:20
  DailyReference(2, 3, 14), // Exodus 3:14
  DailyReference(2, 14, 14), // Exodus 14:14
  DailyReference(2, 15, 2), // Exodus 15:2
  DailyReference(2, 15, 26), // Exodus 15:26
  DailyReference(2, 19, 4), // Exodus 19:4
  DailyReference(2, 20, 8), // Exodus 20:8
  DailyReference(2, 20, 12), // Exodus 20:12
  DailyReference(2, 23, 25), // Exodus 23:25
  DailyReference(2, 33, 14), // Exodus 33:14
  DailyReference(2, 34, 6), // Exodus 34:6
  DailyReference(3, 19, 18), // Leviticus 19:18
  DailyReference(3, 26, 12), // Leviticus 26:12
  DailyReference(4, 6, 24, 26), // Numbers 6:24-26
  DailyReference(4, 14, 18), // Numbers 14:18
  DailyReference(4, 23, 19), // Numbers 23:19
  DailyReference(5, 4, 29), // Deuteronomy 4:29
  DailyReference(5, 6, 4, 5), // Deuteronomy 6:4-5
  DailyReference(5, 7, 9), // Deuteronomy 7:9
  DailyReference(5, 8, 3), // Deuteronomy 8:3
  DailyReference(5, 10, 12), // Deuteronomy 10:12
  DailyReference(5, 11, 18), // Deuteronomy 11:18
  DailyReference(5, 30, 19), // Deuteronomy 30:19
  DailyReference(5, 31, 6), // Deuteronomy 31:6
  DailyReference(5, 31, 8), // Deuteronomy 31:8
  DailyReference(5, 32, 4), // Deuteronomy 32:4
  DailyReference(5, 33, 27), // Deuteronomy 33:27
  DailyReference(6, 1, 5), // Joshua 1:5
  DailyReference(6, 1, 8), // Joshua 1:8
  DailyReference(6, 1, 9), // Joshua 1:9
  DailyReference(6, 24, 15), // Joshua 24:15
  DailyReference(7, 6, 12), // Judges 6:12
  DailyReference(8, 1, 16), // Ruth 1:16
  DailyReference(9, 2, 2), // 1 Samuel 2:2
  DailyReference(9, 12, 24), // 1 Samuel 12:24
  DailyReference(9, 16, 7), // 1 Samuel 16:7
  DailyReference(9, 17, 47), // 1 Samuel 17:47
  DailyReference(10, 22, 3), // 2 Samuel 22:3
  DailyReference(10, 22, 31), // 2 Samuel 22:31
  DailyReference(11, 8, 56), // 1 Kings 8:56
  DailyReference(11, 19, 12), // 1 Kings 19:12
  DailyReference(12, 6, 16), // 2 Kings 6:16
  DailyReference(13, 16, 11), // 1 Chronicles 16:11
  DailyReference(13, 16, 34), // 1 Chronicles 16:34
  DailyReference(13, 29, 11), // 1 Chronicles 29:11
  DailyReference(14, 7, 14), // 2 Chronicles 7:14
  DailyReference(14, 15, 7), // 2 Chronicles 15:7
  DailyReference(14, 16, 9), // 2 Chronicles 16:9
  DailyReference(14, 20, 15), // 2 Chronicles 20:15
  DailyReference(15, 7, 10), // Ezra 7:10
  DailyReference(16, 8, 10), // Nehemiah 8:10
  DailyReference(17, 4, 14), // Esther 4:14
  DailyReference(18, 1, 21), // Job 1:21
  DailyReference(18, 19, 25), // Job 19:25
  DailyReference(18, 23, 10), // Job 23:10
  DailyReference(18, 42, 2), // Job 42:2
  DailyReference(19, 1, 1, 3), // Psalms 1:1-3
  DailyReference(19, 4, 8), // Psalms 4:8
  DailyReference(19, 5, 3), // Psalms 5:3
  DailyReference(19, 8, 3, 4), // Psalms 8:3-4
  DailyReference(19, 9, 10), // Psalms 9:10
  DailyReference(19, 16, 8), // Psalms 16:8
  DailyReference(19, 16, 11), // Psalms 16:11
  DailyReference(19, 18, 2), // Psalms 18:2
  DailyReference(19, 19, 1), // Psalms 19:1
  DailyReference(19, 19, 14), // Psalms 19:14
  DailyReference(19, 23, 1, 3), // Psalms 23:1-3
  DailyReference(19, 23, 4), // Psalms 23:4
  DailyReference(19, 24, 1), // Psalms 24:1
  DailyReference(19, 25, 4, 5), // Psalms 25:4-5
  DailyReference(19, 27, 1), // Psalms 27:1
  DailyReference(19, 27, 4), // Psalms 27:4
  DailyReference(19, 27, 14), // Psalms 27:14
  DailyReference(19, 28, 7), // Psalms 28:7
  DailyReference(19, 29, 11), // Psalms 29:11
  DailyReference(19, 30, 5), // Psalms 30:5
  DailyReference(19, 31, 24), // Psalms 31:24
  DailyReference(19, 32, 8), // Psalms 32:8
  DailyReference(19, 33, 4), // Psalms 33:4
  DailyReference(19, 33, 20), // Psalms 33:20
  DailyReference(19, 34, 1), // Psalms 34:1
  DailyReference(19, 34, 8), // Psalms 34:8
  DailyReference(19, 34, 18), // Psalms 34:18
  DailyReference(19, 37, 4), // Psalms 37:4
  DailyReference(19, 37, 5), // Psalms 37:5
  DailyReference(19, 37, 7), // Psalms 37:7
  DailyReference(19, 37, 23, 24), // Psalms 37:23-24
  DailyReference(19, 40, 1, 2), // Psalms 40:1-2
  DailyReference(19, 42, 1), // Psalms 42:1
  DailyReference(19, 46, 1), // Psalms 46:1
  DailyReference(19, 46, 10), // Psalms 46:10
  DailyReference(19, 51, 10), // Psalms 51:10
  DailyReference(19, 55, 22), // Psalms 55:22
  DailyReference(19, 56, 3), // Psalms 56:3
  DailyReference(19, 62, 1), // Psalms 62:1
  DailyReference(19, 62, 5, 6), // Psalms 62:5-6
  DailyReference(19, 63, 1), // Psalms 63:1
  DailyReference(19, 84, 10), // Psalms 84:10
  DailyReference(19, 90, 12), // Psalms 90:12
  DailyReference(19, 91, 1, 2), // Psalms 91:1-2
  DailyReference(19, 91, 11), // Psalms 91:11
  DailyReference(19, 94, 19), // Psalms 94:19
  DailyReference(19, 95, 1, 2), // Psalms 95:1-2
  DailyReference(19, 100, 1, 3), // Psalms 100:1-3
  DailyReference(19, 100, 4, 5), // Psalms 100:4-5
  DailyReference(19, 103, 1, 2), // Psalms 103:1-2
  DailyReference(19, 103, 8), // Psalms 103:8
  DailyReference(19, 103, 11, 12), // Psalms 103:11-12
  DailyReference(19, 107, 1), // Psalms 107:1
  DailyReference(19, 111, 10), // Psalms 111:10
  DailyReference(19, 112, 7), // Psalms 112:7
  DailyReference(19, 113, 3), // Psalms 113:3
  DailyReference(19, 116, 1, 2), // Psalms 116:1-2
  DailyReference(19, 118, 6), // Psalms 118:6
  DailyReference(19, 118, 24), // Psalms 118:24
  DailyReference(19, 119, 11), // Psalms 119:11
  DailyReference(19, 119, 105), // Psalms 119:105
  DailyReference(19, 119, 130), // Psalms 119:130
  DailyReference(19, 119, 165), // Psalms 119:165
  DailyReference(19, 121, 1, 2), // Psalms 121:1-2
  DailyReference(19, 121, 7, 8), // Psalms 121:7-8
  DailyReference(19, 122, 1), // Psalms 122:1
  DailyReference(19, 125, 1), // Psalms 125:1
  DailyReference(19, 126, 5, 6), // Psalms 126:5-6
  DailyReference(19, 127, 1), // Psalms 127:1
  DailyReference(19, 133, 1), // Psalms 133:1
  DailyReference(19, 136, 1), // Psalms 136:1
  DailyReference(19, 138, 8), // Psalms 138:8
  DailyReference(19, 139, 13, 14), // Psalms 139:13-14
  DailyReference(19, 139, 23, 24), // Psalms 139:23-24
  DailyReference(19, 143, 8), // Psalms 143:8
  DailyReference(19, 145, 3), // Psalms 145:3
  DailyReference(19, 145, 8, 9), // Psalms 145:8-9
  DailyReference(19, 145, 18), // Psalms 145:18
  DailyReference(19, 147, 3), // Psalms 147:3
  DailyReference(19, 150, 6), // Psalms 150:6
  DailyReference(20, 1, 7), // Proverbs 1:7
  DailyReference(20, 3, 5, 6), // Proverbs 3:5-6
  DailyReference(20, 4, 23), // Proverbs 4:23
  DailyReference(20, 11, 25), // Proverbs 11:25
  DailyReference(20, 12, 25), // Proverbs 12:25
  DailyReference(20, 15, 1), // Proverbs 15:1
  DailyReference(20, 16, 3), // Proverbs 16:3
  DailyReference(20, 16, 9), // Proverbs 16:9
  DailyReference(20, 17, 17), // Proverbs 17:17
  DailyReference(20, 18, 10), // Proverbs 18:10
  DailyReference(20, 18, 21), // Proverbs 18:21
  DailyReference(20, 19, 21), // Proverbs 19:21
  DailyReference(20, 22, 6), // Proverbs 22:6
  DailyReference(20, 27, 17), // Proverbs 27:17
  DailyReference(20, 31, 25), // Proverbs 31:25
  DailyReference(21, 3, 1), // Ecclesiastes 3:1
  DailyReference(21, 3, 11), // Ecclesiastes 3:11
  DailyReference(21, 4, 9, 10), // Ecclesiastes 4:9-10
  DailyReference(22, 8, 7), // Song of Solomon 8:7
  DailyReference(23, 6, 8), // Isaiah 6:8
  DailyReference(23, 9, 6), // Isaiah 9:6
  DailyReference(23, 26, 3), // Isaiah 26:3
  DailyReference(23, 30, 15), // Isaiah 30:15
  DailyReference(23, 30, 21), // Isaiah 30:21
  DailyReference(23, 40, 8), // Isaiah 40:8
  DailyReference(23, 40, 28, 29), // Isaiah 40:28-29
  DailyReference(23, 40, 31), // Isaiah 40:31
  DailyReference(23, 41, 10), // Isaiah 41:10
  DailyReference(23, 41, 13), // Isaiah 41:13
  DailyReference(23, 43, 1, 2), // Isaiah 43:1-2
  DailyReference(23, 43, 19), // Isaiah 43:19
  DailyReference(23, 49, 15, 16), // Isaiah 49:15-16
  DailyReference(23, 53, 5), // Isaiah 53:5
  DailyReference(23, 54, 10), // Isaiah 54:10
  DailyReference(23, 55, 6, 7), // Isaiah 55:6-7
  DailyReference(23, 55, 8, 9), // Isaiah 55:8-9
  DailyReference(23, 55, 11), // Isaiah 55:11
  DailyReference(23, 58, 11), // Isaiah 58:11
  DailyReference(23, 61, 1), // Isaiah 61:1
  DailyReference(23, 64, 8), // Isaiah 64:8
  DailyReference(24, 1, 5), // Jeremiah 1:5
  DailyReference(24, 17, 7, 8), // Jeremiah 17:7-8
  DailyReference(24, 29, 11), // Jeremiah 29:11
  DailyReference(24, 29, 13), // Jeremiah 29:13
  DailyReference(24, 31, 3), // Jeremiah 31:3
  DailyReference(24, 32, 17), // Jeremiah 32:17
  DailyReference(24, 33, 3), // Jeremiah 33:3
  DailyReference(25, 3, 22, 23), // Lamentations 3:22-23
  DailyReference(25, 3, 25), // Lamentations 3:25
  DailyReference(26, 36, 26), // Ezekiel 36:26
  DailyReference(27, 12, 3), // Daniel 12:3
  DailyReference(28, 10, 12), // Hosea 10:12
  DailyReference(29, 2, 13), // Joel 2:13
  DailyReference(30, 5, 24), // Amos 5:24
  DailyReference(33, 6, 8), // Micah 6:8
  DailyReference(33, 7, 7), // Micah 7:7
  DailyReference(34, 1, 7), // Nahum 1:7
  DailyReference(35, 3, 17, 18), // Habakkuk 3:17-18
  DailyReference(36, 3, 17), // Zephaniah 3:17
  DailyReference(38, 4, 6), // Zechariah 4:6
  DailyReference(39, 3, 10), // Malachi 3:10
  DailyReference(40, 5, 6), // Matthew 5:6
  DailyReference(40, 5, 8), // Matthew 5:8
  DailyReference(40, 5, 9), // Matthew 5:9
  DailyReference(40, 5, 14, 16), // Matthew 5:14-16
  DailyReference(40, 5, 44), // Matthew 5:44
  DailyReference(40, 6, 6), // Matthew 6:6
  DailyReference(40, 6, 9, 10), // Matthew 6:9-10
  DailyReference(40, 6, 19, 21), // Matthew 6:19-21
  DailyReference(40, 6, 25), // Matthew 6:25
  DailyReference(40, 6, 33), // Matthew 6:33
  DailyReference(40, 6, 34), // Matthew 6:34
  DailyReference(40, 7, 7, 8), // Matthew 7:7-8
  DailyReference(40, 7, 12), // Matthew 7:12
  DailyReference(40, 11, 28, 30), // Matthew 11:28-30
  DailyReference(40, 16, 24), // Matthew 16:24
  DailyReference(40, 18, 20), // Matthew 18:20
  DailyReference(40, 19, 26), // Matthew 19:26
  DailyReference(40, 22, 37, 39), // Matthew 22:37-39
  DailyReference(40, 28, 19, 20), // Matthew 28:19-20
  DailyReference(41, 1, 15), // Mark 1:15
  DailyReference(41, 9, 23), // Mark 9:23
  DailyReference(41, 10, 27), // Mark 10:27
  DailyReference(41, 10, 45), // Mark 10:45
  DailyReference(41, 11, 24), // Mark 11:24
  DailyReference(41, 12, 30, 31), // Mark 12:30-31
  DailyReference(42, 1, 37), // Luke 1:37
  DailyReference(42, 1, 46, 47), // Luke 1:46-47
  DailyReference(42, 2, 10, 11), // Luke 2:10-11
  DailyReference(42, 6, 31), // Luke 6:31
  DailyReference(42, 6, 36), // Luke 6:36
  DailyReference(42, 9, 23), // Luke 9:23
  DailyReference(42, 10, 27), // Luke 10:27
  DailyReference(42, 11, 9, 10), // Luke 11:9-10
  DailyReference(42, 12, 6, 7), // Luke 12:6-7
  DailyReference(42, 12, 34), // Luke 12:34
  DailyReference(42, 15, 7), // Luke 15:7
  DailyReference(42, 19, 10), // Luke 19:10
  DailyReference(43, 1, 1), // John 1:1
  DailyReference(43, 1, 4, 5), // John 1:4-5
  DailyReference(43, 1, 12), // John 1:12
  DailyReference(43, 1, 14), // John 1:14
  DailyReference(43, 3, 16), // John 3:16
  DailyReference(43, 3, 17), // John 3:17
  DailyReference(43, 4, 24), // John 4:24
  DailyReference(43, 6, 35), // John 6:35
  DailyReference(43, 8, 12), // John 8:12
  DailyReference(43, 8, 32), // John 8:32
  DailyReference(43, 10, 10), // John 10:10
  DailyReference(43, 10, 27, 28), // John 10:27-28
  DailyReference(43, 11, 25, 26), // John 11:25-26
  DailyReference(43, 13, 34, 35), // John 13:34-35
  DailyReference(43, 14, 1), // John 14:1
  DailyReference(43, 14, 6), // John 14:6
  DailyReference(43, 14, 15), // John 14:15
  DailyReference(43, 14, 27), // John 14:27
  DailyReference(43, 15, 5), // John 15:5
  DailyReference(43, 15, 9), // John 15:9
  DailyReference(43, 15, 12, 13), // John 15:12-13
  DailyReference(43, 16, 33), // John 16:33
  DailyReference(43, 17, 3), // John 17:3
  DailyReference(43, 20, 29), // John 20:29
  DailyReference(44, 1, 8), // Acts 1:8
  DailyReference(44, 2, 38), // Acts 2:38
  DailyReference(44, 4, 12), // Acts 4:12
  DailyReference(44, 17, 28), // Acts 17:28
  DailyReference(44, 20, 35), // Acts 20:35
  DailyReference(45, 1, 16), // Romans 1:16
  DailyReference(45, 3, 23, 24), // Romans 3:23-24
  DailyReference(45, 5, 1), // Romans 5:1
  DailyReference(45, 5, 3, 4), // Romans 5:3-4
  DailyReference(45, 5, 5), // Romans 5:5
  DailyReference(45, 5, 8), // Romans 5:8
  DailyReference(45, 6, 23), // Romans 6:23
  DailyReference(45, 8, 1), // Romans 8:1
  DailyReference(45, 8, 6), // Romans 8:6
  DailyReference(45, 8, 14), // Romans 8:14
  DailyReference(45, 8, 18), // Romans 8:18
  DailyReference(45, 8, 26), // Romans 8:26
  DailyReference(45, 8, 28), // Romans 8:28
  DailyReference(45, 8, 31), // Romans 8:31
  DailyReference(45, 8, 37, 39), // Romans 8:37-39
  DailyReference(45, 10, 9), // Romans 10:9
  DailyReference(45, 10, 17), // Romans 10:17
  DailyReference(45, 12, 1, 2), // Romans 12:1-2
  DailyReference(45, 12, 9, 10), // Romans 12:9-10
  DailyReference(45, 12, 12), // Romans 12:12
  DailyReference(45, 12, 21), // Romans 12:21
  DailyReference(45, 13, 8), // Romans 13:8
  DailyReference(45, 15, 13), // Romans 15:13
  DailyReference(46, 2, 9), // 1 Corinthians 2:9
  DailyReference(46, 6, 19, 20), // 1 Corinthians 6:19-20
  DailyReference(46, 10, 13), // 1 Corinthians 10:13
  DailyReference(46, 10, 31), // 1 Corinthians 10:31
  DailyReference(46, 13, 4, 7), // 1 Corinthians 13:4-7
  DailyReference(46, 13, 13), // 1 Corinthians 13:13
  DailyReference(46, 15, 57, 58), // 1 Corinthians 15:57-58
  DailyReference(46, 16, 13, 14), // 1 Corinthians 16:13-14
  DailyReference(47, 1, 3, 4), // 2 Corinthians 1:3-4
  DailyReference(47, 4, 16, 18), // 2 Corinthians 4:16-18
  DailyReference(47, 5, 7), // 2 Corinthians 5:7
  DailyReference(47, 5, 17), // 2 Corinthians 5:17
  DailyReference(47, 5, 21), // 2 Corinthians 5:21
  DailyReference(47, 9, 7), // 2 Corinthians 9:7
  DailyReference(47, 12, 9), // 2 Corinthians 12:9
  DailyReference(48, 2, 20), // Galatians 2:20
  DailyReference(48, 5, 1), // Galatians 5:1
  DailyReference(48, 5, 22, 23), // Galatians 5:22-23
  DailyReference(48, 6, 9), // Galatians 6:9
  DailyReference(49, 2, 8, 9), // Ephesians 2:8-9
  DailyReference(49, 2, 10), // Ephesians 2:10
  DailyReference(49, 3, 20), // Ephesians 3:20
  DailyReference(49, 4, 2, 3), // Ephesians 4:2-3
  DailyReference(49, 4, 32), // Ephesians 4:32
  DailyReference(49, 5, 2), // Ephesians 5:2
  DailyReference(49, 6, 10), // Ephesians 6:10
  DailyReference(49, 6, 18), // Ephesians 6:18
  DailyReference(50, 1, 6), // Philippians 1:6
  DailyReference(50, 2, 3, 4), // Philippians 2:3-4
  DailyReference(50, 2, 5), // Philippians 2:5
  DailyReference(50, 3, 13, 14), // Philippians 3:13-14
  DailyReference(50, 4, 4), // Philippians 4:4
  DailyReference(50, 4, 6, 7), // Philippians 4:6-7
  DailyReference(50, 4, 8), // Philippians 4:8
  DailyReference(50, 4, 13), // Philippians 4:13
  DailyReference(50, 4, 19), // Philippians 4:19
  DailyReference(51, 3, 2), // Colossians 3:2
  DailyReference(51, 3, 12), // Colossians 3:12
  DailyReference(51, 3, 15), // Colossians 3:15
  DailyReference(51, 3, 17), // Colossians 3:17
  DailyReference(51, 3, 23), // Colossians 3:23
  DailyReference(51, 4, 6), // Colossians 4:6
  DailyReference(52, 5, 16, 18), // 1 Thessalonians 5:16-18
  DailyReference(53, 3, 3), // 2 Thessalonians 3:3
  DailyReference(54, 4, 12), // 1 Timothy 4:12
  DailyReference(55, 1, 7), // 2 Timothy 1:7
  DailyReference(55, 2, 15), // 2 Timothy 2:15
  DailyReference(55, 3, 16, 17), // 2 Timothy 3:16-17
  DailyReference(55, 4, 7), // 2 Timothy 4:7
  DailyReference(58, 4, 12), // Hebrews 4:12
  DailyReference(58, 4, 16), // Hebrews 4:16
  DailyReference(58, 10, 23, 24), // Hebrews 10:23-24
  DailyReference(58, 11, 1), // Hebrews 11:1
  DailyReference(58, 11, 6), // Hebrews 11:6
  DailyReference(58, 12, 1, 2), // Hebrews 12:1-2
  DailyReference(58, 13, 5), // Hebrews 13:5
  DailyReference(58, 13, 8), // Hebrews 13:8
  DailyReference(59, 1, 2, 3), // James 1:2-3
  DailyReference(59, 1, 5), // James 1:5
  DailyReference(59, 1, 17), // James 1:17
  DailyReference(59, 1, 22), // James 1:22
  DailyReference(59, 4, 7, 8), // James 4:7-8
  DailyReference(59, 4, 10), // James 4:10
  DailyReference(59, 5, 16), // James 5:16
  DailyReference(60, 1, 3), // 1 Peter 1:3
  DailyReference(60, 2, 9), // 1 Peter 2:9
  DailyReference(60, 3, 15), // 1 Peter 3:15
  DailyReference(60, 4, 8), // 1 Peter 4:8
  DailyReference(60, 5, 6, 7), // 1 Peter 5:6-7
  DailyReference(61, 3, 9), // 2 Peter 3:9
  DailyReference(62, 1, 9), // 1 John 1:9
  DailyReference(62, 3, 1), // 1 John 3:1
  DailyReference(62, 3, 18), // 1 John 3:18
  DailyReference(62, 4, 4), // 1 John 4:4
  DailyReference(62, 4, 7, 8), // 1 John 4:7-8
  DailyReference(62, 4, 18), // 1 John 4:18
  DailyReference(62, 4, 19), // 1 John 4:19
  DailyReference(62, 5, 14), // 1 John 5:14
  DailyReference(65, 1, 24, 25), // Jude 1:24-25
  DailyReference(66, 1, 8), // Revelation 1:8
  DailyReference(66, 3, 20), // Revelation 3:20
  DailyReference(66, 21, 4), // Revelation 21:4
  DailyReference(66, 21, 5), // Revelation 21:5
  DailyReference(66, 22, 17), // Revelation 22:17
];
