# Roadmap

Last updated: 2026-12-24, `main` at `0f5e628`.

**Status:** `[x]` done in `main` · **In review** an open PR adds it · `[ ]` planned. Numbers like `#66` link to issues and pull requests on GitHub. See [ARCHITECTURE.md](ARCHITECTURE.md) for how each part fits.

## MVP 1: Read and meditate (tracking #30)

### Done

- [x] Bible database build script and bundled public-domain English texts (OEB default, KJV; 31,102 verses each)
- [x] Content version check: `content_version.txt` compared with the installed database; replaced atomically (#63)
- [x] Reader: book and chapter picker (#16)
- [x] Verse deep link: open the chapter and scroll to the verse
- [x] Daily verse screen (#22), with a 10-reference list for now
- [x] Error handling and logging hooks (log only)
- [x] Bottom navigation shell, light and dark theme, unit and widget tests, CI

### In review

- [ ] Reader: previous/next chapter, verse selection (#17), translation switcher for OEB and KJV (#18), remember last position (#19), settings screen with font size and theme mode (#20) — PR #66
- [ ] Daily verse reminder (#23), curated list of 365 references (#21), backup rules that exclude `bible.db` (#25), contributor guide (#57) — PR #67
- [ ] Accessibility pass and localization scaffolding (#26), MVP 1 test suite (#27) — PR #68
- [x] ~~Opt-in crash reporting with Firebase Crashlytics (#24)~~ Dropped for now, see decision 21
- [ ] Riverpod 3 upgrade — PR #64 (Renovate) and PR #58 (Dependabot)

### Planned

- [ ] Release pipeline: signing and beta distribution (#29)
- [ ] Store readiness: privacy policy, listing and screenshots (#28)
- [ ] Close tracking issue #30 when the MVP 1 beta is out

## MVP 2: Personal study (tracking #40)

- [ ] Spike: confirm full-text search on the oldest supported Android (7.0) with `sqflite` (#31). **In review**, search PR: FTS4 chosen (decision 20), device check is in the integration test
- [ ] `user.db`: schema, migrations and `UserDataRepository` (#32). **In review**, user data PR
- [ ] Build the search index in the Bible database (#33). **In review**, search PR
- [ ] Search screen (#34). **In review**, search PR
- [ ] Bookmarks (#35). **In review**, user data PR
- [ ] Highlights (#36). **In review**, user data PR
- [ ] Highlight part of a verse by word range (#72)
- [ ] Notes on verses (#37). **In review**, user data PR
- [ ] Share a verse as text (#38). **In review**, user data PR (reader and daily verse)
- [ ] Share a verse as an image (#39) and a daily picture behind the verse of the day (#78). **In review**, share image PR
- [x] More public-domain English translations: BSB, BBE, NHEB in place of WEB (#70), default is now BSB (decision 22) — PR

## Phase 3: Hebrew study (tracking #47)

- [ ] Choose Hebrew sources and confirm licences (#41)
- [ ] Hebrew data pipeline: `words` and `lexicon` tables (#42)
- [ ] Hebrew reading mode, right to left (#43)
- [ ] Parallel view: Hebrew and English (#44)
- [ ] Word-by-word study sheet (#45)
- [ ] Strong's lexicon and occurrence search (#46)
- [ ] Hebrew New Testament: Delitzsch, public domain (#73)

## Phase 4: Growth (tracking #56)

- [ ] Firebase project setup, dev/prod flavors and App Check (#48)
- [ ] Firestore Security Rules and emulator tests (#49)
- [ ] Sign-in: Apple, Google and email, and the account screen (#50)
- [ ] Sync engine: push and pull between `user.db` and Firestore (#51)
- [ ] Account lifecycle: switch account, delete account, export data (#52)
- [ ] French: Louis Segond 1910 and UI translation (#53)
- [ ] More public-domain French versions: Darby, Martin, Ostervald (#74)
- [ ] Reading plans (#54)
- [ ] Web version (#55)
- [ ] Spike: licensed translations (NLT, Good News Bible, NKJV, NIV, ESV) (#71)
- [ ] Optional: Docker dev toolchain (#59)
