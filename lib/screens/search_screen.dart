import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import '../widgets/common.dart';
import '../widgets/formatters.dart';
import 'note_editor.dart';
import 'reminder_editor.dart';
import 'text_editor.dart';

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

enum _SearchKind { all, notes, texts, reminders }

class _SearchScreenState extends State<SearchScreen> {
  final TextEditingController _search = TextEditingController();
  String _query = '';
  _SearchKind _kind = _SearchKind.all;

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  bool get _hasQuery => _query.trim().isNotEmpty;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final tokens = UiTokens(app.settings.style, p);
    final theme = Theme.of(context);
    final q = _query.trim().toLowerCase();

    final notes = q.isEmpty
        ? <Note>[]
        : app.sortedNotes
              .where(
                (n) =>
                    n.title.toLowerCase().contains(q) ||
                    n.content.toLowerCase().contains(q),
              )
              .toList();
    final texts = q.isEmpty
        ? <TextDoc>[]
        : app.sortedTexts
              .where(
                (t) =>
                    t.title.toLowerCase().contains(q) ||
                    t.plainText.toLowerCase().contains(q),
              )
              .toList();
    final reminders = q.isEmpty
        ? <Reminder>[]
        : app.sortedReminders
              .where(
                (r) =>
                    r.title.toLowerCase().contains(q) ||
                    r.description.toLowerCase().contains(q),
              )
              .toList();

    return SingleChildScrollView(
      padding: tokens.pageInsets,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KiwiPageHeader(
            title: 'Поиск',
            subtitle: tokens.minimal
                ? null
                : 'Одно место, где находятся все мысли — даже потерянные.',
            eyebrow: tokens.minimal ? null : 'KiwiText · поиск',
          ),
          TextField(
            controller: _search,
            autofocus: false,
            onChanged: (v) => setState(() => _query = v),
            style: theme.textTheme.titleMedium,
            decoration: InputDecoration(
              hintText: 'Искать в заметках, текстах и напоминаниях…',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      icon: const Icon(Icons.close_rounded, size: 19),
                      onPressed: () {
                        _search.clear();
                        setState(() => _query = '');
                      },
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            children: [
              for (final k in _SearchKind.values)
                ChoiceChip(
                  selected: _kind == k,
                  onSelected: (_) => setState(() => _kind = k),
                  label: Text(switch (k) {
                    _SearchKind.all => 'Всё',
                    _SearchKind.notes => 'Заметки',
                    _SearchKind.texts => 'Тексты',
                    _SearchKind.reminders => 'Напоминания',
                  }),
                ),
            ],
          ),
          const SizedBox(height: 18),
          if (!_hasQuery) ...[
            Container(
              padding: const EdgeInsets.all(22),
              decoration: BoxDecoration(
                color: p.surface,
                borderRadius: BorderRadius.circular(tokens.radius + 2),
                border: Border.all(color: p.outline.withValues(alpha: 0.6)),
              ),
              child: Column(
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: p.accentSoft,
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: Icon(Icons.travel_explore_rounded, size: 42),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Что ищем?', style: tokens.titleStyle(context)),
                  const SizedBox(height: 6),
                  Text(
                    'Начни печатать — и KiwiText переберёт все заметки, тексты и напоминания.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(color: p.muted),
                  ),
                  const SizedBox(height: 18),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      KiwiTag(
                        label: '${app.notes.length} заметок',
                        icon: const Icon(Icons.sticky_note_2_outlined),
                      ),
                      KiwiTag(
                        label: '${app.texts.length} текстов',
                        icon: const Icon(Icons.article_outlined),
                      ),
                      KiwiTag(
                        label: '${app.reminders.length} напоминаний',
                        icon: const Icon(Icons.notifications_none_rounded),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ] else ...[
            Text(
              'Найдено: ${notes.length + texts.length + reminders.length}',
              style: theme.textTheme.labelMedium,
            ),
            const SizedBox(height: 10),
            if (_kind == _SearchKind.all || _kind == _SearchKind.notes)
              ..._noteResults(context, notes, tokens),
            if (_kind == _SearchKind.all || _kind == _SearchKind.texts)
              ..._textResults(context, texts, tokens),
            if (_kind == _SearchKind.all || _kind == _SearchKind.reminders)
              ..._reminderResults(context, reminders, tokens),
            if (notes.isEmpty && texts.isEmpty && reminders.isEmpty)
              Padding(
                padding: const EdgeInsets.only(top: 20),
                child: KiwiEmptyState(
                  title: 'Ничего не нашлось',
                  message:
                      'Попробуй короче или другими словами. Киви верит в тебя.',
                ),
              ),
          ],
        ],
      ),
    );
  }

  List<Widget> _noteResults(
    BuildContext context,
    List<Note> notes,
    UiTokens tokens,
  ) {
    if (notes.isEmpty) return const [];
    return [
      _ResultHeader(
        label: 'Заметки',
        count: notes.length,
        icon: Icons.sticky_note_2_outlined,
      ),
      for (final n in notes)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _ResultTile(
            color: Color(n.color),
            icon: Icons.sticky_note_2_outlined,
            title: n.title.trim().isEmpty ? 'Без названия' : n.title,
            subtitle: n.preview,
            meta: 'заметка · ${n.wordCount} слов',
            onTap: () => openNoteEditor(context, n),
          ),
        ),
      const SizedBox(height: 10),
    ];
  }

