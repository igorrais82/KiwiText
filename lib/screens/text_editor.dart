import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart' as fw show TextSelectionThemeData;
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import '../widgets/common.dart';

class TextEditorScreen extends StatelessWidget {
  const TextEditorScreen({
    super.key,
    required this.doc,
    required this.onClose,
    this.embedded = false,
  });

  final TextDoc doc;
  final VoidCallback onClose;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final panel = TextEditorPanel(
      key: ValueKey(doc.id),
      doc: doc,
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

class TextEditorPanel extends StatefulWidget {
  const TextEditorPanel({
    super.key,
    required this.doc,
    required this.onClose,
    required this.embedded,
  });

  final TextDoc doc;
  final VoidCallback onClose;
  final bool embedded;

  @override
  State<TextEditorPanel> createState() => _TextEditorPanelState();
}

class _TextEditorPanelState extends State<TextEditorPanel> {
  late TextDoc _doc = widget.doc;
  late final TextEditingController _title = TextEditingController(
    text: widget.doc.title,
  );
  late final quill.QuillController _quill;
  late final FocusNode _focus = FocusNode();
  Timer? _saveTimer;
  bool _saved = true;
  AppState? _app;

  @override
  void initState() {
    super.initState();
    quill.Document document;
    try {
      final decoded = jsonDecode(widget.doc.deltaJson);
      document = quill.Document.fromJson(decoded as List);
    } catch (_) {
      document = quill.Document();
    }
    _quill = quill.QuillController(
      document: document,
      selection: const TextSelection.collapsed(offset: 0),
    );
    _title.addListener(_scheduleSave);
    _quill.addListener(_onQuillChanged);
  }

  void _onQuillChanged() {
    _scheduleSave();
    if (mounted) setState(() {});
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    if (_app != null) _saveNow();
    _title.dispose();
    _quill.dispose();
    _focus.dispose();
    super.dispose();
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    if (_saved) setState(() => _saved = false);
    _saveTimer = Timer(const Duration(milliseconds: 500), _persist);
  }

  void _saveNow() {
    final app = _app;
    if (app == null) return;
    _doc = _doc.copyWith(
      title: _title.text,
      deltaJson: jsonEncode(_quill.document.toDelta().toJson()),
      plainText: _quill.document.toPlainText(),
    );
    app.updateText(_doc);
    if (mounted && !_saved) setState(() => _saved = true);
  }

  void _persist() {
    _saveNow();
  }

  void _setColor(int color) {
    setState(() => _doc = _doc.copyWith(color: color));
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 100), _persist);
  }

  Future<void> _delete() async {
    final ok = await KiwiConfirmDialog.show(
      context,
      title: 'Удалить текст?',
      message: _doc.title.trim().isEmpty
          ? 'Этот текст будет удалён без возможности восстановления.'
          : '«${_doc.title.trim()}» будет удалён без возможности восстановления.',
    );
    if (!ok || !mounted) return;
    _saveTimer?.cancel();
    _app?.deleteText(_doc.id);
    widget.onClose();
  }

  void _duplicate() {
    final app = _app;
    if (app == null) return;
    _saveNow();
    final copy = app.createText(
      title: _doc.title.trim().isEmpty
          ? 'Копия текста'
          : '${_doc.title} (копия)',
      color: _doc.color,
    );
    copy.deltaJson = _doc.deltaJson;
    copy.plainText = _doc.plainText;
    app.updateText(copy);
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Создана копия текста')));
  }

  void _copyPlain() {
    Clipboard.setData(ClipboardData(text: _doc.plainText));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Текст скопирован')));
  }

  Map<String, quill.Attribute> get _attrs =>
      _quill.getSelectionStyle().attributes;

  bool _active(quill.Attribute attr) {
    final current = _attrs[attr.key];
    if (current == null) return false;
    const valued = {'header', 'list', 'align', 'size', 'font'};
    if (valued.contains(attr.key)) return current.value == attr.value;
    return true;
  }

  void _toggle(quill.Attribute attr) {
    final active = _active(attr);
    _quill.skipRequestKeyboard = !attr.isInline;
    _quill.formatSelection(active ? quill.Attribute.clone(attr, null) : attr);
  }

