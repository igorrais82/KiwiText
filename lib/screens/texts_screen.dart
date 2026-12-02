import 'dart:convert';
import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import '../widgets/common.dart';
import 'text_editor.dart';
import 'widget_editor.dart';

class TextsScreen extends StatefulWidget {
  const TextsScreen({super.key});

  @override
  State<TextsScreen> createState() => _TextsScreenState();
}

class _TextsScreenState extends State<TextsScreen> {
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

  List<TextDoc> _filtered(AppState app) {
    var docs = app.sortedTexts;
    if (_query.trim().isNotEmpty) {
      final q = _query.toLowerCase();
      docs = docs
          .where(
            (d) =>
                d.title.toLowerCase().contains(q) ||
                d.plainText.toLowerCase().contains(q),
          )
          .toList();
    }
    return docs;
  }

  TextDoc? _selected(AppState app) {
    if (_selectedId == null) return null;
    for (final d in app.texts) {
      if (d.id == _selectedId) return d;
    }
    return null;
  }

  Future<void> _create(BuildContext context, bool desktop) async {
    final app = AppScope.of(context);
    final template = await showDialog<_TextTemplate>(
      context: context,
      builder: (_) => const _TextTemplateDialog(),
    );
    if (template == null) return;
    final doc = app.createText(
      title: template.title,
      color: kNoteColors[(app.texts.length + 2) % kNoteColors.length],
    );
    final body = template.body.isEmpty ? '\n' : '${template.body}\n';
    doc.deltaJson = jsonEncode([
      {'insert': body},
    ]);
    doc.plainText = template.body;
    app.updateText(doc);
    if (desktop) {
      setState(() {
        _selectedId = doc.id;
        _trash = false;
        _closed = false;
      });
    } else {
      await openTextEditor(context, doc);
    }
  }

  Future<void> _delete(BuildContext context, TextDoc doc) async {
    final ok = await KiwiConfirmDialog.show(
      context,
      title: 'Удалить текст?',
      message: doc.title.trim().isEmpty
          ? 'Этот текст будет удалён без возможности восстановления.'
          : '«${doc.title.trim()}» будет удалён без возможности восстановления.',
    );
    if (!ok || !mounted) return;
    AppScope.of(context).deleteText(doc.id);
    if (_selectedId == doc.id) {
      setState(() {
        _selectedId = null;
        _closed = true;
      });
    }
  }

  void _open(TextDoc doc, bool desktop) {
    if (desktop) {
      setState(() {
        _selectedId = doc.id;
        _closed = false;
      });
    } else {
      openTextEditor(context, doc);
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
    final docs = _filtered(app);

    return Padding(
      padding: tokens.pageInsets,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KiwiPageHeader(
            title: 'Тексты',
            subtitle: tokens.minimal
                ? null
                : 'Полноценный редактор для длинных мыслей, писем и статей.',
            eyebrow: tokens.minimal ? null : 'KiwiText · редактор',
            actions: [
              KiwiIconButton(
                icon: const Icon(Icons.widgets_outlined, size: 20),
                tooltip: 'Виджет',
                onPressed: () => showWidgetEditor(context, WidgetKind.texts),
              ),
              FilledButton.icon(
                onPressed: () => _create(context, desktop),
                icon: const Icon(Icons.add_rounded, size: 20),
                label: desktop || (!tokens.minimal && !narrow)
                    ? const Text('Новый текст')
                    : const SizedBox.shrink(),
                style: FilledButton.styleFrom(
                  minimumSize: Size(tokens.minimal ? 46 : 0, 46),
                  padding: EdgeInsets.symmetric(
                    horizontal: tokens.minimal || narrow ? 0 : 20,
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
                tooltip: _trash ? 'Выйти из режима удаления' : 'Удалить тексты',
                onPressed: () => setState(() => _trash = !_trash),
              ),
            ],
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Row(
              children: [
                Expanded(
                  child: KiwiSearchField(
                    controller: _search,
                    hint: 'Найти текст…',
                    onChanged: (v) => setState(() => _query = v),
                  ),
                ),
                if (tokens.detailed) ...[
                  const SizedBox(width: 12),
                  KiwiTag(
                    label: '${docs.length} текстов',
                    icon: const Icon(Icons.article_outlined),
                  ),
                ],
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
                      'Режим удаления. Тексты дрожат — выбирай, что отпустить.',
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
                        child: _buildBoard(context, docs, desktop, tokens, p),
                      ),
                      Container(
                        width: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        color: p.outline.withValues(alpha: 0.6),
                      ),
                      Expanded(
                        flex: 6,
                        child: _buildEditorPane(context, app, docs, tokens, p),
                      ),
                    ],
                  )
                : _buildBoard(context, docs, desktop, tokens, p),
          ),
        ],
      ),
    );
  }

