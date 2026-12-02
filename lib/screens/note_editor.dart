import 'dart:async';
import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import '../widgets/common.dart';

class NoteEditorScreen extends StatelessWidget {
  const NoteEditorScreen({
    super.key,
    required this.note,
    required this.onClose,
    this.embedded = false,
  });

  final Note note;
  final VoidCallback onClose;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final panel = NoteEditorPanel(
      key: ValueKey(note.id),
      note: note,
      onClose: onClose,
      embedded: embedded,
    );
    if (embedded) return panel;
    return Scaffold(
      body: KiwiBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
            child: panel,
          ),
        ),
      ),
    );
  }
}

class NoteEditorPanel extends StatefulWidget {
  const NoteEditorPanel({
    super.key,
    required this.note,
    required this.onClose,
    required this.embedded,
  });

  final Note note;
  final VoidCallback onClose;
  final bool embedded;

  @override
  State<NoteEditorPanel> createState() => _NoteEditorPanelState();
}

class _NoteEditorPanelState extends State<NoteEditorPanel> {
  late Note _note = widget.note;
  late final TextEditingController _title = TextEditingController(
    text: widget.note.title,
  );
  late final TextEditingController _content = TextEditingController(
    text: widget.note.content,
  );
  final FocusNode _contentFocus = FocusNode();
  Timer? _saveTimer;
  bool _saved = true;
  AppState? _app;

  @override
  void initState() {
    super.initState();
    _title.addListener(_scheduleSave);
    _content.addListener(_scheduleSave);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    if (_app != null) {
      _note = _note.copyWith(title: _title.text, content: _content.text);
      _app!.updateNote(_note);
    }
    _title.dispose();
    _content.dispose();
    _contentFocus.dispose();
    super.dispose();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    setState(() => _saved = false);
    _saveTimer = Timer(const Duration(milliseconds: 450), _flush);
  }

  void _flush() {
    final app = _app;
    if (app == null) return;
    _note = _note.copyWith(title: _title.text, content: _content.text);
    app.updateNote(_note);
    if (mounted && !_saved) setState(() => _saved = true);
  }

