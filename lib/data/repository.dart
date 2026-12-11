// Supabase-тэй харилцах цорын ганц давхарга. supabase_flutter-ийг зөвхөн энд импортолно.
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:supabase_flutter/supabase_flutter.dart' hide User, Session;
import '../core/models.dart';
import 'mappers.dart';
import 'seed.dart';

/// Админ самбарын нэгтгэсэн тоо (`admin_stats()` RPC).
class AdminStats {
  final int users, members, purchases;
  const AdminStats(
      {required this.users, required this.members, required this.purchases});
}

/// Нэвтэрсэн хэрэглэгчийн бүх өгөгдлийн агшин зураг.
class RemoteSnapshot {
  final SeedData data;
  final bool darkMode;
  final AdminStats? stats;
  const RemoteSnapshot(
      {required this.data, required this.darkMode, this.stats});
}

/// Алдааг хэрэглэгчид харуулах монгол мессеж болгоно.
String describeError(Object e) {
  if (e is PostgrestException) {
    switch (e.hint) {
      case 'insufficient_points':
        return 'Оноо хүрэхгүй байна';
      case 'already_owned':
        return 'Энэ бараа аль хэдийн авсан байна';
      case 'item_not_found':
        return 'Бараа олдсонгүй';
      case 'not_owned':
        return 'Энэ бараа танд байхгүй';
      case 'forbidden':
        return 'Админ эрх шаардлагатай';
      case 'unauthenticated':
        return 'Нэвтрэх шаардлагатай';
    }
    if (e.code == '23505') return 'Ийм утга аль хэдийн бүртгэлтэй байна';
    if (e.code == '42501') return 'Эрх хүрэлцэхгүй байна';
    return e.message;
  }
  if (e is AuthException) return e.message;
  final s = e.toString();
  if (s.contains('SocketException') ||
      s.contains('ClientException') ||
      s.contains('Failed host lookup') ||
      s.contains('TimeoutException')) {
    return 'Сүлжээний холболт алдаатай байна';
  }
  return s;
}

class TimelyRepository {
  TimelyRepository(this._c);

  final SupabaseClient _c;

  // ====================================================================
  // AUTH
  // ====================================================================
  String? get currentUserId => _c.auth.currentUser?.id;

  /// Token дууссан/гарсан үед `true` дамжуулна.
  Stream<bool> get signedOut => _c.auth.onAuthStateChange
      .where((s) => s.event == AuthChangeEvent.signedOut)
      .map((_) => true);

  Stream<bool> get passwordRecovery => _c.auth.onAuthStateChange
      .where((s) => s.event == AuthChangeEvent.passwordRecovery)
      .map((_) => true);

  /// Амжилттай бол `data` дотор хэрэглэгчийн uuid (String) буцна.
  Future<ActionResult> signIn(String email, String password) async {
    try {
      final res =
          await _c.auth.signInWithPassword(email: email, password: password);
      final uid = res.user?.id;
      if (uid == null) {
        return const ActionResult.err('Нэвтрэхэд алдаа гарлаа', code: 500);
      }
      return ActionResult.ok(data: uid);
    } on AuthException catch (e) {
      return _authError(e);
    } catch (e) {
      return ActionResult.err(describeError(e), code: 503);
    }
  }

  /// Имэйл баталгаажуулалт асаалттай төсөлд session үүсэхгүй тул code 202 + мессеж буцаана.
  Future<ActionResult> signUp(
      String name, String email, String password) async {
    try {
      final res = await _c.auth.signUp(
        email: email,
        password: password,
        emailRedirectTo:
            kIsWeb ? Uri.base.origin : 'io.supabase.timely://login-callback',
        data: {'name': name},
      );
      final user = res.user;
      if (user == null) {
        return const ActionResult.err('Бүртгэхэд алдаа гарлаа', code: 500);
      }
      // Имэйл баталгаажуулалт асаалттай үед бүртгэлтэй имэйлд алдаа өгөхгүй,
      // харин `identities` хоосон хэрэглэгч буцаадаг (имэйл илрүүлэхээс хамгаалах).
      final ids = user.identities;
      if (ids != null && ids.isEmpty) {
        return const ActionResult.err('Энэ имэйл бүртгэлтэй байна',
            field: 'email', code: 409);
      }
      if (res.session == null) {
        return const ActionResult.err(
            'Бүртгэл үүслээ. Имэйлээ баталгаажуулаад нэвтэрнэ үү',
            code: 202);
      }
      return ActionResult.ok(code: 201, data: user.id);
    } on AuthException catch (e) {
      return _authError(e);
    } catch (e) {
      return ActionResult.err(describeError(e), code: 503);
    }
  }

