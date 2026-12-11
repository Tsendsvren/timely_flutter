// Supabase (Postgres) мөр ↔ Dart модель хөрвүүлэлт. Цэвэр функцүүд (сүлжээ ашиглахгүй).
//
// Дүрэм:
//  * date  → 'YYYY-MM-DD' (String)   * time → 'HH:mm' (DB 'HH:mm:ss' буцаадаг тул тайрна)
//  * timestamptz ↔ epoch миллисекунд (Session.startedAt/endedAt)
//  * numeric нь JSON-д int эсвэл double ирдэг тул үргэлж num-аар уншина.
import 'dart:math';
import 'package:flutter/painting.dart' show Color;
import '../core/models.dart';

typedef DbRow = Map<String, dynamic>;

// ---------------- туслах ----------------
final Random _rng = Random.secure();

/// RFC 4122 v4 UUID. Клиент талд ID үүсгэснээр optimistic update хийх боломжтой.
String newUuid() {
  final b = List<int>.generate(16, (_) => _rng.nextInt(256));
  b[6] = (b[6] & 0x0f) | 0x40;
  b[8] = (b[8] & 0x3f) | 0x80;
  String h(int i) => b[i].toRadixString(16).padLeft(2, '0');
  return '${h(0)}${h(1)}${h(2)}${h(3)}-${h(4)}${h(5)}-${h(6)}${h(7)}-'
      '${h(8)}${h(9)}-${h(10)}${h(11)}${h(12)}${h(13)}${h(14)}${h(15)}';
}

String hhmm(Object? v) {
  final s = '$v';
  return s.length >= 5 ? s.substring(0, 5) : s;
}

String ymd(Object? v) {
  final s = '$v';
  return s.length >= 10 ? s.substring(0, 10) : s;
}

int _i(Object? v) => (v as num).toInt();
double _d(Object? v) => (v as num).toDouble();
String _s(Object? v) => (v as String?) ?? '';

String? colorToHex(Color? c) {
  if (c == null) return null;
  final rgb = c.toARGB32() & 0xFFFFFF;
  return '#${rgb.toRadixString(16).padLeft(6, '0').toUpperCase()}';
}

Color? hexToColor(Object? v) {
  if (v == null) return null;
  final s = '$v'.replaceFirst('#', '');
  if (s.length != 6) return null;
  final n = int.tryParse(s, radix: 16);
  return n == null ? null : Color(0xFF000000 | n);
}

String _isoUtc(int ms) =>
    DateTime.fromMillisecondsSinceEpoch(ms, isUtc: true).toIso8601String();

// ---------------- lessons ----------------
Lesson lessonFromRow(DbRow r) => Lesson(
      id: r['id'] as String,
      userId: r['user_id'] as String,
      weekday: _i(r['weekday']),
      start: hhmm(r['start_time']),
      end: hhmm(r['end_time']),
      title: _s(r['title']),
      room: _s(r['room']),
    );

// ---------------- tasks ----------------
Task taskFromRow(DbRow r) => Task(
      id: r['id'] as String,
      userId: r['user_id'] as String,
      title: _s(r['title']),
      course: _s(r['course']),
      kind: _s(r['kind']).isEmpty ? 'assignment' : _s(r['kind']),
      deadline: ymd(r['deadline']),
      priority: _s(r['priority']),
      estimatedMinutes: _i(r['estimated_minutes']),
      actualMinutes: _i(r['actual_minutes']),
      status: _s(r['status']).isEmpty ? 'pending' : _s(r['status']),
      notes: _s(r['notes']),
      completedAt: r['completed_at'] == null ? null : ymd(r['completed_at']),
      pointsRewarded: r['points_rewarded'] == true,
    );

DbRow taskToRow(Task t) => {
      'id': t.id,
      'user_id': t.userId,
      'title': t.title,
      'course': t.course,
      'kind': t.kind,
      'deadline': t.deadline,
      'priority': t.priority,
      'status': t.status,
      'estimated_minutes': t.estimatedMinutes,
      'actual_minutes': t.actualMinutes,
      'notes': t.notes,
      'completed_at': t.completedAt,
      'points_rewarded': t.pointsRewarded,
    };

// ---------------- blocks ----------------
Block blockFromRow(DbRow r) => Block(
      id: r['id'] as String,
      userId: r['user_id'] as String,
      taskId: r['task_id'] as String,
      date: ymd(r['block_date']),
      start: hhmm(r['start_time']),
      end: hhmm(r['end_time']),
      status: _s(r['status']).isEmpty ? 'scheduled' : _s(r['status']),
      pointsRewarded: r['points_rewarded'] == true,
    );

DbRow blockToRow(Block b) => {
      'id': b.id,
      'user_id': b.userId,
      'task_id': b.taskId,
      'block_date': b.date,
      'start_time': b.start,
      'end_time': b.end,
      'status': b.status,
      'points_rewarded': b.pointsRewarded,
    };

// ---------------- commitments ----------------
Commitment commitmentFromRow(DbRow r) => Commitment(
      id: r['id'] as String,
      userId: r['user_id'] as String,
      title: _s(r['title']),
      type: _s(r['type']),
      days: (r['days'] as List).map(_i).toList()..sort(),
      start: hhmm(r['start_time']),
      end: hhmm(r['end_time']),
    );

