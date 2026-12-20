# Elohim va'ani (אֱלֹהִים וַאֲנִי)

*God and I.* A mobile app to read the Bible and receive a daily verse for meditation.

- **Platforms:** Android and iOS (Flutter). Web later.
- **Default language:** English. Hebrew and French planned.
- **Offline first:** the Bible text ships inside the app, no account or internet needed to read.

## Status

Early scaffolding. See [docs/ROADMAP.md](docs/ROADMAP.md) for phases and [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md) for design decisions.

## Getting started

Requires the [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable).

```bash
flutter create . --org com.elohimvaani --project-name elohim_vaani   # once: generates android/ and ios/
flutter pub get                                                       # assets/db/bible.db is already included
flutter run
```

## Project layout

```
lib/
  main.dart               app entry and navigation shell
  core/
    data/                 books list, SQLite repository
    models/               Verse and related models
  features/
    reader/               read book / chapter / verses
    daily_verse/          verse of the day
tools/                    scripts to build the Bible database
docs/                     architecture and roadmap
```

## Bible texts and licensing

Only public-domain texts are bundled: **Open English Bible (OEB, default, modern English)** and **King James Version (KJV)**. Source: [scrollmapper/bible_databases](https://github.com/scrollmapper/bible_databases) (MIT-licensed collection of public-domain texts). Hebrew (Open Scriptures / Sefaria) and Louis Segond 1910 (French) are planned.

To rebuild or add a translation: `python3 tools/build_bible_db.py <file.csv> assets/db/bible.db <CODE>` (see the script header for the CSV format). Modern copyrighted translations (NIV, ESV, ...) require a licence and are out of scope.

## License

See [LICENSE](LICENSE).