  Future<void> signOut() async {
    try {
      await _c.auth.signOut();
    } catch (_) {
      // сүлжээгүй байсан ч local session цэвэрлэгдэнэ
    }
  }

  Future<ActionResult> sendPasswordResetEmail(String email) async {
    try {
      await _c.auth.resetPasswordForEmail(
        email,
        redirectTo: kIsWeb ? null : 'io.supabase.timely://reset-password',
      );
      return const ActionResult.ok();
    } on AuthException catch (e) {
      return _authError(e);
    } catch (e) {
      return ActionResult.err(describeError(e), code: 503);
    }
  }

  Future<ActionResult> changePassword(
      String currentPassword, String newPassword) async {
    final user = _c.auth.currentUser;
    final email = user?.email;
    if (user == null || email == null) {
      return const ActionResult.err('Нэвтрэх шаардлагатай', code: 401);
    }
    try {
      await _c.auth.signInWithPassword(email: email, password: currentPassword);
      await _c.auth.updateUser(UserAttributes(password: newPassword));
      return const ActionResult.ok();
    } on AuthException catch (e) {
      if ((e.code ?? '').toLowerCase() == 'invalid_credentials') {
        return const ActionResult.err('Одоогийн нууц үг буруу байна',
            field: 'currentPassword', code: 401);
      }
      return _authError(e);
    } catch (e) {
      return ActionResult.err(describeError(e), code: 503);
    }
  }

  Future<ActionResult> updateRecoveredPassword(String newPassword) async {
    try {
      await _c.auth.updateUser(UserAttributes(password: newPassword));
      return const ActionResult.ok();
    } on AuthException catch (e) {
      return _authError(e);
    } catch (e) {
      return ActionResult.err(describeError(e), code: 503);
    }
  }

  Future<ActionResult> deleteAccount(String password) async {
    if (_c.auth.currentUser == null) {
      return const ActionResult.err('Нэвтрэх шаардлагатай', code: 401);
    }
    try {
      await _c.functions.invoke('delete-account', body: {'password': password});
      return const ActionResult.ok();
    } on AuthException catch (e) {
      return _authError(e);
    } on FunctionException catch (e) {
      final detail = e.details;
      final message =
          detail is Map ? detail['error']?.toString() : detail?.toString();
      if (message == 'Current password is incorrect') {
        return const ActionResult.err('Одоогийн нууц үг буруу байна',
            field: 'password', code: 401);
      }
      return ActionResult.err(
        message ?? e.reasonPhrase ?? 'Бүртгэл устгаж чадсангүй',
        code: e.status == 0 ? 503 : e.status,
      );
    } catch (e) {
      return ActionResult.err(describeError(e), code: 503);
    }
  }

  ActionResult _authError(AuthException e) {
    final code = (e.code ?? '').toLowerCase();
    final msg = e.message.toLowerCase();
    if (code == 'invalid_credentials' ||
        msg.contains('invalid login credentials')) {
      return const ActionResult.err('Имэйл эсвэл нууц үг буруу', code: 401);
    }
    if (code == 'email_not_confirmed' || msg.contains('not confirmed')) {
      return const ActionResult.err(
          'Имэйл баталгаажаагүй байна. Имэйлээ шалгана уу',
          code: 403);
    }
    if (code == 'user_already_exists' ||
        code == 'email_exists' ||
        msg.contains('already registered')) {
      return const ActionResult.err('Энэ имэйл бүртгэлтэй байна',
          field: 'email', code: 409);
    }
    if (code == 'weak_password') {
      return const ActionResult.err('Нууц үг хэт сул байна', field: 'password');
    }
    if (code.contains('rate_limit') || e.statusCode == '429') {
      return const ActionResult.err(
          'Хэт олон оролдлого хийлээ. Түр хүлээгээд дахин оролдоно уу',
          code: 429);
    }
    return ActionResult.err(e.message,
        code: int.tryParse(e.statusCode ?? '') ?? 400);
  }

