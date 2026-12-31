import 'package:material_ui/material_ui.dart';

import '../../core/theme/app_theme.dart';
import '../../l10n/context_l10n.dart';

/// One source the app uses and what its licence asks of us.
class Credit {
  const Credit(this.name, this.detail, {this.source});

  final String name;
  final String detail;
  final String? source;
}

/// The Bible texts, data and fonts in the app. Keep in step with README.md,
/// docs/HEBREW_SOURCES.md and `assets/fonts`. The wording is English in every
/// app language: it is licence text.
const List<Credit> bibleTextCredits = [
  Credit(
    'Berean Standard Bible (BSB)',
    'CC0, no rights reserved. Bible Hub / Berean.Bible.',
    source: 'github.com/scrollmapper/bible_databases',
  ),
  Credit(
    'Bible in Basic English, King James Version, New Heart English Bible, Open English Bible (BBE, KJV, NHEB, OEB)',
    'Public domain or CC0. OEB has the New Testament only.',
    source: 'github.com/scrollmapper/bible_databases',
  ),
  Credit(
    'Louis Segond (1910)',
    'Public domain. United Bible Societies digital library.',
    source: 'github.com/BibleCorps/FRA-B-LSG1910-PD-UBS',
  ),
  Credit(
    'Perret-Gentil et Rilliet (1866), Reina-Valera (1909)',
    'Public domain.',
    source: 'github.com/scrollmapper/bible_databases',
  ),
];

const List<Credit> hebrewCredits = [
  Credit('Westminster Leningrad Codex', 'The Hebrew text. Public domain.'),
  Credit(
    'Open Scriptures Hebrew Bible',
    'Word-by-word lemmas, grammar codes and the Hebrew-to-English verse map, '
        'licensed CC BY 4.0 (creativecommons.org/licenses/by/4.0). Original '
        'work of the Open Scriptures Hebrew Bible, available at '
        'https://github.com/openscriptures/morphhb. The data was converted '
        'into this app\'s database; the text itself is not changed.',
    source: 'github.com/openscriptures/morphhb',
  ),
  Credit(
    'Strong\'s Hebrew Dictionary (1894)',
    'James Strong, A Concise Dictionary of the Words in the Hebrew Bible. '
        'Public domain. Digitised by Open Scriptures.',
    source: 'github.com/openscriptures/strongs',
  ),
];

const List<Credit> fontCredits = [
  Credit(
    'Noto Serif and Noto Serif Hebrew',
    'Copyright the Noto Project Authors. SIL Open Font License 1.1 '
        '(scripts.sil.org/OFL).',
    source: 'github.com/notofonts',
  ),
];

/// Where the app's Bible texts, Hebrew data and fonts come from.
class CreditsScreen extends StatelessWidget {
  const CreditsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      appBar: AppBar(title: Text(l10n.credits)),
      body: ListView(
        padding: AppSpacing.screen,
        children: [
          Text(l10n.creditsIntro),
          const SizedBox(height: AppSpacing.lg),
          _Group(l10n.creditsBibleTexts, bibleTextCredits),
          _Group(l10n.creditsHebrew, hebrewCredits),
          _Group(l10n.creditsFonts, fontCredits),
          const SizedBox(height: AppSpacing.md),
          OutlinedButton(
            onPressed: () => showLicensePage(context: context),
            child: Text(l10n.creditsPackages),
          ),
        ],
      ),
    );
  }
}

class _Group extends StatelessWidget {
  const _Group(this.title, this.credits);

  final String title;
  final List<Credit> credits;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(title, style: theme.textTheme.titleMedium),
        ),
        const SizedBox(height: AppSpacing.sm),
        for (final c in credits)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.md),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(c.name, style: theme.textTheme.titleSmall),
                Text(c.detail),
                if (c.source != null)
                  Text(
                    c.source!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
              ],
            ),
          ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