DbRow commitmentToRow(Commitment c) => {
      'id': c.id,
      'user_id': c.userId,
      'title': c.title,
      'type': c.type,
      'days': c.days,
      'start_time': c.start,
      'end_time': c.end,
    };

// ---------------- focus sessions ----------------
Session sessionFromRow(DbRow r) => Session(
      id: r['id'] as String,
      userId: r['user_id'] as String,
      taskId: (r['task_id'] as String?) ?? '',
      blockId: r['block_id'] as String?,
      date: ymd(r['session_date']),
      startedAt: DateTime.parse(r['started_at'] as String)
          .millisecondsSinceEpoch,
      plannedMinutes: _i(r['planned_minutes']),
      minutes: _i(r['minutes']),
      pointsEarned: _i(r['points_earned']),
      status: _s(r['status']).isEmpty ? 'stopped' : _s(r['status']),
      endedAt: r['ended_at'] == null
          ? null
          : DateTime.parse(r['ended_at'] as String).millisecondsSinceEpoch,
    );

DbRow sessionToRow(Session s) => {
      'id': s.id,
      'user_id': s.userId,
      'task_id': s.taskId.isEmpty ? null : s.taskId,
      'block_id': s.blockId,
      'session_date': s.date,
      'started_at': _isoUtc(s.startedAt),
      'ended_at': s.endedAt == null ? null : _isoUtc(s.endedAt!),
      'planned_minutes': s.plannedMinutes,
      'minutes': s.minutes,
      'points_earned': s.pointsEarned,
      'status': s.status,
    };

// ---------------- grades ----------------
Grade gradeFromRow(DbRow r, List<GradeComponent> components) => Grade(
      id: r['id'] as String,
      userId: r['user_id'] as String,
      courseName: _s(r['course_name']),
      credits: _i(r['credits']),
      attendance: _i(r['attendance']),
      lab: _i(r['lab']),
      quiz: _i(r['quiz']),
      exam: r['exam'] == null ? null : _i(r['exam']),
      examEnteredAt:
          r['exam_entered_at'] == null ? null : ymd(r['exam_entered_at']),
      examName: _s(r['exam_name']).isEmpty ? 'Шалгалт' : _s(r['exam_name']),
      examMax: r['exam_max'] == null ? 30 : _i(r['exam_max']),
      components: components,
    );

DbRow gradeToRow(Grade g) => {
      'id': g.id,
      'user_id': g.userId,
      'course_name': g.courseName,
      'credits': g.credits,
      'attendance': g.attendance,
      'lab': g.lab,
      'quiz': g.quiz,
      'exam': g.exam,
      'exam_entered_at': g.examEnteredAt,
      'exam_name': g.examName,
      'exam_max': g.examMax,
    };

GradeComponent gradeComponentFromRow(DbRow r) => GradeComponent(
      id: r['id'] as String,
      name: _s(r['name']),
      maxScore: _i(r['max_score']),
      score: _i(r['score']),
    );

/// `replace_grade_components` RPC-ийн jsonb параметр (дараалал = position).
List<DbRow> gradeComponentsToJson(List<GradeComponent> list) => [
      for (final c in list)
        {'name': c.name, 'max_score': c.maxScore, 'score': c.score}
    ];

// ---------------- semesters ----------------
SemesterResult semesterFromRow(DbRow r) => SemesterResult(
      semester: _i(r['semester']),
      gpa: _d(r['gpa']),
      credits: _i(r['credits']),
    );

/// `save_gpa_goal` RPC-ийн jsonb параметр: хоосон (null) улирлыг оруулахгүй.
List<DbRow> semestersToJson(List<SemesterResult?> list) => [
      for (final s in list)
        if (s != null)
          {'semester': s.semester, 'gpa': s.gpa, 'credits': s.credits}
    ];

// ---------------- shop ----------------
ShopItem shopItemFromRow(DbRow r) => ShopItem(
      id: r['id'] as String,
      name: _s(r['name']),
      type: _s(r['type']),
      pricePoints: _i(r['price_points']),
      isActive: r['is_active'] != false,
      look: Look(
        color: hexToColor(r['look_color']),
        hat: hexToColor(r['look_hat']),
        glasses: r['look_glasses'] == true,
        crown: r['look_crown'] == true,
      ),
    );

DbRow shopItemToRow(ShopItem i) => {
      'id': i.id,
      'name': i.name,
      'type': i.type,
      'price_points': i.pricePoints,
      'is_active': i.isActive,
      'look_color': colorToHex(i.look.color),
      'look_hat': colorToHex(i.look.hat),
      'look_glasses': i.look.glasses,
      'look_crown': i.look.crown,
    };

// ---------------- points ----------------
PointEntry pointEntryFromRow(DbRow r) => PointEntry(
      date: ymd(r['entry_date']),
      amount: _i(r['amount']),
      reason: _s(r['reason']),
      key: r['entry_key'] as String?,
      sourceId: r['source_id'] as String?,
    );

DbRow pointEntryToRow(String userId, PointEntry e, {String kind = 'earn'}) => {
      'user_id': userId,
      'kind': kind,
      'amount': e.amount,
      'reason': e.reason,
      'entry_key': e.key,
      'source_id': e.sourceId,
      'entry_date': e.date,
    };
