# Contributing to Elohim va'ani

Thank you for helping. This is a small project, so the process is light, but a few rules keep `main` always working.

## Setup

1. Install the [Flutter SDK](https://docs.flutter.dev/get-started/install) (stable, 3.47 or newer).
2. Clone and fetch packages:
   ```bash
   git clone https://github.com/JOELNATHAN544/Elohim-va-ani.git
   cd Elohim-va-ani
   flutter pub get
   ```
3. Run on an emulator, simulator or phone: `flutter run`.

The Android and iOS projects are already in the repository. iOS builds need a Mac with Xcode; everything else works on any OS.

## Before you push

CI runs these three commands and fails the pull request if any of them fails, so run them first:

```bash
dart format --set-exit-if-changed lib test integration_test
flutter analyze
flutter test --coverage
python3 tools/check_coverage.py coverage/lcov.info --core-min 80 --total-min 80
```

Format with `dart format lib test integration_test` (it rewrites the files for you). Do not format files you did not change, so reviews stay small.

The Android emulator integration test (`integration_test/`) runs on `main` and on pull requests labelled `run-integration`. Run it locally with `flutter test integration_test -d <device id>`.

## Finding work

Pick an issue from the [project board](https://github.com/JOELNATHAN544/Elohim-va-ani/issues). Issues are grouped by milestone (MVP 1, MVP 2, Phase 3, Phase 4). Comment on the issue so nobody else starts the same work. For a large or unclear change, open an issue and discuss it before writing code.

## Branches, commits and pull requests

- **Never push to `main`.** It is protected: changes go through a pull request that passes CI and gets a review.
- Branch names: `feat/<topic>`, `fix/<topic>`, `docs/<topic>`, `chore/<topic>`.
- Commit messages: a short summary line in the imperative ("Add daily verse screen"), then a paragraph on *why* if it is not obvious.
- One pull request per topic. Several closely related issues may share one pull request; write `Closes #12` for each in the description.
- Fill in the pull request template: what changed, how you tested it, and which checks you ran. Say so plainly if you could not try it on a device.
- New or changed behaviour needs tests. Fix the cause of a failing test rather than weakening the test.
- Update the docs (`README.md`, `docs/`) when behaviour, data or architecture changes.

## Code style

- Each feature lives in `lib/features/<name>` and owns its screens, state and logic. Shared code goes in `lib/core`.
- Use Riverpod for state and `go_router` for navigation, as the rest of the app does.
- Import `package:material_ui/material_ui.dart`, not `package:flutter/material.dart`.
- Keep screens usable with large text and a screen reader: follow the rules in [docs/ACCESSIBILITY.md](docs/ACCESSIBILITY.md).
- UI text goes in `lib/l10n/app_en.arb` (run `flutter gen-l10n`), never directly in widgets.
- **Privacy:** never log note text, tokens or e-mail addresses. Use `AppLog`, which is silent in release builds. See [docs/SECURITY_AND_PRIVACY.md](docs/SECURITY_AND_PRIVACY.md).

## Bible data

The Bible text is a SQLite file that ships inside the app. Only **public-domain or properly licensed** texts may be added.

To rebuild it or add a translation:

```bash
python3 tools/build_bible_db.py <file.csv> assets/db/bible.db <CODE>
```

Each run bumps the content version, which makes installed apps replace their copy. **Commit every file the script changes in `assets/db/`** (`bible.db` and `content_version.txt`) in the same pull request. See [docs/DATA_MODEL.md](docs/DATA_MODEL.md) for the design.

To propose a new translation or report a wrong verse, open an issue with the *Content* template. Include the source of the text and its licence.

The verse-of-the-day list in `lib/features/daily_verse/verse_list.dart` is append-only: add new verses at the end so existing dates keep their verse. A test checks that every reference exists in the bundled Bible.

## Reporting bugs and security problems

Use the issue templates for bugs and ideas. For a security problem, **do not open a public issue**; follow [SECURITY.md](SECURITY.md).

## Conduct

Everyone taking part must follow the [Code of Conduct](CODE_OF_CONDUCT.md).
