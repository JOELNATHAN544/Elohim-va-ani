// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Spanish Castilian (`es`).
class AppLocalizationsEs extends AppLocalizations {
  AppLocalizationsEs([String locale = 'es']) : super(locale);

  @override
  String get appName => 'Elohim va\'ani';

  @override
  String get navRead => 'Leer';

  @override
  String get navDaily => 'Del día';

  @override
  String get navSettings => 'Ajustes';

  @override
  String get notFoundTitle => 'No encontrado';

  @override
  String get notFoundBody => 'Esta página no existe.';

  @override
  String get backToReading => 'Volver a la lectura';

  @override
  String get tryAgain => 'Reintentar';

  @override
  String get errorGeneric => 'Algo salió mal.';

  @override
  String get copy => 'Copiar';

  @override
  String get share => 'Compartir';

  @override
  String get copied => 'Copiado';

  @override
  String get verseOfTheDay => 'Versículo del día';

  @override
  String get errorVerse => 'No se pudo cargar el versículo.';

  @override
  String get verseUnavailable =>
      'El versículo de hoy no está disponible en esta traducción.';

  @override
  String get shareFailed => 'No se pudo abrir el menú de compartir.';

  @override
  String get readInContext => 'Leer en contexto';

  @override
  String continueReading(String book, int chapter) {
    return 'Seguir leyendo $book $chapter';
  }

  @override
  String get errorChapter => 'No se pudo cargar este capítulo.';

  @override
  String get noChapterText =>
      'No se encontró texto de este capítulo en la traducción elegida.';

  @override
  String verseMissing(int verse) {
    return '$verse  (no está en esta traducción)';
  }

  @override
  String verseSemantics(int verse, String text) {
    return 'Versículo $verse: $text';
  }

  @override
  String get translationTooltip => 'Traducción';

  @override
  String get previousChapter => 'Capítulo anterior';

  @override
  String get nextChapter => 'Capítulo siguiente';

  @override
  String get clearSelection => 'Quitar la selección';

  @override
  String get oldTestament => 'Antiguo Testamento';

  @override
  String get newTestament => 'Nuevo Testamento';

  @override
  String get allBooks => 'Todos los libros';

