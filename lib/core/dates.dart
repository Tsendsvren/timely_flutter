// lib/dates.js-ийн Dart хувилбар.
/// Төхөөрөмжийн орон нутгийн өнөөдрийн огноо.
///
/// Getter ашигласан учир апп асч байх хугацаанд хоног солигдоход утга дахин
/// тооцогдож, огноо 2026-10-22-т тогтмол үлдэхгүй.
String get today {
  final now = DateTime.now();
  return _fmt(DateTime(now.year, now.month, now.day));
}

const List<String> dayNames = ['Да', 'Мя', 'Лх', 'Пү', 'Ба', 'Бя', 'Ня'];
const List<String> fullDayNames = [
  'Даваа',
  'Мягмар',
  'Лхагва',
  'Пүрэв',
  'Баасан',
  'Бямба',
  'Ням'
];

DateTime _parse(String d) {
  final p = d.split('-').map(int.parse).toList();
  return DateTime.utc(p[0], p[1], p[2]);
}

String _fmt(DateTime x) =>
    '${x.year.toString().padLeft(4, '0')}-${x.month.toString().padLeft(2, '0')}-${x.day.toString().padLeft(2, '0')}';

String addDays(String d, int n) => _fmt(_parse(d).add(Duration(days: n)));

/// Даваа = 0 ... Ням = 6
int weekday(String d) => _parse(d).weekday - 1;

String weekStart(String d) => addDays(d, -weekday(d));

int toMin(String t) {
  final p = t.split(':');
  return int.parse(p[0]) * 60 + int.parse(p[1]);
}

String toHHMM(int m) =>
    '${(m ~/ 60).toString().padLeft(2, '0')}:${(m % 60).toString().padLeft(2, '0')}';

int durationMin(String start, String end) => toMin(end) - toMin(start);

final RegExp _dateRe = RegExp(r'^\d{4}-\d{2}-\d{2}$');
final RegExp _timeRe = RegExp(r'^([01]\d|2[0-3]):[0-5]\d$');

bool isDate(String s) {
  if (!_dateRe.hasMatch(s)) return false;
  return DateTime.tryParse('${s}T00:00:00Z') != null;
}

bool isTime(String s) => _timeRe.hasMatch(s);

String dateFromTimestamp(int ms) =>
    _fmt(DateTime.fromMillisecondsSinceEpoch(ms));

int daysBetween(String from, String to) =>
    _parse(to).difference(_parse(from)).inDays;

/// "2026-10-22" -> "Пүрэв, 10-р сарын 22"
String humanDate(String iso) {
  final p = iso.split('-').map(int.parse).toList();
  return '${fullDayNames[weekday(iso)]}, ${p[1]}-р сарын ${p[2]}';
}
