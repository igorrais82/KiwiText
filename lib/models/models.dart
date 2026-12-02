import 'dart:math' as math;

/// Четыре визуальных стиля приложения.
enum UiStyle {
  standard,
  liquid,
  minimal,
  detailed,
  realistic;

  String get label => switch (this) {
    UiStyle.standard => 'Стандартный',
    UiStyle.minimal => 'Минималистичный',
    UiStyle.detailed => 'Подробный',
    UiStyle.realistic => 'Реалистичный',
    UiStyle.liquid => 'Жидкое стекло',
  };

  String get shortLabel => switch (this) {
    UiStyle.standard => 'Стандарт',
    UiStyle.minimal => 'Минимал',
    UiStyle.detailed => 'Подробный',
    UiStyle.realistic => 'Реализм',
    UiStyle.liquid => 'Стекло',
  };

  String get description => switch (this) {
    UiStyle.standard =>
      'Сбалансированный вид: аккуратные карточки, подписи и мягкие тени.',
    UiStyle.minimal =>
      'Только самое важное. Больше иконок, меньше текста и декора.',
    UiStyle.detailed =>
      'Максимум информации: даты, размеры, статистика и подсказки.',
    UiStyle.realistic =>
      'Тёплая пробковая доска, бумажные заметки, кнопки и объёмные тени.',
    UiStyle.liquid => 'Прозрачное матовое стекло, мягкие блики и плавающие панели — как в новых iOS.',
  };

  String get id => name;

  static UiStyle fromId(String? id) => UiStyle.values.firstWhere(
    (e) => e.name == id,
    orElse: () => UiStyle.standard,
  );
}

enum ReminderRepeat {
  once,
  daily,
  weekly,
  monthly,
  yearly;

  String get label => switch (this) {
    ReminderRepeat.once => 'Один раз',
    ReminderRepeat.daily => 'Каждый день',
    ReminderRepeat.weekly => 'Каждую неделю',
    ReminderRepeat.monthly => 'Каждый месяц',
    ReminderRepeat.yearly => 'Каждый год',
  };
}

enum ReminderMode {
  notification,
  alarm;

  String get label => switch (this) {
    ReminderMode.notification => 'Уведомление',
    ReminderMode.alarm => 'Будильник',
  };

  String get hint => switch (this) {
    ReminderMode.notification => 'Системное уведомление со звуком телефона',
    ReminderMode.alarm => 'Громкий будильник: включает экран и звук',
  };
}

class ReminderSound {
  const ReminderSound(this.id, this.label, this.asset);

  final String id;
  final String label;
  final String asset;

  static const List<ReminderSound> all = [
    ReminderSound('chime', 'Киви-чайм', 'sounds/chime.wav'),
    ReminderSound('bell', 'Колокольчик', 'sounds/bell.wav'),
    ReminderSound('birds', 'Птицы', 'sounds/birds.wav'),
    ReminderSound('soft', 'Тихий', 'sounds/soft.wav'),
  ];

  static ReminderSound? byId(String? id) {
    for (final s in all) {
      if (s.id == id) return s;
    }
    return null;
  }
}

enum NoteKind {
  text,
  audio;

  String get label => switch (this) {
    NoteKind.text => 'Текстовая',
    NoteKind.audio => 'Аудио',
  };

  static NoteKind fromName(String? name) => NoteKind.values.firstWhere(
    (k) => k.name == name,
    orElse: () => NoteKind.text,
  );
}

class NoteFont {
  const NoteFont(this.id, this.label, this.family);

  final String id;
  final String label;
  final String family;

  static const List<NoteFont> all = [
    NoteFont('nunito', 'Округлый', 'Nunito'),
    NoteFont('literata', 'Книжный', 'Literata'),
    NoteFont('caveat', 'Рукописный', 'Caveat'),
    NoteFont('playfair', 'Антиква', 'PlayfairDisplay'),
  ];

  static NoteFont byId(String? id) =>
      all.firstWhere((f) => f.id == id, orElse: () => all.first);
}

