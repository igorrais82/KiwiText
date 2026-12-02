import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/models.dart';
import '../services/sound_service.dart';
import '../state/app_state.dart';
import '../theme/kiwi_theme.dart';
import 'formatters.dart';

/// Мягкие напоминания внутри приложения: появляются, пока KiwiText открыт.
class ReminderAlertHost extends StatefulWidget {
  const ReminderAlertHost({super.key, required this.child});

  final Widget child;

  @override
  State<ReminderAlertHost> createState() => _ReminderAlertHostState();
}

class _ReminderAlertHostState extends State<ReminderAlertHost> {
  final Set<String> _shown = {};
  Reminder? _active;
  Timer? _timer;
  bool _initialized = false;
  AppState? _app;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 15), (_) => _check());
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _app = AppScope.of(context);
  }

  @override
  void dispose() {
    _timer?.cancel();
    SoundService.instance.stop();
    super.dispose();
  }

  void _check() {
    if (!mounted) return;
    final app = _app;
    if (app == null) return;
    final now = DateTime.now();
    final due = app.reminders
        .where(
          (r) => !r.done && r.dateTime.isBefore(now) && !_shown.contains(r.id),
        )
        .toList();
    if (!_initialized) {
      _initialized = true;
      _shown.addAll(due.map((e) => e.id));
      return;
    }
    if (due.isEmpty) return;
    final first = due.first;
    _shown.add(first.id);
    SoundService.instance.stop();
    SoundService.instance.playReminder(first);
    setState(() => _active = first);
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final p = KiwiPalette.of(app.settings);
    final tokens = UiTokens(app.settings.style, p);
    final theme = Theme.of(context);
    final active = _active;
    if (active == null) return widget.child;

    return Stack(
      children: [
        widget.child,
        Positioned(
          top: 14,
          left: 0,
          right: 0,
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 430),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 14),
                child: Material(
                  elevation: 12,
                  shadowColor: Colors.black45,
                  color: p.surface,
                  borderRadius: BorderRadius.circular(tokens.radius),
                  child: Container(
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(tokens.radius),
                      border: Border.all(color: p.outline),
                    ),
                    padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 42,
                          height: 42,
                          decoration: BoxDecoration(
                            color: Color(active.color),
                            borderRadius: BorderRadius.circular(13),
                          ),
                          child: Icon(
                            active.mode == ReminderMode.alarm
                                ? Icons.alarm_rounded
                                : Icons.notifications_active_rounded,
                            size: 21,
                            color: p.onNote(active.color),
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                active.mode == ReminderMode.alarm
                                    ? 'БУДИЛЬНИК'
                                    : 'НАПОМИНАНИЕ',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: p.accent,
                                  letterSpacing: 1.2,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                active.title.trim().isEmpty
                                    ? 'Без названия'
                                    : active.title,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                              Text(
                                relativeReminder(active.dateTime),
                                style: theme.textTheme.bodySmall,
                              ),
                              Row(
                                children: [
                                  Icon(
                                    Icons.volume_up_rounded,
                                    size: 13,
                                    color: p.muted,
                                  ),
                                  const SizedBox(width: 4),
                                  Expanded(
                                    child: Text(
                                      active.soundLabel,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.labelSmall
                                          ?.copyWith(color: p.muted),
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 9),
                              Wrap(
                                spacing: 8,
                                runSpacing: 6,
                                children: [
                                  FilledButton(
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size(0, 34),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                    onPressed: () {
                                      app.toggleReminder(active, true);
                                      SoundService.instance.stop();
                                      setState(() => _active = null);
                                    },
                                    child: const Text('Готово'),
                                  ),
                                  OutlinedButton(
                                    style: OutlinedButton.styleFrom(
                                      minimumSize: const Size(0, 34),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 12,
                                      ),
                                    ),
                                    onPressed: () {
                                      active.dateTime = active.dateTime.add(
                                        const Duration(minutes: 10),
                                      );
                                      app.updateReminder(active);
                                      _shown.remove(active.id);
                                      SoundService.instance.stop();
                                      setState(() => _active = null);
                                    },
                                    child: const Text('Через 10 минут'),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                        IconButton(
                          tooltip: 'Скрыть',
                          onPressed: () {
                            SoundService.instance.stop();
                            setState(() => _active = null);
                          },
                          icon: const Icon(Icons.close_rounded, size: 18),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