  void _setNote(Note next) {
    setState(() {
      _note = next;
      _saved = false;
    });
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 120), _flush);
  }

  void _insert(String text, {int? cursorOffset}) {
    final value = _content.value;
    final start = value.selection.isValid
        ? value.selection.start
        : value.text.length;
    final end = value.selection.isValid
        ? value.selection.end
        : value.text.length;
    final newText = value.text.replaceRange(start, end, text);
    _content.value = TextEditingValue(
      text: newText,
      selection: TextSelection.collapsed(
        offset: (cursorOffset ?? start + text.length).clamp(0, newText.length),
      ),
    );
    _contentFocus.requestFocus();
  }

  Future<void> _confirmDelete() async {
    final app = AppScope.of(context);
    final ok = await KiwiConfirmDialog.show(
      context,
      title: 'Удалить заметку?',
      message: _note.title.trim().isEmpty
          ? 'Эта заметка будет удалена без возможности восстановления.'
          : '«${_note.title.trim()}» будет удалена без возможности восстановления.',
    );
    if (!ok || !mounted) return;
    _saveTimer?.cancel();
    app.deleteNote(_note.id);
    widget.onClose();
  }

  void _duplicate() {
    final app = AppScope.of(context);
    _flush();
    app.duplicateNote(_note);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Создана копия заметки')));
  }

  void _exportToText() {
    final app = AppScope.of(context);
    _flush();
    final doc = app.createText(
      title: _note.title.trim().isEmpty ? 'Заметка' : _note.title.trim(),
      color: _note.color,
    );
    doc.deltaJson = jsonEncode([
      {
        'insert': _content.text.isEmpty
            ? '${_note.title}\n'
            : '${_content.text}\n',
      },
    ]);
    doc.plainText = _content.text;
    app.updateText(doc);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Заметка сохранена во вкладке «Тексты»')),
    );
  }

  void _copy() {
    Clipboard.setData(ClipboardData(text: _content.text));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Текст скопирован')));
  }

  List<String> _suggestions() {
    final words = <String>{
      'Сегодня',
      'Важно',
      'Идея',
      'Купить',
      'Позвонить',
      'Не забыть',
    };
    final matches = RegExp(r'[\p{L}]{4,}', unicode: true)
        .allMatches(_content.text.toLowerCase())
        .map((m) => m.group(0)!)
        .where((w) => !words.map((e) => e.toLowerCase()).contains(w))
        .toList();
    final counts = <String, int>{};
    for (final m in matches) {
      counts[m] = (counts[m] ?? 0) + 1;
    }
    final popular = counts.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    for (final e in popular.take(6)) {
      final w = e.key;
      words.add('${w[0].toUpperCase()}${w.substring(1)}');
    }
    return words.take(10).toList();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final tokens = UiTokens(app.settings.style, p);
    final noteColor = Color(_note.color);
    final glass = tokens.glass;
    final base = glass
        ? (p.dark
              ? Color.lerp(p.surface, noteColor, 0.24)!
              : Color.lerp(Colors.white, noteColor, 0.16)!)
        : noteColor;
    final ink = glass
        ? (p.dark ? const Color(0xFFF4F8EC) : const Color(0xFF1B1F14))
        : p.onNote(_note.color);
    final theme = Theme.of(context);
    final suggestions = _suggestions();

    final content = CustomPaint(
      painter: glass
          ? GlassSheenPainter(tint: noteColor, dark: p.dark, opacity: 1)
          : (tokens.realistic ? null : _PanelShadePainter(base)),
      child: Column(
        children: [
          _buildTopBar(context, p, tokens, ink),
          if (tokens.realistic)
            Center(child: _EditorPin(color: base))
          else
            const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 4, 18, 0),
            child: TextField(
              controller: _title,
              cursorColor: ink,
              style: theme.textTheme.headlineMedium?.copyWith(
                color: ink,
                fontFamily: tokens.realistic ? 'PlayfairDisplay' : 'Nunito',
                fontWeight: FontWeight.w800,
                height: 1.2,
              ),
              decoration: InputDecoration(
                hintText: 'Название заметки',
                hintStyle: theme.textTheme.headlineMedium?.copyWith(
                  color: ink.withValues(alpha: 0.35),
                  fontWeight: FontWeight.w800,
                ),
                filled: false,
                border: InputBorder.none,
                enabledBorder: InputBorder.none,
                focusedBorder: InputBorder.none,
                contentPadding: const EdgeInsets.symmetric(vertical: 8),
                isDense: true,
              ),
              textInputAction: TextInputAction.next,
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 6, 18, 8),
            child: Row(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        _FontPicker(
                          note: _note,
                          ink: ink,
                          onChanged: (id) =>
                              _setNote(_note.copyWith(fontId: id)),
                        ),
                        const SizedBox(width: 8),
                        _ToolButton(
                          icon: Icons.remove_rounded,
                          ink: ink,
                          tooltip: 'Меньше шрифт',
                          onTap: () => _setNote(
                            _note.copyWith(
                              fontSize: (_note.fontSize - 1).clamp(11, 34),
                            ),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 2),
                          child: Text(
                            _note.fontSize.toStringAsFixed(0),
                            style: theme.textTheme.labelMedium?.copyWith(
                              color: ink.withValues(alpha: 0.7),
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        _ToolButton(
                          icon: Icons.add_rounded,
                          ink: ink,
                          tooltip: 'Больше шрифт',
                          onTap: () => _setNote(
                            _note.copyWith(
                              fontSize: (_note.fontSize + 1).clamp(11, 34),
                            ),
                          ),
                        ),
                        const SizedBox(width: 6),
                        _ToolButton(
                          icon: Icons.format_bold_rounded,
                          ink: ink,
                          active: _note.bold,
                          tooltip: 'Жирный',
                          onTap: () =>
                              _setNote(_note.copyWith(bold: !_note.bold)),
                        ),
                        _ToolButton(
                          icon: Icons.format_italic_rounded,
                          ink: ink,
                          active: _note.italic,
                          tooltip: 'Курсив',
                          onTap: () =>
                              _setNote(_note.copyWith(italic: !_note.italic)),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                _ColorDots(
                  selected: _note.color,
                  onSelected: (c) => _setNote(_note.copyWith(color: c)),
                ),
              ],
            ),
          ),
          Divider(color: ink.withValues(alpha: 0.12), height: 1),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 4),
              child: TextField(
                controller: _content,
                focusNode: _contentFocus,
                maxLines: null,
                expands: true,
                textAlignVertical: TextAlignVertical.top,
                cursorColor: ink,
                keyboardType: TextInputType.multiline,
                style: TextStyle(
                  fontFamily: _note.font.family,
                  fontSize: _note.fontSize,
                  height: 1.55,
                  color: ink,
                  fontWeight: _note.bold ? FontWeight.w700 : FontWeight.w400,
                  fontStyle: _note.italic ? FontStyle.italic : FontStyle.normal,
                ),
                decoration: InputDecoration(
                  hintText: 'Пиши здесь. Всё остальное подождёт…',
                  hintStyle: TextStyle(
                    fontFamily: _note.font.family,
                    fontSize: _note.fontSize,
                    color: ink.withValues(alpha: 0.32),
                  ),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
              ),
            ),
          ),
          _buildSuggestions(context, ink, tokens, suggestions),
          _buildTools(context, ink, p, tokens),
        ],
      ),
    );

    final card = Container(
      decoration: BoxDecoration(
        color: glass ? base.withValues(alpha: p.dark ? 0.60 : 0.66) : base,
        borderRadius: BorderRadius.circular(
          tokens.realistic ? 4 : tokens.radius + 4,
        ),
        border: Border.all(
          color: glass
              ? Colors.white.withValues(alpha: p.dark ? 0.22 : 0.70)
              : (tokens.realistic
                    ? Colors.white.withValues(alpha: 0.4)
                    : ink.withValues(alpha: 0.10)),
          width: tokens.realistic ? 1.4 : 1,
        ),
        boxShadow: [
          if (tokens.showShadows)
            BoxShadow(
              color: Colors.black.withValues(
                alpha: glass ? 0.34 : (tokens.realistic ? 0.3 : 0.12),
              ),
              blurRadius: glass ? 30 : (tokens.realistic ? 26 : 18),
              offset: Offset(0, glass ? 14 : (tokens.realistic ? 12 : 7)),
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          tokens.realistic ? 4 : tokens.radius + 4,
        ),
        child: content,
      ),
    );

    return Stack(
      children: [
        Positioned.fill(child: card),
        if (!widget.embedded) const SizedBox.shrink(),
      ],
    );
  }

  Widget _buildTopBar(
    BuildContext context,
    KiwiPalette p,
    UiTokens tokens,
    Color ink,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 2),
      child: Row(
        children: [
          _ToolButton(
            icon: widget.embedded
                ? Icons.close_rounded
                : Icons.arrow_back_rounded,
            ink: ink,
            tooltip: 'Назад',
            onTap: () {
              _saveTimer?.cancel();
              _flush();
              widget.onClose();
            },
          ),
          const SizedBox(width: 6),
          if (tokens.detailed)
            Text(
              _saved ? 'Сохранено' : 'Сохраняю…',
              style: theme.textTheme.labelSmall?.copyWith(
                color: ink.withValues(alpha: 0.55),
                fontWeight: FontWeight.w700,
              ),
            ),
          const Spacer(),
          _ToolButton(
            icon: _note.pinned
                ? Icons.push_pin_rounded
                : Icons.push_pin_outlined,
            ink: ink,
            active: _note.pinned,
            tooltip: _note.pinned ? 'Открепить' : 'Закрепить',
            onTap: () => _setNote(_note.copyWith(pinned: !_note.pinned)),
          ),
          _ToolButton(
            icon: Icons.copy_rounded,
            ink: ink,
            tooltip: 'Копировать текст',
            onTap: _copy,
          ),
          PopupMenuButton<String>(
            tooltip: 'Ещё',
            icon: Icon(
              Icons.more_horiz_rounded,
              color: ink.withValues(alpha: 0.8),
            ),
            color: theme.colorScheme.surface,
            onSelected: (v) {
              switch (v) {
                case 'duplicate':
                  _duplicate();
                case 'text':
                  _exportToText();
                case 'delete':
                  _confirmDelete();
              }
            },
            itemBuilder: (_) => const [
              PopupMenuItem(
                value: 'duplicate',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.copy_all_rounded, size: 20),
                  title: Text('Создать копию'),
                ),
              ),
              PopupMenuItem(
                value: 'text',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.article_outlined, size: 20),
                  title: Text('Сохранить в «Тексты»'),
                ),
              ),
              PopupMenuDivider(),
              PopupMenuItem(
                value: 'delete',
                child: ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: Color(0xFFB4544A),
                  ),
                  title: Text(
                    'Удалить заметку',
                    style: TextStyle(color: Color(0xFFB4544A)),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSuggestions(
    BuildContext context,
    Color ink,
    UiTokens tokens,
    List<String> suggestions,
  ) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 4, 18, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (tokens.showHeaderSubtitle)
            Padding(
              padding: const EdgeInsets.only(bottom: 5),
              child: Text(
                'ПОДСКАЗКИ СЛОВ',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: ink.withValues(alpha: 0.45),
                  letterSpacing: 1.2,
                  fontWeight: FontWeight.w800,
                  fontSize: 9,
                ),
              ),
            ),
          SizedBox(
            height: 30,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: suggestions.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (context, i) {
                final word = suggestions[i];
                return InkWell(
                  borderRadius: BorderRadius.circular(99),
                  onTap: () => _insert('$word '),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: ink.withValues(alpha: 0.07),
                      borderRadius: BorderRadius.circular(99),
                      border: Border.all(color: ink.withValues(alpha: 0.13)),
                    ),
                    child: Text(
                      word,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: ink.withValues(alpha: 0.78),
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTools(
    BuildContext context,
    Color ink,
    KiwiPalette p,
    UiTokens tokens,
  ) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 7),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.035),
        border: Border(top: BorderSide(color: ink.withValues(alpha: 0.09))),
      ),
      child: Row(
        children: [
          _ToolButton(
            icon: Icons.checklist_rounded,
            ink: ink,
            tooltip: 'Чек-лист',
            onTap: () => _insert('☐ '),
          ),
          _ToolButton(
            icon: Icons.format_list_bulleted_rounded,
            ink: ink,
            tooltip: 'Список',
            onTap: () => _insert('• '),
          ),
          _ToolButton(
            icon: Icons.calendar_today_outlined,
            ink: ink,
            tooltip: 'Дата',
            onTap: () {
              final now = DateTime.now();
              _insert(
                '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year}',
              );
            },
          ),
          _ToolButton(
            icon: Icons.horizontal_rule_rounded,
            ink: ink,
            tooltip: 'Разделитель',
            onTap: () => _insert('\n— — —\n'),
          ),
          const Spacer(),
          if (tokens.showWordCount || tokens.detailed)
            Text(
              '${_content.text.trim().isEmpty ? 0 : _content.text.trim().split(RegExp(r'\s+')).length} слов',
              style: theme.textTheme.labelSmall?.copyWith(
                color: ink.withValues(alpha: 0.55),
                fontWeight: FontWeight.w700,
              ),
            ),
        ],
      ),
    );
  }
}

