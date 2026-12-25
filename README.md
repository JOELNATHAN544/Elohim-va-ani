# Elohim va'ani (אֱלֹהִים וַאֲנִי)

[![CI](https://github.com/JOELNATHAN544/Elohim-va-ani/actions/workflows/ci.yml/badge.svg?branch=main)](https://github.com/JOELNATHAN544/Elohim-va-ani/actions/workflows/ci.yml)

*God and I.* A mobile app to read the Bible and receive a daily verse for meditation.

- **Platforms:** Android and iOS (Flutter). Web later.
- **Default language:** English. Hebrew (with study tools) and French planned.
- **Offline first:** the Bible text ships inside the app, no account or internet needed to read.

## Status

MVP 1 in progress. The app has an offline Bible database (BSB, BBE, KJV, NHEB and part of OEB), a reader that opens any book and chapter, a verse of the day screen, and the error and logging hooks. Reader extras, daily reminder, accessibility and settings are in review. See the [roadmap](docs/ROADMAP.md) and the [docs index](docs/README.md).

## Features

| Feature | Phase | Status |
|---|---|---|
| Read any book and chapter | MVP 1 | Implemented |
| Verse deep link: open the chapter and scroll to the verse | MVP 1 | Implemented |
| Daily verse screen | MVP 1 | Implemented (10 references; 365-reference list is #21) |
| Translation switch (BSB, BBE, KJV, NHEB, OEB) | MVP 1 | Implemented |
| Previous/next chapter, verse selection, saved position | MVP 1 | In review (#66) |
| Settings: font size and dark mode | MVP 1 | In review (#66) |
| Daily verse reminder | MVP 1 | In review (#67) |
| Accessibility, localization, test suite | MVP 1 | In review (#68) |
| Bookmarks, highlights, notes, Saved tab, share a verse as text | MVP 2 | In review (user data PR) |
| Share a verse as an image, daily verse picture | MVP 2 | In review (share image PR) |
| Search (words, phrases, references, by testament or book) | MVP 2 | In review (search PR) |
| Hebrew text, word-by-word study | Phase 3 | Planned |
| French, accounts and sync, web | Phase 4 | Planned |

Details in [docs/ROADMAP.md](docs/ROADMAP.md). Design: [screens](docs/SCREENS.md), [architecture](docs/ARCHITECTURE.md), [data model](docs/DATA_MODEL.md), [security and privacy](docs/SECURITY_AND_PRIVACY.md), [sync](docs/SYNC.md), [decisions](docs/DECISIONS.md).

## Tech stack

- **Flutter / Dart** (Flutter 3.47 or newer): one codebase for Android and iOS
- **go_router**: navigation and deep links
- **Riverpod**: state management (target 3.x; `main` has 2.x until PR #64 or #58 merges)
- **SQLite (`sqflite`)**: bundled Bible database, fully offline (search index: FTS4, device check is issue #31)
- No backend yet. Firebase (Auth + Firestore) is planned for accounts and sync in Phase 4
- No crash reporting or analytics: the app sends nothing anywhere (decision 21)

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
dart format --set-exit-if-changed lib test integration_test
flutter analyze
flutter test --coverage
```

See [CONTRIBUTING.md](CONTRIBUTING.md) for the coverage check and the emulator integration test.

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
assets/db/bible.db        bundled Bible texts (BSB, BBE, KJV, NHEB, OEB)
android/  ios/            Flutter platform projects
test/                     unit and widget tests
integration_test/         end-to-end test for a device or emulator
lib/l10n/                 UI strings (ARB) and generated localizations
tools/build_bible_db.py   builds or extends the Bible database from CSV
docs/                     architecture and roadmap
```

## Daily verse pictures

The verse of the day and the shared image card use a picture chosen by the date. Until photographs are added they are drawn in code. To use real photos, run `python3 tools/add_background.py photo1.jpg photo2.jpg --credit "Photographer, source URL, licence"` (needs Pillow). It crops and compresses each photo to about 200 KB, adds it to `assets/backgrounds/`, and records the credit in `assets/backgrounds/CREDITS.md`. Only add photos you may bundle in an app (CC0, public domain, or a licence such as Unsplash or Pexels that allows it). About 30 photos give a month without a repeat.

## Bible texts and licensing

Only public-domain (or CC0) texts are bundled. Source: [scrollmapper/bible_databases](https://github.com/scrollmapper/bible_databases), checked 2026-12-25 against each text's own licence note there.

| Code | Name | Licence | Notes |
|---|---|---|---|
| BSB | Berean Standard Bible (default) | CC0 | Modern English, complete |
| BBE | Bible in Basic English (1949/1964) | Public domain | Simple vocabulary, complete |
| KJV | King James Version | Public domain | Complete |
| NHEB | New Heart English Bible | Public domain | Based on the World English Bible, complete |
| OEB | Open English Bible | CC0 | **New Testament only** in this source, so it is no longer the default (decision 22) |

The World English Bible itself is not in this source; NHEB is its maintained derivative. Hebrew (Open Scriptures / Sefaria) and Louis Segond 1910 (French) are planned. Modern copyrighted translations (NIV, ESV, ...) need a licence and are out of scope.

To rebuild or add a translation:

```bash
python3 tools/build_bible_db.py <file.csv> assets/db/bible.db <CODE>
```

See the script header for the CSV format.

## Contributing

The project is solo for now and will grow to a small team. Work is organised by feature folder (`lib/features/<name>`) so people can work in parallel. Open an issue before starting a large change.

## License

See [LICENSE](LICENSE).
