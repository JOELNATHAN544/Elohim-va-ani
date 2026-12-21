import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// Crash reporting must stay off until the user opts in, even though the
/// Firebase SDK is part of the app. These checks guard the native settings.
void main() {
  final manifest = File('android/app/src/main/AndroidManifest.xml')
      .readAsStringSync();

  test('Android: Crashlytics collection is disabled in the manifest', () {
    expect(
      RegExp(
        r'firebase_crashlytics_collection_enabled"\s+android:value="false"',
      ).hasMatch(manifest),
      isTrue,
    );
  });

  test('Android: analytics collection is deactivated', () {
    expect(
      RegExp(
        r'firebase_analytics_collection_deactivated"\s+android:value="true"',
      ).hasMatch(manifest),
      isTrue,
    );
  });

  test('Android: INTERNET is declared (crash reports need it)', () {
    expect(manifest, contains('android.permission.INTERNET'));
  });

  test('iOS: Crashlytics collection is disabled in Info.plist', () {
    final plist = File('ios/Runner/Info.plist').readAsStringSync();
    expect(
      RegExp(r'<key>FirebaseCrashlyticsCollectionEnabled</key>\s*<false/>')
          .hasMatch(plist),
      isTrue,
    );
    expect(
      RegExp(r'<key>FIREBASE_ANALYTICS_COLLECTION_DEACTIVATED</key>\s*<true/>')
          .hasMatch(plist),
      isTrue,
    );
  });

  test('the Firebase config files are never committed', () {
    final ignore = File('.gitignore').readAsStringSync();
    expect(ignore, contains('/android/app/google-services.json'));
    expect(ignore, contains('/ios/Runner/GoogleService-Info.plist'));
  });

  test('the Android Firebase plugins apply only when the config exists', () {
    final gradle = File('android/app/build.gradle.kts').readAsStringSync();
    expect(
      RegExp(
        r'if \(file\("google-services.json"\)\.exists\(\)\) \{[^}]*google-services[^}]*crashlytics[^}]*\}',
      ).hasMatch(gradle),
      isTrue,
    );
  });

  test('only Crashlytics is added: no analytics package', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('firebase_crashlytics:'));
    expect(pubspec, isNot(contains('firebase_analytics')));
  });
}
