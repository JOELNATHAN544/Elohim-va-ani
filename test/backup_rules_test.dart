import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The bundled Bible is about 8 MB and can be rebuilt from the app itself, so
/// it must never use up the user's backup quota.
void main() {
  const res = 'android/app/src/main/res/xml';

  String read(String path) => File(path).readAsStringSync();

  test('full-backup-content excludes the Bible database', () {
    final xml = read('$res/backup_rules.xml');
    expect(xml, contains('<full-backup-content>'));
    expect(xml, contains('<exclude domain="database" path="bible.db"/>'));
  });

  test('cloud backup and device transfer both exclude it', () {
    final xml = read('$res/data_extraction_rules.xml');
    expect(
      RegExp(r'<exclude domain="database" path="bible.db"/>')
          .allMatches(xml)
          .length,
      2,
    );
    expect(xml, contains('<cloud-backup>'));
    expect(xml, contains('<device-transfer>'));
  });

  test('the manifest points at both rule files', () {
    final manifest = read('android/app/src/main/AndroidManifest.xml');
    expect(manifest, contains('android:fullBackupContent="@xml/backup_rules"'));
    expect(
      manifest,
      contains('android:dataExtractionRules="@xml/data_extraction_rules"'),
    );
  });

  test('the manifest declares the reminder permissions and receivers', () {
    final manifest = read('android/app/src/main/AndroidManifest.xml');
    for (final needle in [
      'android.permission.POST_NOTIFICATIONS',
      'android.permission.RECEIVE_BOOT_COMPLETED',
      'ScheduledNotificationReceiver',
      'ScheduledNotificationBootReceiver',
      'android.intent.action.BOOT_COMPLETED',
    ]) {
      expect(manifest, contains(needle));
    }
  });
}