  // ====================================================================
  // READ — нэвтэрсэн хэрэглэгчийн бүх өгөгдлийг татах
  // ====================================================================

  /// PostgREST нэг хүсэлтэд 1000 мөр хүртэл буцаадаг тул хуудаслаж бүгдийг авна.
  Future<List<DbRow>> _all(
      String table, String col, String id, String orderA, String orderB) async {
    const page = 1000;
    final out = <DbRow>[];
    for (var from = 0;; from += page) {
      final chunk = await _c
          .from(table)
          .select()
          .eq(col, id)
          .order(orderA)
          .order(orderB)
          .range(from, from + page - 1);
      final rows = (chunk as List).cast<DbRow>();
      out.addAll(rows);
      if (rows.length < page) break;
    }
    return out;
  }

  Future<RemoteSnapshot> loadAll(String uid) async {
    final f = await Future.wait<dynamic>([
      _c.from('profiles').select().eq('id', uid).single(), //            0
      _all('lessons', 'user_id', uid, 'weekday', 'start_time'), //       1
      _all('tasks', 'user_id', uid, 'created_at', 'id'), //              2
      _all('blocks', 'user_id', uid, 'block_date', 'id'), //             3
      _all('commitments', 'user_id', uid, 'created_at', 'id'), //        4
      _all('focus_sessions', 'user_id', uid, 'created_at', 'id'), //     5
      _all('grades', 'user_id', uid, 'created_at', 'id'), //             6
      _all('grade_components', 'user_id', uid, 'grade_id', 'position'), // 7
      _all('semester_results', 'user_id', uid, 'semester', 'user_id'), // 8
      _all('point_entries', 'user_id', uid, 'created_at', 'id'), //      9
      _all('user_items', 'user_id', uid, 'purchased_at', 'item_id'), //  10
      _c.from('shop_items').select().order('created_at').order('id'), // 11
    ]);

    final p = Map<String, dynamic>.from(f[0] as Map);
    final role = (p['role'] as String?) ?? 'member';

    // grade → components
    final compsByGrade = <String, List<GradeComponent>>{};
    for (final r in (f[7] as List<DbRow>)) {
      compsByGrade
          .putIfAbsent(r['grade_id'] as String, () => [])
          .add(gradeComponentFromRow(r));
    }

    // оноо
    final earn = <PointEntry>[];
    final spend = <PointEntry>[];
    for (final r in (f[9] as List<DbRow>)) {
      (r['kind'] == 'spend' ? spend : earn).add(pointEntryFromRow(r));
    }

    // авсан бараа
    final owned = <String>[];
    final equipped = <String>[];
    for (final r in (f[10] as List<DbRow>)) {
      final id = r['item_id'] as String;
      owned.add(id);
      if (r['equipped'] == true) equipped.add(id);
    }

    // улирлын голч: индекс = semester - 1
    final semesters = List<SemesterResult?>.filled(12, null);
    for (final r in (f[8] as List<DbRow>)) {
      final s = semesterFromRow(r);
      if (s.semester >= 1 && s.semester <= 12) semesters[s.semester - 1] = s;
    }

    AdminStats? stats;
    if (role == 'admin') {
      try {
        stats = await adminStats();
      } catch (_) {
        stats = null; // статистик алдсан ч апп ажиллана
      }
    }

    final data = SeedData(
      users: [
        User(
          id: uid,
          name: (p['name'] as String?) ?? '',
          email: (p['email'] as String?) ?? '',
          password: '', // нууц үг клиентэд хэзээ ч ирэхгүй
          role: role,
        ),
      ],
      profiles: {
        uid: Profile(
          pointsLog: earn,
          spendLog: spend,
          owned: owned,
          equipped: equipped,
          gpaTarget: (p['gpa_target'] as num).toDouble(),
          targetCredits: (p['target_credits'] as num).toInt(),
          targetSemesters: (p['target_semesters'] as num).toInt(),
        ),
      },
      lessons: (f[1] as List<DbRow>).map(lessonFromRow).toList(),
      tasks: (f[2] as List<DbRow>).map(taskFromRow).toList(),
      blocks: (f[3] as List<DbRow>).map(blockFromRow).toList(),
      commitments: (f[4] as List<DbRow>).map(commitmentFromRow).toList(),
      sessions: (f[5] as List<DbRow>).map(sessionFromRow).toList(),
      grades: (f[6] as List<DbRow>)
          .map((r) => gradeFromRow(r, compsByGrade[r['id']] ?? []))
          .toList(),
      semesters: {uid: semesters},
      shopItems: ((f[11] as List).cast<DbRow>()).map(shopItemFromRow).toList(),
    )..purchases = 0;

    return RemoteSnapshot(
      data: data,
      darkMode: p['dark_mode'] == true,
      stats: stats,
    );
  }

