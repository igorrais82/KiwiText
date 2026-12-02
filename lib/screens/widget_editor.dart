import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/widget_service.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import '../widgets/common.dart';
import '../widgets/formatters.dart';
import '../widgets/widget_preview_card.dart';

Future<void> showWidgetEditor(BuildContext context, WidgetKind kind) async {
  final messenger = ScaffoldMessenger.of(context);
  final existing = AppScope.of(context).widgetForKind(kind);
  final result = await showDialog<_WidgetResult>(
    context: context,
    builder: (_) => _WidgetEditor(kind: kind, existing: existing),
  );
  if (result == null || !context.mounted) return;
  if (result.deleted) {
    messenger.showSnackBar(
      SnackBar(content: Text('Виджет «${kind.label}» удалён')),
    );
    return;
  }
  if (result.installed) {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          result.updated
              ? 'Виджет «${kind.label}» обновлён'
              : 'Виджет «${kind.label}» добавлен на рабочий стол',
        ),
      ),
    );
  } else {
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          WidgetService.isSupported
              ? 'Лончер не разрешил добавить виджет. Попробуйте ещё раз.'
              : 'Виджет сохранён. Добавление на домашний экран доступно в Android-версии.',
        ),
      ),
    );
  }
}

class _WidgetResult {
  const _WidgetResult({
    this.installed = false,
    this.updated = false,
    this.deleted = false,
  });

  final bool installed;
  final bool updated;
  final bool deleted;
}

class _WidgetEditor extends StatefulWidget {
  const _WidgetEditor({required this.kind, this.existing});

  final WidgetKind kind;
  final WidgetConfig? existing;

  @override
  State<_WidgetEditor> createState() => _WidgetEditorState();
}

