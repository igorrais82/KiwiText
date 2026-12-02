import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import '../widgets/common.dart';
import '../widgets/formatters.dart';
import 'reminder_editor.dart';
import 'widget_editor.dart';

class RemindersScreen extends StatefulWidget {
  const RemindersScreen({super.key});

  @override
  State<RemindersScreen> createState() => _RemindersScreenState();
}

enum _ReminderFilter { active, all, done }

class _RemindersScreenState extends State<RemindersScreen> {
  _ReminderFilter _filter = _ReminderFilter.active;
  String? _selectedId;
  bool _closed = false;

  List<Reminder> _filtered(AppState app) {
    var list = app.sortedReminders;
    if (_filter == _ReminderFilter.active)
      list = list.where((r) => !r.done).toList();
    if (_filter == _ReminderFilter.done)
      list = list.where((r) => r.done).toList();
    return list;
  }

  Reminder? _selected(AppState app) {
    if (_selectedId == null) return null;
    for (final r in app.reminders) {
      if (r.id == _selectedId) return r;
    }
    return null;
  }

  Future<void> _create(BuildContext context, bool desktop) async {
    final app = AppScope.of(context);
    final now = DateTime.now();
    final next = DateTime(now.year, now.month, now.day, now.hour + 1, 0);
    final reminder = app.createReminder(
      title: '',
      dateTime: next,
      color: kNoteColors[(app.reminders.length + 1) % kNoteColors.length],
    );
    if (desktop) {
      setState(() {
        _selectedId = reminder.id;
        _closed = false;
      });
    } else {
      await openReminderEditor(context, reminder);
    }
  }

  Future<void> _delete(BuildContext context, Reminder reminder) async {
    final ok = await KiwiConfirmDialog.show(
      context,
      title: 'Удалить напоминание?',
      message: reminder.title.trim().isEmpty
          ? 'Напоминание будет удалено.'
          : '«${reminder.title.trim()}» больше не напомнит о себе.',
    );
    if (!ok || !mounted) return;
    AppScope.of(context).deleteReminder(reminder.id);
    if (_selectedId == reminder.id) {
      setState(() {
        _selectedId = null;
        _closed = true;
      });
    }
  }

