import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timely_flutter/core/models.dart';
import 'package:timely_flutter/data/mappers.dart';
import 'package:timely_flutter/state/app_state.dart';

void main() {
  group('mappers', () {
    test('newUuid is a v4 uuid and unique', () {
      final re = RegExp(
          r'^[0-9a-f]{8}-[0-9a-f]{4}-4[0-9a-f]{3}-[89ab][0-9a-f]{3}-[0-9a-f]{12}$');
      final a = newUuid(), b = newUuid();
      expect(re.hasMatch(a), isTrue);
      expect(re.hasMatch(b), isTrue);
      expect(a, isNot(b));
    });

    test('time and date values are normalised', () {
      expect(hhmm('09:00:00'), '09:00');
      expect(hhmm('13:30'), '13:30');
      expect(ymd('2026-12-11'), '2026-12-11');
      expect(ymd('2026-12-11T00:00:00+00:00'), '2026-12-11');
    });

    test('task survives a row round trip', () {
      final row = {
        'id': 't1',
        'user_id': 'u1',
        'title': 'Лаб',
        'course': 'ӨС',
        'kind': 'lab',
        'deadline': '2026-12-12',
        'priority': 'high',
        'status': 'pending',
        'estimated_minutes': 90,
        'actual_minutes': 10,
        'notes': '',
        'completed_at': null,
        'points_rewarded': false,
      };
      final t = taskFromRow(row);
      expect(t.deadline, '2026-12-12');
      expect(t.estimatedMinutes, 90);
      expect(taskToRow(t), row);
    });

    test('block time columns drop seconds', () {
      final b = blockFromRow({
        'id': 'b1',
        'user_id': 'u1',
        'task_id': 't1',
        'block_date': '2026-12-11',
        'start_time': '11:00:00',
        'end_time': '12:30:00',
        'status': 'scheduled',
        'points_rewarded': false,
      });
      expect(b.start, '11:00');
      expect(b.end, '12:30');
      expect(blockToRow(b)['start_time'], '11:00');
    });

    test('commitment days come back sorted as ints', () {
      final c = commitmentFromRow({
        'id': 'c1',
        'user_id': 'u1',
        'title': 'Клуб',
        'type': 'club',
        'days': [3, 0],
        'start_time': '16:00:00',
        'end_time': '18:00:00',
      });
      expect(c.days, [0, 3]);
    });

    test('session timestamps round trip and orphaned task becomes null', () {
      final s = Session(
        id: 's1',
        userId: 'u1',
        taskId: '',
        date: '2026-12-11',
        startedAt: DateTime.utc(2026, 12, 11, 4, 30).millisecondsSinceEpoch,
        endedAt: DateTime.utc(2026, 12, 11, 5).millisecondsSinceEpoch,
        plannedMinutes: 25,
        minutes: 30,
        pointsEarned: 30,
      );
      final row = sessionToRow(s);
      expect(row['task_id'], isNull);
      final back = sessionFromRow({...row, 'task_id': null});
      expect(back.startedAt, s.startedAt);
      expect(back.endedAt, s.endedAt);
      expect(back.taskId, '');
    });

    test('shop item look colors round trip', () {
      final item = ShopItem(
        id: 'i1',
        name: 'Нил ягаан өнгө',
        type: 'color',
        pricePoints: 150,
        look: const Look(color: Color(0xFF8B5CF6), crown: true),
      );
      final row = shopItemToRow(item);
      expect(row['look_color'], '#8B5CF6');
      expect(row['look_hat'], isNull);
      final back = shopItemFromRow(row);
      expect(back.look.color!.toARGB32(), 0xFF8B5CF6);
      expect(back.look.hat, isNull);
      expect(back.look.crown, isTrue);
    });

    test('shop glasses color round trips', () {
      final item = ShopItem(
        id: 'i2',
        name: 'Цэнхэр шил',
        type: 'accessory',
        pricePoints: 300,
        look: const Look(
          glasses: true,
          glassesColor: Color(0xFF3B82F6),
        ),
      );

      final row = shopItemToRow(item);
      expect(row['look_glasses'], isTrue);
      expect(row['look_glasses_color'], '#3B82F6');

      final back = shopItemFromRow(row);
      expect(back.look.glasses, isTrue);
      expect(back.look.glassesColor!.toARGB32(), 0xFF3B82F6);
    });

    test('numeric columns accept int and double', () {
      expect(
          semesterFromRow({'semester': 1, 'gpa': 4, 'credits': 15}).gpa, 4.0);
      expect(semesterFromRow({'semester': 2, 'gpa': 3.25, 'credits': 16}).gpa,
          3.25);
    });

    test('rpc json payloads keep order and skip empty semesters', () {
      final comps = gradeComponentsToJson([
        GradeComponent(id: 'x', name: 'Лаб', maxScore: 40, score: 36),
        GradeComponent(id: 'y', name: 'Сорил', maxScore: 20, score: 18),
      ]);
      expect(comps.map((c) => c['name']), ['Лаб', 'Сорил']);
      expect(comps.first, {'name': 'Лаб', 'max_score': 40, 'score': 36});

      final sems = semestersToJson([
        SemesterResult(semester: 1, gpa: 3.2, credits: 15),
        null,
        SemesterResult(semester: 3, gpa: 3.5, credits: 16),
      ]);
      expect(sems.map((s) => s['semester']), [1, 3]);
    });

    test('point entry row carries kind and idempotency key', () {
      final row = pointEntryToRow(
        'u1',
        PointEntry(date: '2026-12-11', amount: 20, reason: 'r', key: 'task:t1'),
      );
      expect(row['kind'], 'earn');
      expect(row['entry_key'], 'task:t1');
    });
  });

  group('AppState without Supabase (mock mode)', () {
    test('is ready immediately and not remote', () {
      final app = AppState();
      expect(app.ready, isTrue);
      expect(app.isRemote, isFalse);
    });

    test('async login works with the demo account', () async {
      final app = AppState();
      final ok = await app.login('bolormaa@must.edu.mn', 'Secret123');
      expect(ok.ok, isTrue);
      expect(app.user?.id, 'U01');

      final bad = await AppState().login('bolormaa@must.edu.mn', 'wrong');
      expect(bad.ok, isFalse);
      expect(bad.code, 401);
    });

    test('async signup creates a member and rejects duplicates', () async {
      final app = AppState();
      final r = await app.signup(
          name: 'Тест', email: 'new@must.edu.mn', password: 'Secret123');
      expect(r.ok, isTrue);
      expect(app.user?.role, 'member');

      final dup = await app.signup(
          name: 'Тест', email: 'new@must.edu.mn', password: 'Secret123');
      expect(dup.ok, isFalse);
      expect(dup.code, 409);
    });

    test('password change verifies the current password in mock mode',
        () async {
      final app = AppState();
      await app.login('bolormaa@must.edu.mn', 'Secret123');

      final rejected = await app.changePassword(
        currentPassword: 'wrong',
        newPassword: 'NewSecret123',
      );
      expect(rejected.ok, isFalse);

      final changed = await app.changePassword(
        currentPassword: 'Secret123',
        newPassword: 'NewSecret123',
      );
      expect(changed.ok, isTrue);
      expect(
          (await app.login('bolormaa@must.edu.mn', 'Secret123')).ok, isFalse);
      expect(
          (await app.login('bolormaa@must.edu.mn', 'NewSecret123')).ok, isTrue);
    });

    test('account deletion requires password and removes mock user data',
        () async {
      final app = AppState();
      await app.login('bolormaa@must.edu.mn', 'Secret123');

      final rejected = await app.deleteAccount('wrong');
      expect(rejected.ok, isFalse);
      expect(app.user, isNotNull);

      final deleted = await app.deleteAccount('Secret123');
      expect(deleted.ok, isTrue);
      expect(app.user, isNull);
      expect(app.users.any((u) => u.email == 'bolormaa@must.edu.mn'), isFalse);
      expect(app.allTasks.where((t) => t.userId == 'U01'), isEmpty);
    });

    test('password reset is unavailable without Supabase', () async {
      final result =
          await AppState().sendPasswordResetEmail('person@example.com');

      expect(result.ok, isFalse);
      expect(result.code, 501);
    });

    test('admin counts come from local users', () {
      final app = AppState();
      expect(app.userCount, 2);
      expect(app.memberCount, 1);
    });
  });
}
