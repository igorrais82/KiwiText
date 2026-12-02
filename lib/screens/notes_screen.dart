import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import '../widgets/common.dart';
import '../widgets/kiwi_logo.dart';
import '../widgets/note_card.dart';
import 'note_editor.dart';
import 'widget_editor.dart';

class NotesScreen extends StatefulWidget {
  const NotesScreen({super.key});

  @override
  State<NotesScreen> createState() => _NotesScreenState();
}

class _NotesScreenState extends State<NotesScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  bool _trash = false;
  String? _selectedId;
  bool _closed = false;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Note> _filtered(AppState app) {
    var notes = app.sortedNotes;
    if (_query.trim().isNotEmpty) {
      final q = _query.toLowerCase();
      notes = notes
          .where(
            (n) =>
                n.title.toLowerCase().contains(q) ||
                n.content.toLowerCase().contains(q),
          )
          .toList();
    }
    return notes;
  }

  Note? _selected(AppState app) {
    if (_selectedId == null) return null;
    for (final n in app.notes) {
      if (n.id == _selectedId) return n;
    }
    return null;
  }

  Future<void> _create(BuildContext context, bool desktop) async {
    final app = AppScope.of(context);
    final data = await showDialog<_NewNoteData>(
      context: context,
      builder: (_) => _NewNoteDialog(
        index: app.notes.length,
        defaultFont: app.settings.defaultNoteFont,
      ),
    );
    if (data == null || !mounted) return;
    final note = app.createNote(
      title: data.title,
      color: data.color,
      fontId: data.fontId,
    );
    if (desktop) {
      setState(() {
        _selectedId = note.id;
        _trash = false;
        _closed = false;
      });
    } else {
      await openNoteEditor(context, note);
    }
  }

  Future<void> _delete(BuildContext context, Note note) async {
    final ok = await KiwiConfirmDialog.show(
      context,
      title: 'Удалить заметку?',
      message: note.title.trim().isEmpty
          ? 'Эта заметка будет удалена без возможности восстановления.'
          : '«${note.title.trim()}» будет удалена без возможности восстановления.',
    );
    if (!ok || !mounted) return;
    AppScope.of(context).deleteNote(note.id);
    if (_selectedId == note.id) {
      setState(() {
        _selectedId = null;
        _closed = true;
      });
    }
  }

  void _open(Note note, bool desktop) {
    if (desktop) {
      setState(() {
        _selectedId = note.id;
        _closed = false;
      });
    } else {
      openNoteEditor(context, note);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final tokens = UiTokens(app.settings.style, p);
    final theme = Theme.of(context);
    final desktop = MediaQuery.sizeOf(context).width >= 900;
    final narrow = MediaQuery.sizeOf(context).width < 620;
    final notes = _filtered(app);

    return Padding(
      padding: tokens.pageInsets,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KiwiPageHeader(
            title: 'Заметки',
            subtitle: tokens.minimal
                ? null
                : 'Короткие мысли, списки и всё, что не хочется забыть.',
            eyebrow: tokens.minimal ? null : 'KiwiText · блокнот',
            actions: [
              KiwiIconButton(
                icon: const Icon(Icons.widgets_outlined, size: 20),
                tooltip: 'Виджет',
                onPressed: () => showWidgetEditor(context, WidgetKind.notes),
              ),
              FilledButton.icon(
                onPressed: () => _create(context, desktop),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: desktop || (!tokens.minimal && !narrow)
                    ? const Text('Новая')
                    : const SizedBox.shrink(),
                style: FilledButton.styleFrom(
                  minimumSize: Size(tokens.minimal ? 46 : 0, 46),
                  padding: EdgeInsets.symmetric(
                    horizontal: tokens.minimal || narrow ? 0 : 18,
                  ),
                ),
              ),
              KiwiIconButton(
                icon: Icon(
                  _trash
                      ? Icons.delete_forever_rounded
                      : Icons.delete_outline_rounded,
                ),
                active: _trash,
                danger: _trash,
                tooltip: _trash
                    ? 'Выйти из режима удаления'
                    : 'Удалить заметки',
                onPressed: () => setState(() => _trash = !_trash),
              ),
            ],
          ),
          if (!tokens.minimal)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: _StatsStrip(
                notes: app.notes.length,
                texts: app.texts.length,
                reminders: app.upcomingReminders.length,
                compact: narrow,
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                Expanded(
                  child: KiwiSearchField(
                    controller: _search,
                    hint: 'Найти заметку…',
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
              ],
            ),
          ),
          if (_trash)
            Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: const Color(0xFFB4544A).withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(tokens.radius * 0.7),
                border: Border.all(
                  color: const Color(0xFFB4544A).withValues(alpha: 0.25),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.waving_hand_rounded,
                    size: 18,
                    color: Color(0xFFB4544A),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Режим удаления. Нажми на корзину у заметки — она начнёт дрожать.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFF8C3D35),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  TextButton(
                    onPressed: () => setState(() => _trash = false),
                    child: const Text('Готово'),
                  ),
                ],
              ),
            ),
          Expanded(
            child: desktop
                ? Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        flex: 5,
                        child: _buildBoard(context, notes, desktop, tokens, p),
                      ),
                      Container(
                        width: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        color: p.outline.withValues(alpha: 0.6),
                      ),
                      Expanded(
                        flex: 6,
                        child: _buildEditorPane(context, app, notes, tokens, p),
                      ),
                    ],
                  )
                : _buildBoard(context, notes, desktop, tokens, p),
          ),
        ],
      ),
    );
  }

  int _noteSpan(Note note) {
    if (note.pinned) return 6;
    final len = note.preview.length;
    if (len <= 70) return 2;
    if (len <= 250) return 3;
    return 6;
  }

  Widget _buildBoard(
    BuildContext context,
    List<Note> notes,
    bool desktop,
    UiTokens tokens,
    KiwiPalette p,
  ) {
    final theme = Theme.of(context);
    if (notes.isEmpty) {
      return KiwiEmptyState(
        title: _query.isEmpty ? 'Пока ни одной заметки' : 'Ничего не нашлось',
        message: _query.isEmpty
            ? 'Нажми «Новая», чтобы поймать первую мысль. Птица киви подскажет, где писать.'
            : 'Попробуй другое слово или создай новую заметку.',
        action: _query.isEmpty
            ? FilledButton.icon(
                onPressed: () => _create(context, desktop),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Создать заметку'),
              )
            : null,
      );
    }

    final board = SingleChildScrollView(
      padding: EdgeInsets.all(tokens.realistic ? 2 : 0),
      child: Column(
        children: [
          KiwiMosaic(
            spacing: tokens.realistic ? 16 : 14,
            units: 6,
            spans: notes.map(_noteSpan).toList(),
            children: [
              for (var i = 0; i < notes.length; i++)
                NoteCard(
                  key: ValueKey(notes[i].id),
                  note: notes[i],
                  index: i,
                  compact: _noteSpan(notes[i]) <= 3,
                  onOpen: () => _open(notes[i], desktop),
                  onDelete: () => _delete(context, notes[i]),
                  trashMode: _trash,
                  tokens: tokens,
                  selected: notes[i].id == _selectedId,
                  onPin: () {
                    final app = AppScope.of(context);
                    app.updateNote(notes[i].copyWith(pinned: !notes[i].pinned));
                  },
                ),
            ],
          ),
          const SizedBox(height: 4),
          if (tokens.realistic)
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Text(
                'пробковая доска · ${notes.length}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: const Color(0xFFF4EBDD).withValues(alpha: 0.65),
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );

    if (tokens.realistic) {
      return CorkBoard(child: board);
    }
    return board;
  }

  Widget _buildEditorPane(
    BuildContext context,
    AppState app,
    List<Note> notes,
    UiTokens tokens,
    KiwiPalette p,
  ) {
    final note =
        _selected(app) ?? (_closed || notes.isEmpty ? null : notes.first);
    if (note == null) {
      return Container(
        decoration: BoxDecoration(
          color: p.surfaceAlt.withValues(alpha: 0.30),
          borderRadius: BorderRadius.circular(tokens.radius + 4),
          border: Border.all(color: p.outline.withValues(alpha: 0.5)),
        ),
        child: const KiwiEmptyState(
          title: 'Выбери заметку',
          message:
              'Слева — твои мысли. Нажми на любую, и она раскроется здесь.',
        ),
      );
    }
    return NoteEditorScreen(
      key: ValueKey(note.id),
      note: note,
      embedded: true,
      onClose: () => setState(() {
        _selectedId = null;
        _closed = true;
      }),
    );
  }
}

class _StatsStrip extends StatelessWidget {
  const _StatsStrip({
    required this.notes,
    required this.texts,
    required this.reminders,
    required this.compact,
  });

  final int notes;
  final int texts;
  final int reminders;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final tokens = UiTokens(app.settings.style, p);
    return Container(
      padding: EdgeInsets.fromLTRB(18, 14, 16, 14),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: tokens.glass
              ? [
                  Colors.white.withValues(alpha: p.dark ? 0.10 : 0.58),
                  Colors.white.withValues(alpha: p.dark ? 0.035 : 0.30),
                ]
              : [p.surfaceAlt.withValues(alpha: 0.92), p.surface],
        ),
        borderRadius: BorderRadius.circular(tokens.radius + 4),
        border: Border.all(
          color: tokens.glass
              ? Colors.white.withValues(alpha: p.dark ? 0.20 : 0.85)
              : p.outline.withValues(alpha: 0.85),
        ),
        boxShadow: tokens.showShadows
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: p.dark ? 0.30 : 0.06),
                  blurRadius: tokens.glass ? 26 : 20,
                  offset: Offset(0, tokens.glass ? 12 : 7),
                ),
              ]
            : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: _Stat(value: notes, label: 'заметки', color: p.accent),
          ),
          _StatDivider(color: p.outline),
          Expanded(
            child: _Stat(
              value: texts,
              label: 'тексты',
              color: const Color(0xFFB7D97A),
            ),
          ),
          _StatDivider(color: p.outline),
          Expanded(
            child: _Stat(
              value: reminders,
              label: 'напоминания',
              color: p.muted,
            ),
          ),
          if (!compact) ...[
            const SizedBox(width: 10),
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: p.accent,
                borderRadius: BorderRadius.circular(14),
                boxShadow: tokens.showShadows
                    ? [
                        BoxShadow(
                          color: p.accent.withValues(alpha: 0.35),
                          blurRadius: 14,
                          offset: const Offset(0, 5),
                        ),
                      ]
                    : null,
              ),
              child: Center(
                child: KiwiTabBirdIcon(size: 25, color: p.onAccent),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const _Stat({required this.value, required this.label, required this.color});

  final int value;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = KiwiPalette.of(AppScope.of(context).settings);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '$value',
          style: theme.textTheme.headlineMedium?.copyWith(
            color: color,
            fontSize: 24,
            fontWeight: FontWeight.w900,
            height: 1,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label.toUpperCase(),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.labelSmall?.copyWith(
            color: p.muted,
            fontSize: 8.5,
            letterSpacing: 1.1,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

class _StatDivider extends StatelessWidget {
  const _StatDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 34,
      margin: const EdgeInsets.symmetric(horizontal: 12),
      color: color.withValues(alpha: 0.7),
    );
  }
}

class _NewNoteData {
  const _NewNoteData(this.title, this.color, this.fontId);
  final String title;
  final int color;
  final String fontId;
}

class _NewNoteDialog extends StatefulWidget {
  const _NewNoteDialog({required this.index, required this.defaultFont});

  final int index;
  final String defaultFont;

  @override
  State<_NewNoteDialog> createState() => _NewNoteDialogState();
}

class _NewNoteDialogState extends State<_NewNoteDialog> {
  late final TextEditingController _title = TextEditingController();
  late int _color = kNoteColors[widget.index % kNoteColors.length];
  late String _font = widget.defaultFont;

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = KiwiPalette.of(AppScope.of(context).settings);
    return AlertDialog(
      title: const Text('Новая заметка'),
      content: SizedBox(
        width: 380,
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: _title,
                autofocus: true,
                textInputAction: TextInputAction.done,
                decoration: const InputDecoration(
                  hintText: 'Название (можно позже)',
                  prefixIcon: Icon(Icons.edit_outlined, size: 19),
                ),
                onSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 18),
              Text('Цвет', style: theme.textTheme.labelMedium),
              const SizedBox(height: 10),
              KiwiColorPicker(
                selected: _color,
                onSelected: (c) => setState(() => _color = c),
              ),
              const SizedBox(height: 18),
              Text('Шрифт заметки', style: theme.textTheme.labelMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final f in NoteFont.all)
                    ChoiceChip(
                      selected: _font == f.id,
                      onSelected: (_) => setState(() => _font = f.id),
                      label: Text(
                        f.label,
                        style: TextStyle(fontFamily: f.family),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                'Цвет и шрифт можно поменять в любой момент.',
                style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
              ),
            ],
          ),
        ),
      ),
      actionsPadding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
        FilledButton.icon(
          onPressed: _submit,
          icon: const Icon(Icons.check_rounded, size: 18),
          label: const Text('Создать'),
        ),
      ],
    );
  }

  void _submit() {
    Navigator.pop(context, _NewNoteData(_title.text.trim(), _color, _font));
  }
}
