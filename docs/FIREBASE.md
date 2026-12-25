# Firebase setup (crash reporting)

The app can send **opt-in, anonymous crash reports** to Firebase Crashlytics (issue #24). The code is finished, but it needs a Firebase project, which only the project owner can create. Until the two config files below are added, the app builds and runs normally, and the Settings switch tells the user that crash reports are unavailable in that build.

## What is and is not in the repository

| In the repository | Not in the repository (you add it) |
|---|---|
| `firebase_core` and `firebase_crashlytics` (no analytics package) | `android/app/google-services.json` |
| Collection **off** in `AndroidManifest.xml` and `Info.plist` | `ios/Runner/GoogleService-Info.plist` |
| Gradle plugins that switch on only when `google-services.json` exists | The Firebase project itself |
| The Settings switch, which stores `crash_reporting_opt_in` | |

Both config files are in `.gitignore`. They are not passwords, but keeping them out of the repository leaves room for separate dev and prod projects in Phase 4.

## One-time setup (maintainer)

1. In the [Firebase console](https://console.firebase.google.com) choose **Add project**. Name it for example `elohim-vaani`. **Turn Google Analytics off** when asked (the app does not use it).
2. Add an **Android app** with package name `com.elohimvaani.elohim_vaani`. Download `google-services.json` and put it in `android/app/`. Skip the "add the SDK" steps, they are already done.
3. Add an **iOS app** with bundle id `com.elohimvaani.elohimVaani`. Download `GoogleService-Info.plist` and put it in `ios/Runner/`. Open `ios/Runner.xcworkspace` in Xcode and drag the file into the Runner group, with "Copy items if needed" and the Runner target ticked, so it is part of the build.
4. In the console open **Release & Monitor, Crashlytics** and click **Enable**.
5. **iOS only, once:** in Xcode select the Runner target, Build Phases, add a **Run Script** phase *after* "Thin Binary" with the script `"${PODS_ROOT}/FirebaseCrashlytics/run"` and the input files `${DWARF_DSYM_FOLDER_PATH}/${DWARF_DSYM_FILE_NAME}/Contents/Resources/DWARF/${TARGET_NAME}` and `$(SRCROOT)/$(BUILD_DIR)/$(CONFIGURATION)$(EFFECTIVE_PLATFORM_NAME)/${TARGET_NAME}.app/Contents/Info.plist`. This uploads symbols so iOS crashes are readable. Commit the changed `project.pbxproj`.
6. Run the app: `flutter run`. Settings, Privacy, **Share crash reports** should now turn on. If it shows "cannot be turned on in this version", the config file was not picked up (check the file name and location, then do a full rebuild).

## CI and releases

CI builds without the files, and builds once more with a made-up `google-services.json` to prove the Gradle plugins still work. Release builds need the real files. Store each as a base64 **GitHub Actions secret** (`GOOGLE_SERVICES_JSON`, `GOOGLE_SERVICE_INFO_PLIST`) and have the release workflow write them out before building (see [RELEASE.md](RELEASE.md)). Never print them in logs.

## How to verify it (acceptance criteria of #24)

1. **Nothing before opt-in.** On a test phone, route traffic through a proxy (for example mitmproxy) and use the app, including a debug "test crash" attempt before turning the switch on. There must be no request to `firebase`, `crashlytics` or `google` hosts.
2. **A crash after opt-in.** Turn the switch on. In a **debug** build Settings shows "Send a test crash"; tap it, then reopen the app. The crash appears in the Crashlytics dashboard within minutes. (For a release build, use a throwaway build with a forced crash.)
3. **Opt-out is immediate.** Turn the switch off and repeat the crash: nothing appears and nothing is sent.

## What a report contains

Stack trace, device model, OS version, app version, and a random installation id that Firebase generates (not linked to the person). The app never sets a user id and never attaches notes, reading history or an e-mail address. See [SECURITY_AND_PRIVACY.md](SECURITY_AND_PRIVACY.md).
