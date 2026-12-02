import 'dart:async';
import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import '../widgets/common.dart';
import '../widgets/formatters.dart';

class ReminderEditorScreen extends StatelessWidget {
  const ReminderEditorScreen({
    super.key,
    required this.reminder,
    required this.onClose,
    this.embedded = false,
  });

  final Reminder reminder;
  final VoidCallback onClose;
  final bool embedded;

  @override
  Widget build(BuildContext context) {
    final panel = ReminderEditorPanel(
      key: ValueKey(reminder.id),
      reminder: reminder,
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

class ReminderEditorPanel extends StatefulWidget {
  const ReminderEditorPanel({
    super.key,
    required this.reminder,
    required this.onClose,
    required this.embedded,
  });

  final Reminder reminder;
  final VoidCallback onClose;
  final bool embedded;

  @override
  State<ReminderEditorPanel> createState() => _ReminderEditorPanelState();
}

class _ReminderEditorPanelState extends State<ReminderEditorPanel> {
  late Reminder _reminder = widget.reminder;
  late final TextEditingController _title = TextEditingController(
    text: widget.reminder.title,
  );
  late final TextEditingController _desc = TextEditingController(
    text: widget.reminder.description,
  );
  Timer? _timer;
  bool _saved = true;
  AppState? _app;

  @override
  void initState() {
    super.initState();
    _title.addListener(_schedule);
    _desc.addListener(_schedule);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
  }

  @override
  void dispose() {
    _timer?.cancel();
    if (_app != null) _saveNow();
    SoundService.instance.stop();
    _title.dispose();
    _desc.dispose();
    super.dispose();
  }

  void _schedule() {
    _timer?.cancel();
    if (_saved) setState(() => _saved = false);
    _timer = Timer(const Duration(milliseconds: 400), _saveNow);
  }

  void _saveNow() {
    final app = _app;
    if (app == null) return;
    _reminder = _reminder.copyWith(title: _title.text, description: _desc.text);
    app.updateReminder(_reminder);
    if (mounted && !_saved) setState(() => _saved = true);
  }

  void _set(Reminder next) {
    setState(() {
      _reminder = next;
      _saved = false;
    });
    _timer?.cancel();
    _timer = Timer(const Duration(milliseconds: 120), _saveNow);
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _reminder.dateTime,
      firstDate: DateTime(DateTime.now().year - 1),
      lastDate: DateTime(DateTime.now().year + 10),
      helpText: 'День напоминания',
      cancelText: 'Отмена',
      confirmText: 'Выбрать',
    );
    if (picked == null) return;
    _set(
      _reminder.copyWith(
        dateTime: DateTime(
          picked.year,
          picked.month,
          picked.day,
          _reminder.dateTime.hour,
          _reminder.dateTime.minute,
        ),
      ),
    );
  }

  Future<void> _pickTime() async {
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_reminder.dateTime),
      helpText: 'Время напоминания',
      cancelText: 'Отмена',
      confirmText: 'Выбрать',
      builder: (context, child) {
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: true),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
    if (picked == null) return;
    _set(
      _reminder.copyWith(
        dateTime: DateTime(
          _reminder.dateTime.year,
          _reminder.dateTime.month,
          _reminder.dateTime.day,
          picked.hour,
          picked.minute,
        ),
      ),
    );
  }

  Future<void> _pickCustomSound() async {
    final file = await FilePicker.pickFile(
      dialogTitle: 'Выберите звук напоминания',
      type: FileType.audio,
    );
    if (file == null) return;
    final bytes = await file.readAsBytes();
    if (bytes.length > 1.5 * 1024 * 1024) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Файл слишком большой. Максимум 1,5 МБ'),
          ),
        );
      }
      return;
    }
    final data = base64Encode(bytes);
    _set(
      _reminder.copyWith(
        soundId: 'custom',
        customSoundData: data,
        customSoundName: file.name,
      ),
    );
    SoundService.instance.preview(soundId: 'custom', customData: data);
  }

  void _selectSound(ReminderSound sound) {
    _set(_reminder.copyWith(soundId: sound.id, clearCustomSound: true));
    SoundService.instance.preview(soundId: sound.id);
  }

  Future<void> _delete() async {
    final ok = await KiwiConfirmDialog.show(
      context,
      title: 'Удалить напоминание?',
      message: _reminder.title.trim().isEmpty
          ? 'Напоминание будет удалено.'
          : '«${_reminder.title.trim()}» больше не напомнит о себе.',
    );
    if (!ok || !mounted) return;
    _timer?.cancel();
    _app?.deleteReminder(_reminder.id);
    widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final tokens = UiTokens(app.settings.style, p);
    final theme = Theme.of(context);
    final accent = Color(_reminder.color);

    return Container(
      decoration: BoxDecoration(
        color: p.surface,
        borderRadius: BorderRadius.circular(tokens.radius + 4),
        border: Border.all(color: p.outline.withValues(alpha: 0.7)),
        boxShadow: tokens.showShadows
            ? [
                BoxShadow(
                  color: Colors.black.withValues(alpha: p.dark ? 0.25 : 0.08),
                  blurRadius: 18,
                  offset: const Offset(0, 6),
                ),
              ]
            : null,
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(tokens.radius + 4),
        child: Column(
          children: [
            Container(height: 5, color: accent),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 10, 10, 0),
              child: Row(
                children: [
                  KiwiIconButton(
                    size: 36,
                    icon: Icon(
                      widget.embedded
                          ? Icons.close_rounded
                          : Icons.arrow_back_rounded,
                      size: 19,
                    ),
                    tooltip: 'Назад',
                    onPressed: () {
                      _timer?.cancel();
                      _saveNow();
                      widget.onClose();
                    },
                  ),
                  const SizedBox(width: 8),
                  Text(
                    _saved ? 'Сохранено' : 'Сохраняю…',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: p.muted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const Spacer(),
                  KiwiIconButton(
                    size: 36,
                    icon: const Icon(Icons.delete_outline_rounded, size: 19),
                    tooltip: 'Удалить',
                    onPressed: _delete,
                  ),
                ],
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(20, 6, 20, 20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    TextField(
                      controller: _title,
                      style: tokens.serifTitles
                          ? const TextStyle(
                              fontFamily: 'PlayfairDisplay',
                              fontSize: 26,
                              fontWeight: FontWeight.w700,
                              height: 1.2,
                            )
                          : theme.textTheme.headlineSmall,
                      decoration: const InputDecoration(
                        hintText: 'О чём напомнить?',
                        prefixIcon: Icon(
                          Icons.notifications_active_outlined,
                          size: 20,
                        ),
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _desc,
                      minLines: 2,
                      maxLines: 4,
                      style: theme.textTheme.bodyMedium,
                      decoration: const InputDecoration(
                        hintText: 'Детали (необязательно)',
                        alignLabelWithHint: true,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text('Когда', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          flex: 3,
                          child: _PickerTile(
                            icon: Icons.calendar_month_outlined,
                            label: 'Дата',
                            value: formatDateRu(_reminder.dateTime),
                            onTap: _pickDate,
                            accent: accent,
                            tokens: tokens,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          flex: 2,
                          child: _PickerTile(
                            icon: Icons.schedule_rounded,
                            label: 'Время',
                            value:
                                '${two(_reminder.dateTime.hour)}:${two(_reminder.dateTime.minute)}',
                            onTap: _pickTime,
                            accent: accent,
                            tokens: tokens,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(
                          tokens.radius * 0.7,
                        ),
                        border: Border.all(
                          color: accent.withValues(alpha: 0.22),
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            Icons.alarm_rounded,
                            size: 18,
                            color: p.ink.withValues(alpha: 0.65),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              relativeReminder(_reminder.dateTime),
                              style: theme.textTheme.bodySmall?.copyWith(
                                fontWeight: FontWeight.w700,
                                color: p.ink.withValues(alpha: 0.75),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    Text('Режим', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final mode in ReminderMode.values) ...[
                          if (mode != ReminderMode.values.first)
                            const SizedBox(width: 10),
                          Expanded(
                            child: _ModeCard(
                              mode: mode,
                              selected: _reminder.mode == mode,
                              accent: accent,
                              tokens: tokens,
                              onTap: () => _set(_reminder.copyWith(mode: mode)),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Напоминание придёт как настоящее системное уведомление — даже если приложение закрыто.',
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: p.muted,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Text('Звук', style: theme.textTheme.labelMedium),
                        const Spacer(),
                        Text(
                          'до 1,5 МБ',
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: p.muted,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    for (final sound in ReminderSound.all) ...[
                      _SoundRow(
                        label: sound.label,
                        icon: Icons.music_note_rounded,
                        selected:
                            _reminder.soundId == sound.id &&
                            !_reminder.isCustomSound,
                        accent: accent,
                        onTap: () => _selectSound(sound),
                        onPlay: () =>
                            SoundService.instance.preview(soundId: sound.id),
                      ),
                      const SizedBox(height: 6),
                    ],
                    if (_reminder.isCustomSound)
                      _SoundRow(
                        label: _reminder.soundLabel,
                        icon: Icons.audio_file_rounded,
                        selected: _reminder.soundId == 'custom',
                        accent: accent,
                        onTap: () {
                          _set(_reminder.copyWith(soundId: 'custom'));
                          SoundService.instance.preview(
                            soundId: 'custom',
                            customData: _reminder.customSoundData,
                          );
                        },
                        onPlay: () => SoundService.instance.preview(
                          soundId: 'custom',
                          customData: _reminder.customSoundData,
                        ),
                        onRemove: () => _set(
                          _reminder.copyWith(
                            soundId: 'chime',
                            clearCustomSound: true,
                          ),
                        ),
                      )
                    else
                      OutlinedButton.icon(
                        onPressed: _pickCustomSound,
                        icon: const Icon(Icons.upload_file_rounded, size: 18),
                        label: const Text('Свой звук'),
                      ),
                    const SizedBox(height: 20),
                    Text('Повтор', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final r in ReminderRepeat.values)
                          ChoiceChip(
                            selected: _reminder.repeat == r,
                            onSelected: (_) =>
                                _set(_reminder.copyWith(repeat: r)),
                            label: Text(r.label),
                          ),
                      ],
                    ),
                    const SizedBox(height: 20),
                    Text('Цвет', style: theme.textTheme.labelMedium),
                    const SizedBox(height: 10),
                    KiwiColorPicker(
                      selected: _reminder.color,
                      onSelected: (c) => _set(_reminder.copyWith(color: c)),
                    ),
                    const SizedBox(height: 12),
                    KiwiColorMeaningField(
                      color: _reminder.color,
                      compact: true,
                    ),
                    const SizedBox(height: 18),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 4,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: p.surfaceAlt.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(
                          tokens.radius * 0.7,
                        ),
                      ),
                      child: KiwiSwitchRow(
                        title: 'Выполнено',
                        subtitle: 'Отметить напоминание как сделанное',
                        value: _reminder.done,
                        onChanged: (v) => _set(_reminder.copyWith(done: v)),
                        icon: const Icon(Icons.check_rounded, size: 19),
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: () {
                          _timer?.cancel();
                          _saveNow();
                          widget.onClose();
                        },
                        icon: const Icon(Icons.check_rounded, size: 19),
                        label: const Text('Готово'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.mode,
    required this.selected,
    required this.accent,
    required this.tokens,
    required this.onTap,
  });

  final ReminderMode mode;
  final bool selected;
  final Color accent;
  final UiTokens tokens;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = KiwiPalette.of(AppScope.of(context).settings);
    final theme = Theme.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(tokens.radius * 0.7),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        constraints: const BoxConstraints(minHeight: 88),
        padding: const EdgeInsets.fromLTRB(12, 11, 10, 11),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.14)
              : p.surfaceAlt.withValues(alpha: 0.35),
          borderRadius: BorderRadius.circular(tokens.radius * 0.7),
          border: Border.all(
            color: selected
                ? accent.withValues(alpha: 0.75)
                : p.outline.withValues(alpha: 0.7),
            width: selected ? 1.6 : 1,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(
              mode == ReminderMode.alarm
                  ? Icons.alarm_rounded
                  : Icons.notifications_none_rounded,
              size: 21,
              color: selected ? accent : p.muted,
            ),
            const SizedBox(height: 6),
            Text(
              mode.label,
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              mode.hint,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: p.muted,
                fontSize: 10.5,
                height: 1.3,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SoundRow extends StatelessWidget {
  const _SoundRow({
    required this.label,
    required this.icon,
    required this.selected,
    required this.accent,
    required this.onTap,
    required this.onPlay,
    this.onRemove,
  });

  final String label;
  final IconData icon;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;
  final VoidCallback onPlay;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) {
    final p = KiwiPalette.of(AppScope.of(context).settings);
    final theme = Theme.of(context);
    return Material(
      color: selected
          ? accent.withValues(alpha: 0.12)
          : p.surfaceAlt.withValues(alpha: 0.28),
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(10, 3, 4, 3),
          child: Row(
            children: [
              Icon(icon, size: 18, color: selected ? accent : p.muted),
              const SizedBox(width: 9),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelLarge?.copyWith(
                    fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
                  ),
                ),
              ),
              IconButton(
                tooltip: 'Прослушать',
                onPressed: onPlay,
                icon: const Icon(Icons.play_arrow_rounded, size: 20),
                visualDensity: VisualDensity.compact,
              ),
              if (onRemove != null)
                IconButton(
                  tooltip: 'Убрать',
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded, size: 17),
                  visualDensity: VisualDensity.compact,
                ),
              if (selected)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(
                    Icons.check_circle_rounded,
                    size: 18,
                    color: accent,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerTile extends StatelessWidget {
  const _PickerTile({
    required this.icon,
    required this.label,
    required this.value,
    required this.onTap,
    required this.accent,
    required this.tokens,
  });

  final IconData icon;
  final String label;
  final String value;
  final VoidCallback onTap;
  final Color accent;
  final UiTokens tokens;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(tokens.radius * 0.7),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(tokens.radius * 0.7),
            border: Border.all(color: accent.withValues(alpha: 0.20)),
          ),
          child: Row(
            children: [
              Icon(icon, size: 19, color: theme.colorScheme.primary),
              const SizedBox(width: 9),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      value,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.labelLarge?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

Future<void> openReminderEditor(BuildContext context, Reminder reminder) async {
  await Navigator.of(context).push(
    PageRouteBuilder(
      pageBuilder: (context, animation, secondary) => ReminderEditorScreen(
        reminder: reminder,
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
