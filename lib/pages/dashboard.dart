// pages/Dashboard.jsx-ийн Dart хувилбар.
import 'package:flutter/material.dart';
import '../core/companion.dart' show NextStep;
import '../core/dates.dart';
import '../core/models.dart';
import '../core/rewards.dart';
import '../state/app_state.dart';
import '../widgets/charts.dart';
import '../widgets/companion_card.dart';
import '../widgets/common.dart';
import '../widgets/theme.dart';

const _focusGoalMin = 180;
const _pointsGoal = 150;

double _round1(num n) => (n * 10).round() / 10;
String _h(double v) => v == v.roundToDouble() ? v.toInt().toString() : v.toString();

class _Item {
  final String key, start, end, title, sub, tag, tone;
  final Block? block;
  _Item(this.key, this.start, this.end, this.title, this.sub, this.tag, this.tone, {this.block});
}

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final user = app.user!;
    if (user.role == 'admin') return _AdminHome(name: user.name);

    final profile = app.profile!;
    final wd = weekday(today);
    final blocks = app.blocks;
    final commitments = app.commitments;
    final lessons = app.lessons;
    String taskTitle(String id) => app.taskById(id)?.title ?? 'Даалгавар';

    // ---- Өнөөдрийн хуваарь ----
    final items = <_Item>[
      for (final l in lessons.where((l) => l.weekday == wd))
        _Item(l.id, l.start, l.end, l.title, l.room, 'Хичээл', 'lesson'),
      for (final c in commitments.where((c) => c.days.contains(wd)))
        _Item(c.id, c.start, c.end, c.title, 'Гадуурх ачаалал', 'Commitment',
            c.type == 'club' ? 'club' : (c.type == 'habit' ? 'free' : 'job')),
      for (final b in blocks.where((b) => b.date == today && b.status != 'missed'))
        _Item(b.id, b.start, b.end, 'Study block: ${taskTitle(b.taskId)}',
            b.status == 'done' ? 'Дууссан' : 'Санал болгосон', 'Study block', 'pri',
            block: b),
    ]..sort((a, b) => toMin(a.start).compareTo(toMin(b.start)));

    // ---- Долоо хоногийн ачаалал ----
    final ws = weekStart(today);
    final workload = [
      for (var i = 0; i < 7; i++)
        () {
          final d = addDays(ws, i);
          final mins = lessons.where((l) => l.weekday == i).fold<int>(0, (a, l) => a + durationMin(l.start, l.end)) +
              commitments.where((c) => c.days.contains(i)).fold<int>(0, (a, c) => a + durationMin(c.start, c.end)) +
              blocks
                  .where((b) => b.date == d && b.status != 'missed')
                  .fold<int>(0, (a, b) => a + durationMin(b.start, b.end));
          return DayLoad(dayNames[i], d, _round1(mins / 60));
        }(),
    ];
    final total = _round1(workload.fold<double>(0, (a, w) => a + w.hours));

    // ---- Өчигдрийн гүйцэтгэл ----
    final y = addDays(today, -1);
    final yBlocks = blocks.where((b) => b.date == y).toList();
    final yDone = yBlocks.where((b) => b.status == 'done').length;
    final yRate = yBlocks.isEmpty ? 0 : (yDone / yBlocks.length * 100).round();
    final yMinutes = app.sessions.where((s) => s.date == y).fold<int>(0, (a, s) => a + s.minutes);
    final yPoints =
        profile.pointsLog.where((e) => e.date == y).fold<int>(0, (a, e) => a + e.amount);
    final hasYesterday = yBlocks.isNotEmpty || yMinutes > 0;

    final studyItems = items.where((i) => i.block != null).toList();
    final studyDone = studyItems.where((i) => i.block!.status == 'done').length;
    final plannedH = _round1(items
            .where((i) => i.tone != 'lesson')
            .fold<int>(0, (a, i) => a + (toMin(i.end) - toMin(i.start))) /
        60);

    final level = levelProgress(app.earnedPoints);
    final focusDates = productiveFocusDates(app.sessions);
    final sortedFocus = focusDates.toList()..sort();
    final latestStreak =
        sortedFocus.isEmpty ? 0 : currentFocusStreak(sortedFocus.last, focusDates);
    final equipped = app.equippedItems;

    final schedule = CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle(
            'Өнөөдрийн хуваарь',
            trailing: studyItems.isEmpty
                ? null
                : Tag('$studyDone/${studyItems.length} Study block дууссан',
                    tone: studyDone == studyItems.length ? 'grn' : 'pri'),
          ),
          if (items.isEmpty)
            EmptyState(
              title: 'Өнөөдөр төлөвлөгөө алга.',
              child: FilledButton(
                  onPressed: () => Navigator.of(context).pushNamed('/tasks/new'),
                  child: const Text('Даалгавар нэмэх')),
            )
          else
            for (final i in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: _ScheduleRow(item: i, app: app),
              ),
        ],
      ),
    );

    final load = CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SectionTitle('Долоо хоногийн ачаалал (цаг)',
              trailing: Text('Нийт ${_h(total)} цаг',
                  style: const TextStyle(color: C.mut, fontSize: 12.5))),
          WorkloadChart(data: workload, todayDate: today),
        ],
      ),
    );

    final side = Column(
      children: [
        CardBox(
          child: Column(
            children: [
              CatCompanion(
                size: 150,
                meters: true,
                onNextStep: (s) => _goNext(context, s),
              ),
              const SizedBox(height: 8),
              Text('Timely · Level ${level.level}',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              ProgressBar(value: level.progress, max: level.required),
              const SizedBox(height: 6),
              Text('Дараагийн түвшин хүртэл ${level.required - level.progress} оноо',
                  style: const TextStyle(color: C.mut, fontSize: 12.5)),
              Text('Сүүлийн focus streak: $latestStreak өдөр · нэг өдөр өнжих grace-тэй',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: C.mut, fontSize: 12.5)),
              const SizedBox(height: 8),
              if (equipped.isNotEmpty)
                Wrap(spacing: 6, children: [for (final i in equipped) Tag(i.name, tone: 'amb')])
              else
                OutlinedButton(
                    onPressed: () => Navigator.of(context).pushNamed('/gamification/shop'),
                    child: const Text('Дэлгүүр рүү очих')),
            ],
          ),
        ),
        const SizedBox(height: 16),
        CardBox(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SectionTitle('Өчигдрийн гүйцэтгэл'),
              if (!hasYesterday)
                const Text(
                    'Өчигдөр бүртгэгдсэн гүйцэтгэл алга. Focus Timer ашиглаж эхэлмэгц энд харагдана.',
                    style: TextStyle(color: C.mut, fontSize: 13))
              else ...[
                _Metric('Study block', '$yDone / ${yBlocks.length}',
                    ProgressBar(value: yDone, max: yBlocks.isEmpty ? 1 : yBlocks.length)),
                _Metric('Focus хугацаа', '$yMinutes мин',
                    ProgressBar(value: yMinutes, max: _focusGoalMin, tone: 'blu')),
                _Metric('Авсан оноо', '+$yPoints',
                    ProgressBar(value: yPoints, max: _pointsGoal, tone: 'amb')),
              ],
            ],
          ),
        ),
      ],
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(
          title: 'Сайн байна уу, ${user.name.split(' ').first}',
          sub: '${humanDate(today)} · Өнөөдөр ${studyItems.length} Study block төлөвлөгдсөн',
          actions: [
            FilledButton(
                onPressed: () => Navigator.of(context).pushNamed('/tasks/new'),
                child: const Text('+ Даалгавар нэмэх')),
          ],
        ),
        const SizedBox(height: 16),
        TwoCol(
          left: Column(children: [
            StatsRow(children: [
              StatCard(
                  label: 'Study block',
                  value: '${studyItems.length}',
                  hint: 'өнөөдөр',
                  icon: Icons.calendar_today_outlined),
              StatCard(
                  label: 'Төлөвлөсөн цаг',
                  value: '${_h(plannedH)} цаг',
                  hint: 'блок + ачаалал',
                  icon: Icons.schedule,
                  tone: 'blu'),
              StatCard(
                  label: 'Өчигдрийн гүйцэтгэл',
                  value: '$yRate%',
                  hint: '$yDone/${yBlocks.length} блок дууссан',
                  icon: Icons.check_circle_outline,
                  tone: 'grn'),
            ]),
            const SizedBox(height: 16),
            schedule,
            const SizedBox(height: 16),
            load,
          ]),
          right: side,
        ),
      ],
    );
  }
}

