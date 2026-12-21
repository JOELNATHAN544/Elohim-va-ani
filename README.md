# Elohim va'ani (אֱלֹהִים וַאֲנִי)

[![CI](https://github.com/JOELNATHAN544/Elohim-va-ani/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/JOELNATHAN544/Elohim-va-ani/actions/workflows/ci.yml)

*God and I.* A mobile app to read the Bible and receive a daily verse for meditation.

- **Platforms:** Android and iOS (Flutter). Web later.
- **Default language:** English. Hebrew (with study tools) and French planned.
- **Offline first:** the Bible text ships inside the app, no account or internet needed to read.

## Status

Early scaffolding (pre-MVP). The Dart source, docs, Bible database and the Android and iOS platform projects are in place. The reader and daily verse screens exist as a first skeleton; the rest of MVP 1 is in progress (see the [roadmap](docs/ROADMAP.md)).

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

Details in [docs/ROADMAP.md](docs/ROADMAP.md). Design: [architecture](docs/ARCHITECTURE.md), [data model](docs/DATA_MODEL.md), [security and privacy](docs/SECURITY_AND_PRIVACY.md), [sync](docs/SYNC.md), [decisions](docs/DECISIONS.md).

## Tech stack

- **Flutter / Dart** (Flutter 3.47 or newer): one codebase for Android and iOS
- **go_router**: navigation and deep links
- **Riverpod**: state management
- **SQLite (`sqflite`)**: bundled Bible database, fully offline
- No backend yet. Firebase (Auth + Firestore) is planned for accounts and sync in Phase 4
- Firebase Crashlytics for crash reports, opt-in only

## Getting started

Requires the [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable).

```bash
git clone https://github.com/JOELNATHAN544/Elohim-va-ani.git
cd Elohim-va-ani
flutter pub get      # assets/db/bible.db is already included
flutter run          # pick an Android emulator/device or an iOS simulator
```

The `android/` and `ios/` projects are already committed (Android id `com.elohimvaani.elohim_vaani`, iOS bundle id `com.elohimvaani.elohimVaani`), so no `flutter create` step is needed. Checks:

```bash
dart format --set-exit-if-changed lib test
flutter analyze
flutter test
```

## Project layout

```
lib/
  main.dart               app entry
  app/                    app widget, router, bottom navigation shell
  core/
    data/                 books list, SQLite repository
    theme/                colors, typography, spacing
    errors/ logging/      error reporting hook, logger
    widgets/              shared widgets (loading/error/retry)
    models/               Verse and related models
    providers.dart        shared Riverpod providers, default translation
  features/
    reader/               read book / chapter / verses
    daily_verse/          verse of the day
assets/db/bible.db        bundled Bible texts (OEB, KJV)
android/  ios/            Flutter platform projects
test/                     unit and widget tests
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
