import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/models.dart';
import '../services/notification_service.dart';

class AppState extends ChangeNotifier {
  AppState._(
    this._prefs,
    this._settings,
    this._notes,
    this._texts,
    this._reminders,
    this._widgets,
  );

  static const _storageKey = 'kiwitext_state_v1';

  final SharedPreferences _prefs;
  final AppSettings _settings;
  final List<Note> _notes;
  final List<TextDoc> _texts;
  final List<Reminder> _reminders;
  final List<WidgetConfig> _widgets;

  AppSettings get settings => _settings;
  List<Note> get notes => List.unmodifiable(_notes);
  List<TextDoc> get texts => List.unmodifiable(_texts);
  List<Reminder> get reminders => List.unmodifiable(_reminders);
  List<WidgetConfig> get widgets => List.unmodifiable(_widgets);

  WidgetConfig? widgetForKind(WidgetKind kind) {
    for (final w in _widgets) {
      if (w.kind == kind) return w;
    }
    return null;
  }

  void saveWidget(WidgetConfig config) {
    final index = _widgets.indexWhere((w) => w.kind == config.kind);
    if (index == -1) {
      _widgets.add(config);
    } else {
      _widgets[index] = config;
    }
    // Для одной вкладки — один виджет; остальные конфиги того же типа убираем.
    _widgets.removeWhere((w) => w.kind == config.kind && w.id != config.id);
    _changed();
  }

  void deleteWidget(String id) {
    _widgets.removeWhere((w) => w.id == id);
    _changed();
  }

  List<Note> get sortedNotes {
    final list = [..._notes]
      ..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    return list;
  }

  List<TextDoc> get sortedTexts {
    final list = [..._texts]
      ..sort((a, b) {
        if (a.pinned != b.pinned) return a.pinned ? -1 : 1;
        return b.updatedAt.compareTo(a.updatedAt);
      });
    return list;
  }

  List<Reminder> get sortedReminders {
    final list = [..._reminders]
      ..sort((a, b) => a.dateTime.compareTo(b.dateTime));
    return list;
  }

  List<Reminder> get upcomingReminders =>
      sortedReminders.where((r) => !r.done).toList();