  void _open(Reminder reminder, bool desktop) {
    if (desktop) {
      setState(() {
        _selectedId = reminder.id;
        _closed = false;
      });
    } else {
      openReminderEditor(context, reminder);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final tokens = UiTokens(app.settings.style, p);
    final desktop = MediaQuery.sizeOf(context).width >= 900;
    final narrow = MediaQuery.sizeOf(context).width < 620;
    final list = _filtered(app);
    final overdue = app.reminders.where((r) => r.isOverdue).length;
    final done = app.reminders.where((r) => r.done).length;

    return Padding(
      padding: tokens.pageInsets,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          KiwiPageHeader(
            title: 'Напоминания',
            subtitle: tokens.minimal ? null : 'Дата, время и спокойная уверенность, что ты ничего не забыл.',
            eyebrow: tokens.minimal ? null : 'KiwiText · время',
            actions: [
              KiwiIconButton(
                icon: const Icon(Icons.widgets_outlined, size: 20),
                tooltip: 'Виджет',
                onPressed: () =>
                    showWidgetEditor(context, WidgetKind.reminders),
              ),
              KiwiAddButton(
                onPressed: () => _create(context, desktop),
                label: 'Добавить',
                icon: Icons.add_alarm_rounded,
                showLabel: desktop || (!tokens.minimal && !narrow),
              ),
            ],
          ),
          if (tokens.detailed || tokens.realistic)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  KiwiTag(
                    label: '${app.reminders.length} всего',
                    icon: const Icon(Icons.notifications_none_rounded),
                  ),
                  if (overdue > 0)
                    KiwiTag(
                      label: '$overdue просрочено',
                      icon: const Icon(Icons.error_outline_rounded),
                      color: const Color(0xFFB4544A),
                    ),
                  KiwiTag(
                    label: '$done выполнено',
                    icon: const Icon(Icons.check_circle_outline_rounded),
                  ),
                ],
              ),
            ),
          Padding(
            padding: const EdgeInsets.only(bottom: 14),
            child: Wrap(
              spacing: 8,
              children: [
                for (final f in _ReminderFilter.values)
                  ChoiceChip(
                    selected: _filter == f,
                    onSelected: (_) => setState(() => _filter = f),
                    label: Text(switch (f) {
                      _ReminderFilter.active => 'Активные',
                      _ReminderFilter.all => 'Все',
                      _ReminderFilter.done => 'Выполненные',
                    }),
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
                        child: _buildList(context, list, desktop, tokens, p),
                      ),
                      Container(
                        width: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 14),
                        color: p.outline.withValues(alpha: 0.6),
                      ),
                      Expanded(
                        flex: 6,
                        child: _buildEditorPane(context, app, list, tokens, p),
                      ),
                    ],
                  )
                : _buildList(context, list, desktop, tokens, p),
          ),
        ],
      ),
    );
  }

  Widget _buildList(
    BuildContext context,
    List<Reminder> list,
    bool desktop,
    UiTokens tokens,
    KiwiPalette p,
  ) {
    if (list.isEmpty) {
      return KiwiEmptyState(
        title: _filter == _ReminderFilter.done
            ? 'Пока ничего не выполнено'
            : 'Напоминаний пока нет',
        message: _filter == _ReminderFilter.done
            ? 'Отмечай сделанное — и оно соберётся здесь.'
            : 'Добавь первое напоминание: дату, время и короткую мысль.',
        action: _filter == _ReminderFilter.done
            ? null
            : FilledButton.icon(
                onPressed: () => _create(context, desktop),
                icon: const Icon(Icons.add_alarm_rounded),
                label: const Text('Добавить напоминание'),
              ),
        icon: Container(
          width: 104,
          height: 104,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.notifications_active_outlined,
            size: 48,
            color: Theme.of(context).colorScheme.primary,
          ),
        ),
      );
    }

    final listWidget = SingleChildScrollView(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < list.length; i++) ...[
            ReminderCard(
              key: ValueKey(list[i].id),
              reminder: list[i],
              index: i,
              tokens: tokens,
              selected: list[i].id == _selectedId,
              onOpen: () => _open(list[i], desktop),
              onDelete: () => _delete(context, list[i]),
              onToggle: (v) {
                AppScope.of(context).toggleReminder(list[i], v);
              },
            ),
            SizedBox(height: tokens.gap * 0.7),
          ],
        ],
      ),
    );

    if (tokens.realistic) return CorkBoard(child: listWidget);
    return listWidget;
  }

  Widget _buildEditorPane(
    BuildContext context,
    AppState app,
    List<Reminder> list,
    UiTokens tokens,
    KiwiPalette p,
  ) {
    final reminder =
        _selected(app) ?? (_closed || list.isEmpty ? null : list.first);
    if (reminder == null) {
      return Container(
        decoration: BoxDecoration(
          color: p.surfaceAlt.withValues(alpha: 0.30),
          borderRadius: BorderRadius.circular(tokens.radius + 4),
          border: Border.all(color: p.outline.withValues(alpha: 0.5)),
        ),
        child: const KiwiEmptyState(
          title: 'Выбери напоминание',
          message: 'Слева — твоё расписание. Нажми на карточку, чтобы изменить дату или текст.',
          icon: SizedBox(
            width: 80,
            height: 80,
            child: Icon(
              Icons.alarm_rounded,
              size: 46,
              color: Color(0xFF6D8C7B),
            ),
          ),
        ),
      );
    }
    return ReminderEditorScreen(
      key: ValueKey(reminder.id),
      reminder: reminder,
      embedded: true,
      onClose: () => setState(() {
        _selectedId = null;
        _closed = true;
      }),
    );
  }
}

