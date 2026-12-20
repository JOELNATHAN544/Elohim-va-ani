# Elohim va'ani (אֱלֹהִים וַאֲנִי)

*God and I.* A mobile app to read the Bible and receive a daily verse for meditation.

- **Platforms:** Android and iOS (Flutter). Web later.
- **Default language:** English. Hebrew (with study tools) and French planned.
- **Offline first:** the Bible text ships inside the app, no account or internet needed to read.

## Status

Early scaffolding (pre-MVP). The Dart source, docs and the Bible database are in place. The Android/iOS platform folders have **not** been generated yet, see [Getting started](#getting-started).

## Features

| | MVP 1 | Later |
|---|---|---|
| Read any book and chapter (OEB, KJV) | planned | |
| Verse of the day | planned | |
| Daily verse notification | planned | |
| Font size, dark mode | planned | |
| Search, bookmarks, highlights, notes | | MVP 2 |
| Hebrew text, word-by-word study | | Phase 3 |
| French, accounts and sync, web | | Phase 4 |

Details in [docs/ROADMAP.md](docs/ROADMAP.md). Design decisions in [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md).

## Tech stack

- **Flutter / Dart**: one codebase for Android and iOS
- **Riverpod**: state management
- **SQLite (`sqflite`)**: bundled Bible database, fully offline
- No backend yet; one is added only when accounts or sync are needed

## Getting started

Requires the [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable).

```bash
git clone https://github.com/JOELNATHAN544/Elohim-va-ani.git
cd Elohim-va-ani
flutter create . --org com.elohimvaani --project-name elohim_vaani   # once: generates android/ and ios/
flutter pub get                                                       # assets/db/bible.db is already included
flutter run
```

`flutter create .` keeps the existing `lib/` and `pubspec.yaml` and only adds the missing platform files. If it overwrites `lib/main.dart` with the default counter app, restore it with `git checkout lib/main.dart`.

## Project layout

```
lib/
  main.dart               app entry and navigation shell
  core/
    data/                 books list, SQLite repository
    models/               Verse and related models
    providers.dart        shared Riverpod providers, default translation
  features/
    reader/               read book / chapter / verses
    daily_verse/          verse of the day
assets/db/bible.db        bundled Bible texts (OEB, KJV)
tools/build_bible_db.py   builds or extends the Bible database from CSV
docs/                     architecture and roadmap
```

## Bible texts and licensing

Only public-domain texts are bundled: **Open English Bible (OEB, default, modern English)** and **King James Version (KJV)**. Source: [scrollmapper/bible_databases](https://github.com/scrollmapper/bible_databases) (MIT-licensed collection of public-domain texts). Hebrew (Open Scriptures / Sefaria) and Louis Segond 1910 (French) are planned. Modern copyrighted translations (NIV, ESV, ...) need a licence and are out of scope.

To rebuild or add a translation:

```bash
python3 tools/build_bible_db.py <file.csv> assets/db/bible.db <CODE>
```

See the script header for the CSV format.

## Contributing

The project is solo for now and will grow to a small team. Work is organised by feature folder (`lib/features/<name>`) so people can work in parallel. Open an issue before starting a large change.

## License

See [LICENSE](LICENSE).