  static Future<AppState> load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_storageKey);
    if (raw != null) {
      try {
        final map = jsonDecode(raw) as Map<String, dynamic>;
        final settings = AppSettings.fromJson(
          (map['settings'] as Map?)?.cast<String, dynamic>() ?? {},
        );
        final notes = (map['notes'] as List? ?? [])
            .map((e) => Note.fromJson((e as Map).cast<String, dynamic>()))
            .toList();
        final texts = (map['texts'] as List? ?? [])
            .map((e) => TextDoc.fromJson((e as Map).cast<String, dynamic>()))
            .toList();
        final reminders = (map['reminders'] as List? ?? [])
            .map((e) => Reminder.fromJson((e as Map).cast<String, dynamic>()))
            .toList();
        final widgets = (map['widgets'] as List? ?? [])
            .map(
              (e) => WidgetConfig.fromJson((e as Map).cast<String, dynamic>()),
            )
            .toList();
        final state = AppState._(
          prefs,
          settings,
          notes,
          texts,
          reminders,
          widgets,
        );
        unawaited(NotificationService.instance.syncAll(state._reminders));
        return state;
      } catch (_) {
        // Повреждённые данные — начинаем с демо-набора.
      }
    }
    final fresh = AppState._(prefs, AppSettings(), [], [], [], []);
    fresh._seed();
    await fresh._persist();
    unawaited(NotificationService.instance.syncAll(fresh._reminders));
    return fresh;
  }

  Future<void> _persist() async {
    await _prefs.setString(
      _storageKey,
      jsonEncode({
        'settings': _settings.toJson(),
        'notes': _notes.map((e) => e.toJson()).toList(),
        'texts': _texts.map((e) => e.toJson()).toList(),
        'reminders': _reminders.map((e) => e.toJson()).toList(),
        'widgets': _widgets.map((e) => e.toJson()).toList(),
      }),
    );
  }

  void _changed() {
    notifyListeners();
    _persist();
  }

  // ---------- Настройки ----------
  void setStyle(UiStyle style) {
    _settings.style = style;
    _changed();
  }

  void setDark(bool value) {
    _settings.dark = value;
    _changed();
  }

  void setTextScale(double value) {
    _settings.textScale = value.clamp(0.85, 1.4);
    _changed();
  }

  void setAccent(int index) {
    _settings.accentIndex = index;
    _changed();
  }

  void setAnimations(bool value) {
    _settings.animations = value;
    _changed();
  }

  void setDefaultNoteFont(String id) {
    _settings.defaultNoteFont = id;
    _changed();
  }

  void setCompactNav(bool value) {
    _settings.compactNav = value;
    _changed();
  }

  String colorMeaning(int color) => _settings.meaningFor(color);

  void setColorMeaning(int color, String value) {
    final text = value.trim();
    if (text.isEmpty) {
      _settings.colorMeanings.remove(color);
    } else {
      _settings.colorMeanings[color] = text;
    }
    _changed();
  }

  // ---------- Заметки ----------
  Note createNote({
    String? title,
    int? color,
    String? fontId,
    NoteKind kind = NoteKind.text,
  }) {
    final now = DateTime.now();
    final note = Note(
      id: _newId(),
      title: title ?? '',
      content: '',
      color: color ?? kNoteColors[_notes.length % kNoteColors.length],
      fontId: fontId ?? _settings.defaultNoteFont,
      kind: kind,
      createdAt: now,
      updatedAt: now,
    );
    _notes.add(note);
    _changed();
    return note;
  }

  void updateNote(Note note) {
    final i = _notes.indexWhere((e) => e.id == note.id);
    if (i == -1) return;
    note.updatedAt = DateTime.now();
    _notes[i] = note;
    _changed();
  }

  void deleteNote(String id) {
    _notes.removeWhere((e) => e.id == id);
    _changed();
  }

  void duplicateNote(Note note) {
    final now = DateTime.now();
    _notes.add(
      Note(
        id: _newId(),
        title: note.title.isEmpty ? '' : '${note.title} (копия)',
        content: note.content,
        color: note.color,
        fontId: note.fontId,
        fontSize: note.fontSize,
        bold: note.bold,
        italic: note.italic,
        kind: note.kind,
        deltaJson: note.deltaJson,
        audioData: note.audioData,
        audioDurationMs: note.audioDurationMs,
        createdAt: now,
        updatedAt: now,
      ),
    );
    _changed();
  }

  // ---------- Тексты ----------
  TextDoc createText({String? title, int? color}) {
    final now = DateTime.now();
    final doc = TextDoc(
      id: _newId(),
      title: title ?? '',
      deltaJson: jsonEncode([
        {'insert': '\n'},
      ]),
      plainText: '',
      color: color ?? kNoteColors[(_texts.length + 2) % kNoteColors.length],
      createdAt: now,
      updatedAt: now,
    );
    _texts.add(doc);
    _changed();
    return doc;
  }

  void updateText(TextDoc doc) {
    final i = _texts.indexWhere((e) => e.id == doc.id);
    if (i == -1) return;
    doc.updatedAt = DateTime.now();
    _texts[i] = doc;
    _changed();
  }

  void deleteText(String id) {
    _texts.removeWhere((e) => e.id == id);
    _changed();
  }

  // ---------- Напоминания ----------
  Reminder createReminder({
    String? title,
    DateTime? dateTime,
    ReminderRepeat repeat = ReminderRepeat.once,
    int? color,
  }) {
    final reminder = Reminder(
      id: _newId(),
      title: title ?? '',
      description: '',
      dateTime: dateTime ?? DateTime.now().add(const Duration(hours: 1)),
      repeat: repeat,
      color: color ?? kNoteColors[(_reminders.length + 1) % kNoteColors.length],
      createdAt: DateTime.now(),
    );
    _reminders.add(reminder);
    _changed();
    unawaited(NotificationService.instance.schedule(reminder));
    return reminder;
  }

  void updateReminder(Reminder reminder) {
    final i = _reminders.indexWhere((e) => e.id == reminder.id);
    if (i == -1) return;
    _reminders[i] = reminder;
    _changed();
    unawaited(NotificationService.instance.schedule(reminder));
  }

  void deleteReminder(String id) {
    final index = _reminders.indexWhere((e) => e.id == id);
    if (index != -1) {
      final reminder = _reminders[index];
      _reminders.removeAt(index);
      unawaited(NotificationService.instance.cancel(reminder));
    }
    _changed();
  }

  void toggleReminder(Reminder reminder, bool done) {
    reminder.done = done;
    _changed();
    if (done) {
      unawaited(NotificationService.instance.cancel(reminder));
    } else {
      unawaited(NotificationService.instance.schedule(reminder));
    }
  }

  int get dueCount => _reminders
      .where((r) => !r.done && r.dateTime.isBefore(DateTime.now()))
      .length;

  // ---------- Служебное ----------
  String _newId() =>
      '${DateTime.now().microsecondsSinceEpoch}_${math.Random().nextInt(9999)}';

  Future<void> clearEverything() async {
    _notes.clear();
    _texts.clear();
    _reminders.clear();
    _widgets.clear();
    _changed();
    unawaited(NotificationService.instance.cancelAll());
  }

  Future<void> restoreDemo() async {
    _notes.clear();
    _texts.clear();
    _reminders.clear();
    _widgets.clear();
    _seed();
    await _persist();
    notifyListeners();
    unawaited(NotificationService.instance.syncAll(_reminders));
  }

  void _seed() {
    final now = DateTime.now();
    String delta(String text) => jsonEncode([
      {'insert': text},
    ]);

    _notes.addAll([
      Note(
        id: _newId(),
        title: 'Добро пожаловать в KiwiText',
        content:
            'Привет! Это твой тихий уголок для мыслей.\n\n'
            '• Нажми «+», чтобы создать заметку.\n'
            '• Выбери цвет, шрифт и толщину текста.\n'
            '• Включи режим корзины — заметки начнут дрожать, как на iPhone.\n\n'
            'Птица киви уже устроилась рядом. Уютно, правда?',
        color: kNoteColors[1],
        createdAt: now.subtract(const Duration(days: 2)),
        updatedAt: now.subtract(const Duration(hours: 2)),
        pinned: true,
      ),
      Note(
        id: _newId(),
        title: 'Идеи на неделю',
        content:
            '1. Собрать гербарий из листьев.\n'
            '2. Написать короткий рассказ про киви, который научился печатать.\n'
            '3. Разобрать полку и найти старые открытки.\n'
            '4. Приготовить что-нибудь по новому рецепту.\n'
            '5. Погулять в парке без наушников.',
        color: kNoteColors[3],
        createdAt: now.subtract(const Duration(days: 1)),
        updatedAt: now.subtract(const Duration(hours: 6)),
      ),
      Note(
        id: _newId(),
        title: 'Список покупок',
        content: 'Овсянка\nМолоко\nЧёрный чай\nЯблоки\nСвеча с хвоей',
        color: kNoteColors[0],
        createdAt: now.subtract(const Duration(hours: 8)),
        updatedAt: now.subtract(const Duration(hours: 8)),
      ),
      Note(
        id: _newId(),
        title: 'Посмотреть',
        content: 'Фильм «Птицы» Хичкока.',
        color: kNoteColors[5],
        createdAt: now.subtract(const Duration(days: 5)),
        updatedAt: now.subtract(const Duration(days: 5)),
      ),
      Note(
        id: _newId(),
        title: 'Цитата',
        content: '«Маленькие шаги тоже считаются».',
        color: kNoteColors[2],
        fontId: 'caveat',
        fontSize: 20,
        createdAt: now.subtract(const Duration(days: 4)),
        updatedAt: now.subtract(const Duration(days: 4)),
      ),
      Note(
        id: _newId(),
        title: 'Пароль от Wi-Fi на даче',
        content: 'kiwi-and-ferns-2026',
        color: kNoteColors[5],
        createdAt: now.subtract(const Duration(days: 10)),
        updatedAt: now.subtract(const Duration(days: 10)),
      ),
    ]);

    _texts.addAll([
      TextDoc(
        id: _newId(),
        title: 'Как KiwiText устроен внутри',
        deltaJson: delta(
          'KiwiText — это смесь заметок, текстового редактора и напоминаний.\n\n'
          'Здесь можно писать длинные тексты и оформлять их: заголовки, списки, '
          'курсив, подчёркивание и цвет. Всё сохраняется автоматически — '
          'даже если закрыть приложение.\n\n'
          'Попробуй переключить стиль интерфейса в настройках. Например, '
          '«Реалистичный» превращает список заметок в настоящую пробковую доску.\n',
        ),
        plainText:
            'KiwiText — это смесь заметок, текстового редактора и напоминаний.\n\n'
            'Здесь можно писать длинные тексты и оформлять их: заголовки, списки, '
            'курсив, подчёркивание и цвет. Всё сохраняется автоматически — '
            'даже если закрыть приложение.\n\n'
            'Попробуй переключить стиль интерфейса в настройках. Например, '
            '«Реалистичный» превращает список заметок в настоящую пробковую доску.\n',
        color: kNoteColors[1],
        createdAt: now.subtract(const Duration(days: 3)),
        updatedAt: now.subtract(const Duration(days: 3)),
        pinned: true,
      ),
      TextDoc(
        id: _newId(),
        title: 'Письмо себе через год',
        deltaJson: delta(
          'Здравствуй, я.\n\n'
          'Надеюсь, ты всё ещё находишь время на тишину и на тексты, '
          'которые не обязан читать никто, кроме тебя.\n\n'
          'Если стало сложно — вспомни, зачем начинал.\n',
        ),
        plainText:
            'Здравствуй, я.\n\n'
            'Надеюсь, ты всё ещё находишь время на тишину и на тексты, '
            'которые не обязан читать никто, кроме тебя.\n\n'
            'Если стало сложно — вспомни, зачем начинал.\n',
        color: kNoteColors[6],
        createdAt: now.subtract(const Duration(days: 6)),
        updatedAt: now.subtract(const Duration(days: 6)),
      ),
    ]);

    _reminders.addAll([
      Reminder(
        id: _newId(),
        title: 'Полить растения',
        description: 'Особенно папоротник у окна.',
        dateTime: DateTime(now.year, now.month, now.day, 19, 30),
        repeat: ReminderRepeat.daily,
        color: kNoteColors[4],
        createdAt: now,
      ),
      Reminder(
        id: _newId(),
        title: 'Позвонить бабушке',
        description: 'Спросить про рецепт пирога.',
        dateTime: now.add(const Duration(days: 1, hours: 2)),
        color: kNoteColors[3],
        createdAt: now,
      ),
      Reminder(
        id: _newId(),
        title: 'Сдать текст в редакцию',
        description: 'Финальная вычитка и правки.',
        dateTime: now.add(const Duration(days: 4)),
        repeat: ReminderRepeat.once,
        color: kNoteColors[0],
        createdAt: now,
      ),
    ]);
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);

  static AppState of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<AppScope>();
    assert(scope != null, 'AppScope не найден в дереве виджетов');
    return scope!.notifier!;
  }
}