class Note {
  Note({
    required this.id,
    required this.title,
    required this.content,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
    this.fontId = 'nunito',
    this.fontSize = 16,
    this.bold = false,
    this.italic = false,
    this.pinned = false,
    this.kind = NoteKind.text,
    this.deltaJson,
    this.audioData,
    this.audioDurationMs = 0,
  });

  String id;
  String title;
  String content;
  int color;
  String fontId;
  double fontSize;
  bool bold;
  bool italic;
  bool pinned;
  NoteKind kind;
  String? deltaJson;
  String? audioData;
  int audioDurationMs;
  DateTime createdAt;
  DateTime updatedAt;

  NoteFont get font => NoteFont.byId(fontId);

  bool get isAudio => kind == NoteKind.audio;
  bool get hasAudio => isAudio && (audioData?.isNotEmpty ?? false);

  String get durationLabel {
    final total = (audioDurationMs / 1000).round();
    final m = total ~/ 60;
    final s = total % 60;
    return '$m:${s.toString().padLeft(2, '0')}';
  }

  String get preview {
    if (isAudio) {
      return hasAudio
          ? 'Аудиозаметка · $durationLabel'
          : 'Аудиозаметка без записи';
    }
    final text = content.replaceAll(RegExp(r'\s+'), ' ').trim();
    return text.isEmpty ? 'Пустая заметка' : text;
  }

  int get wordCount {
    if (isAudio) return 0;
    final t = content.trim();
    if (t.isEmpty) return 0;
    return t.split(RegExp(r'\s+')).length;
  }

