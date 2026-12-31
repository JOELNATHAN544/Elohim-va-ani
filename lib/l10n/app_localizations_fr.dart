// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for French (`fr`).
class AppLocalizationsFr extends AppLocalizations {
  AppLocalizationsFr([String locale = 'fr']) : super(locale);

  @override
  String get appName => 'Elohim va\'ani';

  @override
  String get navRead => 'Lire';

  @override
  String get navDaily => 'Du jour';

  @override
  String get navSettings => 'Réglages';

  @override
  String get notFoundTitle => 'Introuvable';

  @override
  String get notFoundBody => 'Cette page n\'existe pas.';

  @override
  String get backToReading => 'Retour à la lecture';

  @override
  String get tryAgain => 'Réessayer';

  @override
  String get errorGeneric => 'Une erreur s\'est produite.';

  @override
  String get copy => 'Copier';

  @override
  String get share => 'Partager';

  @override
  String get copied => 'Copié';

  @override
  String get verseOfTheDay => 'Verset du jour';

  @override
  String get errorVerse => 'Impossible de charger le verset.';

  @override
  String get verseUnavailable =>
      'Le verset du jour n\'est pas disponible dans cette traduction.';

  @override
  String get shareFailed => 'Impossible d\'ouvrir le menu de partage.';

  @override
  String get readInContext => 'Lire dans le contexte';

  @override
  String continueReading(String book, int chapter) {
    return 'Continuer la lecture : $book $chapter';
  }

  @override
  String get errorChapter => 'Impossible de charger ce chapitre.';

  @override
  String get noChapterText =>
      'Aucun texte trouvé pour ce chapitre dans la traduction choisie.';

  @override
  String verseMissing(int verse) {
    return '$verse  (absent de cette traduction)';
  }

  @override
  String verseSemantics(int verse, String text) {
    return 'Verset $verse : $text';
  }

  @override
  String get translationTooltip => 'Traduction';

  @override
  String get previousChapter => 'Chapitre précédent';

  @override
  String get nextChapter => 'Chapitre suivant';

  @override
  String get clearSelection => 'Annuler la sélection';

  @override
  String get oldTestament => 'Ancien Testament';

  @override
  String get newTestament => 'Nouveau Testament';

  @override
  String get allBooks => 'Tous les livres';