  Widget _buildBoard(
    BuildContext context,
    List<TextDoc> docs,
    bool desktop,
    UiTokens tokens,
    KiwiPalette p,
  ) {
    final theme = Theme.of(context);
    if (docs.isEmpty) {
      return KiwiEmptyState(
        title: _query.isEmpty ? 'Пока ни одного текста' : 'Ничего не нашлось',
        message: _query.isEmpty
            ? 'Создай первый текст — здесь есть всё для длинной и красивой работы.'
            : 'Попробуй другое слово.',
        action: _query.isEmpty
            ? FilledButton.icon(
                onPressed: () => _create(context, desktop),
                icon: const Icon(Icons.add_rounded),
                label: const Text('Создать текст'),
              )
            : null,
      );
    }

    final board = SingleChildScrollView(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          KiwiMasonry(
            spacing: tokens.realistic ? 16 : 14,
            minColumnWidth: tokens.realistic ? 230 : 240,
            maxColumns: desktop
                ? 2
                : (MediaQuery.sizeOf(context).width > 760 ? 2 : 1),
            estimatedHeights: docs
                .map((d) => d.preview.length * 0.55 + 168)
                .toList(),
            children: [
              for (var i = 0; i < docs.length; i++)
                TextDocCard(
                  key: ValueKey(docs[i].id),
                  doc: docs[i],
                  index: i,
                  tokens: tokens,
                  trashMode: _trash,
                  selected: docs[i].id == _selectedId,
                  onOpen: () => _open(docs[i], desktop),
                  onDelete: () => _delete(context, docs[i]),
                  onPin: () {
                    final app = AppScope.of(context);
                    app.updateText(docs[i].copyWith(pinned: !docs[i].pinned));
                  },
                ),
            ],
          ),
          if (tokens.realistic)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'рукописи на доске · ${docs.length}',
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

    if (tokens.realistic) return CorkBoard(child: board);
    return board;
  }

  Widget _buildEditorPane(
    BuildContext context,
    AppState app,
    List<TextDoc> docs,
    UiTokens tokens,
    KiwiPalette p,
  ) {
    final doc = _selected(app) ?? (_closed || docs.isEmpty ? null : docs.first);
    if (doc == null) {
      return Container(
        decoration: BoxDecoration(
          color: p.surfaceAlt.withValues(alpha: 0.30),
          borderRadius: BorderRadius.circular(tokens.radius + 4),
          border: Border.all(color: p.outline.withValues(alpha: 0.5)),
        ),
        child: const KiwiEmptyState(
          title: 'Выбери текст',
          message: 'Слева — рукописи. Нажми на любую, и она откроется на этом листе.',
        ),
      );
    }
    return TextEditorScreen(
      key: ValueKey('editor_${doc.id}'),
      doc: doc,
      embedded: true,
      onClose: () => setState(() {
        _selectedId = null;
        _closed = true;
      }),
    );
  }
}

class TextDocCard extends StatefulWidget {
  const TextDocCard({
    super.key,
    required this.doc,
    required this.onOpen,
    required this.onDelete,
    required this.trashMode,
    required this.tokens,
    this.onPin,
    this.selected = false,
    this.index = 0,
  });

