import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart' as fw show TextSelectionThemeData;
import 'package:flutter/services.dart';
import 'package:flutter_quill/flutter_quill.dart' as quill;
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/audio_note_service.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import '../widgets/audio_note_player.dart';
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
  late final quill.QuillController _quill;
  final FocusNode _contentFocus = FocusNode();
  Timer? _saveTimer;
  Timer? _recordTicker;
  bool _recording = false;
  Duration _recordElapsed = Duration.zero;
  bool _saved = true;
  AppState? _app;

  @override
  void initState() {
    super.initState();
    _quill = quill.QuillController(
      document: _documentFromNote(widget.note),
      selection: const TextSelection.collapsed(offset: 0),
    );
    _title.addListener(_scheduleSave);
    _quill.addListener(_onQuillChanged);
  }

  quill.Document _documentFromNote(Note note) {
    final raw = note.deltaJson;
    if (raw != null && raw.trim().isNotEmpty) {
      try {
        return quill.Document.fromJson(jsonDecode(raw) as List);
      } catch (_) {
        // Ниже соберём документ из обычного текста.
      }
    }
    final document = quill.Document();
    if (note.content.isNotEmpty) document.insert(0, note.content);
    return document;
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
    _recordTicker?.cancel();
    if (_recording) AudioNoteService.instance.cancel();
    if (_app != null) {
      _note = _note.copyWith(
        title: _title.text,
        content: _note.isAudio ? _note.content : _plainText(),
        deltaJson: _note.isAudio
            ? _note.deltaJson
            : jsonEncode(_quill.document.toDelta().toJson()),
      );
      _app!.updateNote(_note);
    }
    _title.dispose();
    _quill.dispose();
    _contentFocus.dispose();
    super.dispose();
  }

  String _plainText() {
    final text = _quill.document.toPlainText();
    return text.endsWith('\n') ? text.substring(0, text.length - 1) : text;
  }

  void _scheduleSave() {
    _saveTimer?.cancel();
    if (_saved) setState(() => _saved = false);
    _saveTimer = Timer(const Duration(milliseconds: 450), _flush);
  }

  void _flush() {
    final app = _app;
    if (app == null) return;
    _note = _note.copyWith(
      title: _title.text,
      content: _note.isAudio ? _note.content : _plainText(),
      deltaJson: _note.isAudio
          ? _note.deltaJson
          : jsonEncode(_quill.document.toDelta().toJson()),
    );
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

  void _insertText(String text) {
    final selection = _quill.selection;
    final index = selection.isValid
        ? selection.start
        : (_quill.document.length - 1).clamp(0, _quill.document.length);
    _quill.document.insert(index, text);
    _quill.updateSelection(
      TextSelection.collapsed(offset: index + text.length),
      quill.ChangeSource.local,
    );
    _contentFocus.requestFocus();
  }

  Map<String, quill.Attribute> get _attrs =>
      _quill.getSelectionStyle().attributes;

  bool _active(quill.Attribute attr) {
    final current = _attrs[attr.key];
    if (current == null) return false;
    if (attr.key == 'list') return current.value == attr.value;
    if (attr.key == 'background') return true;
    return true;
  }

  void _toggle(quill.Attribute attr) {
    final active = _active(attr);
    _quill.skipRequestKeyboard = !attr.isInline;
    _quill.formatSelection(active ? quill.Attribute.clone(attr, null) : attr);
  }

  void _toggleChecklist() {
    final current = _attrs['list']?.value;
    _quill.skipRequestKeyboard = true;
    if (current == 'checked' || current == 'unchecked') {
      _quill.formatSelection(quill.Attribute.clone(quill.Attribute.list, null));
    } else {
      _quill.formatSelection(quill.Attribute.unchecked);
    }
  }

  void _applyHighlight() {
    final current = _attrs['background'];
    _quill.formatSelection(
      current == null
          ? quill.Attribute.clone(quill.Attribute.background, '#FFE59E')
          : quill.Attribute.clone(quill.Attribute.background, null),
    );
  }

  void _clearFormat() {
    for (final attr in <quill.Attribute>[
      quill.Attribute.bold,
      quill.Attribute.italic,
      quill.Attribute.underline,
      quill.Attribute.strikeThrough,
      quill.Attribute.background,
      quill.Attribute.color,
      quill.Attribute.list,
    ]) {
      _quill.formatSelection(quill.Attribute.clone(attr, null));
    }
  }

  String _formatClock(Duration value) {
    final m = value.inMinutes;
    final s = value.inSeconds % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  Future<void> _startRecording() async {
    final error = await AudioNoteService.instance.start();
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    setState(() {
      _recording = true;
      _recordElapsed = Duration.zero;
    });
    _recordTicker?.cancel();
    _recordTicker = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() => _recordElapsed = AudioNoteService.instance.elapsed);
      if (_recordElapsed.inMinutes >= 3) _stopRecording();
    });
  }

  Future<void> _stopRecording() async {
    _recordTicker?.cancel();
    _recordTicker = null;
    final recording = await AudioNoteService.instance.stop();
    if (!mounted) return;
    setState(() {
      _recording = false;
      _recordElapsed = Duration.zero;
    });
    if (recording == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Запись не сохранилась. Попробуй ещё раз'),
        ),
      );
      return;
    }
    if (recording.size > 2400000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Запись слишком длинная. Максимум — около 3 минут'),
        ),
      );
      return;
    }
    _setNote(
      _note.copyWith(
        audioData: base64Encode(recording.bytes),
        audioDurationMs: recording.durationMs,
        kind: NoteKind.audio,
      ),
    );
  }

  void _deleteRecording() {
    _setNote(_note.copyWith(clearAudio: true));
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
    final plain = _plainText();
    doc.deltaJson = jsonEncode([
      {'insert': plain.isEmpty ? '${_note.title}\n' : '$plain\n'},
    ]);
    doc.plainText = plain;
    app.updateText(doc);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Заметка сохранена во вкладке «Тексты»')),
    );
  }

  void _copy() {
    final text = _note.isAudio ? _note.preview : _plainText();
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('Текст скопирован')));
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
    final styles = _quillStyles(context, ink);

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
                        if (!_note.isAudio) ...[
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
                            active: _active(quill.Attribute.bold),
                            tooltip: 'Жирный',
                            onTap: () => _toggle(quill.Attribute.bold),
                          ),
                          _ToolButton(
                            icon: Icons.format_italic_rounded,
                            ink: ink,
                            active: _active(quill.Attribute.italic),
                            tooltip: 'Курсив',
                            onTap: () => _toggle(quill.Attribute.italic),
                          ),
                        ] else
                          Padding(
                            padding: const EdgeInsets.symmetric(vertical: 6),
                            child: Text(
                              'Голосовая заметка',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: ink.withValues(alpha: 0.65),
                                fontWeight: FontWeight.w800,
                              ),
                            ),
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
          if (_note.isAudio)
            Expanded(child: _buildAudioPane(context, ink, tokens, p))
          else ...[
            Expanded(
              child: quill.QuillEditor.basic(
                controller: _quill,
                focusNode: _contentFocus,
                config: quill.QuillEditorConfig(
                  placeholder: 'Пиши здесь. Всё остальное подождёт…',
                  padding: const EdgeInsets.fromLTRB(18, 12, 18, 8),
                  expands: true,
                  checkBoxReadOnly: false,
                  customStyles: styles,
                  textSelectionThemeData: fw.TextSelectionThemeData(
                    cursorColor: ink,
                    selectionColor: ink.withValues(alpha: 0.22),
                    selectionHandleColor: ink,
                  ),
                ),
              ),
            ),
            _buildTools(context, ink, p, tokens),
          ],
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
      fit: StackFit.expand,
      children: [Positioned.fill(child: card)],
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

  Widget _buildAudioPane(
    BuildContext context,
    Color ink,
    UiTokens tokens,
    KiwiPalette p,
  ) {
    final theme = Theme.of(context);
    final hasAudio = _note.hasAudio;
    final display = _recording
        ? _recordElapsed
        : Duration(milliseconds: _note.audioDurationMs);
    final recordingColor = const Color(0xFFB4544A);

    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(18, 20, 18, 18),
      child: Column(
        children: [
          GestureDetector(
            onTap: _recording ? _stopRecording : _startRecording,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              width: 112,
              height: 112,
              decoration: BoxDecoration(
                color: _recording
                    ? recordingColor
                    : ink.withValues(alpha: 0.10),
                shape: BoxShape.circle,
                border: Border.all(
                  color: _recording
                      ? Colors.white.withValues(alpha: 0.55)
                      : ink.withValues(alpha: 0.18),
                  width: 2,
                ),
                boxShadow: [
                  BoxShadow(
                    color: (_recording ? recordingColor : ink).withValues(
                      alpha: _recording ? 0.38 : 0.10,
                    ),
                    blurRadius: _recording ? 26 : 14,
                    offset: const Offset(0, 8),
                  ),
                ],
              ),
              child: Icon(
                _recording ? Icons.stop_rounded : Icons.mic_rounded,
                size: 46,
                color: _recording ? Colors.white : ink,
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _recording
                ? 'Идёт запись · ${_formatClock(display)}'
                : hasAudio
                ? 'Запись готова · ${_formatClock(display)}'
                : 'Запиши голосовую заметку',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleMedium?.copyWith(
              color: ink,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            _recording
                ? 'До 3 минут. Нажми ещё раз, чтобы остановиться.'
                : 'Звук сохранится внутри заметки и будет доступен офлайн.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: ink.withValues(alpha: 0.62),
            ),
          ),
          if (hasAudio && !_recording) ...[
            const SizedBox(height: 20),
            AudioNotePlayer(
              key: ValueKey(_note.audioData?.length),
              data: _note.audioData!,
              durationMs: _note.audioDurationMs,
              accent: p.accent,
              ink: ink,
            ),
          ],
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _recording
                      ? _stopRecording
                      : (_note.isAudio ? _startRecording : null),
                  icon: Icon(
                    _recording ? Icons.stop_rounded : Icons.mic_rounded,
                    size: 19,
                  ),
                  label: Text(
                    _recording
                        ? 'Остановить'
                        : (hasAudio ? 'Перезаписать' : 'Записать'),
                  ),
                ),
              ),
              if (hasAudio && !_recording) ...[
                const SizedBox(width: 10),
                IconButton.outlined(
                  tooltip: 'Удалить запись',
                  onPressed: _deleteRecording,
                  icon: const Icon(Icons.delete_outline_rounded, size: 20),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  quill.DefaultStyles _quillStyles(BuildContext context, Color ink) {
    final base = quill.DefaultStyles.getInstance(context);
    final paragraph = TextStyle(
      fontFamily: _note.font.family,
      fontSize: _note.fontSize,
      height: 1.55,
      color: ink,
      fontWeight: _note.bold ? FontWeight.w700 : FontWeight.w400,
      fontStyle: _note.italic ? FontStyle.italic : FontStyle.normal,
    );
    return base.merge(
      quill.DefaultStyles(
        paragraph: quill.DefaultTextBlockStyle(
          paragraph,
          const quill.HorizontalSpacing(0, 0),
          const quill.VerticalSpacing(2, 2),
          const quill.VerticalSpacing(0, 0),
          null,
        ),
        lists: quill.DefaultListBlockStyle(
          paragraph,
          const quill.HorizontalSpacing(0, 0),
          const quill.VerticalSpacing(2, 2),
          const quill.VerticalSpacing(0, 0),
          null,
          null,
        ),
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
    final listValue = _attrs['list']?.value;
    final checklistActive = listValue == 'checked' || listValue == 'unchecked';
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 5, 12, 7),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.035),
        border: Border(top: BorderSide(color: ink.withValues(alpha: 0.09))),
      ),
      child: Row(
        children: [
          _ToolButton(
            icon: Icons.format_list_bulleted_rounded,
            ink: ink,
            active: _active(quill.Attribute.ul),
            tooltip: 'Список',
            onTap: () => _toggle(quill.Attribute.ul),
          ),
          _ToolButton(
            icon: Icons.format_list_numbered_rounded,
            ink: ink,
            active: _active(quill.Attribute.ol),
            tooltip: 'Нумерованный список',
            onTap: () => _toggle(quill.Attribute.ol),
          ),
          _ToolButton(
            icon: Icons.checklist_rounded,
            ink: ink,
            active: checklistActive,
            tooltip: 'Чек-лист',
            onTap: _toggleChecklist,
          ),
          _ToolButton(
            icon: Icons.highlight_rounded,
            ink: ink,
            active: _attrs['background'] != null,
            tooltip: 'Выделение',
            onTap: _applyHighlight,
          ),
          _ToolButton(
            icon: Icons.format_clear_rounded,
            ink: ink,
            tooltip: 'Убрать формат',
            onTap: _clearFormat,
          ),
          _ToolButton(
            icon: Icons.calendar_today_outlined,
            ink: ink,
            tooltip: 'Дата',
            onTap: () {
              final now = DateTime.now();
              _insertText(
                '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')}.${now.year}',
              );
            },
          ),
          _ToolButton(
            icon: Icons.horizontal_rule_rounded,
            ink: ink,
            tooltip: 'Разделитель',
            onTap: () => _insertText('\n— — —\n'),
          ),
          const Spacer(),
          if (tokens.showWordCount || tokens.detailed)
            Text(
              '${_plainText().trim().isEmpty ? 0 : _plainText().trim().split(RegExp(r'\s+')).length} слов',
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
            width: 340,
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  KiwiColorPicker(
                    selected: chosen,
                    onSelected: (c) => setState(() => chosen = c),
                  ),
                  const SizedBox(height: 16),
                  KiwiColorMeaningField(color: chosen, compact: true),
                ],
              ),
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
