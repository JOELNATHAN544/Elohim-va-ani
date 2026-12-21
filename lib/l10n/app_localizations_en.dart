// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Elohim va\'ani';

  @override
  String get navRead => 'Read';

  @override
  String get navDaily => 'Daily';

  @override
  String get navSettings => 'Settings';

  @override
  String get notFoundTitle => 'Not found';

  @override
  String get notFoundBody => 'This page does not exist.';

  @override
  String get backToReading => 'Back to reading';

  @override
  String get tryAgain => 'Try again';

  @override
  String get errorGeneric => 'Something went wrong.';

  @override
  String get copy => 'Copy';

  @override
  String get share => 'Share';

  @override
  String get copied => 'Copied';

  @override
  String get verseOfTheDay => 'Verse of the day';

  @override
  String get errorVerse => 'Could not load the verse.';

  @override
  String get verseUnavailable =>
      'Today\'s verse is not available in this translation.';

  @override
  String get shareFailed => 'Could not open the share sheet.';

  @override
  String get readInContext => 'Read in context';

  @override
  String continueReading(String book, int chapter) {
    return 'Continue reading $book $chapter';
  }

  @override
  String get errorChapter => 'Could not load this chapter.';

  @override
  String get noChapterText =>
      'No text found for this chapter in the selected translation.';

  @override
  String verseMissing(int verse) {
    return '$verse  (not in this translation)';
  }

  @override
  String verseSemantics(int verse, String text) {
    return 'Verse $verse: $text';
  }

  @override
  String get translationTooltip => 'Translation';

  @override
  String get previous => 'Previous';

  @override
  String get next => 'Next';

  @override
  String get clearSelection => 'Clear selection';

  @override
  String get oldTestament => 'Old Testament';

  @override
  String get newTestament => 'New Testament';

  @override
  String get allBooks => 'All books';

  @override
  String chaptersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chapters',
      one: '1 chapter',
    );
    return '$_temp0';
  }

  @override
  String chapterNumber(int chapter) {
    return 'Chapter $chapter';
  }

  @override
  String get settings => 'Settings';

  @override
  String get appearance => 'Appearance';

  @override
  String get themeSystem => 'System';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get textSize => 'Text size';

  @override
  String textSizePercent(int percent) {
    return '$percent percent';
  }

  @override
  String get fontPreview =>
      'In the beginning God created the heavens and the earth.';

  @override
  String get translationSection => 'Translation';

  @override
  String get dailyVerseSection => 'Daily verse';

  @override
  String get reminderTitle => 'Daily verse reminder';

  @override
  String get reminderSubtitle => 'A notification with the verse of the day.';

  @override
  String get reminderTime => 'Reminder time';

  @override
  String get reminderDenied =>
      'Notifications are turned off for this app. Allow them in your phone settings to get the reminder.';

  @override
  String get privacySection => 'Privacy';

  @override
  String get crashReports => 'Share crash reports';

  @override
  String get crashReportsSubtitle =>
      'Off by default. If you turn it on, anonymous crash details (phone model, system version and what went wrong) are sent to Google Firebase. No name, notes or reading history.';

  @override
  String get crashReportsUnavailable =>
      'Crash reports cannot be turned on in this version of the app.';

  @override
  String get sendTestCrash => 'Send a test crash (debug builds only)';
}