  /// Высота «панельки» зависит от объёма текста.
  double get baseHeight =>
      isAudio ? 150 : 116 + math.min(150, preview.length * 0.38);

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'content': content,
    'color': color,
    'fontId': fontId,
    'fontSize': fontSize,
    'bold': bold,
    'italic': italic,
    'pinned': pinned,
    'kind': kind.name,
    'deltaJson': deltaJson,
    'audioData': audioData,
    'audioDurationMs': audioDurationMs,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    content: json['content'] as String? ?? '',
    color: json['color'] as int? ?? 0xFFF2D9A6,
    fontId: json['fontId'] as String? ?? 'nunito',
    fontSize: (json['fontSize'] as num?)?.toDouble() ?? 16,
    bold: json['bold'] as bool? ?? false,
    italic: json['italic'] as bool? ?? false,
    pinned: json['pinned'] as bool? ?? false,
    kind: NoteKind.fromName(json['kind'] as String?),
    deltaJson: json['deltaJson'] as String?,
    audioData: json['audioData'] as String?,
    audioDurationMs: (json['audioDurationMs'] as num?)?.toInt() ?? 0,
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    updatedAt:
        DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
  );

  Note copyWith({
    String? title,
    String? content,
    int? color,
    String? fontId,
    double? fontSize,
    bool? bold,
    bool? italic,
    bool? pinned,
    NoteKind? kind,
    String? deltaJson,
    String? audioData,
    int? audioDurationMs,
    bool clearAudio = false,
    DateTime? updatedAt,
  }) => Note(
    id: id,
    title: title ?? this.title,
    content: content ?? this.content,
    color: color ?? this.color,
    fontId: fontId ?? this.fontId,
    fontSize: fontSize ?? this.fontSize,
    bold: bold ?? this.bold,
    italic: italic ?? this.italic,
    pinned: pinned ?? this.pinned,
    kind: kind ?? this.kind,
    deltaJson: deltaJson ?? this.deltaJson,
    audioData: clearAudio ? null : (audioData ?? this.audioData),
    audioDurationMs: clearAudio ? 0 : (audioDurationMs ?? this.audioDurationMs),
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

class TextDoc {
  TextDoc({
    required this.id,
    required this.title,
    required this.deltaJson,
    required this.plainText,
    required this.color,
    required this.createdAt,
    required this.updatedAt,
    this.pinned = false,
  });

  String id;
  String title;
  String deltaJson;
  String plainText;
  int color;
  bool pinned;
  DateTime createdAt;
  DateTime updatedAt;

  String get preview {
    final t = plainText.replaceAll(RegExp(r'\s+'), ' ').trim();
    return t.isEmpty ? 'Чистый лист' : t;
  }

  int get wordCount {
    final t = plainText.trim();
    if (t.isEmpty) return 0;
    return t.split(RegExp(r'\s+')).length;
  }

  int get charCount => plainText.replaceAll('\n', '').length;

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'deltaJson': deltaJson,
    'plainText': plainText,
    'color': color,
    'pinned': pinned,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory TextDoc.fromJson(Map<String, dynamic> json) => TextDoc(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    deltaJson: json['deltaJson'] as String? ?? '[]',
    plainText: json['plainText'] as String? ?? '',
    color: json['color'] as int? ?? 0xFFE3E9D5,
    pinned: json['pinned'] as bool? ?? false,
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
    updatedAt:
        DateTime.tryParse(json['updatedAt'] as String? ?? '') ?? DateTime.now(),
  );

  TextDoc copyWith({
    String? title,
    String? deltaJson,
    String? plainText,
    int? color,
    bool? pinned,
    DateTime? updatedAt,
  }) => TextDoc(
    id: id,
    title: title ?? this.title,
    deltaJson: deltaJson ?? this.deltaJson,
    plainText: plainText ?? this.plainText,
    color: color ?? this.color,
    pinned: pinned ?? this.pinned,
    createdAt: createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
}

class Reminder {
  Reminder({
    required this.id,
    required this.title,
    required this.description,
    required this.dateTime,
    required this.createdAt,
    this.repeat = ReminderRepeat.once,
    this.done = false,
    this.color = 0xFFC9DDB9,
    this.mode = ReminderMode.notification,
    this.soundId = 'chime',
    this.customSoundData,
    this.customSoundName,
  });

  String id;
  String title;
  String description;
  DateTime dateTime;
  ReminderRepeat repeat;
  ReminderMode mode;
  bool done;
  int color;
  String soundId;
  String? customSoundData;
  String? customSoundName;
  DateTime createdAt;

  bool get isOverdue => !done && dateTime.isBefore(DateTime.now());

  ReminderSound? get sound => ReminderSound.byId(soundId);

  bool get isCustomSound => soundId == 'custom' && customSoundData != null;

  String get soundLabel => isCustomSound
      ? (customSoundName?.trim().isNotEmpty == true
            ? customSoundName!
            : 'Свой звук')
      : (sound?.label ?? 'Киви-чайм');

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'dateTime': dateTime.toIso8601String(),
    'repeat': repeat.name,
    'mode': mode.name,
    'done': done,
    'color': color,
    'soundId': soundId,
    'customSoundData': customSoundData,
    'customSoundName': customSoundName,
    'createdAt': createdAt.toIso8601String(),
  };

  factory Reminder.fromJson(Map<String, dynamic> json) => Reminder(
    id: json['id'] as String,
    title: json['title'] as String? ?? '',
    description: json['description'] as String? ?? '',
    dateTime:
        DateTime.tryParse(json['dateTime'] as String? ?? '') ?? DateTime.now(),
    repeat: ReminderRepeat.values.firstWhere(
      (r) => r.name == json['repeat'],
      orElse: () => ReminderRepeat.once,
    ),
    mode: ReminderMode.values.firstWhere(
      (m) => m.name == json['mode'],
      orElse: () => ReminderMode.notification,
    ),
    done: json['done'] as bool? ?? false,
    color: json['color'] as int? ?? 0xFFC9DDB9,
    soundId: json['soundId'] as String? ?? 'chime',
    customSoundData: json['customSoundData'] as String?,
    customSoundName: json['customSoundName'] as String?,
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
  );

  Reminder copyWith({
    String? title,
    String? description,
    DateTime? dateTime,
    ReminderRepeat? repeat,
    ReminderMode? mode,
    bool? done,
    int? color,
    String? soundId,
    String? customSoundData,
    String? customSoundName,
    bool clearCustomSound = false,
  }) => Reminder(
    id: id,
    title: title ?? this.title,
    description: description ?? this.description,
    dateTime: dateTime ?? this.dateTime,
    repeat: repeat ?? this.repeat,
    mode: mode ?? this.mode,
    done: done ?? this.done,
    color: color ?? this.color,
    soundId: soundId ?? this.soundId,
    customSoundData: clearCustomSound
        ? null
        : (customSoundData ?? this.customSoundData),
    customSoundName: clearCustomSound
        ? null
        : (customSoundName ?? this.customSoundName),
    createdAt: createdAt,
  );
}

enum WidgetKind {
  notes,
  texts,
  reminders;

  String get label => switch (this) {
    WidgetKind.notes => 'Заметки',
    WidgetKind.texts => 'Тексты',
    WidgetKind.reminders => 'Напоминания',
  };

  String get defaultTitle => switch (this) {
    WidgetKind.notes => 'Мои заметки',
    WidgetKind.texts => 'Мои тексты',
    WidgetKind.reminders => 'Мои напоминания',
  };

  static WidgetKind fromName(String? name) => WidgetKind.values.firstWhere(
    (k) => k.name == name,
    orElse: () => WidgetKind.notes,
  );
}

enum WidgetStyle {
  glass,
  paper,
  minimal;

  String get label => switch (this) {
    WidgetStyle.glass => 'Стекло',
    WidgetStyle.paper => 'Бумага',
    WidgetStyle.minimal => 'Минимал',
  };

  static WidgetStyle fromName(String? name) => WidgetStyle.values.firstWhere(
    (s) => s.name == name,
    orElse: () => WidgetStyle.glass,
  );
}

class WidgetLine {
  const WidgetLine(this.title, this.subtitle, this.color, {this.id = ''});

  final String id;
  final String title;
  final String subtitle;
  final int color;
}

class WidgetConfig {
  WidgetConfig({
    required this.id,
    required this.kind,
    required this.title,
    required this.color,
    required this.style,
    required this.createdAt,
    this.imageId = 'kiwi',
    this.imageData,
    this.showCount = true,
    this.itemId,
  });

  String id;
  WidgetKind kind;
  String title;
  int color;
  WidgetStyle style;
  String imageId;
  String? imageData;
  bool showCount;

  /// Какой именно текст, заметка или напоминание показываются в виджете.
  String? itemId;
  DateTime createdAt;

  bool get isCustomImage => imageId == 'custom' && imageData != null;

  Map<String, dynamic> toJson() => {
    'id': id,
    'kind': kind.name,
    'title': title,
    'color': color,
    'style': style.name,
    'imageId': imageId,
    'imageData': imageData,
    'showCount': showCount,
    'itemId': itemId,
    'createdAt': createdAt.toIso8601String(),
  };

  factory WidgetConfig.fromJson(Map<String, dynamic> json) => WidgetConfig(
    id: json['id'] as String,
    kind: WidgetKind.fromName(json['kind'] as String?),
    title: json['title'] as String? ?? 'KiwiText',
    color: json['color'] as int? ?? kNoteColors[1],
    style: WidgetStyle.fromName(json['style'] as String?),
    imageId: json['imageId'] as String? ?? 'kiwi',
    imageData: json['imageData'] as String?,
    showCount: json['showCount'] as bool? ?? true,
    itemId: json['itemId'] as String?,
    createdAt:
        DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
  );
}

class AppSettings {
  AppSettings({
    this.style = UiStyle.standard,
    this.dark = true,
    this.textScale = 1.0,
    this.accentIndex = 0,
    this.animations = true,
    this.defaultNoteFont = 'nunito',
    this.compactNav = false,
    Map<int, String>? colorMeanings,
  }) : colorMeanings = colorMeanings ?? {};

  UiStyle style;
  bool dark;
  double textScale;
  int accentIndex;
  bool animations;
  String defaultNoteFont;
  bool compactNav;

  /// Значения цветов: «красный → работа», «синий → дом» и т. д.
  final Map<int, String> colorMeanings;

  String meaningFor(int color) => colorMeanings[color]?.trim() ?? '';

  Map<String, dynamic> toJson() => {
    'style': style.name,
    'dark': dark,
    'textScale': textScale,
    'accentIndex': accentIndex,
    'animations': animations,
    'defaultNoteFont': defaultNoteFont,
    'compactNav': compactNav,
    'colorMeanings': {
      for (final e in colorMeanings.entries) e.key.toString(): e.value,
    },
  };

  factory AppSettings.fromJson(Map<String, dynamic> json) {
    final meanings = <int, String>{};
    final raw = json['colorMeanings'];
    if (raw is Map) {
      raw.forEach((key, value) {
        final color = int.tryParse(key.toString());
        final text = value?.toString().trim() ?? '';
        if (color != null && text.isNotEmpty) meanings[color] = text;
      });
    }
    return AppSettings(
      style: UiStyle.fromId(json['style'] as String?),
      dark: json['dark'] as bool? ?? true,
      textScale: (json['textScale'] as num?)?.toDouble() ?? 1.0,
      accentIndex: (json['accentIndex'] as int?) ?? 0,
      animations: json['animations'] as bool? ?? true,
      defaultNoteFont: json['defaultNoteFont'] as String? ?? 'nunito',
      compactNav: json['compactNav'] as bool? ?? false,
      colorMeanings: meanings,
    );
  }
}

/// Палитра заметок: несколько оттенков киви плюс тёплые и холодные цвета.
const List<int> kNoteColors = [
  0xFFF6F2DA, // кремовый
  0xFFF2D9A6, // песочный
  0xFFFFE59E, // масло
  0xFFFFC9A8, // персик
  0xFFF7B7A3, // коралл
  0xFFF3BFD2, // роза
  0xFFDCCDF2, // лаванда
  0xFFC6D8F5, // василёк
  0xFFB9E1EF, // небо
  0xFFC6E8D5, // мята
  0xFFD7E8A8, // киви
  0xFFBFDD7B, // мякоть
  0xFFD6D2A0, // олива
  0xFFC9B08C, // кожура
  0xFFD8D3CA, // камень
  0xFFE6C9B8, // глина
];

/// Подписи к палитре — для подсказок и значений цветов.
const List<String> kNoteColorNames = [
  'Кремовый',
  'Песочный',
  'Масло',
  'Персик',
  'Коралл',
  'Роза',
  'Лаванда',
  'Василёк',
  'Небо',
  'Мята',
  'Киви',
  'Мякоть',
  'Олива',
  'Кожура',
  'Камень',
  'Глина',
];

String noteColorName(int value) {
  final index = kNoteColors.indexOf(value);
  return index == -1 ? 'Свой цвет' : kNoteColorNames[index];
}

/// Акценты интерфейса: несколько оттенков киви и цвета на любой вкус.
const List<int> kAccentColors = [
  0xFF7FB03E, // киви
  0xFF9BC64A, // лайм
  0xFF5D8E35, // лист
  0xFF6F8F3E, // олива
  0xFF3F8F7A, // мята
  0xFF3E8FA8, // лагуна
  0xFF4A79B0, // небо
  0xFF5D62B0, // индиго
  0xFF8A5FB0, // фиалка
  0xFFB05F86, // роза
  0xFFB86A4A, // коралл
  0xFFB08A3E, // янтарь
  0xFF8A6A4A, // какао
  0xFF767D70, // камень
];

const List<String> kAccentNames = [
  'Киви',
  'Лайм',
  'Лист',
  'Олива',
  'Мята',
  'Лагуна',
  'Небо',
  'Индиго',
  'Фиалка',
  'Роза',
  'Коралл',
  'Янтарь',
  'Какао',
  'Камень',
];

String accentColorName(int value) {
  final index = kAccentColors.indexOf(value);
  return index == -1 ? 'Свой акцент' : kAccentNames[index];
}