  List<Widget> _textResults(
    BuildContext context,
    List<TextDoc> texts,
    UiTokens tokens,
  ) {
    if (texts.isEmpty) return const [];
    return [
      _ResultHeader(
        label: 'Тексты',
        count: texts.length,
        icon: Icons.article_outlined,
      ),
      for (final t in texts)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _ResultTile(
            color: Color(t.color),
            icon: Icons.article_outlined,
            title: t.title.trim().isEmpty ? 'Без названия' : t.title,
            subtitle: t.preview,
            meta: 'текст · ${t.wordCount} слов',
            onTap: () => openTextEditor(context, t),
          ),
        ),
      const SizedBox(height: 10),
    ];
  }

  List<Widget> _reminderResults(
    BuildContext context,
    List<Reminder> reminders,
    UiTokens tokens,
  ) {
    if (reminders.isEmpty) return const [];
    return [
      _ResultHeader(
        label: 'Напоминания',
        count: reminders.length,
        icon: Icons.alarm_rounded,
      ),
      for (final r in reminders)
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: _ResultTile(
            color: Color(r.color),
            icon: Icons.alarm_rounded,
            title: r.title.trim().isEmpty ? 'Без названия' : r.title,
            subtitle: r.description.isEmpty
                ? relativeReminder(r.dateTime)
                : r.description,
            meta: '${relativeReminder(r.dateTime)} · ${r.repeat.label}',
            onTap: () => openReminderEditor(context, r),
          ),
        ),
    ];
  }
}

class _ResultHeader extends StatelessWidget {
  const _ResultHeader({
    required this.label,
    required this.count,
    required this.icon,
  });

  final String label;
  final int count;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, top: 4),
      child: Row(
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.primary),
          const SizedBox(width: 7),
          Text(
            '$label · $count',
            style: theme.textTheme.labelLarge?.copyWith(
              fontWeight: FontWeight.w800,
              color: theme.colorScheme.primary,
            ),
          ),
        ],
      ),
    );
  }
}

class _ResultTile extends StatelessWidget {
  const _ResultTile({
    required this.color,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.meta,
    required this.onTap,
  });

  final Color color;
  final IconData icon;
  final String title;
  final String subtitle;
  final String meta;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final tokens = UiTokens(app.settings.style, p);
    final theme = Theme.of(context);
    final ink = p.onNote(color.toARGB32());
    return Material(
      color: Color.lerp(color, p.surface, 0.35),
      borderRadius: BorderRadius.circular(tokens.radius),
      child: InkWell(
        borderRadius: BorderRadius.circular(tokens.radius),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(13, 12, 14, 12),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: ink.withValues(alpha: 0.08),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, size: 19, color: ink.withValues(alpha: 0.7)),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: ink.withValues(alpha: 0.65),
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 10),
              Text(
                meta,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: ink.withValues(alpha: 0.5),
                  fontSize: 9,
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.arrow_forward_rounded,
                size: 15,
                color: ink.withValues(alpha: 0.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
