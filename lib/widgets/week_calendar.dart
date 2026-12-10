// components/WeekCalendar.jsx-ийн Dart хувилбар: өдөр сонгох таб + цагийн тор.
import 'package:flutter/material.dart';
import '../core/dates.dart';
import 'common.dart';
import 'theme.dart';

class CalItem {
  final String key, start, end, title, tone;
  final String? taskId; // дарахад /tasks/:id руу очно
  const CalItem(this.key, this.start, this.end, this.title, this.tone,
      {this.taskId});
}

class CalDay {
  final String name, date;
  final bool isToday;
  final List<CalItem> items;
  const CalDay(this.name, this.date, this.isToday, this.items);
}

const _legend = [
  ('Хичээл', 'lesson'),
  ('Даалгавар', 'task'),
  ('Ажил', 'job'),
  ('Клуб', 'club'),
  ('Дадал', 'free'),
  ('Дууссан', 'grn'),
  ('Хоцорсон', 'red'),
];

const double _pxPerHour = 72;
const double _calendarViewportHeight = 420;
const int _gridStart = 0;
const int _gridEnd = 24 * 60;
const double _gridPadY = 10;

class WeekCalendar extends StatefulWidget {
  final List<CalDay> days;
  final void Function(String taskId)? onOpenTask;
  const WeekCalendar({super.key, required this.days, this.onOpenTask});

  @override
  State<WeekCalendar> createState() => _WeekCalendarState();
}

class _WeekCalendarState extends State<WeekCalendar> {
  late int active;
  final ScrollController _gridScrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    final i = widget.days.indexWhere((d) => d.isToday);
    active = i < 0 ? 0 : i;
  }

  @override
  void dispose() {
    _gridScrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final days = widget.days;
    const gridStart = _gridStart;
    const gridEnd = _gridEnd;
    const gridBodyHeight = ((24 * 60) / 60) * _pxPerHour;
    const totalHeight = gridBodyHeight + (_gridPadY * 2);

    double yOf(int m) =>
        _gridPadY +
        (((m.clamp(gridStart, gridEnd).toInt() - gridStart) / 60) * _pxPerHour);

    final hours = [for (var m = gridStart; m <= gridEnd; m += 60) m];
    final day = days[active];

    return CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // өдөр сонгох таб
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (var i = 0; i < days.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => setState(() => active = i),
                      child: Container(
                        width: 52,
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        decoration: BoxDecoration(
                          color: i == active ? C.priL : Colors.transparent,
                          border: Border.all(
                              color: i == active
                                  ? C.pri
                                  : (days[i].isToday
                                      ? C.pri.withValues(alpha: 0.4)
                                      : C.line)),
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Column(
                          children: [
                            Text(days[i].name,
                                style: TextStyle(
                                    fontSize: 12,
                                    color: i == active ? C.pri : C.mut)),
                            Text(days[i].date.substring(8),
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: i == active
                                        ? C.pri
                                        : textColor(context))),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: totalHeight < _calendarViewportHeight
                ? totalHeight
                : _calendarViewportHeight,
            child: SingleChildScrollView(
              controller: _gridScrollController,
              child: SizedBox(
                height: totalHeight,
                child: LayoutBuilder(builder: (context, c) {
                  const timeW = 44.0;
                  final colW = c.maxWidth - timeW;
                  return Stack(
                    children: [
                      for (final m in hours) ...[
                        Positioned(
                          left: 0,
                          top: yOf(m) - 7,
                          child: SizedBox(
                            width: timeW,
                            child: Text(
                              '${(m ~/ 60).toString().padLeft(2, '0')}:00',
                              style: const TextStyle(
                                fontSize: 10.5,
                                color: C.mut,
                              ),
                            ),
                          ),
                        ),
                        Positioned(
                          left: timeW,
                          width: colW,
                          top: yOf(m),
                          child: Container(height: 1, color: C.line),
                        ),
                      ],
                      if (day.items.isEmpty)
                        Positioned(
                          left: timeW,
                          width: colW,
                          top: _gridPadY + 8,
                          child: const Center(
                            child: Text('Сул', style: TextStyle(color: C.mut)),
                          ),
                        ),
                      for (final it in day.items)
                        Positioned(
                          left: timeW + 2,
                          width: colW - 4,
                          top: yOf(toMin(it.start)) + 1,
                          height:
                              ((yOf(toMin(it.end)) - yOf(toMin(it.start)) - 3)
                                      .clamp(24, 9999))
                                  .toDouble(),
                          child: _Event(
                            item: it,
                            onTap: it.taskId == null
                                ? null
                                : () => widget.onOpenTask?.call(it.taskId!),
                          ),
                        ),
                    ],
                  );
                }),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 14,
            runSpacing: 6,
            children: [
              for (final l in _legend)
                Row(mainAxisSize: MainAxisSize.min, children: [
                  Container(
                    width: 10,
                    height: 10,
                    decoration: BoxDecoration(
                        color: toneSolid(l.$2),
                        borderRadius: BorderRadius.circular(3)),
                  ),
                  const SizedBox(width: 5),
                  Text(l.$1,
                      style: const TextStyle(fontSize: 12, color: C.mut)),
                ]),
            ],
          ),
        ],
      ),
    );
  }
}

class _Event extends StatelessWidget {
  final CalItem item;
  final VoidCallback? onTap;
  const _Event({required this.item, this.onTap});

  @override
  Widget build(BuildContext context) {
    final fg = toneFg(item.tone);
    return Tooltip(
      message: '${item.title} ${item.start}–${item.end}',
      child: Material(
        color: toneBg(item.tone),
        borderRadius: BorderRadius.circular(8),
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: Border(
                  left: BorderSide(color: toneSolid(item.tone), width: 3)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w700, color: fg)),
                Flexible(
                  child: Text('${item.start}–${item.end}',
                      maxLines: 1,
                      overflow: TextOverflow.clip,
                      style: TextStyle(fontSize: 11, color: fg)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
