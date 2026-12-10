// pages/Planner.jsx + components/SuggestionStrip.jsx-ийн Dart хувилбар.
import 'dart:async';
import 'package:flutter/material.dart';
import '../core/dates.dart';
import '../core/scheduler.dart';
import '../state/app_state.dart';
import '../widgets/common.dart';
import '../widgets/theme.dart';
import '../widgets/week_calendar.dart';

const _pageSize = 5;
const _maxSuggestions = 3;

String _weekLabel(String from, String to) {
  final a = from.split('-').map(int.parse).toList();
  final b = to.split('-').map(int.parse).toList();
  return a[1] == b[1]
      ? '${a[1]}-р сарын ${a[2]} – ${b[2]}'
      : '${a[1]}-р сарын ${a[2]} – ${b[1]}-р сарын ${b[2]}';
}

class PlannerPage extends StatefulWidget {
  const PlannerPage({super.key});

  @override
  State<PlannerPage> createState() => _PlannerPageState();
}

class _PlannerPageState extends State<PlannerPage> {
  String? msg;
  bool msgOk = true;
  Timer? _msgTimer;
  String q = '';
  String status = 'all';
  int page = 1;

  void _say(String text, bool ok) {
    _msgTimer?.cancel();
    setState(() {
      msg = text;
      msgOk = ok;
    });
    _msgTimer = Timer(const Duration(seconds: 5), () {
      if (mounted) setState(() => msg = null);
    });
  }

