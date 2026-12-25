# Release checklist

This is the working checklist for getting the app to testers and the stores (issues #28 and #29). Items marked **maintainer** need an account, a key or a decision that only the project owner can provide. Nothing here contains a secret: keys live in GitHub Actions secrets and never in the repository.

## Versioning

- `version:` in `pubspec.yaml` is `MAJOR.MINOR.PATCH+BUILD`, for example `0.1.0+1`.
- The name (`0.1.0`) is what users see. The build number (`+1`) must **increase with every upload** to Google Play or TestFlight.
- A release is a Git tag `vMAJOR.MINOR.PATCH` on `main`.
- Changelog: list merged pull requests since the last tag. GitHub's "Generate release notes" does this.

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

## Release workflow (not built yet)

A workflow triggered by a `v*` tag should build a signed Android App Bundle and an iOS IPA and upload them to Google Play internal testing and TestFlight. It cannot be written and tested until the accounts and secrets above exist, so #29 stays open. When it is added, it must not print secrets and must run only on tags from `main`.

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
