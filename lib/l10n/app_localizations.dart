import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_es.dart';
import 'app_localizations_fr.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('es'),
    Locale('fr'),
  ];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Elohim va\'ani'**
  String get appName;

  /// No description provided for @navRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get navRead;

  /// No description provided for @navDaily.
  ///
  /// In en, this message translates to:
  /// **'Daily'**
  String get navDaily;

  /// No description provided for @navSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get navSettings;

  /// No description provided for @notFoundTitle.
  ///
  /// In en, this message translates to:
  /// **'Not found'**
  String get notFoundTitle;

  /// No description provided for @notFoundBody.
  ///
  /// In en, this message translates to:
  /// **'This page does not exist.'**
  String get notFoundBody;

  /// No description provided for @backToReading.
  ///
  /// In en, this message translates to:
  /// **'Back to reading'**
  String get backToReading;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong.'**
  String get errorGeneric;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get share;

  /// No description provided for @copied.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copied;

  /// No description provided for @verseOfTheDay.
  ///
  /// In en, this message translates to:
  /// **'Verse of the day'**
  String get verseOfTheDay;

  /// No description provided for @errorVerse.
  ///
  /// In en, this message translates to:
  /// **'Could not load the verse.'**
  String get errorVerse;

  /// No description provided for @verseUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Today\'s verse is not available in this translation.'**
  String get verseUnavailable;

  /// No description provided for @shareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the share sheet.'**
  String get shareFailed;

  /// No description provided for @readInContext.
  ///
  /// In en, this message translates to:
  /// **'Read in context'**
  String get readInContext;

  /// No description provided for @continueReading.
  ///
  /// In en, this message translates to:
  /// **'Continue reading {book} {chapter}'**
  String continueReading(String book, int chapter);

  /// No description provided for @errorChapter.
  ///
  /// In en, this message translates to:
  /// **'Could not load this chapter.'**
  String get errorChapter;

  /// No description provided for @noChapterText.
  ///
  /// In en, this message translates to:
  /// **'No text found for this chapter in the selected translation.'**
  String get noChapterText;

  /// No description provided for @verseMissing.
  ///
  /// In en, this message translates to:
  /// **'{verse}  (not in this translation)'**
  String verseMissing(int verse);

  /// No description provided for @verseSemantics.
  ///
  /// In en, this message translates to:
  /// **'Verse {verse}: {text}'**
  String verseSemantics(int verse, String text);

  /// No description provided for @translationTooltip.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get translationTooltip;

  /// No description provided for @previousChapter.
  ///
  /// In en, this message translates to:
  /// **'Previous chapter'**
  String get previousChapter;

  /// No description provided for @nextChapter.
  ///
  /// In en, this message translates to:
  /// **'Next chapter'**
  String get nextChapter;

  /// No description provided for @clearSelection.
  ///
  /// In en, this message translates to:
  /// **'Clear selection'**
  String get clearSelection;

  /// No description provided for @oldTestament.
  ///
  /// In en, this message translates to:
  /// **'Old Testament'**
  String get oldTestament;

  /// No description provided for @newTestament.
  ///
  /// In en, this message translates to:
  /// **'New Testament'**
  String get newTestament;

  /// No description provided for @allBooks.
  ///
  /// In en, this message translates to:
  /// **'All books'**
  String get allBooks;

  /// No description provided for @chaptersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 chapter} other{{count} chapters}}'**
  String chaptersCount(int count);

  /// No description provided for @chapterNumber.
  ///
  /// In en, this message translates to:
  /// **'Chapter {chapter}'**
  String chapterNumber(int chapter);

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @themeSystem.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get themeSystem;

  /// No description provided for @themeLight.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get themeDark;

  /// No description provided for @textSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// No description provided for @textSizePercent.
  ///
  /// In en, this message translates to:
  /// **'{percent} percent'**
  String textSizePercent(int percent);

  /// No description provided for @fontPreview.
  ///
  /// In en, this message translates to:
  /// **'In the beginning God created the heavens and the earth.'**
  String get fontPreview;

  /// No description provided for @translationSection.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get translationSection;

  /// No description provided for @dailyVerseSection.
  ///
  /// In en, this message translates to:
  /// **'Daily verse'**
  String get dailyVerseSection;

  /// No description provided for @reminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Daily verse reminder'**
  String get reminderTitle;

  /// No description provided for @reminderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A notification with the verse of the day.'**
  String get reminderSubtitle;

  /// No description provided for @reminderTime.
  ///
  /// In en, this message translates to:
  /// **'Reminder time'**
  String get reminderTime;

  /// No description provided for @reminderDenied.
  ///
  /// In en, this message translates to:
  /// **'Notifications are turned off for this app. Allow them in your phone settings to get the reminder.'**
  String get reminderDenied;

  /// No description provided for @navSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get navSaved;

  /// No description provided for @bookmark.
  ///
  /// In en, this message translates to:
  /// **'Bookmark'**
  String get bookmark;

  /// No description provided for @removeBookmark.
  ///
  /// In en, this message translates to:
  /// **'Remove bookmark'**
  String get removeBookmark;

  /// No description provided for @highlight.
  ///
  /// In en, this message translates to:
  /// **'Highlight'**
  String get highlight;

  /// No description provided for @removeHighlight.
  ///
  /// In en, this message translates to:
  /// **'Remove highlight'**
  String get removeHighlight;

  /// No description provided for @highlightYellow.
  ///
  /// In en, this message translates to:
  /// **'Yellow'**
  String get highlightYellow;

  /// No description provided for @highlightGreen.
  ///
  /// In en, this message translates to:
  /// **'Green'**
  String get highlightGreen;

  /// No description provided for @highlightBlue.
  ///
  /// In en, this message translates to:
  /// **'Blue'**
  String get highlightBlue;

  /// No description provided for @highlightPink.
  ///
  /// In en, this message translates to:
  /// **'Pink'**
  String get highlightPink;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get note;

  /// No description provided for @noteHint.
  ///
  /// In en, this message translates to:
  /// **'Write a note'**
  String get noteHint;

  /// No description provided for @noteSaved.
  ///
  /// In en, this message translates to:
  /// **'Saved'**
  String get noteSaved;

  /// No description provided for @deleteNote.
  ///
  /// In en, this message translates to:
  /// **'Delete note'**
  String get deleteNote;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @saveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save. Try again.'**
  String get saveFailed;

  /// No description provided for @savedBookmarks.
  ///
  /// In en, this message translates to:
  /// **'Bookmarks'**
  String get savedBookmarks;

  /// No description provided for @savedHighlights.
  ///
  /// In en, this message translates to:
  /// **'Highlights'**
  String get savedHighlights;

  /// No description provided for @savedNotes.
  ///
  /// In en, this message translates to:
  /// **'Notes'**
  String get savedNotes;

  /// No description provided for @emptyBookmarks.
  ///
  /// In en, this message translates to:
  /// **'No bookmarks yet. Select a verse and tap Bookmark.'**
  String get emptyBookmarks;

  /// No description provided for @emptyHighlights.
  ///
  /// In en, this message translates to:
  /// **'No highlights yet. Select a verse and tap Highlight.'**
  String get emptyHighlights;

  /// No description provided for @emptyNotes.
  ///
  /// In en, this message translates to:
  /// **'No notes yet. Select a verse and tap Note.'**
  String get emptyNotes;

  /// No description provided for @sortBibleOrder.
  ///
  /// In en, this message translates to:
  /// **'Bible order'**
  String get sortBibleOrder;

  /// No description provided for @sortDateAdded.
  ///
  /// In en, this message translates to:
  /// **'Date added'**
  String get sortDateAdded;

  /// No description provided for @searchNotes.
  ///
  /// In en, this message translates to:
  /// **'Search in notes'**
  String get searchNotes;

  /// No description provided for @noNotesMatch.
  ///
  /// In en, this message translates to:
  /// **'No notes match your search.'**
  String get noNotesMatch;

  /// No description provided for @itemDeleted.
  ///
  /// In en, this message translates to:
  /// **'Deleted'**
  String get itemDeleted;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @deleteItem.
  ///
  /// In en, this message translates to:
  /// **'Delete {reference}'**
  String deleteItem(String reference);

  /// No description provided for @hasBookmark.
  ///
  /// In en, this message translates to:
  /// **'bookmarked'**
  String get hasBookmark;

  /// No description provided for @hasNote.
  ///
  /// In en, this message translates to:
  /// **'has a note'**
  String get hasNote;

  /// No description provided for @verseBackground.
  ///
  /// In en, this message translates to:
  /// **'Daily verse background'**
  String get verseBackground;

  /// No description provided for @verseBackgroundSubtitle.
  ///
  /// In en, this message translates to:
  /// **'A new picture each day. The same picture is used when you share the verse as an image.'**
  String get verseBackgroundSubtitle;

  /// No description provided for @shareAsText.
  ///
  /// In en, this message translates to:
  /// **'Share as text'**
  String get shareAsText;

  /// No description provided for @shareAsTextHint.
  ///
  /// In en, this message translates to:
  /// **'Opens the phone\'s share sheet'**
  String get shareAsTextHint;

  /// No description provided for @shareAsImage.
  ///
  /// In en, this message translates to:
  /// **'Share as image'**
  String get shareAsImage;

  /// No description provided for @shareAsImageHint.
  ///
  /// In en, this message translates to:
  /// **'A verse card to post or send'**
  String get shareAsImageHint;

  /// No description provided for @cardStylePicture.
  ///
  /// In en, this message translates to:
  /// **'Daily picture'**
  String get cardStylePicture;

  /// No description provided for @cardStyleNavy.
  ///
  /// In en, this message translates to:
  /// **'Navy'**
  String get cardStyleNavy;

  /// No description provided for @cardStylePaper.
  ///
  /// In en, this message translates to:
  /// **'Paper'**
  String get cardStylePaper;

  /// No description provided for @cardStyleTeal.
  ///
  /// In en, this message translates to:
  /// **'Teal'**
  String get cardStyleTeal;

  /// No description provided for @cardSizeSquare.
  ///
  /// In en, this message translates to:
  /// **'Square'**
  String get cardSizeSquare;

  /// No description provided for @cardSizeStory.
  ///
  /// In en, this message translates to:
  /// **'Story'**
  String get cardSizeStory;

  /// No description provided for @cardStyleLabel.
  ///
  /// In en, this message translates to:
  /// **'Style'**
  String get cardStyleLabel;

  /// No description provided for @cardSizeLabel.
  ///
  /// In en, this message translates to:
  /// **'Size'**
  String get cardSizeLabel;

  /// No description provided for @shareImageButton.
  ///
  /// In en, this message translates to:
  /// **'Share image'**
  String get shareImageButton;

  /// No description provided for @search.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get search;

  /// No description provided for @searchHint.
  ///
  /// In en, this message translates to:
  /// **'Search the Bible'**
  String get searchHint;

  /// No description provided for @searchStart.
  ///
  /// In en, this message translates to:
  /// **'Search for a word or phrase'**
  String get searchStart;

  /// No description provided for @searchStartHint.
  ///
  /// In en, this message translates to:
  /// **'Use quotes for an exact phrase, or type a reference such as John 3:16.'**
  String get searchStartHint;

  /// No description provided for @searchNoResults.
  ///
  /// In en, this message translates to:
  /// **'No verses found for \"{query}\"'**
  String searchNoResults(String query);

  /// No description provided for @searchError.
  ///
  /// In en, this message translates to:
  /// **'Could not search.'**
  String get searchError;

  /// No description provided for @searchResultCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 verse} other{{count} verses}}'**
  String searchResultCount(int count);

  /// No description provided for @searchLimitReached.
  ///
  /// In en, this message translates to:
  /// **'Showing the first {count} verses. Add a word to narrow it down.'**
  String searchLimitReached(int count);

  /// No description provided for @searchGoTo.
  ///
  /// In en, this message translates to:
  /// **'Go to {reference}'**
  String searchGoTo(String reference);

  /// No description provided for @searchClear.
  ///
  /// In en, this message translates to:
  /// **'Clear'**
  String get searchClear;

  /// No description provided for @scopeAll.
  ///
  /// In en, this message translates to:
  /// **'Whole Bible'**
  String get scopeAll;

  /// No description provided for @scopeOld.
  ///
  /// In en, this message translates to:
  /// **'Old Testament'**
  String get scopeOld;

  /// No description provided for @scopeNew.
  ///
  /// In en, this message translates to:
  /// **'New Testament'**
  String get scopeNew;

  /// No description provided for @scopeBook.
  ///
  /// In en, this message translates to:
  /// **'Choose a book'**
  String get scopeBook;

  /// No description provided for @searchTranslation.
  ///
  /// In en, this message translates to:
  /// **'Translation'**
  String get searchTranslation;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @languageSystem.
  ///
  /// In en, this message translates to:
  /// **'Phone language'**
  String get languageSystem;

  /// No description provided for @languageHint.
  ///
  /// In en, this message translates to:
  /// **'The language of the app\'s menus and buttons. Bible texts are chosen under Translation.'**
  String get languageHint;

  /// No description provided for @pairedTranslation.
  ///
  /// In en, this message translates to:
  /// **'Read with Hebrew'**
  String get pairedTranslation;

  /// No description provided for @pairedNone.
  ///
  /// In en, this message translates to:
  /// **'Hebrew only'**
  String get pairedNone;

  /// No description provided for @wordStudy.
  ///
  /// In en, this message translates to:
  /// **'Words'**
  String get wordStudy;

  /// No description provided for @wordSheetTitle.
  ///
  /// In en, this message translates to:
  /// **'Hebrew words'**
  String get wordSheetTitle;

  /// No description provided for @wordTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap a word to see its meaning.'**
  String get wordTapHint;

  /// No description provided for @strongsNumber.
  ///
  /// In en, this message translates to:
  /// **'Strong\'s {number}'**
  String strongsNumber(String number);

  /// No description provided for @wordGrammar.
  ///
  /// In en, this message translates to:
  /// **'Grammar'**
  String get wordGrammar;

  /// No description provided for @wordMeaning.
  ///
  /// In en, this message translates to:
  /// **'Meaning'**
  String get wordMeaning;

  /// No description provided for @wordOrigin.
  ///
  /// In en, this message translates to:
  /// **'Origin'**
  String get wordOrigin;

  /// No description provided for @wordKjv.
  ///
  /// In en, this message translates to:
  /// **'In the King James Bible'**
  String get wordKjv;

  /// No description provided for @wordOccurrences.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{Occurs once} other{Occurs {count} times}}'**
  String wordOccurrences(int count);

  /// No description provided for @wordOccurrencesShown.
  ///
  /// In en, this message translates to:
  /// **'First {shown} verses'**
  String wordOccurrencesShown(int shown);

  /// No description provided for @wordNoData.
  ///
  /// In en, this message translates to:
  /// **'There is no word data for this verse.'**
  String get wordNoData;

  /// No description provided for @wordLoadError.
  ///
  /// In en, this message translates to:
  /// **'The word data could not be loaded.'**
  String get wordLoadError;

  /// No description provided for @credits.
  ///
  /// In en, this message translates to:
  /// **'Credits and licences'**
  String get credits;

  /// No description provided for @creditsIntro.
  ///
  /// In en, this message translates to:
  /// **'The Bible texts, Hebrew data and fonts in this app, and what their licences ask of us. Thank you to everyone who made them free to use.'**
  String get creditsIntro;

  /// No description provided for @creditsBibleTexts.
  ///
  /// In en, this message translates to:
  /// **'Bible texts'**
  String get creditsBibleTexts;

  /// No description provided for @creditsHebrew.
  ///
  /// In en, this message translates to:
  /// **'Hebrew'**
  String get creditsHebrew;

  /// No description provided for @creditsFonts.
  ///
  /// In en, this message translates to:
  /// **'Fonts'**
  String get creditsFonts;

  /// No description provided for @creditsPackages.
  ///
  /// In en, this message translates to:
  /// **'Open-source software licences'**
  String get creditsPackages;

  /// No description provided for @aboutSection.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get aboutSection;

  /// No description provided for @wordAllOccurrences.
  ///
  /// In en, this message translates to:
  /// **'Dictionary entry and all verses'**
  String get wordAllOccurrences;

  /// No description provided for @strongsNotFound.
  ///
  /// In en, this message translates to:
  /// **'There is no entry for {number}.'**
  String strongsNotFound(String number);

  /// No description provided for @wordNeverUsed.
  ///
  /// In en, this message translates to:
  /// **'Not used in the Old Testament text'**
  String get wordNeverUsed;

  /// No description provided for @searchHebrewEntries.
  ///
  /// In en, this message translates to:
  /// **'Hebrew dictionary entries'**
  String get searchHebrewEntries;

  /// No description provided for @highlightWords.
  ///
  /// In en, this message translates to:
  /// **'Highlight words'**
  String get highlightWords;

  /// No description provided for @highlightWordsHint.
  ///
  /// In en, this message translates to:
  /// **'Touch and hold a word, drag to choose the words, then tap a color.'**
  String get highlightWordsHint;

  /// No description provided for @removeWordHighlights.
  ///
  /// In en, this message translates to:
  /// **'Remove word highlights'**
  String get removeWordHighlights;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'es', 'fr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'es':
      return AppLocalizationsEs();
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