class ReminderCard extends StatelessWidget {
  const ReminderCard({
    super.key,
    required this.reminder,
    required this.tokens,
    required this.onOpen,
    required this.onDelete,
    required this.onToggle,
    this.selected = false,
    this.index = 0,
  });

  final Reminder reminder;
  final UiTokens tokens;
  final VoidCallback onOpen;
  final VoidCallback onDelete;
  final ValueChanged<bool> onToggle;
  final bool selected;
  final int index;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final theme = Theme.of(context);
    final accent = Color(reminder.color);
    final meaning = app.colorMeaning(reminder.color);
    final glass = tokens.glass;
    final ink = glass
        ? (p.dark ? const Color(0xFFF4F8EC) : const Color(0xFF1B1F14))
        : p.onNote(reminder.color);
    final overdue = reminder.isOverdue;

    final card = AnimatedContainer(
      duration: const Duration(milliseconds: 160),
      decoration: BoxDecoration(
        color: glass
            ? (p.dark
                  ? Color.lerp(p.surface, accent, 0.24)!.withValues(alpha: 0.54)
                  : Color.lerp(
                      Colors.white,
                      accent,
                      0.26,
                    )!.withValues(alpha: 0.74))
            : Color.lerp(accent, p.surface, reminder.done ? 0.55 : 0.18),
        borderRadius: BorderRadius.circular(
          tokens.realistic ? 5 : tokens.radius,
        ),
        border: Border.all(
          color: glass
              ? (p.dark
                    ? Colors.white.withValues(alpha: 0.20)
                    : Color.lerp(
                        Colors.white,
                        accent,
                        0.30,
                      )!.withValues(alpha: 0.90))
              : (selected
                    ? p.ink.withValues(alpha: 0.7)
                    : Colors.black.withValues(alpha: 0.06)),
          width: selected ? 1.8 : 0.9,
        ),
        boxShadow: tokens.showShadows
            ? [
                BoxShadow(
                  color: Colors.black.withValues(
                    alpha: tokens.realistic ? 0.22 : 0.07,
                  ),
                  blurRadius: tokens.realistic ? 16 : 10,
                  offset: Offset(0, tokens.realistic ? 7 : 4),
                ),
              ]
            : null,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(tokens.radius),
          onTap: onOpen,
          child: Padding(
            padding: EdgeInsets.fromLTRB(14, 14, 12, 14),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _DateTile(
                  date: reminder.dateTime,
                  accent: accent,
                  ink: p.onNote(reminder.color),
                  done: reminder.done,
                  overdue: overdue,
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              reminder.title.trim().isEmpty
                                  ? 'Без названия'
                                  : reminder.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: ink,
                                fontFamily: tokens.serifTitles
                                    ? 'PlayfairDisplay'
                                    : null,
                                fontWeight: FontWeight.w800,
                                decoration: reminder.done
                                    ? TextDecoration.lineThrough
                                    : null,
                                decorationColor: ink.withValues(alpha: 0.5),
                              ),
                            ),
                          ),
                          InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => onToggle(!reminder.done),
                            child: Padding(
                              padding: const EdgeInsets.all(4),
                              child: AnimatedContainer(
                                duration: const Duration(milliseconds: 160),
                                width: 24,
                                height: 24,
                                decoration: BoxDecoration(
                                  color: reminder.done
                                      ? ink
                                      : Colors.transparent,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: ink.withValues(alpha: 0.45),
                                    width: 1.5,
                                  ),
                                ),
                                child: reminder.done
                                    ? Icon(
                                        Icons.check_rounded,
                                        size: 15,
                                        color: accent,
                                      )
                                    : null,
                              ),
                            ),
                          ),
                        ],
                      ),
                      if (reminder.description.trim().isNotEmpty) ...[
                        const SizedBox(height: 4),
                        Text(
                          reminder.description,
                          maxLines: tokens.detailed ? 3 : 2,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: ink.withValues(alpha: 0.68),
                            height: 1.4,
                          ),
                        ),
                      ],
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 8,
                        runSpacing: 5,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                overdue
                                    ? Icons.error_outline_rounded
                                    : Icons.schedule_rounded,
                                size: 13,
                                color: overdue
                                    ? const Color(0xFFB4544A)
                                    : ink.withValues(alpha: 0.6),
                              ),
                              const SizedBox(width: 4),
                              Text(
                                relativeReminder(reminder.dateTime),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: overdue
                                      ? const Color(0xFFB4544A)
                                      : ink.withValues(alpha: 0.68),
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: ink.withValues(alpha: 0.07),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Text(
                              reminder.repeat.label,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: ink.withValues(alpha: 0.6),
                                fontSize: 9.5,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: accent.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(99),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(
                                  reminder.mode == ReminderMode.alarm
                                      ? Icons.alarm_rounded
                                      : Icons.notifications_none_rounded,
                                  size: 11,
                                  color: ink.withValues(alpha: 0.7),
                                ),
                                const SizedBox(width: 3),
                                Text(
                                  reminder.mode.label,
                                  style: theme.textTheme.labelSmall?.copyWith(
                                    color: ink.withValues(alpha: 0.7),
                                    fontSize: 9.5,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (meaning.isNotEmpty)
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: ink.withValues(alpha: 0.08),
                                borderRadius: BorderRadius.circular(99),
                                border: Border.all(
                                  color: ink.withValues(alpha: 0.10),
                                ),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Container(
                                    width: 6,
                                    height: 6,
                                    decoration: BoxDecoration(
                                      color: ink.withValues(alpha: 0.55),
                                      shape: BoxShape.circle,
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    meaning,
                                    style: theme.textTheme.labelSmall?.copyWith(
                                      color: ink.withValues(alpha: 0.75),
                                      fontSize: 9.5,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 2),
                Tooltip(
                  message: 'Удалить',
                  child: InkWell(
                    customBorder: const CircleBorder(),
                    onTap: onDelete,
                    child: Padding(
                      padding: const EdgeInsets.all(4),
                      child: Icon(
                        Icons.delete_outline_rounded,
                        size: 17,
                        color: ink.withValues(alpha: 0.38),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (tokens.realistic) {
      return Transform.rotate(angle: noteRotation(reminder.id), child: card);
    }
    return card;
  }
}

class _DateTile extends StatelessWidget {
  const _DateTile({
    required this.date,
    required this.accent,
    required this.ink,
    required this.done,
    required this.overdue,
  });

  final DateTime date;
  final Color accent;
  final Color ink;
  final bool done;
  final bool overdue;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      width: 56,
      padding: const EdgeInsets.symmetric(vertical: 7),
      decoration: BoxDecoration(
        color: ink.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: ink.withValues(alpha: 0.10)),
      ),
      child: Column(
        children: [
          Text(
            '${two(date.day)}',
            style: theme.textTheme.headlineSmall?.copyWith(
              color: ink,
              fontWeight: FontWeight.w900,
              fontSize: 23,
              height: 1,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            kMonthsGenitive[date.month - 1].toUpperCase(),
            maxLines: 1,
            style: theme.textTheme.labelSmall?.copyWith(
              color: ink.withValues(alpha: 0.65),
              fontSize: 8,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.4,
            ),
          ),
          const SizedBox(height: 4),
          Container(
            width: 16,
            height: 2,
            decoration: BoxDecoration(
              color: overdue
                  ? const Color(0xFFB4544A)
                  : ink.withValues(alpha: done ? 0.3 : 0.5),
              borderRadius: BorderRadius.circular(99),
            ),
          ),
        ],
      ),
    );
  }
}
