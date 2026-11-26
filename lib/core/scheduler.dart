import 'dates.dart';
import 'models.dart';

const int dayStart = 8 * 60;
const int dayEnd = 21 * 60;

class SchedCtx {
  final List<Lesson> lessons;
  final List<Commitment> commitments;
  final List<Block> blocks;
  const SchedCtx({
    this.lessons = const [],
    this.commitments = const [],
    this.blocks = const [],
  });
}

class Slot {
  final String date, start, end;
  final String? taskId;
  final double score;
  const Slot(this.date, this.start, this.end, {this.taskId, this.score = 0});
}

List<List<int>> busyOn(String date, SchedCtx ctx, [String? ignoreId]) {
  final wd = weekday(date);
  final out = <List<int>>[];
  for (final l in ctx.lessons.where((l) => l.weekday == wd)) {
    out.add([toMin(l.start), toMin(l.end)]);
  }
  for (final c in ctx.commitments.where((c) => c.days.contains(wd))) {
    out.add([toMin(c.start), toMin(c.end)]);
  }
  for (final b in ctx.blocks.where(
      (b) => b.date == date && b.id != ignoreId && b.status != 'missed')) {
    out.add([toMin(b.start), toMin(b.end)]);
  }
  return out;
}

bool isFree(String date, String start, String end, SchedCtx ctx,
    [String? ignoreId]) {
  final s = toMin(start), e = toMin(end);
  return busyOn(date, ctx, ignoreId).every((r) => e <= r[0] || s >= r[1]);
}

Slot? findSlotOnDate(String date, int duration, SchedCtx ctx,
    [String? ignoreId]) {
  final busy = busyOn(date, ctx, ignoreId);
  for (var s = dayStart; s + duration <= dayEnd; s += 30) {
    if (busy.every((r) => s + duration <= r[0] || s >= r[1])) {
      return Slot(date, toHHMM(s), toHHMM(s + duration));
    }
  }
  return null;
}

int blockDuration(Task task) {
  final v = ((task.estimatedMinutes / 15).ceil()) * 15;
  return v.clamp(15, 120).toInt();
}

List<Slot> suggestSlots(Task task, SchedCtx ctx,
    {required String from, int limit = 3}) {
  final dur = blockDuration(task);
  final horizon = addDays(from, 6);
  final last = task.deadline.compareTo(horizon) < 0 ? task.deadline : horizon;
  final out = <Slot>[];
  var i = 0;
  var d = from;
  while (d.compareTo(last) <= 0 && out.length < limit) {
    final slot = findSlotOnDate(d, dur, ctx);
    if (slot != null) {
      final raw = 0.95 - out.length * 0.07;
      final score = (raw * 100).round() / 100;
      out.add(Slot(slot.date, slot.start, slot.end,
          taskId: task.id, score: score < 0.5 ? 0.5 : score));
    }
    i++;
    d = addDays(from, i);
  }
  return out;
}
