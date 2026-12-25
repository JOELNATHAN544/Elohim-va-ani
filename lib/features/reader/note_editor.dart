import 'dart:async';

import '../../core/providers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/data/books.dart';
import '../../core/theme/app_theme.dart';
import '../../core/user_data/providers.dart';
import '../../core/user_data/user_data.dart';
import '../../core/user_data/verse_text.dart';
import '../../l10n/context_l10n.dart';

/// Opens the note on a verse in a bottom sheet. Typing saves automatically.
Future<void> showNoteEditor(BuildContext context, VerseRef ref) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => NoteEditor(verse: ref),
  );
}

class NoteEditor extends ConsumerWidget {
  const NoteEditor({super.key, required this.verse});

  final VerseRef verse;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final notes = ref.watch(notesProvider);
    final text = ref.watch(verseTextProvider(verse)).valueOrNull;
    final reference =
        '${bookName(verse.book, ref.watch(languageProvider))} ${verse.chapter}:${verse.verse}';
    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.viewInsetsOf(context).bottom,
        left: AppSpacing.md,
        right: AppSpacing.md,
        top: AppSpacing.sm,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(reference, style: Theme.of(context).textTheme.titleMedium),
            if (text != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
                child: Text(
                  text.text,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
            // Wait for the saved notes, so an existing note is never
            // overwritten by an editor that opened empty. Every autosave
            // reloads the notes; those reloads must not replace the form with
            // a spinner (that destroyed the text field and the keyboard while
            // the user was typing), so a reload keeps showing the form.
            notes.when(
              skipLoadingOnReload: true,
              skipLoadingOnRefresh: true,
              loading: () => const Padding(
                padding: EdgeInsets.all(AppSpacing.lg),
                child: Center(child: CircularProgressIndicator()),
              ),
              error: (_, _) => Padding(
                padding: const EdgeInsets.all(AppSpacing.md),
                child: Text(context.l10n.errorGeneric),
              ),
              data: (all) => _NoteForm(
                verse: verse,
                initial:
                    all.where((n) => n.ref == verse).firstOrNull?.body ?? '',
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _NoteForm extends ConsumerStatefulWidget {
  const _NoteForm({required this.verse, required this.initial});

  final VerseRef verse;
  final String initial;

  @override
  ConsumerState<_NoteForm> createState() => _NoteFormState();
}

class _NoteFormState extends ConsumerState<_NoteForm> {
  late final TextEditingController _controller;
  late final UserDataActions _actions;
  late String _saved;
  Timer? _timer;
  bool _showSaved = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initial);
    _saved = widget.initial;
    _actions = ref.read(userDataActionsProvider);
  }

  @override
  void dispose() {
    _timer?.cancel();
    // Closing the sheet never loses the last keystrokes.
    if (_controller.text != _saved) {
      unawaited(
        _actions.saveNote(widget.verse, _controller.text).catchError((_) {}),
      );
    }
    _controller.dispose();
    super.dispose();
  }

  void _changed(String _) {
    _timer?.cancel();
    setState(() => _showSaved = false);
    _timer = Timer(const Duration(milliseconds: 500), _save);
  }

  Future<void> _save() async {
    final text = _controller.text;
    if (text == _saved) return;
    try {
      await _actions.saveNote(widget.verse, text);
      _saved = text;
      if (mounted) {
        setState(() {
          _showSaved = true;
          _failed = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _failed = true);
    }
  }

  Future<void> _delete() async {
    _timer?.cancel();
    _controller.text = '';
    await _actions.saveNote(widget.verse, '');
    _saved = '';
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          controller: _controller,
          autofocus: true,
          minLines: 4,
          maxLines: 10,
          textCapitalization: TextCapitalization.sentences,
          decoration: InputDecoration(
            hintText: l10n.noteHint,
            border: const OutlineInputBorder(),
          ),
          onChanged: _changed,
        ),
        const SizedBox(height: AppSpacing.sm),
        Row(
          children: [
            if (widget.initial.isNotEmpty || _saved.isNotEmpty)
              TextButton(onPressed: _delete, child: Text(l10n.deleteNote)),
            Expanded(
              child: Text(
                _failed
                    ? l10n.saveFailed
                    : _showSaved
                    ? l10n.noteSaved
                    : '',
                textAlign: TextAlign.end,
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ),
            TextButton(
              onPressed: () async {
                _timer?.cancel();
                await _save();
                if (context.mounted) Navigator.of(context).pop();
              },
              child: Text(l10n.done),
            ),
          ],
        ),
        const SizedBox(height: AppSpacing.sm),
      ],
    );
  }
}