void _goNext(BuildContext context, NextStep s) {
  final route = s.taskId != null ? '${s.route}?task=${s.taskId}' : s.route;
  Navigator.of(context).pushNamed(route);
}

class _Metric extends StatelessWidget {
  final String label, value;
  final Widget bar;
  const _Metric(this.label, this.value, this.bar);

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(label),
            Text(value, style: const TextStyle(fontWeight: FontWeight.w700)),
          ]),
          const SizedBox(height: 4),
          bar,
        ]),
      );
}

class _ScheduleRow extends StatelessWidget {
  final _Item item;
  final AppState app;
  const _ScheduleRow({required this.item, required this.app});

  @override
  Widget build(BuildContext context) {
    final done = item.block?.status == 'done';
    final b = item.block;
    return RowItem(
      color: done ? C.grnL.withValues(alpha: 0.5) : null,
      child: Wrap(
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 10,
        runSpacing: 6,
        children: [
          Text('${item.start} – ${item.end}',
              style: const TextStyle(fontWeight: FontWeight.w600, fontFeatures: [])),
          Container(
              width: 4,
              height: 30,
              decoration: BoxDecoration(
                  color: toneSolid(item.tone), borderRadius: BorderRadius.circular(2))),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 120, maxWidth: 360),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(item.title, style: const TextStyle(fontWeight: FontWeight.w700)),
              Text(item.sub, style: const TextStyle(color: C.mut, fontSize: 12.5)),
            ]),
          ),
          Tag(item.tag, tone: done ? 'grn' : item.tone),
          if (b != null && !done) ...[
            TextButton(
                onPressed: () => Navigator.of(context)
                    .pushNamed('/focus-timer?task=${b.taskId}&block=${b.id}'),
                child: const Text('Эхлүүлэх')),
            TextButton(
                onPressed: () => _complete(context, b),
                child: const Text('Дууссан')),
          ],
          if (b != null && done)
            TextButton(
                onPressed: () => app.updateBlockStatus(b.id, 'scheduled'),
                child: const Text('Буцаах')),
        ],
      ),
    );
  }

  void _complete(BuildContext context, Block b) {
    final r = app.updateBlockStatus(b.id, 'done');
    if (r.ok && r.pointsEarned > 0) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('+${r.pointsEarned} оноо авлаа')));
    }
  }
}

class _AdminHome extends StatelessWidget {
  final String name;
  const _AdminHome({required this.name});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final active = app.shopItems.where((i) => i.isActive).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        PageHeader(title: 'Админ самбар', sub: 'Сайн байна уу, $name'),
        const SizedBox(height: 16),
        StatsRow(children: [
          StatCard(label: 'Идэвхтэй бараа', value: '$active', icon: Icons.storefront_outlined),
          StatCard(
              label: 'Нийт худалдан авалт',
              value: '${app.purchases}',
              icon: Icons.shopping_bag_outlined,
              tone: 'amb'),
          StatCard(
              label: 'Хэрэглэгч',
              value: '${app.users.length}',
              icon: Icons.people_outline,
              tone: 'grn'),
        ]),
        const SizedBox(height: 16),
        FilledButton(
            onPressed: () => Navigator.of(context).pushNamed('/admin/shop'),
            child: const Text('Дэлгүүр удирдах')),
      ],
    );
  }
}
