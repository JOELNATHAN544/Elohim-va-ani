import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

/// Hands text or an image to the system share sheet. An interface so tests
/// can replace it.
abstract class ShareService {
  Future<void> shareText(String text);

  /// Shares a PNG image, with [text] as the caption where the target app
  /// accepts one.
  Future<void> shareImage(Uint8List png, String text);
}

class SharePlusShareService implements ShareService {
  const SharePlusShareService({this.tempDir, this.share});

  /// Where the temporary image is written. Defaults to the app's temp folder.
  final Future<Directory> Function()? tempDir;

  /// Replaces the system share call (tests).
  final Future<ShareResult> Function(ShareParams)? share;

  @override
  Future<void> shareText(String text) async {
    await _send(ShareParams(text: text));
  }

  @override
  Future<void> shareImage(Uint8List png, String text) async {
    final dir = await (tempDir ?? getTemporaryDirectory)();
    await _deleteOldImages(dir);
    final file = File(
      '${dir.path}/$_prefix${DateTime.now().microsecondsSinceEpoch}.png',
    );
    await file.writeAsBytes(png, flush: true);
    var delete = false;
    try {
      final result = await _send(
        ShareParams(
          files: [XFile(file.path, mimeType: 'image/png')],
          text: text,
        ),
      );
      // When the platform says the share finished (or was dismissed) the file
      // is no longer needed. When it cannot tell (Android), the receiving app
      // may still be reading it, so it is removed on the next share instead.
      delete = result.status != ShareResultStatus.unavailable;
    } catch (_) {
      delete = true;
      rethrow;
    } finally {
      if (delete && await file.exists()) await file.delete();
    }
  }

  static const _prefix = 'verse-';

  /// Removes images left by earlier shares.
  static Future<void> _deleteOldImages(Directory dir) async {
    if (!await dir.exists()) return;
    await for (final e in dir.list()) {
      final name = e.uri.pathSegments.last;
      if (e is File && name.startsWith(_prefix) && name.endsWith('.png')) {
        await e.delete();
      }
    }
  }

  Future<ShareResult> _send(ShareParams params) {
    final custom = share;
    return custom != null ? custom(params) : SharePlus.instance.share(params);
  }
}

final shareServiceProvider = Provider<ShareService>(
  (ref) => const SharePlusShareService(),
);
