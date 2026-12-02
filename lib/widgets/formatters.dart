const List<String> kMonthsGenitive = [
  'января',
  'февраля',
  'марта',
  'апреля',
  'мая',
  'июня',
  'июля',
  'августа',
  'сентября',
  'октября',
  'ноября',
  'декабря',
];

const List<String> kMonthsNominative = [
  'Январь',
  'Февраль',
  'Март',
  'Апрель',
  'Май',
  'Июнь',
  'Июль',
  'Август',
  'Сентябрь',
  'Октябрь',
  'Ноябрь',
  'Декабрь',
];

String two(int v) => v.toString().padLeft(2, '0');

String formatDateRu(DateTime d) =>
    '${d.day} ${kMonthsGenitive[d.month - 1]} ${d.year}';

String formatDateTimeRu(DateTime d) =>
    '${d.day} ${kMonthsGenitive[d.month - 1]} ${d.year}, ${two(d.hour)}:${two(d.minute)}';

String formatShortDateTime(DateTime d) =>
    '${two(d.day)}.${two(d.month)}.${d.year} · ${two(d.hour)}:${two(d.minute)}';

String relativeReminder(DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final target = DateTime(d.year, d.month, d.day);
  final diff = target.difference(today).inDays;
  final time = '${two(d.hour)}:${two(d.minute)}';
  if (d.isBefore(now) && diff <= 0) return 'просрочено · $time';
  if (diff == 0) return 'сегодня, $time';
  if (diff == 1) return 'завтра, $time';
  if (diff == 2) return 'послезавтра, $time';
  if (diff < 0) return '${-diff} дн. назад';
  if (diff < 7) return 'через $diff дн., $time';
  return formatShortDateTime(d);
}