class _WidgetEditorState extends State<_WidgetEditor> {
  late final TextEditingController _title;
  late WidgetStyle _style;
  late int _color;
  late String _imageId;
  String? _imageData;
  late bool _showCount;
  String? _itemId;
  bool _pickedDefault = false;
  WidgetConfig? get _existing => widget.existing;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(
      text: _existing?.title ?? widget.kind.defaultTitle,
    );
    _style = _existing?.style ?? WidgetStyle.glass;
    _color = _existing?.color ?? kNoteColors[1];
    _imageId = _existing?.imageId ?? 'kiwi';
    _imageData = _existing?.imageData;
    _showCount = _existing?.showCount ?? true;
    _itemId = _existing?.itemId;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_pickedDefault) return;
    _pickedDefault = true;
    final items = _items(AppScope.of(context));
    if (_itemId == null && items.isNotEmpty) _itemId = items.first.id;
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  List<WidgetLine> _items(AppState app) {
    return switch (widget.kind) {
      WidgetKind.notes =>
        app.sortedNotes
            .map((n) => WidgetLine(n.title, n.preview, n.color, id: n.id))
            .toList(),
      WidgetKind.texts =>
        app.sortedTexts
            .map((t) => WidgetLine(t.title, t.preview, t.color, id: t.id))
            .toList(),
      WidgetKind.reminders =>
        app.sortedReminders
            .map(
              (r) => WidgetLine(
                r.title,
                relativeReminder(r.dateTime),
                r.color,
                id: r.id,
              ),
            )
            .toList(),
    };
  }

  List<WidgetLine> _lines(AppState app) => _items(app);

  int _count(AppState app) => switch (widget.kind) {
    WidgetKind.notes => app.notes.length,
    WidgetKind.texts => app.texts.length,
    WidgetKind.reminders => app.upcomingReminders.length,
  };

  WidgetConfig _config() => WidgetConfig(
    id: _existing?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
    kind: widget.kind,
    title: _title.text.trim().isEmpty
        ? widget.kind.defaultTitle
        : _title.text.trim(),
    color: _color,
    style: _style,
    imageId: _imageId,
    imageData: _imageId == 'custom' ? _imageData : null,
    showCount: _showCount,
    itemId: _itemId,
    createdAt: _existing?.createdAt ?? DateTime.now(),
  );

  Future<void> _pickImage() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Картинка для виджета',
      type: FileType.image,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 1.2 * 1024 * 1024) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Картинка слишком большая. Максимум 1,2 МБ'),
        ),
      );
      return;
    }
    setState(() {
      _imageId = 'custom';
      _imageData = base64Encode(bytes);
    });
  }

  Future<void> _save() async {
    if (_busy) return;
    setState(() => _busy = true);
    final app = AppScope.of(context);
    final config = _config();
    app.saveWidget(config);
    final installed = await WidgetService.install(
      config: config,
      lines: _lines(app),
      count: _count(app),
      context: context,
    );
    if (!mounted) return;
    Navigator.pop(
      context,
      _WidgetResult(installed: installed, updated: _existing != null),
    );
  }

  Future<void> _delete() async {
    final config = _existing;
    if (config == null) return;
    final ok = await KiwiConfirmDialog.show(
      context,
      title: 'Удалить виджет?',
      message:
          'Виджет «${widget.kind.label}» исчезнет из приложения. '
          'С домашнего экрана его можно убрать вручную.',
    );
    if (!ok || !mounted) return;
    final app = AppScope.of(context);
    app.deleteWidget(config.id);
    await WidgetService.remove(widget.kind);
    if (!mounted) return;
    Navigator.pop(context, const _WidgetResult(deleted: true));
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final theme = Theme.of(context);
    final lines = _lines(app);
    final items = lines;
    final previewConfig = _config();

    return Dialog(
      backgroundColor: p.surface,
      insetPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(26)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520, maxHeight: 760),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 16, 18, 18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'Виджет · ${widget.kind.label}',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Center(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(26),
                  child: SizedBox(
                    width: 300,
                    height: 180,
                    child: FittedBox(
                      child: WidgetPreviewCard(
                        config: previewConfig,
                        lines: lines,
                        count: _count(app),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _title,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Заголовок',
                  isDense: true,
                ),
              ),
              const SizedBox(height: 14),
              Text('Что показывать', style: theme.textTheme.labelMedium),
              const SizedBox(height: 7),
              if (items.isEmpty)
                Text(
                  'Пока нет ${switch (widget.kind) {
                    WidgetKind.notes => 'заметок',
                    WidgetKind.texts => 'текстов',
                    WidgetKind.reminders => 'напоминаний',
                  }}. Создай первый элемент — и он появится здесь.',
                  style: theme.textTheme.bodySmall?.copyWith(color: p.muted),
                )
              else
                DropdownButtonFormField<String>(
                  initialValue: items.any((item) => item.id == _itemId)
                      ? _itemId
                      : items.first.id,
                  isExpanded: true,
                  decoration: const InputDecoration(
                    isDense: true,
                    prefixIcon: Icon(Icons.push_pin_outlined, size: 19),
                  ),
                  items: [
                    for (final item in items)
                      DropdownMenuItem(
                        value: item.id,
                        child: Text(
                          item.title.trim().isEmpty
                              ? 'Без названия · ${item.subtitle}'
                              : item.title.trim(),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                  ],
                  onChanged: (value) => setState(() => _itemId = value),
                ),
              const SizedBox(height: 14),
              Text('Стиль', style: theme.textTheme.labelMedium),
              const SizedBox(height: 7),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final s in WidgetStyle.values)
                    ChoiceChip(
                      selected: _style == s,
                      onSelected: (_) => setState(() => _style = s),
                      label: Text(s.label),
                    ),
                ],
              ),
              const SizedBox(height: 14),
              Text('Цвет', style: theme.textTheme.labelMedium),
              const SizedBox(height: 8),
              KiwiColorPicker(
                selected: _color,
                onSelected: (c) => setState(() => _color = c),
                compact: true,
              ),
              const SizedBox(height: 14),
              Text('Картинка', style: theme.textTheme.labelMedium),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  _ImageChoice(
                    label: 'Нет',
                    selected: _imageId == 'none',
                    onTap: () => setState(() => _imageId = 'none'),
                    child: const Icon(Icons.block_rounded, size: 18),
                  ),
                  _ImageChoice(
                    label: 'Киви',
                    selected: _imageId == 'kiwi',
                    onTap: () => setState(() => _imageId = 'kiwi'),
                    child: Image.asset(
                      'assets/images/kiwi_badge.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                  _ImageChoice(
                    label: 'Иконка',
                    selected: _imageId == 'icon',
                    onTap: () => setState(() => _imageId = 'icon'),
                    child: Image.asset(
                      'assets/images/kiwi_icon.png',
                      fit: BoxFit.cover,
                    ),
                  ),
                  _ImageChoice(
                    label: 'Своя',
                    selected: _imageId == 'custom' && _imageData != null,
                    onTap: _pickImage,
                    child: _imageData == null
                        ? const Icon(
                            Icons.add_photo_alternate_outlined,
                            size: 18,
                          )
                        : Image.memory(
                            base64Decode(_imageData!),
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => const Icon(
                              Icons.broken_image_outlined,
                              size: 18,
                            ),
                          ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              SwitchListTile.adaptive(
                contentPadding: EdgeInsets.zero,
                value: _showCount,
                onChanged: (v) => setState(() => _showCount = v),
                title: const Text('Показывать количество'),
              ),
              const SizedBox(height: 8),
              FilledButton.icon(
                onPressed: _busy ? null : _save,
                icon: _busy
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.widgets_rounded, size: 19),
                label: Text(
                  _existing == null
                      ? 'Добавить на рабочий стол'
                      : 'Обновить виджет',
                ),
              ),
              if (_existing != null) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  onPressed: _busy ? null : _delete,
                  icon: const Icon(Icons.delete_outline_rounded, size: 18),
                  label: const Text('Удалить виджет'),
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFB4544A),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _ImageChoice extends StatelessWidget {
  const _ImageChoice({
    required this.label,
    required this.selected,
    required this.onTap,
    required this.child,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final p = KiwiPalette.of(AppScope.of(context).settings);
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        width: 62,
        padding: const EdgeInsets.fromLTRB(6, 5, 6, 4),
        decoration: BoxDecoration(
          color: selected ? p.accentSoft : p.surfaceAlt.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? p.accent : p.outline,
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(width: 34, height: 34, child: child),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              maxLines: 1,
              style: theme.textTheme.labelSmall?.copyWith(fontSize: 9),
            ),
          ],
        ),
      ),
    );
  }
}