  void _setHeader(int? level) {
    _quill.skipRequestKeyboard = true;
    _quill.formatSelection(switch (level) {
      1 => quill.Attribute.h1,
      2 => quill.Attribute.h2,
      3 => quill.Attribute.h3,
      _ => quill.Attribute.clone(quill.Attribute.header, null),
    });
  }

  void _setSize(String? size) {
    _quill.formatSelection(quill.Attribute.clone(quill.Attribute.size, size));
  }

  void _setFont(String? family) {
    _quill.formatSelection(quill.Attribute.clone(quill.Attribute.font, family));
  }

  String _hex(Color c) =>
      '#${(c.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0')}';

  void _formatColor(Color? color) {
    _quill.formatSelection(
      quill.Attribute.clone(
        quill.Attribute.color,
        color == null ? null : _hex(color),
      ),
    );
  }

  void _formatBackground(Color? color) {
    _quill.formatSelection(
      quill.Attribute.clone(
        quill.Attribute.background,
        color == null ? null : _hex(color),
      ),
    );
  }

  Future<void> _insertLink() async {
    final controller = TextEditingController();
    final url = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Ссылка'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(hintText: 'https://…'),
          onSubmitted: (v) => Navigator.pop(context, v.trim()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Отмена'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, controller.text.trim()),
            child: const Text('Вставить'),
          ),
        ],
      ),
    );
    controller.dispose();
    if (url == null) return;
    _quill.formatSelection(
      quill.Attribute.clone(quill.Attribute.link, url.isEmpty ? null : url),
    );
  }

  void _clearFormat() {
    for (final quill.Attribute attr in [
      quill.Attribute.bold,
      quill.Attribute.italic,
      quill.Attribute.underline,
      quill.Attribute.strikeThrough,
      quill.Attribute.size,
      quill.Attribute.font,
      quill.Attribute.color,
      quill.Attribute.background,
      quill.Attribute.link,
      quill.Attribute.header,
      quill.Attribute.list,
      quill.Attribute.align,
      quill.Attribute.blockQuote,
      quill.Attribute.codeBlock,
    ]) {
      _quill.formatSelection(quill.Attribute.clone(attr, null));
    }
  }

  String get _headerLabel {
    final level = _attrs['header']?.value;
    return level is int ? 'H$level' : 'Aa';
  }

  String get _sizeLabel {
    final v = _attrs['size']?.value;
    return switch (v) {
      'small' => 'A−',
      'large' => 'A+',
      'huge' => 'A++',
      _ => 'A',
    };
  }

  String get _fontLabel {
    final v = _attrs['font']?.value;
    return switch (v) {
      'Literata' => 'Кн.',
      'Caveat' => 'Рук.',
      'PlayfairDisplay' => 'Ант.',
      _ => 'Aa',
    };
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final tokens = UiTokens(app.settings.style, p);
    final theme = Theme.of(context);
    final accent = Color(_doc.color);
    final glass = tokens.glass;
    final paper = glass
        ? (p.dark
              ? Color.lerp(p.surface, accent, 0.10)!
              : const Color(0xFFFFFFFF))
        : (p.dark
              ? const Color(0xFFF2EFDF)
              : Color.lerp(accent, const Color(0xFFFFFDF6), 0.76)!);
    final ink = glass
        ? (p.dark ? const Color(0xFFF4F8EC) : const Color(0xFF1B1E16))
        : const Color(0xFF1B1E16);
    final mutedInk = glass
        ? (p.dark ? const Color(0xFFB9C6A8) : const Color(0xFF5C6650))
        : const Color(0xFF5C6650);
    final styles = _quillStyles(context, ink, mutedInk);
    final plain = _quill.document.toPlainText();
    final words = plain.trim().isEmpty
        ? 0
        : plain.trim().split(RegExp(r'\s+')).length;
    final chars = plain.replaceAll('\n', '').length;
    final minutes = words == 0 ? 0 : (words / 180).ceil();

    final page = Container(
      decoration: BoxDecoration(
        color: glass ? null : paper,
        gradient: glass
            ? LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  paper.withValues(alpha: p.dark ? 0.70 : 0.74),
                  paper.withValues(alpha: p.dark ? 0.52 : 0.58),
                ],
              )
            : null,
        borderRadius: BorderRadius.circular(
          tokens.realistic ? 4 : tokens.radius + 4,
        ),
        border: Border.all(
          color: glass
              ? Colors.white.withValues(alpha: p.dark ? 0.22 : 0.70)
              : ink.withValues(alpha: 0.10),
        ),
        boxShadow: tokens.showShadows
            ? [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: glass ? 0.34 : (tokens.realistic ? 0.28 : 0.12),
                  ),
                  blurRadius: glass ? 30 : (tokens.realistic ? 26 : 16),
                  offset: Offset(0, glass ? 14 : (tokens.realistic ? 12 : 6)),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(
          tokens.realistic ? 4 : tokens.radius + 4,
        ),
        child: Column(
          children: [
            Container(height: 5, color: accent.withValues(alpha: 0.95)),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 0),
              child: Row(
                children: [
                  _TextToolButton(
                    icon: widget.embedded
                        ? Icons.close_rounded
                        : Icons.arrow_back_rounded,
                    tooltip: 'Назад',
                    onTap: () {
                      _saveTimer?.cancel();
                      _saveNow();
                      widget.onClose();
                    },
                  ),
                  const SizedBox(width: 6),
                  Text(
                    _saved ? 'Сохранено' : 'Сохраняю…',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: mutedInk.withValues(alpha: 0.75),
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  _TextToolButton(
                    icon: Icons.palette_outlined,
                    tooltip: 'Цвет',
                    onTap: () => _pickColor(context),
                  ),
                  _TextToolButton(
                    icon: _doc.pinned
                        ? Icons.push_pin_rounded
                        : Icons.push_pin_outlined,
                    tooltip: 'Закрепить',
                    onTap: () {
                      setState(
                        () => _doc = _doc.copyWith(pinned: !_doc.pinned),
                      );
                      _saveTimer?.cancel();
                      _saveTimer = Timer(
                        const Duration(milliseconds: 100),
                        _persist,
                      );
                    },
                  ),
                  _TextToolButton(
                    icon: Icons.copy_rounded,
                    tooltip: 'Копировать',
                    onTap: _copyPlain,
                  ),
                  PopupMenuButton<String>(
                    tooltip: 'Ещё',
                    icon: Icon(Icons.more_horiz_rounded, color: mutedInk),
                    onSelected: (v) {
                      if (v == 'duplicate') _duplicate();
                      if (v == 'delete') _delete();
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
                            'Удалить текст',
                            style: TextStyle(color: Color(0xFFB4544A)),
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(22, 2, 22, 0),
              child: TextField(
                controller: _title,
                cursorColor: ink,
                maxLines: 2,
                minLines: 1,
                textInputAction: TextInputAction.next,
                style: TextStyle(
                  fontFamily: 'PlayfairDisplay',
                  fontSize: 26,
                  fontWeight: FontWeight.w700,
                  height: 1.2,
                  color: ink,
                ),
                decoration: InputDecoration(
                  hintText: 'Заголовок текста',
                  hintStyle: TextStyle(
                    fontFamily: 'PlayfairDisplay',
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: ink.withValues(alpha: 0.28),
                  ),
                  filled: false,
                  border: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(vertical: 6),
                  isDense: true,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 2, 16, 6),
              child: Container(height: 1, color: ink.withValues(alpha: 0.10)),
            ),
            _buildToolbar(context, ink, mutedInk, accent),
            Container(height: 1, color: ink.withValues(alpha: 0.10)),
            Expanded(
              child: quill.QuillEditor.basic(
                controller: _quill,
                focusNode: _focus,
                config: quill.QuillEditorConfig(
                  placeholder: 'Начни печатать. Здесь можно всё: заголовки, списки, ссылки и цвет.',
                  padding: const EdgeInsets.fromLTRB(22, 14, 22, 18),
                  expands: true,
                  customStyles: styles,
                  textSelectionThemeData: fw.TextSelectionThemeData(
                    cursorColor: accent.withValues(alpha: 0.9),
                    selectionColor: accent.withValues(alpha: 0.30),
                    selectionHandleColor: accent,
                  ),
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.fromLTRB(20, 7, 20, 9),
              decoration: BoxDecoration(
                border: Border(
                  top: BorderSide(color: ink.withValues(alpha: 0.08)),
                ),
              ),
              child: Row(
                children: [
                  Text(
                    '$words слов',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: mutedInk,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Text(
                    '$chars символов',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: mutedInk.withValues(alpha: 0.75),
                    ),
                  ),
                  const Spacer(),
                  Text(
                    minutes == 0 ? 'чистый лист' : '≈ $minutes мин чтения',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: mutedInk.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    return page;
  }

  Future<void> _pickColor(BuildContext context) async {
    var chosen = _doc.color;
    final result = await showDialog<int>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          title: const Text('Цвет текста'),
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
    if (result != null) _setColor(result);
  }

  Widget _buildToolbar(
    BuildContext context,
    Color ink,
    Color mutedInk,
    Color accent,
  ) {
    Widget button(
      IconData icon, {
      required VoidCallback onTap,
      bool active = false,
      String? tip,
    }) {
      return _FormatButton(
        icon: icon,
        active: active,
        tooltip: tip,
        onTap: onTap,
        ink: ink,
        mutedInk: mutedInk,
        accent: accent,
      );
    }

    Widget divider() => _ToolDivider(color: ink.withValues(alpha: 0.10));

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 5, 10, 5),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.030),
        border: Border(
          top: BorderSide(color: ink.withValues(alpha: 0.08)),
          bottom: BorderSide(color: ink.withValues(alpha: 0.08)),
        ),
      ),
      child: Wrap(
        spacing: 2,
        runSpacing: 2,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          button(Icons.undo_rounded, tip: 'Отменить', onTap: _quill.undo),
          button(Icons.redo_rounded, tip: 'Повторить', onTap: _quill.redo),
          divider(),
          PopupMenuButton<int>(
            tooltip: 'Заголовок',
            padding: EdgeInsets.zero,
            onSelected: (v) => _setHeader(v == 0 ? null : v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 0, child: Text('Обычный текст')),
              PopupMenuItem(value: 1, child: Text('Заголовок 1')),
              PopupMenuItem(value: 2, child: Text('Заголовок 2')),
              PopupMenuItem(value: 3, child: Text('Заголовок 3')),
            ],
            child: SizedBox(
              width: 46,
              child: _ToolPill(label: _headerLabel, ink: ink),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Размер',
            padding: EdgeInsets.zero,
            onSelected: (v) => _setSize(v == 'normal' ? null : v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'normal', child: Text('Обычный')),
              PopupMenuItem(value: 'small', child: Text('Мелкий')),
              PopupMenuItem(value: 'large', child: Text('Крупный')),
              PopupMenuItem(value: 'huge', child: Text('Очень крупный')),
            ],
            child: SizedBox(
              width: 46,
              child: _ToolPill(label: _sizeLabel, ink: ink),
            ),
          ),
          PopupMenuButton<String>(
            tooltip: 'Шрифт',
            padding: EdgeInsets.zero,
            onSelected: (v) => _setFont(v == 'default' ? null : v),
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'default', child: Text('Основной')),
              PopupMenuItem(
                value: 'Literata',
                child: Text(
                  'Книжный',
                  style: TextStyle(fontFamily: 'Literata'),
                ),
              ),
              PopupMenuItem(
                value: 'Caveat',
                child: Text(
                  'Рукописный',
                  style: TextStyle(fontFamily: 'Caveat'),
                ),
              ),
              PopupMenuItem(
                value: 'PlayfairDisplay',
                child: Text(
                  'Антиква',
                  style: TextStyle(fontFamily: 'PlayfairDisplay'),
                ),
              ),
            ],
            child: SizedBox(
              width: 56,
              child: _ToolPill(label: _fontLabel, ink: ink),
            ),
          ),
          divider(),
          button(
            Icons.format_bold_rounded,
            tip: 'Жирный',
            active: _active(quill.Attribute.bold),
            onTap: () => _toggle(quill.Attribute.bold),
          ),
          button(
            Icons.format_italic_rounded,
            tip: 'Курсив',
            active: _active(quill.Attribute.italic),
            onTap: () => _toggle(quill.Attribute.italic),
          ),
          button(
            Icons.format_underline_rounded,
            tip: 'Подчёркнутый',
            active: _active(quill.Attribute.underline),
            onTap: () => _toggle(quill.Attribute.underline),
          ),
          button(
            Icons.format_strikethrough_rounded,
            tip: 'Зачёркнутый',
            active: _active(quill.Attribute.strikeThrough),
            onTap: () => _toggle(quill.Attribute.strikeThrough),
          ),
          _ColorMenuButton(
            icon: Icons.format_color_text_rounded,
            tooltip: 'Цвет текста',
            ink: ink,
            mutedInk: mutedInk,
            accent: accent,
            onSelected: _formatColor,
          ),
          _ColorMenuButton(
            icon: Icons.format_color_fill_rounded,
            tooltip: 'Выделение',
            ink: ink,
            mutedInk: mutedInk,
            accent: accent,
            onSelected: _formatBackground,
            filled: true,
          ),
          divider(),
          button(
            Icons.format_align_left_rounded,
            tip: 'По левому краю',
            active: _active(quill.Attribute.leftAlignment),
            onTap: () => _toggle(quill.Attribute.leftAlignment),
          ),
          button(
            Icons.format_align_center_rounded,
            tip: 'По центру',
            active: _active(quill.Attribute.centerAlignment),
            onTap: () => _toggle(quill.Attribute.centerAlignment),
          ),
          button(
            Icons.format_align_right_rounded,
            tip: 'По правому краю',
            active: _active(quill.Attribute.rightAlignment),
            onTap: () => _toggle(quill.Attribute.rightAlignment),
          ),
          button(
            Icons.format_align_justify_rounded,
            tip: 'По ширине',
            active: _active(quill.Attribute.justifyAlignment),
            onTap: () => _toggle(quill.Attribute.justifyAlignment),
          ),
          divider(),
          button(
            Icons.format_list_bulleted_rounded,
            tip: 'Список',
            active: _active(quill.Attribute.ul),
            onTap: () => _toggle(quill.Attribute.ul),
          ),
          button(
            Icons.format_list_numbered_rounded,
            tip: 'Нумерованный список',
            active: _active(quill.Attribute.ol),
            onTap: () => _toggle(quill.Attribute.ol),
          ),
          button(
            Icons.checklist_rounded,
            tip: 'Чек-лист',
            active: _active(quill.Attribute.checked),
            onTap: () => _toggle(quill.Attribute.checked),
          ),
          button(
            Icons.format_quote_rounded,
            tip: 'Цитата',
            active: _active(quill.Attribute.blockQuote),
            onTap: () => _toggle(quill.Attribute.blockQuote),
          ),
          button(
            Icons.code_rounded,
            tip: 'Код',
            active: _active(quill.Attribute.codeBlock),
            onTap: () => _toggle(quill.Attribute.codeBlock),
          ),
          divider(),
          button(Icons.link_rounded, tip: 'Ссылка', onTap: _insertLink),
          button(
            Icons.format_clear_rounded,
            tip: 'Очистить формат',
            onTap: _clearFormat,
          ),
        ],
      ),
    );
  }

  quill.DefaultStyles _quillStyles(
    BuildContext context,
    Color ink,
    Color mutedInk,
  ) {
    final base = quill.DefaultStyles.getInstance(context);
    final paragraph = TextStyle(
      fontFamily: 'Literata',
      fontSize: 16,
      height: 1.6,
      color: ink,
    );
    quill.DefaultTextBlockStyle block(
      TextStyle style, {
      double top = 0,
      double bottom = 0,
    }) {
      return quill.DefaultTextBlockStyle(
        style,
        const quill.HorizontalSpacing(0, 0),
        quill.VerticalSpacing(top, bottom),
        const quill.VerticalSpacing(0, 0),
        null,
      );
    }

    return base.merge(
      quill.DefaultStyles(
        paragraph: block(paragraph),
        h1: block(
          TextStyle(
            fontFamily: 'PlayfairDisplay',
            fontSize: 34,
            height: 1.2,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
          top: 14,
          bottom: 4,
        ),
        h2: block(
          TextStyle(
            fontFamily: 'PlayfairDisplay',
            fontSize: 27,
            height: 1.25,
            fontWeight: FontWeight.w700,
            color: ink,
          ),
          top: 12,
          bottom: 3,
        ),
        h3: block(
          TextStyle(
            fontFamily: 'Nunito',
            fontSize: 21,
            height: 1.3,
            fontWeight: FontWeight.w800,
            color: ink,
          ),
          top: 10,
          bottom: 2,
        ),
        quote: block(
          TextStyle(
            fontFamily: 'Literata',
            fontSize: 16,
            height: 1.6,
            fontStyle: FontStyle.italic,
            color: mutedInk,
          ),
        ),
        lists: quill.DefaultListBlockStyle(
          paragraph,
          const quill.HorizontalSpacing(0, 0),
          const quill.VerticalSpacing(0, 0),
          const quill.VerticalSpacing(0, 0),
          null,
          null,
        ),
      ),
    );
  }
}

class _FormatButton extends StatelessWidget {
  const _FormatButton({
    required this.icon,
    required this.active,
    required this.ink,
    required this.mutedInk,
    required this.accent,
    required this.onTap,
    this.tooltip,
  });

  final IconData icon;
  final bool active;
  final Color ink;
  final Color mutedInk;
  final Color accent;
  final VoidCallback onTap;
  final String? tooltip;

  @override
  Widget build(BuildContext context) {
    final child = Material(
      color: active ? accent.withValues(alpha: 0.16) : Colors.transparent,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        onTap: onTap,
        child: SizedBox(
          width: 30,
          height: 30,
          child: Icon(icon, size: 18, color: active ? accent : mutedInk),
        ),
      ),
    );
    return tooltip == null ? child : Tooltip(message: tooltip!, child: child);
  }
}

class _ToolPill extends StatelessWidget {
  const _ToolPill({required this.label, required this.ink});

  final String label;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 30,
      padding: const EdgeInsets.symmetric(horizontal: 4),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: ink.withValues(alpha: 0.12)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: Theme.of(context).textTheme.labelLarge?.copyWith(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: ink.withValues(alpha: 0.72),
        ),
      ),
    );
  }
}