class _FontPicker extends StatelessWidget {
  const _FontPicker({
    required this.note,
    required this.ink,
    required this.onChanged,
  });

  final Note note;
  final Color ink;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Шрифт',
      onSelected: onChanged,
      color: Theme.of(context).colorScheme.surface,
      itemBuilder: (_) => [
        for (final f in NoteFont.all)
          PopupMenuItem(
            value: f.id,
            child: Row(
              children: [
                Text(
                  'Aa',
                  style: TextStyle(
                    fontFamily: f.family,
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(width: 12),
                Text(f.label),
                if (note.fontId == f.id) ...[
                  const Spacer(),
                  const Icon(Icons.check_rounded, size: 18),
                ],
              ],
            ),
          ),
      ],
      child: Container(
        height: 32,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: BoxDecoration(
          color: ink.withValues(alpha: 0.07),
          borderRadius: BorderRadius.circular(9),
          border: Border.all(color: ink.withValues(alpha: 0.13)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Aa',
              style: TextStyle(
                fontFamily: note.font.family,
                fontSize: 15,
                fontWeight: FontWeight.w700,
                color: ink,
              ),
            ),
            const SizedBox(width: 5),
            Icon(
              Icons.keyboard_arrow_down_rounded,
              size: 15,
              color: ink.withValues(alpha: 0.7),
            ),
          ],
        ),
      ),
    );
  }
}

