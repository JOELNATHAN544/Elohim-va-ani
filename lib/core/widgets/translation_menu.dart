import 'package:material_ui/material_ui.dart';

import '../data/languages.dart';
import '../providers.dart';

/// Menu entries for choosing a translation: a heading for each language
/// (English, Français, Español), then its translations. Languages with one
/// translation still get a heading, so the language is always visible.
List<PopupMenuEntry<String>> translationMenuItems(
  BuildContext context,
  Iterable<String> codes,
) {
  final headingStyle = Theme.of(context).textTheme.labelLarge
      ?.copyWith(color: Theme.of(context).colorScheme.primary);
  return [
    for (final (language, group) in groupByLanguage(codes)) ...[
      PopupMenuItem<String>(
        enabled: false,
        height: 32,
        child: Text(language.nativeName, style: headingStyle),
      ),
      for (final code in group)
        PopupMenuItem<String>(
          value: code,
          child: Text('$code · ${translationName(code)}'),
        ),
    ],
  ];
}