  Future<AdminStats> adminStats() async {
    final r = Map<String, dynamic>.from(await _c.rpc('admin_stats') as Map);
    return AdminStats(
      users: (r['users'] as num).toInt(),
      members: (r['members'] as num).toInt(),
      purchases: (r['purchases'] as num).toInt(),
    );
  }

  // ====================================================================
  // WRITE — бүгд идемпотент (upsert/delete) тул дахин оролдоход аюулгүй
  // ====================================================================
  Future<void> setDarkMode(String uid, bool value) async {
    await _c.from('profiles').update({'dark_mode': value}).eq('id', uid);
  }

  /// Нэр шууд хадгалагдана. Имэйл өөрчлөх бол Supabase Auth баталгаажуулах
  /// имэйл илгээнэ; баталгаажсаны дараа trigger `profiles.email`-г шинэчилнэ.
  Future<void> updateProfile(String uid, String name,
      {String? newEmail}) async {
    await _c.from('profiles').update({'name': name}).eq('id', uid);
    if (newEmail != null) {
      await _c.auth.updateUser(UserAttributes(email: newEmail));
    }
  }

  Future<void> upsertTask(Task t) async {
    await _c.from('tasks').upsert(taskToRow(t));
  }

  Future<void> deleteTask(String id) async {
    // blocks нь FK cascade-ээр, focus_sessions.task_id нь set null-аар шийдэгдэнэ.
    await _c.from('tasks').delete().eq('id', id);
  }

  Future<void> upsertBlock(Block b) async {
    await _c.from('blocks').upsert(blockToRow(b));
  }

  Future<void> upsertCommitment(Commitment c) async {
    await _c.from('commitments').upsert(commitmentToRow(c));
  }

  Future<void> deleteCommitment(String id) async {
    await _c.from('commitments').delete().eq('id', id);
  }

  Future<void> upsertSession(Session s) async {
    await _c.from('focus_sessions').upsert(sessionToRow(s));
  }

  /// Хичээлийн мөр + задаргааг (атомик RPC-ээр) хадгална.
  Future<void> upsertGrade(Grade g) async {
    await _c.from('grades').upsert(gradeToRow(g));
    await _c.rpc('replace_grade_components', params: {
      'p_grade': g.id,
      'p_components': gradeComponentsToJson(g.components),
    });
  }

  Future<void> deleteGrade(String id) async {
    await _c.from('grades').delete().eq('id', id);
  }

  Future<void> saveGpaGoal(List<SemesterResult?> semesters, double target,
      int targetCredits, int targetSemesters) async {
    await _c.rpc('save_gpa_goal', params: {
      'p_semesters': semestersToJson(semesters),
      'p_target': target,
      'p_target_credits': targetCredits,
      'p_target_semesters': targetSemesters,
    });
  }

  /// Оноо нэмэх. Ижил `entry_key` байвал (аль хэдийн олгосон) чимээгүй алгасна.
  Future<void> insertEarn(String uid, PointEntry e) async {
    try {
      await _c.from('point_entries').insert(pointEntryToRow(uid, e));
    } on PostgrestException catch (x) {
      if (x.code == '23505') return;
      rethrow;
    }
  }

  /// Атомик: баланс шалгана → spend мөр → user_items. Шинэ үлдэгдлийг буцаана.
  Future<int> buyItem(String itemId) async {
    final r = await _c.rpc('buy_item', params: {'p_item': itemId});
    return (r as num).toInt();
  }

  Future<bool> toggleEquip(String itemId) async {
    final r = await _c.rpc('toggle_equip', params: {'p_item': itemId});
    return r == true;
  }

  Future<void> upsertShopItem(ShopItem i) async {
    await _c.from('shop_items').upsert(shopItemToRow(i));
  }
}