class _ToolButton extends StatelessWidget {
  const _ToolButton({
    required this.icon,
    required this.ink,
    required this.onTap,
    this.tooltip,
    this.active = false,
  });

  final IconData icon;
  final Color ink;
  final VoidCallback onTap;
  final String? tooltip;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final button = Material(
      color: active ? ink.withValues(alpha: 0.14) : Colors.transparent,
      borderRadius: BorderRadius.circular(9),
      child: InkWell(
        borderRadius: BorderRadius.circular(9),
        onTap: onTap,
        child: SizedBox(
          width: 32,
          height: 32,
          child: Icon(
            icon,
            size: 19,
            color: ink.withValues(alpha: active ? 0.95 : 0.72),
          ),
        ),
      ),
    );
    return tooltip == null ? button : Tooltip(message: tooltip!, child: button);
  }
}

class _ColorDots extends StatelessWidget {
  const _ColorDots({required this.selected, required this.onSelected});

  final int selected;
  final ValueChanged<int> onSelected;

  Future<void> _openPicker(BuildContext context) async {
    var chosen = selected;
    final result = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Цвет заметки'),
          content: SizedBox(
            width: 320,
            child: KiwiColorPicker(
              selected: chosen,
              onSelected: (c) => setState(() => chosen = c),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Отмена'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(context, chosen),
              child: const Text('Готово'),
            ),
          ],
        ),
      ),
    );
    if (result != null) onSelected(result);
  }

  @override
  Widget build(BuildContext context) {
    final p = KiwiPalette.of(AppScope.of(context).settings);
    return Tooltip(
      message: 'Цвет заметки',
      child: InkWell(
        customBorder: const CircleBorder(),
        onTap: () => _openPicker(context),
        child: Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: Color(selected),
            shape: BoxShape.circle,
            border: Border.all(
              color: p.onNote(selected).withValues(alpha: 0.3),
            ),
          ),
          child: Icon(
            Icons.palette_outlined,
            size: 16,
            color: p.onNote(selected).withValues(alpha: 0.55),
          ),
        ),
      ),
    );
  }
}

