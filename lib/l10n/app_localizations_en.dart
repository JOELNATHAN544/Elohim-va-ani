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
  String get previousChapter => 'Previous chapter';

  @override
  String get nextChapter => 'Next chapter';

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
  String get navSaved => 'Saved';

  @override
  String get bookmark => 'Bookmark';

  @override
  String get removeBookmark => 'Remove bookmark';

  @override
  String get highlight => 'Highlight';

  @override
  String get removeHighlight => 'Remove highlight';

  @override
  String get highlightYellow => 'Yellow';

  @override
  String get highlightGreen => 'Green';

  @override
  String get highlightBlue => 'Blue';

  @override
  String get highlightPink => 'Pink';

  @override
  String get note => 'Note';

  @override
  String get noteHint => 'Write a note';

  @override
  String get noteSaved => 'Saved';

  @override
  String get deleteNote => 'Delete note';

  @override
  String get done => 'Done';

  @override
  String get saveFailed => 'Could not save. Try again.';

  @override
  String get savedBookmarks => 'Bookmarks';

  @override
  String get savedHighlights => 'Highlights';

  @override
  String get savedNotes => 'Notes';

  @override
  String get emptyBookmarks =>
      'No bookmarks yet. Select a verse and tap Bookmark.';

  @override
  String get emptyHighlights =>
      'No highlights yet. Select a verse and tap Highlight.';

  @override
  String get emptyNotes => 'No notes yet. Select a verse and tap Note.';

  @override
  String get sortBibleOrder => 'Bible order';

  @override
  String get sortDateAdded => 'Date added';

  @override
  String get searchNotes => 'Search in notes';

  @override
  String get noNotesMatch => 'No notes match your search.';

  @override
  String get itemDeleted => 'Deleted';

  @override
  String get undo => 'Undo';

  @override
  String deleteItem(String reference) {
    return 'Delete $reference';
  }

  @override
  String get hasBookmark => 'bookmarked';

  @override
  String get hasNote => 'has a note';

  @override
  String get verseBackground => 'Daily verse background';

  @override
  String get verseBackgroundSubtitle =>
      'A new picture each day. The same picture is used when you share the verse as an image.';

  @override
  String get shareAsText => 'Share as text';

  @override
  String get shareAsTextHint => 'Opens the phone\'s share sheet';

  @override
  String get shareAsImage => 'Share as image';

  @override
  String get shareAsImageHint => 'A verse card to post or send';

  @override
  String get cardStylePicture => 'Daily picture';

  @override
  String get cardStyleNavy => 'Navy';

  @override
  String get cardStylePaper => 'Paper';

  @override
  String get cardStyleTeal => 'Teal';

  @override
  String get cardSizeSquare => 'Square';

  @override
  String get cardSizeStory => 'Story';

  @override
  String get cardStyleLabel => 'Style';

  @override
  String get cardSizeLabel => 'Size';

  @override
  String get shareImageButton => 'Share image';

  @override
  String get search => 'Search';

  @override
  String get searchHint => 'Search the Bible';

  @override
  String get searchStart => 'Search for a word or phrase';

  @override
  String get searchStartHint =>
      'Use quotes for an exact phrase, or type a reference such as John 3:16.';

  @override
  String searchNoResults(String query) {
    return 'No verses found for \"$query\"';
  }

  @override
  String get searchError => 'Could not search.';

  @override
  String searchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count verses',
      one: '1 verse',
    );
    return '$_temp0';
  }

  @override
  String searchLimitReached(int count) {
    return 'Showing the first $count verses. Add a word to narrow it down.';
  }

  @override
  String searchGoTo(String reference) {
    return 'Go to $reference';
  }

  @override
  String get searchClear => 'Clear';

  @override
  String get scopeAll => 'Whole Bible';

  @override
  String get scopeOld => 'Old Testament';

  @override
  String get scopeNew => 'New Testament';

  @override
  String get scopeBook => 'Choose a book';

  @override
  String get searchTranslation => 'Translation';

  @override
  String get language => 'Language';

  @override
  String get languageSystem => 'Phone language';

  @override
  String get languageHint =>
      'The language of the app\'s menus and buttons. Bible texts are chosen under Translation.';

  @override
  String get pairedTranslation => 'Read with Hebrew';

  @override
  String get pairedNone => 'Hebrew only';

  @override
  String get wordStudy => 'Words';

  @override
  String get wordSheetTitle => 'Hebrew words';

  @override
  String get wordTapHint => 'Tap a word to see its meaning.';

  @override
  String strongsNumber(String number) {
    return 'Strong\'s $number';
  }

  @override
  String get wordGrammar => 'Grammar';

  @override
  String get wordMeaning => 'Meaning';

  @override
  String get wordOrigin => 'Origin';

  @override
  String get wordKjv => 'In the King James Bible';

  @override
  String wordOccurrences(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Occurs $count times',
      one: 'Occurs once',
    );
    return '$_temp0';
  }

  @override
  String wordOccurrencesShown(int shown) {
    return 'First $shown verses';
  }

  @override
  String get wordNoData => 'There is no word data for this verse.';

  @override
  String get wordLoadError => 'The word data could not be loaded.';

  @override
  String get credits => 'Credits and licences';

  @override
  String get creditsIntro =>
      'The Bible texts, Hebrew data and fonts in this app, and what their licences ask of us. Thank you to everyone who made them free to use.';

  @override
  String get creditsBibleTexts => 'Bible texts';

  @override
  String get creditsHebrew => 'Hebrew';

  @override
  String get creditsFonts => 'Fonts';

  @override
  String get creditsPackages => 'Open-source software licences';

  @override
  String get aboutSection => 'About';

  @override
  String get wordAllOccurrences => 'Dictionary entry and all verses';

  @override
  String strongsNotFound(String number) {
    return 'There is no entry for $number.';
  }

  @override
  String get wordNeverUsed => 'Not used in the Old Testament text';

  @override
  String get searchHebrewEntries => 'Hebrew dictionary entries';

  @override
  String get highlightWords => 'Highlight words';

  @override
  String get highlightWordsHint =>
      'Touch and hold a word, drag to choose the words, then tap a color.';

  @override
  String get removeWordHighlights => 'Remove word highlights';
}
