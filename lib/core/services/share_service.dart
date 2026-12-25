import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

/// Hands text to the system share sheet. An interface so tests can replace it.
abstract class ShareService {
  Future<void> shareText(String text);
}

class SharePlusShareService implements ShareService {
  const SharePlusShareService();

  @override
  Future<void> shareText(String text) async {
    await SharePlus.instance.share(ShareParams(text: text));
  }
}

final shareServiceProvider = Provider<ShareService>(
  (ref) => const SharePlusShareService(),
);