  @override
  String chaptersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count chapitres',
      one: '$count chapitre',
    );
    return '$_temp0';
  }

  @override
  String chapterNumber(int chapter) {
    return 'Chapitre $chapter';
  }

  @override
  String get settings => 'Réglages';

  @override
  String get appearance => 'Apparence';

  @override
  String get themeSystem => 'Système';

  @override
  String get themeLight => 'Clair';

  @override
  String get themeDark => 'Sombre';

  @override
  String get textSize => 'Taille du texte';

  @override
  String textSizePercent(int percent) {
    return '$percent pour cent';
  }

  @override
  String get fontPreview => 'Au commencement, Dieu créa les cieux et la terre.';

  @override
  String get translationSection => 'Traduction';

  @override
  String get dailyVerseSection => 'Verset du jour';

  @override
  String get reminderTitle => 'Rappel du verset du jour';

  @override
  String get reminderSubtitle => 'Une notification avec le verset du jour.';

  @override
  String get reminderTime => 'Heure du rappel';

  @override
  String get reminderDenied =>
      'Les notifications sont désactivées pour cette application. Autorisez-les dans les réglages du téléphone pour recevoir le rappel.';

  @override
  String get navSaved => 'Enregistrés';

  @override
  String get bookmark => 'Marque-page';

  @override
  String get removeBookmark => 'Retirer le marque-page';

  @override
  String get highlight => 'Surligner';

  @override
  String get removeHighlight => 'Retirer le surlignage';

  @override
  String get highlightYellow => 'Jaune';

  @override
  String get highlightGreen => 'Vert';

  @override
  String get highlightBlue => 'Bleu';

  @override
  String get highlightPink => 'Rose';

  @override
  String get note => 'Note';

  @override
  String get noteHint => 'Écrire une note';

  @override
  String get noteSaved => 'Enregistré';

  @override
  String get deleteNote => 'Supprimer la note';

  @override
  String get done => 'Terminé';

  @override
  String get saveFailed => 'Enregistrement impossible. Réessayez.';

  @override
  String get savedBookmarks => 'Marque-pages';

  @override
  String get savedHighlights => 'Surlignages';

  @override
  String get savedNotes => 'Notes';

  @override
  String get emptyBookmarks =>
      'Aucun marque-page. Sélectionnez un verset et touchez Marque-page.';

  @override
  String get emptyHighlights =>
      'Aucun surlignage. Sélectionnez un verset et touchez Surligner.';

  @override
  String get emptyNotes =>
      'Aucune note. Sélectionnez un verset et touchez Note.';

  @override
  String get sortBibleOrder => 'Ordre de la Bible';

  @override
  String get sortDateAdded => 'Date d\'ajout';

  @override
  String get searchNotes => 'Rechercher dans les notes';

  @override
  String get noNotesMatch => 'Aucune note ne correspond à votre recherche.';

  @override
  String get itemDeleted => 'Supprimé';

  @override
  String get undo => 'Annuler';

  @override
  String deleteItem(String reference) {
    return 'Supprimer $reference';
  }

  @override
  String get hasBookmark => 'avec marque-page';

  @override
  String get hasNote => 'avec une note';

  @override
  String get verseBackground => 'Image du verset du jour';

  @override
  String get verseBackgroundSubtitle =>
      'Une nouvelle image chaque jour. La même image est utilisée quand vous partagez le verset en image.';

  @override
  String get shareAsText => 'Partager en texte';

  @override
  String get shareAsTextHint => 'Ouvre le menu de partage du téléphone';

  @override
  String get shareAsImage => 'Partager en image';

  @override
  String get shareAsImageHint => 'Une carte de verset à publier ou envoyer';

  @override
  String get cardStylePicture => 'Image du jour';

  @override
  String get cardStyleNavy => 'Bleu nuit';

  @override
  String get cardStylePaper => 'Papier';

  @override
  String get cardStyleTeal => 'Sarcelle';

  @override
  String get cardSizeSquare => 'Carré';

  @override
  String get cardSizeStory => 'Story';

  @override
  String get cardStyleLabel => 'Style';

  @override
  String get cardSizeLabel => 'Taille';

  @override
  String get shareImageButton => 'Partager l\'image';

  @override
  String get search => 'Rechercher';

  @override
  String get searchHint => 'Rechercher dans la Bible';

  @override
  String get searchStart => 'Cherchez un mot ou une expression';

  @override
  String get searchStartHint =>
      'Utilisez des guillemets pour une expression exacte, ou tapez une référence comme Jean 3:16.';

  @override
  String searchNoResults(String query) {
    return 'Aucun verset trouvé pour « $query »';
  }

  @override
  String get searchError => 'Recherche impossible.';

  @override
  String searchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count versets',
      one: '$count verset',
    );
    return '$_temp0';
  }

  @override
  String searchLimitReached(int count) {
    return 'Affichage des $count premiers versets. Ajoutez un mot pour affiner.';
  }

  @override
  String searchGoTo(String reference) {
    return 'Aller à $reference';
  }

  @override
  String get searchClear => 'Effacer';

  @override
  String get scopeAll => 'Toute la Bible';

  @override
  String get scopeOld => 'Ancien Testament';

  @override
  String get scopeNew => 'Nouveau Testament';

  @override
  String get scopeBook => 'Choisir un livre';

  @override
  String get searchTranslation => 'Traduction';

  @override
  String get language => 'Langue';

  @override
  String get languageSystem => 'Langue du téléphone';

  @override
  String get languageHint =>
      'La langue des menus et des boutons de l\'application. Les textes bibliques se choisissent sous Traduction.';

  @override
  String get pairedTranslation => 'Lire avec l\'hébreu';

  @override
  String get pairedNone => 'Hébreu seul';

  @override
  String get wordStudy => 'Mots';

  @override
  String get wordSheetTitle => 'Mots hébreux';

  @override
  String get wordTapHint => 'Touchez un mot pour voir son sens.';

  @override
  String strongsNumber(String number) {
    return 'Strong $number';
  }

  @override
  String get wordGrammar => 'Grammaire';

  @override
  String get wordMeaning => 'Sens';

  @override
  String get wordOrigin => 'Origine';

  @override
  String get wordKjv => 'Dans la Bible King James';

  @override
  String wordOccurrences(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Apparaît $count fois',
      one: 'Apparaît une fois',
    );
    return '$_temp0';
  }

  @override
  String wordOccurrencesShown(int shown) {
    return '$shown premiers versets';
  }

  @override
  String get wordNoData => 'Il n\'y a pas de données de mots pour ce verset.';

  @override
  String get wordLoadError =>
      'Les données des mots n\'ont pas pu être chargées.';

  @override
  String get credits => 'Crédits et licences';

  @override
  String get creditsIntro =>
      'Les textes bibliques, les données hébraïques et les polices de cette application, et ce que demandent leurs licences. Merci à tous ceux qui les ont rendus libres d\'utilisation.';

  @override
  String get creditsBibleTexts => 'Textes bibliques';

  @override
  String get creditsHebrew => 'Hébreu';

  @override
  String get creditsFonts => 'Polices';

  @override
  String get creditsPackages => 'Licences des logiciels libres';

  @override
  String get aboutSection => 'À propos';

  @override
  String get wordAllOccurrences => 'Entrée du dictionnaire et tous les versets';

  @override
  String strongsNotFound(String number) {
    return 'Il n\'y a pas d\'entrée pour $number.';
  }

  @override
  String get wordNeverUsed => 'Absent du texte de l\'Ancien Testament';

  @override
  String get searchHebrewEntries => 'Entrées du dictionnaire hébreu';

  @override
  String get highlightWords => 'Surligner des mots';

  @override
  String get highlightWordsHint =>
      'Touchez et maintenez un mot, faites glisser pour choisir les mots, puis touchez une couleur.';

  @override
  String get removeWordHighlights => 'Retirer les surlignages de mots';
}
