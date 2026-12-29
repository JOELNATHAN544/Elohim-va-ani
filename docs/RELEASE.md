# Release checklist

This is the working checklist for getting the app to testers and the stores (issues #28 and #29). Items marked **maintainer** need an account, a key or a decision that only the project owner can provide. Nothing here contains a secret: keys live in GitHub Actions secrets and never in the repository.

## Versioning

- A release is a Git tag `vMAJOR.MINOR.PATCH` on `main`. **The tag is the version.** `version:` in `pubspec.yaml` is only where the first release starts (`0.1.0`); the release workflow gives each build its own name and number, so `pubspec.yaml` is not edited for releases.
- The name (`0.2.0`) is what users see. The build number is the workflow run number, which goes up with every build, as Google Play and TestFlight require.
- Changelog: GitHub's generated release notes list the pull requests merged since the last tag.

### Release size comes from the pull request label

Every pull request gets one label before it is merged:

| Label | Use for | Example |
|---|---|---|
| `release:major` | a breaking change or a big step | 1.4.2 -> 2.0.0 |
| `release:minor` | a new feature | 1.4.2 -> 1.5.0 |
| `release:patch` | a fix or small change. **The default** when there is no label | 1.4.2 -> 1.4.3 |
| `release:skip` | docs, CI and chores that need no release | no release |

The first release is the version in `pubspec.yaml`, `v0.1.0`, whatever the label. If two pull requests are merged before a release is built, the biggest label wins, and if all of them say skip nothing is released. Dependency update bots do not label their pull requests, so each of those is a patch release unless you add `release:skip`.

## Before tagging

- [ ] Every MVP 1 issue is closed or consciously deferred (tracker #30)
- [ ] CI is green on `main`, including the iOS build and the integration test
- [ ] Manual test plan run on two Android and two iOS devices, including the oldest supported OS (Android 7.0, iOS 15)
- [ ] [Accessibility checklist](ACCESSIBILITY.md) done
- [ ] A reminder was received, tapped and opened the right verse on a real device
- [ ] `version:` bumped, README and [ROADMAP.md](ROADMAP.md) match reality

## Accounts and keys (maintainer)

- [ ] Google Play Console developer account
- [ ] Apple Developer Program membership, App Store Connect app record (bundle id `com.elohimvaani.elohimVaani`)
- [ ] Android upload keystore, created once and backed up offline; enroll in Play App Signing
- [ ] iOS distribution certificate and provisioning profile (or fastlane match)
- [ ] Store the keystore (base64), its passwords and the App Store Connect API key as **GitHub Actions secrets**
- [ ] A support contact for the store listings that is not a personal address

## Release workflow

`.github/workflows/release.yml` runs after every merge to `main`:

1. **Choose the version** (`tools/release_version.py`): reads the labels of the pull requests merged since the last `v*` tag and works out the next version.
2. **Check**: format, analyze, tests and the Bible database check. Nothing is released if they fail.
3. **Publish**: builds `flutter build apk --release` with that name and number, creates the tag `vX.Y.Z` on the merged commit, and a GitHub release with generated notes, the APK and its SHA-256.

To release by hand (for example after a skipped change), run the **Release** workflow from the Actions tab and choose the size. Releases run one at a time, in merge order.

The APK is **signed with the debug key**, so it is for testers, not the stores: there is no release keystore yet. The signed Android App Bundle for Google Play, and the iOS build for TestFlight, still need the accounts and secrets above, so #29 stays open. When they are added, the new steps must not print secrets and must run only for `main`.

The separate **Test build (latest main)** pre-release in `ci.yml` keeps being replaced on every merge; the releases are the numbered ones.

## Store submission

- [ ] Privacy policy published at a public URL (draft: [PRIVACY_POLICY.md](PRIVACY_POLICY.md)); host with GitHub Pages
- [ ] Listing text and category: drafted in [STORE_LISTING.md](STORE_LISTING.md), review and edit
- [ ] Screenshots for phone sizes in light and dark (take them from the test build once the daily pictures are in)
- [ ] Content rating questionnaire (no violence or ads; religious text)
- [ ] **Google Play Data safety form** and **Apple privacy labels** must match the app and [SECURITY_AND_PRIVACY.md](SECURITY_AND_PRIVACY.md):

| Question | Answer (until accounts arrive in Phase 4) |
|---|---|
| Collects personal data | No |
| Data shared with third parties | No |
| Data encrypted in transit | Not applicable (no network) |
| Can users request deletion | Not applicable (no account) |
| Ads or advertising id | No |

- [ ] Notification permission is asked only when the user turns the reminder on

## Checking the oldest Android (7.0)

Search needs FTS4 in the phone's own SQLite (decision 20, issue #31). To check it on an Android 7.0 emulator, add the label `run-integration-android7` to a pull request, or run the CI workflow by hand. The job is "Integration test (Android 7.0 emulator)" and runs the same integration test as the normal emulator job, which includes the FTS4 and search checks. If it passes, #31 can be closed.

## Test builds

Every merge to `main` replaces the pre-release **Test build (latest main)** on the repository's Releases page with an installable `elohim-vaani-test.apk`. It is signed with the debug key, so it is for testers only. Install: open the file on an Android phone and allow installs from that source. A phone that has a build signed with another key must uninstall it first.