  @override
  String chaptersCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count capítulos',
      one: '$count capítulo',
    );
    return '$_temp0';
  }

  @override
  String chapterNumber(int chapter) {
    return 'Capítulo $chapter';
  }

  @override
  String get settings => 'Ajustes';

  @override
  String get appearance => 'Apariencia';

  @override
  String get themeSystem => 'Sistema';

  @override
  String get themeLight => 'Claro';

  @override
  String get themeDark => 'Oscuro';

  @override
  String get textSize => 'Tamaño del texto';

  @override
  String textSizePercent(int percent) {
    return '$percent por ciento';
  }

  @override
  String get fontPreview => 'En el principio creó Dios los cielos y la tierra.';

  @override
  String get translationSection => 'Traducción';

  @override
  String get dailyVerseSection => 'Versículo del día';

  @override
  String get reminderTitle => 'Recordatorio del versículo del día';

  @override
  String get reminderSubtitle => 'Una notificación con el versículo del día.';

  @override
  String get reminderTime => 'Hora del recordatorio';

  @override
  String get reminderDenied =>
      'Las notificaciones están desactivadas para esta aplicación. Permítalas en los ajustes del teléfono para recibir el recordatorio.';

  @override
  String get navSaved => 'Guardados';

  @override
  String get bookmark => 'Marcador';

  @override
  String get removeBookmark => 'Quitar marcador';

  @override
  String get highlight => 'Resaltar';

  @override
  String get removeHighlight => 'Quitar resaltado';

  @override
  String get highlightYellow => 'Amarillo';

  @override
  String get highlightGreen => 'Verde';

  @override
  String get highlightBlue => 'Azul';

  @override
  String get highlightPink => 'Rosa';

  @override
  String get note => 'Nota';

  @override
  String get noteHint => 'Escribir una nota';

  @override
  String get noteSaved => 'Guardado';

  @override
  String get deleteNote => 'Borrar nota';

  @override
  String get done => 'Listo';

  @override
  String get saveFailed => 'No se pudo guardar. Inténtelo de nuevo.';

  @override
  String get savedBookmarks => 'Marcadores';

  @override
  String get savedHighlights => 'Resaltados';

  @override
  String get savedNotes => 'Notas';

  @override
  String get emptyBookmarks =>
      'Aún no hay marcadores. Seleccione un versículo y toque Marcador.';

  @override
  String get emptyHighlights =>
      'Aún no hay resaltados. Seleccione un versículo y toque Resaltar.';

  @override
  String get emptyNotes =>
      'Aún no hay notas. Seleccione un versículo y toque Nota.';

  @override
  String get sortBibleOrder => 'Orden de la Biblia';

  @override
  String get sortDateAdded => 'Fecha de creación';

  @override
  String get searchNotes => 'Buscar en las notas';

  @override
  String get noNotesMatch => 'Ninguna nota coincide con su búsqueda.';

  @override
  String get itemDeleted => 'Borrado';

  @override
  String get undo => 'Deshacer';

  @override
  String deleteItem(String reference) {
    return 'Borrar $reference';
  }

  @override
  String get hasBookmark => 'con marcador';

  @override
  String get hasNote => 'con una nota';

  @override
  String get verseBackground => 'Imagen del versículo del día';

  @override
  String get verseBackgroundSubtitle =>
      'Una imagen nueva cada día. La misma imagen se usa al compartir el versículo como imagen.';

  @override
  String get shareAsText => 'Compartir como texto';

  @override
  String get shareAsTextHint => 'Abre el menú de compartir del teléfono';

  @override
  String get shareAsImage => 'Compartir como imagen';

  @override
  String get shareAsImageHint =>
      'Una tarjeta del versículo para publicar o enviar';

  @override
  String get cardStylePicture => 'Imagen del día';

  @override
  String get cardStyleNavy => 'Azul marino';

  @override
  String get cardStylePaper => 'Papel';

  @override
  String get cardStyleTeal => 'Verde azulado';

  @override
  String get cardSizeSquare => 'Cuadrado';

  @override
  String get cardSizeStory => 'Historia';

  @override
  String get cardStyleLabel => 'Estilo';

  @override
  String get cardSizeLabel => 'Tamaño';

  @override
  String get shareImageButton => 'Compartir imagen';

  @override
  String get search => 'Buscar';

  @override
  String get searchHint => 'Buscar en la Biblia';

  @override
  String get searchStart => 'Busque una palabra o una frase';

  @override
  String get searchStartHint =>
      'Use comillas para una frase exacta, o escriba una referencia como Juan 3:16.';

  @override
  String searchNoResults(String query) {
    return 'No se encontraron versículos para «$query»';
  }

  @override
  String get searchError => 'No se pudo buscar.';

  @override
  String searchResultCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count versículos',
      one: '$count versículo',
    );
    return '$_temp0';
  }

  @override
  String searchLimitReached(int count) {
    return 'Se muestran los primeros $count versículos. Añada una palabra para acotar.';
  }

  @override
  String searchGoTo(String reference) {
    return 'Ir a $reference';
  }

  @override
  String get searchClear => 'Borrar';

  @override
  String get scopeAll => 'Toda la Biblia';

  @override
  String get scopeOld => 'Antiguo Testamento';

  @override
  String get scopeNew => 'Nuevo Testamento';

  @override
  String get scopeBook => 'Elegir un libro';

  @override
  String get searchTranslation => 'Traducción';

  @override
  String get language => 'Idioma';

  @override
  String get languageSystem => 'Idioma del teléfono';

  @override
  String get languageHint =>
      'El idioma de los menús y botones de la aplicación. Los textos bíblicos se eligen en Traducción.';

  @override
  String get pairedTranslation => 'Leer con el hebreo';

  @override
  String get pairedNone => 'Solo hebreo';

  @override
  String get wordStudy => 'Palabras';

  @override
  String get wordSheetTitle => 'Palabras hebreas';

  @override
  String get wordTapHint => 'Toque una palabra para ver su significado.';

  @override
  String strongsNumber(String number) {
    return 'Strong $number';
  }

  @override
  String get wordGrammar => 'Gramática';

  @override
  String get wordMeaning => 'Significado';

  @override
  String get wordOrigin => 'Origen';

  @override
  String get wordKjv => 'En la Biblia King James';

  @override
  String wordOccurrences(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Aparece $count veces',
      one: 'Aparece una vez',
    );
    return '$_temp0';
  }

  @override
  String wordOccurrencesShown(int shown) {
    return 'Primeros $shown versículos';
  }

  @override
  String get wordNoData => 'No hay datos de palabras para este versículo.';

  @override
  String get wordLoadError =>
      'No se pudieron cargar los datos de las palabras.';

  @override
  String get credits => 'Créditos y licencias';

  @override
  String get creditsIntro =>
      'Los textos bíblicos, los datos hebreos y las fuentes de esta aplicación, y lo que piden sus licencias. Gracias a todos los que los hicieron de uso libre.';

  @override
  String get creditsBibleTexts => 'Textos bíblicos';

  @override
  String get creditsHebrew => 'Hebreo';

  @override
  String get creditsFonts => 'Fuentes';

  @override
  String get creditsPackages => 'Licencias de software libre';

  @override
  String get aboutSection => 'Acerca de';

  @override
  String get wordAllOccurrences =>
      'Entrada del diccionario y todos los versículos';

  @override
  String strongsNotFound(String number) {
    return 'No hay entrada para $number.';
  }

  @override
  String get wordNeverUsed => 'No se usa en el texto del Antiguo Testamento';

  @override
  String get searchHebrewEntries => 'Entradas del diccionario hebreo';

  @override
  String get highlightWords => 'Resaltar palabras';

  @override
  String get highlightWordsHint =>
      'Mantenga pulsada una palabra, arrastre para elegir las palabras y toque un color.';

  @override
  String get removeWordHighlights => 'Quitar resaltado de palabras';
}
