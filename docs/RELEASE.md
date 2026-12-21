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
- [ ] Firebase project for crash reporting (#24), see [FIREBASE.md](FIREBASE.md); store the two config files as base64 GitHub Actions secrets

## Release workflow (not built yet)

A workflow triggered by a `v*` tag should build a signed Android App Bundle and an iOS IPA and upload them to Google Play internal testing and TestFlight. It cannot be written and tested until the accounts and secrets above exist, so #29 stays open. When it is added, it must not print secrets and must run only on tags from `main`.

## Store submission

- [ ] Privacy policy published at a public URL (draft: [PRIVACY_POLICY.md](PRIVACY_POLICY.md)); host with GitHub Pages
- [ ] Listing text, category, and screenshots for phone sizes in light and dark
- [ ] Content rating questionnaire (no violence or ads; religious text)
- [ ] **Google Play Data safety form** and **Apple privacy labels** must match the app and [SECURITY_AND_PRIVACY.md](SECURITY_AND_PRIVACY.md):

| Question | Answer today | Answer once crash reporting ships (#24) |
|---|---|---|
| Collects personal data | No | No (no user id, no email) |
| Data shared with third parties | No | Crash reports to Google Firebase, only if the user opts in |
| Data encrypted in transit | Not applicable (no network) | Yes |
| Can users request deletion | Not applicable | Not applicable (no account) |
| Ads or advertising id | No | No |

- [ ] Notification permission is asked only when the user turns the reminder on
