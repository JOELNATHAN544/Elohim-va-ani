import 'package:material_ui/material_ui.dart';

import 'app_localizations.dart';

export 'app_localizations.dart';

extension L10nContext on BuildContext {
  /// The app's translated strings for the current locale.
  AppLocalizations get l10n => AppLocalizations.of(this);
}