class _EditorPin extends StatelessWidget {
  const _EditorPin({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      margin: const EdgeInsets.only(top: 2),
      decoration: BoxDecoration(
        color: Color.lerp(color, const Color(0xFF5B2C2C), 0.5),
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white.withValues(alpha: 0.5),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 5,
            offset: const Offset(1, 3),
          ),
        ],
      ),
      child: Center(
        child: Container(
          width: 5,
          height: 5,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.55),
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }
}

class _PanelShadePainter extends CustomPainter {
  _PanelShadePainter(this.base);

  final Color base;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    canvas.drawRect(
      rect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: 0.10),
            Colors.transparent,
            Colors.black.withValues(alpha: 0.035),
          ],
        ).createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _PanelShadePainter old) => old.base != base;
}

/// Открывает редактор заметки как отдельный экран (телефон).
Future<void> openNoteEditor(BuildContext context, Note note) async {
  await Navigator.of(context).push(
    PageRouteBuilder(
      pageBuilder: (context, animation, secondary) => NoteEditorScreen(
        note: note,
        onClose: () => Navigator.of(context).maybePop(),
      ),
      transitionsBuilder: (context, animation, secondary, child) {
        final curved = CurvedAnimation(
          parent: animation,
          curve: Curves.easeOutCubic,
        );
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween(
              begin: const Offset(0, 0.03),
              end: Offset.zero,
            ).animate(curved),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 240),
    ),
  );
}