  final TextDoc doc;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final bool trashMode;
  final UiTokens tokens;
  final VoidCallback? onPin;
  final bool selected;
  final int index;

  @override
  State<TextDocCard> createState() => _TextDocCardState();
}

class _TextDocCardState extends State<TextDocCard>
    with SingleTickerProviderStateMixin {
  late final AnimationController _wobble = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
  );

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(TextDocCard old) {
    super.didUpdateWidget(old);
    if (old.trashMode != widget.trashMode) _sync();
  }

  void _sync() {
    if (widget.trashMode) {
      _wobble.repeat();
    } else {
      _wobble.stop();
      _wobble.value = 0;
    }
  }

  @override
  void dispose() {
    _wobble.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final doc = widget.doc;
    final tokens = widget.tokens;
    final p = KiwiPalette.of(AppScope.of(context).settings);
    final theme = Theme.of(context);
    final accent = Color(doc.color);
    final glass = tokens.glass;
    final paper = glass
        ? (p.dark
              ? Color.lerp(p.surface, accent, 0.22)!
              : Color.lerp(Colors.white, accent, 0.18)!)
        : (p.dark
              ? const Color(0xFFE9E5D5)
              : Color.lerp(accent, const Color(0xFFFFFDF6), 0.72)!);
    final ink = glass
        ? (p.dark ? const Color(0xFFF4F8EC) : const Color(0xFF1B1E16))
        : const Color(0xFF1B1E16);
    final minHeight = 140.0 + math.min(110, doc.preview.length * 0.32);

    final card = AnimatedBuilder(
      animation: _wobble,
      builder: (context, child) {
        final phase = widget.index * 0.8;
        final wobble = widget.trashMode
            ? math.sin(_wobble.value * math.pi * 2 + phase) * 0.010
            : 0.0;
        final lift = widget.trashMode
            ? math.sin(_wobble.value * math.pi * 2 + phase).abs() * 1.2
            : 0.0;
        final rotation = tokens.realistic ? noteRotation(doc.id) * 0.8 : 0.0;
        return Transform.translate(
          offset: Offset(0, -lift),
          child: Transform.rotate(angle: rotation + wobble, child: child),
        );
      },
      child: Container(
        constraints: BoxConstraints(minHeight: minHeight),
        decoration: BoxDecoration(
          color: glass ? paper.withValues(alpha: p.dark ? 0.60 : 0.74) : paper,
          borderRadius: BorderRadius.circular(
            tokens.realistic ? 4 : tokens.radius,
          ),
          border: Border.all(
            color: glass
                ? (p.dark
                      ? Colors.white.withValues(alpha: 0.20)
                      : Color.lerp(
                          Colors.white,
                          accent,
                          0.28,
                        )!.withValues(alpha: 0.90))
                : (widget.selected
                      ? ink.withValues(alpha: 0.8)
                      : ink.withValues(alpha: 0.08)),
            width: widget.selected ? 2 : 1,
          ),
          boxShadow: tokens.showShadows
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(
                      alpha: glass
                          ? (p.dark ? 0.30 : 0.18)
                          : (tokens.realistic ? 0.24 : 0.10),
                    ),
                    blurRadius: glass ? 24 : (tokens.realistic ? 18 : 12),
                    offset: Offset(0, glass ? 10 : (tokens.realistic ? 8 : 4)),
                  ),
                ]
              : null,
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(
            tokens.realistic ? 4 : tokens.radius,
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              onTap: widget.trashMode ? null : widget.onOpen,
              onLongPress: widget.trashMode ? null : widget.onPin,
              child: Stack(
                children: [
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Container(width: 5, color: accent),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 18, 16, 14),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: Text(
                                doc.title.trim().isEmpty
                                    ? 'Без названия'
                                    : doc.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontFamily: 'PlayfairDisplay',
                                  fontSize: 21,
                                  height: 1.2,
                                  fontWeight: FontWeight.w700,
                                  color: ink,
                                ),
                              ),
                            ),
                            if (doc.pinned) ...[
                              const SizedBox(width: 6),
                              Icon(
                                Icons.push_pin_rounded,
                                size: 14,
                                color: ink.withValues(alpha: 0.45),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 8),
                        Text(
                          doc.preview,
                          maxLines: tokens.minimal
                              ? 2
                              : (tokens.detailed ? 5 : 3),
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Literata',
                            fontSize: 13.5,
                            height: 1.55,
                            color: ink.withValues(alpha: 0.72),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: [
                            Text(
                              '${doc.wordCount} слов',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: ink.withValues(alpha: 0.55),
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Container(
                              width: 3,
                              height: 3,
                              decoration: BoxDecoration(
                                color: ink.withValues(alpha: 0.3),
                                shape: BoxShape.circle,
                              ),
                            ),
                            const SizedBox(width: 8),
                            Text(
                              '${doc.updatedAt.day.toString().padLeft(2, '0')}.${doc.updatedAt.month.toString().padLeft(2, '0')}.${doc.updatedAt.year}',
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: ink.withValues(alpha: 0.5),
                              ),
                            ),
                            const Spacer(),
                            Icon(
                              Icons.arrow_forward_rounded,
                              size: 15,
                              color: ink.withValues(alpha: 0.35),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  if (widget.trashMode)
                    Positioned(
                      right: 10,
                      top: 10,
                      child: Material(
                        color: const Color(0xFFB4544A),
                        shape: const CircleBorder(),
                        elevation: 3,
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: widget.onDelete,
                          child: const SizedBox(
                            width: 36,
                            height: 36,
                            child: Icon(
                              Icons.delete_outline_rounded,
                              size: 19,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    if (tokens.realistic) {
      return Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
        child: card,
      );
    }
    return card;
  }
}

class _TextTemplate {
  const _TextTemplate(this.icon, this.title, this.body);

  final IconData icon;
  final String title;
  final String body;
}

const _textTemplates = [
  _TextTemplate(Icons.note_add_outlined, '', ''),
  _TextTemplate(
    Icons.mark_email_unread_outlined,
    'Письмо',
    'Здравствуй,\n\n\n\n— ',
  ),
  _TextTemplate(
    Icons.article_outlined,
    'Статья',
    'Вступление\n\n\nОсновная мысль\n\n\nВывод\n',
  ),
  _TextTemplate(
    Icons.auto_stories_outlined,
    'Дневник',
    'Сегодня\n\nЧто важного случилось:\n\nЧто я чувствую:\n\nЗа что благодарен:\n',
  ),
  _TextTemplate(Icons.lightbulb_outline_rounded, 'Идеи', '• \n• \n• \n'),
  _TextTemplate(Icons.checklist_rounded, 'План', '☐ \n☐ \n☐ \n'),
];

class _TextTemplateDialog extends StatelessWidget {
  const _TextTemplateDialog();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = KiwiPalette.of(AppScope.of(context).settings);
    return AlertDialog(
      title: const Text('Новый текст'),
      contentPadding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
      content: SizedBox(
        width: 430,
        child: ListView.separated(
          shrinkWrap: true,
          itemCount: _textTemplates.length,
          separatorBuilder: (_, __) =>
              Divider(height: 1, color: p.outline.withValues(alpha: 0.5)),
          itemBuilder: (context, i) {
            final t = _textTemplates[i];
            return ListTile(
              leading: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: p.accentSoft,
                  borderRadius: BorderRadius.circular(11),
                ),
                child: Icon(t.icon, size: 19, color: p.accent),
              ),
              title: Text(
                t.title.isEmpty ? 'Пустой лист' : t.title,
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                ),
              ),
              subtitle: t.body.isEmpty
                  ? const Text('Свободное место для любой мысли')
                  : Text(
                      t.body.replaceAll('\n', ' ').trim(),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
              trailing: const Icon(Icons.chevron_right_rounded, size: 18),
              onTap: () => Navigator.pop(context, t),
            );
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Отмена'),
        ),
      ],
    );
  }
}
