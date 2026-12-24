# Security and privacy

Last updated: 2026-12-24. Storage and permissions are partly **Implemented**; opt-in crash reporting is **In review** (PR #69); Firebase is **Planned** (Phase 4).

## What we protect

| Data | Sensitivity | Where it lives |
|---|---|---|
| Bible text | Public domain | `bible.db`, no protection needed |
| Notes, highlights, bookmarks | Personal, can reveal religious belief | `user.db` |
| Account identity, tokens (Phase 4) | Credentials | Firebase Auth, device secure storage |
| Settings | Low | `shared_preferences` |

## On-device storage

- App-private storage is sandboxed by iOS and Android and encrypted by the OS when the device is locked. Other apps cannot read it. This is the decision for MVP: **no extra database encryption** (see [DECISIONS.md](DECISIONS.md)). If an app-lock feature is added later, `user.db` can move to SQLCipher with the key kept in the Keychain/Keystore.
- **Secrets** (Phase 4 refresh token, if the Firebase SDK does not already keep it securely) go in `flutter_secure_storage`, never in `shared_preferences` or plain files.
- **Backups:** `user.db` will be **included** in iCloud and Google backups so notes survive a phone change (#25, PR #67). `bible.db` is excluded from backups because it can always be recreated from the app. These rules are **In review**, not in `main` yet:
  - iOS: set the `isExcludedFromBackup` attribute on the file.
  - Android: `android:dataExtractionRules` and `android:fullBackupContent` exclude `bible.db`.
- Logs never contain note text, tokens or email addresses.

## Permissions

| Permission | When | Why |
|---|---|---|
| `POST_NOTIFICATIONS` (Android 13+, iOS prompt) | MVP 1 | Daily verse. Asked only when the user turns the reminder on |
| Exact alarms (Android) | MVP 1, only if needed | Reliable delivery at the chosen time. Prefer inexact scheduling if the time precision is acceptable |
| `INTERNET` | When opt-in crash reporting ships (PR #69), or Phase 4 at the latest | Crash reports, then Firebase |

Until the first network feature ships the app can declare no network permission at all. The current `main` declares no network permission. With PR #69 the practical position is: **the app contacts the network only for opt-in crash reports until Phase 4.**

## Crash reporting

- Firebase Crashlytics, **off by default**; the user turns it on in Settings (`crash_reporting_opt_in`). Nothing is collected before that. This is **In review** (PR #69); `main` only logs errors to the console in debug builds.
- No user id, no email, no analytics SDK, no advertising id. Crash reports contain device model, OS version and stack traces only.
- Crashlytics is the only Firebase SDK in the app until Phase 4.

## Network (from Phase 4)

- **HTTPS only**, TLS 1.2 or newer. Cleartext is blocked at the platform level (Android `usesCleartextTraffic="false"`, iOS App Transport Security left at its defaults).
- Certificate pinning is **not** used. The data is low value, and pinning makes certificate rotation risky. Revisit if requirements change.
- **Authentication:** Firebase Authentication with Sign in with Apple, Google and email. Apple requires Sign in with Apple when other social logins are offered on iOS. The app never stores a password.
- **Authorization:** Firestore Security Rules enforce that a user can only read and write documents under their own `users/{uid}`. This is checked on the server, not only in app code. Rules are kept in the repository and covered by emulator tests.
- Firebase App Check (Play Integrity / App Attest) is recommended to reject traffic that does not come from the real app.

## Content updates

If bundled Bible data is ever updated without an app release, the app downloads a manifest and the new file over HTTPS and checks a **SHA-256 checksum and a signature** (our key, public half compiled into the app) before replacing `bible.db`. A tampered file is rejected even if the connection was compromised. Until then, content updates ship with app releases.

## Privacy and compliance

- No ads, no tracking, no data sale. Stated in the store listing.
- Account deletion: in-app, removes the Firebase user and all their Firestore documents (required by both stores once accounts exist).
- Privacy policy covers: opt-in crash reports, OS backups of notes, Firebase as data processor, deletion.
- GDPR: data export (a JSON file of the user's notes and bookmarks) and deletion are first-class features in Phase 4.
- App store privacy labels (Apple) and Data safety form (Google) must match the above.

## Supply chain

- `pubspec.lock` is committed. Dependabot or Renovate keeps packages current.
- Only public-domain or clearly licensed texts are bundled.
- Secrets (`key.properties`, `*.jks`, `.env`, Firebase service accounts) are git-ignored. The Firebase client config files (`google-services.json`, `GoogleService-Info.plist`) are not secret but identify the project; protect the project with App Check and Security Rules, not by hiding the files.
