## Summary

<!-- What does this change, and why? Link the issue: Closes #123 -->

## Release size

<!-- Add one label: `release:major` (breaking or a big step), `release:minor` (new feature), `release:patch` (fix; the default if there is no label) or `release:skip` (docs, CI, chores: no release). Merging makes a release. See docs/RELEASE.md. -->

## Type of change

- [ ] Bug fix
- [ ] New feature
- [ ] Refactor / cleanup (no behaviour change)
- [ ] Documentation
- [ ] CI / tooling

## How it was tested

<!-- Commands run, devices or emulators used, screenshots for UI changes. -->

- [ ] `flutter analyze` has no warnings or errors
- [ ] `flutter test` passes
- [ ] Tried on an Android emulator/device
- [ ] Tried on an iOS simulator/device (or not affected)

## Checklist

- [ ] New or changed behaviour has tests
- [ ] Docs updated (`README.md`, `docs/`) if behaviour, data or architecture changed
- [ ] If Bible data changed: rebuilt with `tools/build_bible_db.py` and committed every regenerated file in `assets/db/`
- [ ] If the `user.db` schema changed: added a migration and a migration test
- [ ] No secrets, keys, or personal data in the diff
- [ ] Only public-domain or properly licensed text is added

## Screenshots

<!-- Before / after for UI changes. Delete this section if not relevant. -->