class _ToolDivider extends StatelessWidget {
  const _ToolDivider({required this.color});

  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 1,
      height: 20,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      color: color,
    );
  }
}

class _ColorMenuButton extends StatelessWidget {
  const _ColorMenuButton({
    required this.icon,
    required this.tooltip,
    required this.ink,
    required this.mutedInk,
    required this.accent,
    required this.onSelected,
    this.filled = false,
  });

  final IconData icon;
  final String tooltip;
  final Color ink;
  final Color mutedInk;
  final Color accent;
  final ValueChanged<Color?> onSelected;
  final bool filled;

  static const _colors = <Color>[
    Color(0xFF1B1E16),
    Color(0xFF4F7A2A),
    Color(0xFF7FB03E),
    Color(0xFFB58A5B),
    Color(0xFFB4544A),
    Color(0xFF3D6B8A),
    Color(0xFF7A4A8A),
    Color(0xFFF6F2DA),
  ];

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<int>(
      tooltip: tooltip,
      onSelected: (v) => onSelected(v < 0 ? null : Color(v)),
      itemBuilder: (_) => [
        const PopupMenuItem<int>(value: -1, child: Text('По умолчанию')),
        for (final c in _colors)
          PopupMenuItem<int>(
            value: c.toARGB32(),
            child: Row(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    color: c,
                    shape: BoxShape.circle,
                    border: Border.all(color: ink.withValues(alpha: 0.18)),
                  ),
                ),
                const SizedBox(width: 10),
                Text(filled ? 'Выделение' : 'Текст'),
              ],
            ),
          ),
      ],
      child: SizedBox(
        width: 30,
        height: 30,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Icon(icon, size: 18, color: mutedInk),
            Positioned(
              bottom: 3,
              child: Container(
                width: 15,
                height: 3,
                decoration: BoxDecoration(
                  color: accent,
                  borderRadius: BorderRadius.circular(99),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TextToolButton extends StatelessWidget {
  const _TextToolButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(9),
        child: InkWell(
          borderRadius: BorderRadius.circular(9),
          onTap: onTap,
          child: SizedBox(
            width: 34,
            height: 34,
            child: Icon(
              icon,
              size: 19,
              color: Theme.of(context).colorScheme.onSurfaceVariant,
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> openTextEditor(BuildContext context, TextDoc doc) async {
  await Navigator.of(context).push(
    PageRouteBuilder(
      pageBuilder: (context, animation, secondary) => TextEditorScreen(
        doc: doc,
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
