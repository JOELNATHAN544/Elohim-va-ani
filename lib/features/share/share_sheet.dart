import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/backgrounds/verse_backgrounds.dart';
import '../../core/clock.dart';
import '../../core/services/share_service.dart';
import '../../core/theme/app_theme.dart';
import '../../l10n/context_l10n.dart';
import 'verse_card.dart';

/// What is being shared: the verse text, how it is cited, and the same pair
/// formatted as one text message.
class ShareContent {
  const ShareContent({
    required this.text,
    required this.reference,
    required this.shareText,
  });

  final String text;

  /// For example `John 3:16 (BSB)`.
  final String reference;
  final String shareText;
}

/// Asks whether to share as text or as an image, then does it.
Future<void> showShareSheet(BuildContext context, ShareContent content) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => ShareSheet(content: content),
  );
}

class ShareSheet extends ConsumerStatefulWidget {
  const ShareSheet({super.key, required this.content});

  final ShareContent content;

  @override
  ConsumerState<ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends ConsumerState<ShareSheet> {
  bool _editingImage = false;
  var _style = CardStyle.picture;
  var _size = CardSize.square;
  bool _busy = false;
  final _boundary = GlobalKey();

  Future<void> _shareText() async {
    final navigator = Navigator.of(context);
    final failed = context.l10n.shareFailed;
    final messenger = ScaffoldMessenger.of(context);
    navigator.pop();
    try {
      await ref.read(shareServiceProvider).shareText(widget.content.shareText);
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
    }
  }

  Future<void> _shareImage() async {
    if (_busy) return;
    setState(() => _busy = true);
    final failed = context.l10n.shareFailed;
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final service = ref.read(shareServiceProvider);
    try {
      final render =
          _boundary.currentContext!.findRenderObject()!
              as RenderRepaintBoundary;
      // About 1080 px wide, a good size for status and story posts.
      final pixelRatio = 1080 / render.size.width;
      final image = await render.toImage(pixelRatio: pixelRatio);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await service.shareImage(
        bytes!.buffer.asUint8List(),
        widget.content.shareText,
      );
      navigator.pop();
    } catch (_) {
      messenger.showSnackBar(SnackBar(content: Text(failed)));
      if (mounted) setState(() => _busy = false);
    }
  }

  String _styleName(AppLocalizations l, CardStyle s) => switch (s) {
    CardStyle.picture => l.cardStylePicture,
    CardStyle.navy => l.cardStyleNavy,
    CardStyle.paper => l.cardStylePaper,
    CardStyle.teal => l.cardStyleTeal,
  };

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.md,
          0,
          AppSpacing.md,
          AppSpacing.md,
        ),
        child: _editingImage
            ? _imageEditor(context, l10n)
            : _choices(context, l10n),
      ),
    );
  }

  Widget _choices(BuildContext context, AppLocalizations l10n) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.content.shareText,
          maxLines: 4,
          overflow: TextOverflow.ellipsis,
          style: Theme.of(context).textTheme.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.sm),
        ListTile(
          leading: const Icon(Icons.text_fields),
          title: Text(l10n.shareAsText),
          subtitle: Text(l10n.shareAsTextHint),
          onTap: _shareText,
        ),
        ListTile(
          leading: const Icon(Icons.image_outlined),
          title: Text(l10n.shareAsImage),
          subtitle: Text(l10n.shareAsImageHint),
          onTap: () => setState(() => _editingImage = true),
        ),
      ],
    );
  }

  Widget _imageEditor(BuildContext context, AppLocalizations l10n) {
    final today = ref.watch(todayProvider);
    final scale = _size == CardSize.story ? 280.0 : 320.0;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: scale, maxHeight: 420),
            child: RepaintBoundary(
              key: _boundary,
              child: VerseCard(
                text: widget.content.text,
                reference: widget.content.reference,
                style: _style,
                background: backgroundFor(today),
                aspectRatio: _size.aspect,
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.md),
        Text(
          l10n.cardStyleLabel,
          style: Theme.of(context).textTheme.labelLarge,
        ),
        Wrap(
          spacing: AppSpacing.sm,
          children: [
            for (final s in CardStyle.values)
              ChoiceChip(
                label: Text(_styleName(l10n, s)),
                selected: _style == s,
                onSelected: (_) => setState(() => _style = s),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(l10n.cardSizeLabel, style: Theme.of(context).textTheme.labelLarge),
        const SizedBox(height: AppSpacing.xs),
        SegmentedButton<CardSize>(
          segments: [
            ButtonSegment(
              value: CardSize.square,
              label: Text(l10n.cardSizeSquare),
            ),
            ButtonSegment(
              value: CardSize.story,
              label: Text(l10n.cardSizeStory),
            ),
          ],
          selected: {_size},
          onSelectionChanged: (s) => setState(() => _size = s.first),
        ),
        const SizedBox(height: AppSpacing.md),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: _busy ? null : _shareImage,
            child: Text(l10n.shareImageButton),
          ),
        ),
      ],
    );
  }
}