  @override
  void dispose() {
    _msgTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final start = weekStart(today);
    final end = addDays(start, 6);
    final tasks = app.tasks;
    final blocks = app.blocks;
    final commitments = app.commitments;
    final lessons = app.lessons;
    String titleOf(String id) => app.taskById(id)?.title ?? '';

    // ---- 7 хоногийн календарь ----
    final days = [
      for (var i = 0; i < 7; i++)
        () {
          final d = addDays(start, i);
          final items = <CalItem>[
            for (final l in lessons.where((l) => l.weekday == i))
              CalItem(l.id, l.start, l.end, l.title, 'lesson'),
            for (final c in commitments.where((c) => c.days.contains(i)))
              CalItem(
                  '${c.id}$d',
                  c.start,
                  c.end,
                  c.title,
                  c.type == 'club'
                      ? 'club'
                      : (c.type == 'habit' ? 'free' : 'job')),
            for (final b in blocks.where((b) => b.date == d))
              CalItem(
                b.id,
                b.start,
                b.end,
                '${b.status == 'missed' ? 'Хоцорсон: ' : 'Study: '}${titleOf(b.taskId)}',
                b.status == 'missed'
                    ? 'red'
                    : (b.status == 'done' ? 'grn' : 'task'),
                taskId: b.taskId,
              ),
          ]..sort((a, b) => toMin(a.start).compareTo(toMin(b.start)));
          return CalDay(dayNames[i], d, d == today, items);
        }(),
    ];

    // ---- Сул цагт Study block санал ----
    bool hasFuture(String id) => blocks.any((b) =>
        b.taskId == id &&
        b.status == 'scheduled' &&
        b.date.compareTo(today) >= 0);
    final needsBlock = tasks
        .where((t) => t.status != 'completed' && !hasFuture(t.id))
        .toList()
      ..sort((a, b) => a.deadline.compareTo(b.deadline));
    final ctx =
        SchedCtx(lessons: lessons, commitments: commitments, blocks: blocks);
    final suggestions = needsBlock
        .expand((t) => suggestSlots(t, ctx, from: today, limit: 1))
        .take(_maxSuggestions)
        .toList();

    // ---- Даалгаврын жагсаалт ----
    final needle = q.trim().toLowerCase();
    final filtered = tasks
        .where((t) => status == 'all' || t.status == status)
        .where((t) => t.title.toLowerCase().contains(needle))
        .toList()
      ..sort((a, b) => a.deadline.compareTo(b.deadline));
    final pages = (filtered.length / _pageSize).ceil().clamp(1, 9999).toInt();
    final cur = page.clamp(1, pages).toInt();
    final shown = filtered.skip((cur - 1) * _pageSize).take(_pageSize).toList();

    final nothingYet = tasks.isEmpty && days.every((d) => d.items.isEmpty);

    void add(Slot s) {
      final r = app.addBlock(
          taskId: s.taskId!, date: s.date, start: s.start, end: s.end);
      _say(r.ok ? 'Study block нэмэгдлээ' : r.error!, r.ok);
    }

    void replan() => _say(
        suggestions.isNotEmpty
            ? 'Сул цагийг дахин тооцлоо: ${suggestions.length} санал'
            : 'Сул цагийг дахин тооцлоо: шинэ санал алга',
        true);

    final suggestCard = CollapseCard(
      title: 'Санал болгосон Study block',
      badge: suggestions.isEmpty
          ? null
          : Tag('${suggestions.length}', tone: 'pri'),
      initiallyExpanded: suggestions.isNotEmpty,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (suggestions.isEmpty)
            Text(
              needsBlock.isNotEmpty
                  ? 'Сул цаг олдсонгүй. Deadline эсвэл хугацааг өөрчилнө үү.'
                  : 'Бүх даалгавар төлөвлөгдсөн байна. Шинэ даалгавар нэмбэл энд санал гарна.',
              style: const TextStyle(color: C.mut),
            )
          else
            Wrap(spacing: 10, runSpacing: 10, children: [
              for (final s in suggestions)
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                      color: C.priL, borderRadius: BorderRadius.circular(12)),
                  child: Row(mainAxisSize: MainAxisSize.min, children: [
                    Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                              '${dayNames[weekday(s.date)]} ${s.start}–${s.end}',
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          Text(
                              '${titleOf(s.taskId!)} · ${(s.score * 100).round()}%',
                              style: const TextStyle(
                                  color: C.mut, fontSize: 12.5)),
                        ]),
                    const SizedBox(width: 12),
                    FilledButton(
                        onPressed: () => add(s), child: const Text('Нэмэх')),
                  ]),
                ),
            ]),
        ],
      ),
    );

    final calendar = WeekCalendar(
      days: days,
      onOpenTask: (id) => Navigator.of(context).pushNamed('/tasks/$id'),
    );

    final taskCard = CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Даалгаврууд'),
          Wrap(spacing: 10, runSpacing: 10, children: [
            SizedBox(
              width: 240,
              child: TextField(
                decoration: const InputDecoration(
                    hintText: 'Хайх…',
                    prefixIcon: Icon(Icons.search, size: 20)),
                onChanged: (v) => setState(() {
                  q = v;
                  page = 1;
                }),
              ),
            ),
            SizedBox(
              width: 200,
              child: DropdownButtonFormField<String>(
                initialValue: status,
                items: [
                  const DropdownMenuItem(value: 'all', child: Text('Бүгд')),
                  for (final e in statusLabels.entries)
                    DropdownMenuItem(value: e.key, child: Text(e.value)),
                ],
                onChanged: (v) => setState(() {
                  status = v ?? 'all';
                  page = 1;
                }),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          if (filtered.isEmpty)
            EmptyState(
              title: 'Даалгавар олдсонгүй.',
              child: FilledButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamed('/tasks/new'),
                  child: const Text('Даалгавар нэмэх')),
            )
          else ...[
            for (final t in shown)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: RowItem(
                  onTap: () =>
                      Navigator.of(context).pushNamed('/tasks/${t.id}'),
                  child: Row(children: [
                    Expanded(
                      child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(t.title,
                                style: const TextStyle(
                                    fontWeight: FontWeight.w700)),
                            Text(
                                'Deadline: ${t.deadline} · ${t.actualMinutes}/${t.estimatedMinutes} мин',
                                style: const TextStyle(
                                    color: C.mut, fontSize: 12.5)),
                          ]),
                    ),
                    Tag(priorityLabels[t.priority]![0],
                        tone: priorityLabels[t.priority]![1]),
                    const SizedBox(width: 6),
                    Tag(statusLabels[t.status] ?? t.status, tone: 'gray'),
                  ]),
                ),
              ),
            Row(mainAxisAlignment: MainAxisAlignment.center, children: [
              IconButton(
                  tooltip: 'Өмнөх хуудас',
                  onPressed:
                      cur <= 1 ? null : () => setState(() => page = cur - 1),
                  icon: const Icon(Icons.arrow_back)),
              Text('$cur / $pages', style: const TextStyle(color: C.mut)),
              IconButton(
                  tooltip: 'Дараагийн хуудас',
                  onPressed: cur >= pages
                      ? null
                      : () => setState(() => page = cur + 1),
                  icon: const Icon(Icons.arrow_forward)),
            ]),
          ],
        ],
      ),
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: 'Ухаалаг цаг төлөвлөгч',
          sub:
              '${_weekLabel(start, end)} · Хатуу хуваарь + сул цагт Study block',
          actions: [
            OutlinedButton(
                onPressed: replan, child: const Text('Дахин төлөвлөх')),
            FilledButton(
                onPressed: () => Navigator.of(context).pushNamed('/tasks/new'),
                child: const Text('+ Даалгавар нэмэх')),
          ],
        ),
        const SizedBox(height: 12),
        if (msg != null) (msgOk ? Notice(msg) : ErrorBanner(msg)),
        if (nothingYet) ...[
          CardBox(
            child: EmptyState(
              title:
                  'Одоогоор төлөвлөгөө алга. Даалгавар нэмж Study block санал аваарай.',
              child: FilledButton(
                  onPressed: () =>
                      Navigator.of(context).pushNamed('/tasks/new'),
                  child: const Text('Даалгавар нэмэх')),
            ),
          ),
          const SizedBox(height: 16),
          taskCard,
        ] else ...[
          suggestCard,
          const SizedBox(height: 16),
          // Гар утас: Календарь | Даалгаврууд гэж хоёр таб.
          // Өргөн дэлгэц: өмнөх шиг дараалан.
          SectionTabs(
            wide: Column(children: [
              calendar,
              const SizedBox(height: 16),
              taskCard,
            ]),
            sections: [
              TabSection('Календарь', calendar,
                  icon: Icons.calendar_month_outlined),
              TabSection('Даалгаврууд (${tasks.length})', taskCard,
                  icon: Icons.checklist_rounded),
            ],
          ),
        ],
      ],
    );
  }
}
