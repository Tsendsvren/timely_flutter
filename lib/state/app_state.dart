// store/AppContext.jsx-ийн Dart хувилбар.
//
// Хоёр горимтой:
//  * repository == null  → бүх өгөгдөл санах ойд (mock, өмнөх шиг). Тест болон
//    Supabase тохируулаагүй үед.
//  * repository != null  → Supabase. UI өмнөхөөрөө синхрон ажиллаж (optimistic),
//    өөрчлөлт бүр ЖИГДСЭН дарааллаар background-д Supabase руу бичигдэнэ. Бичилт
//    алдвал snackbar-аар мэдэгдэж, серверийн төлөвөөр дахин ачаална.
import 'dart:async';
import 'package:flutter/widgets.dart';
import '../core/dates.dart';
import '../core/models.dart';
import '../core/rewards.dart';
import '../core/scheduler.dart';
import '../core/validate.dart';
import '../data/mappers.dart' show newUuid;
import '../data/repository.dart'
    show AdminStats, TimelyRepository, describeError;
import '../data/seed.dart';

class AppState extends ChangeNotifier {
  AppState({TimelyRepository? repository})
      : _repo = repository,
        _d = repository == null ? buildSeed() : SeedData.empty(),
        ready = repository == null;

  final TimelyRepository? _repo;
  SeedData _d;
  String? userId;
  bool darkMode = false;
  bool passwordRecoveryPending = false;

  /// Эхний session сэргээлт дууссан эсэх (mock горимд үргэлж true).
  bool ready;

  /// Бичилт алдахад UI (snackbar) мэдэгдэх callback.
  void Function(String message)? onSyncError;

  bool get isRemote => _repo != null;

  AdminStats? _stats;
  StreamSubscription<bool>? _authSub;
  StreamSubscription<bool>? _recoverySub;
  Future<void> _writeChain = Future<void>.value();

  // ---------------- Supabase sync дэд бүтэц ----------------

  /// Апп асахад хадгалагдсан session байвал өгөгдлийг ачаална.
  Future<void> init() async {
    final repo = _repo;
    if (repo == null) return;
    _authSub = repo.signedOut.listen((_) {
      if (userId != null) _clearSession();
    });
    _recoverySub = repo.passwordRecovery.listen((_) {
      passwordRecoveryPending = true;
      final uid = repo.currentUserId;
      if (uid != null && userId != uid) {
        unawaited(_loadFor(uid).then((_) => _changed()).catchError((Object e) {
          _reportError(e);
        }));
      }
      _changed();
    });
    try {
      final uid = repo.currentUserId;
      if (uid != null) await _loadFor(uid);
    } catch (e) {
      _reportError(e);
    }
    ready = true;
    _changed();
  }

  Future<ActionResult> sendPasswordResetEmail(String email) async {
    final repo = _repo;
    if (repo == null) {
      return const ActionResult.err(
          'Нууц үг сэргээхэд Supabase холболт шаардлагатай',
          code: 501);
    }
    return repo.sendPasswordResetEmail(email.trim());
  }

  Future<ActionResult> changePassword({
    required String currentPassword,
    required String newPassword,
  }) async {
    final repo = _repo;
    if (repo != null) return repo.changePassword(currentPassword, newPassword);
    final u = user;
    if (u == null) {
      return const ActionResult.err('Нэвтрэх шаардлагатай', code: 401);
    }
    if (u.password != currentPassword) {
      return const ActionResult.err('Одоогийн нууц үг буруу байна',
          field: 'currentPassword', code: 401);
    }
    u.password = newPassword;
    _changed();
    return const ActionResult.ok();
  }

  Future<ActionResult> completePasswordRecovery(String newPassword) async {
    final repo = _repo;
    if (repo == null) {
      return const ActionResult.err(
          'Нууц үг сэргээхэд Supabase холболт шаардлагатай',
          code: 501);
    }
    if (!passwordRecoveryPending) {
      return const ActionResult.err(
          'Нууц үг сэргээх холбоос хүчингүй эсвэл хугацаа дууссан байна',
          code: 401);
    }
    final result = await repo.updateRecoveredPassword(newPassword);
    if (!result.ok) return result;
    final uid = repo.currentUserId;
    if (uid == null) {
      return const ActionResult.err(
          'Шинэ нууц үг хадгалагдсан ч нэвтрэх session олдсонгүй. Нэвтэрч орно уу',
          code: 401);
    }
    try {
      await _loadFor(uid);
      passwordRecoveryPending = false;
      _changed();
      return const ActionResult.ok();
    } catch (e) {
      return ActionResult.err(describeError(e), code: 503);
    }
  }

  Future<ActionResult> deleteAccount(String password) async {
    final repo = _repo;
    if (repo != null) {
      final result = await repo.deleteAccount(password);
      if (!result.ok) return result;
      await repo.signOut();
      _clearSession();
      return const ActionResult.ok();
    }

    final u = user;
    if (u == null) {
      return const ActionResult.err('Нэвтрэх шаардлагатай', code: 401);
    }
    if (u.password != password) {
      return const ActionResult.err('Нууц үг буруу байна',
          field: 'password', code: 401);
    }
    final uid = u.id;
    _d
      ..users.removeWhere((x) => x.id == uid)
      ..lessons.removeWhere((x) => x.userId == uid)
      ..tasks.removeWhere((x) => x.userId == uid)
      ..blocks.removeWhere((x) => x.userId == uid)
      ..commitments.removeWhere((x) => x.userId == uid)
      ..sessions.removeWhere((x) => x.userId == uid)
      ..grades.removeWhere((x) => x.userId == uid);
    _d.profiles.remove(uid);
    _d.semesters.remove(uid);
    _clearSession();
    return const ActionResult.ok();
  }

  Future<void> _loadFor(String uid) async {
    final snap = await _repo!.loadAll(uid);
    _d = snap.data;
    _stats = snap.stats;
    darkMode = snap.darkMode;
    userId = uid;
  }

  /// Бичилт алдсаны дараа серверийн бодит төлөвөөр дахин ачаална.
  Future<void> _resync() async {
    final repo = _repo;
    final uid = userId;
    if (repo == null || uid == null) return;
    try {
      final snap = await repo.loadAll(uid);
      if (userId != uid) return; // завсарт гарсан бол
      _d = snap.data;
      _stats = snap.stats;
      darkMode = snap.darkMode;
      _changed();
    } catch (_) {
      // сүлжээгүй хэвээр: local төлөв хэвээр үлдэнэ
    }
  }

  void _clearSession() {
    userId = null;
    profileTabIndex = 0;
    darkMode = false;
    passwordRecoveryPending = false;
    _stats = null;
    if (_repo != null) _d = SeedData.empty();
    _changed();
  }

  void _reportError(Object e) => onSyncError?.call(describeError(e));

  /// Бичилтийг дараалалд оруулна (FK-ийн дараалал алдагдахгүй: task → block → session).
  void _remote(Future<void> Function(TimelyRepository r) job) {
    final repo = _repo;
    if (repo == null) return;
    _writeChain = _writeChain.then((_) async {
      try {
        await job(repo);
      } catch (e) {
        _reportError(e);
        await _resync();
      }
    });
  }

  void _earn(PointEntry e) {
    final uid = userId;
    if (uid == null) return;
    _remote((r) => r.insertEarn(uid, e));
  }

  @override
  void dispose() {
    _authSub?.cancel();
    _recoverySub?.cancel();
    super.dispose();
  }

  void setDarkMode(bool value) {
    if (darkMode == value) return;
    darkMode = value;
    final uid = userId;
    if (uid != null) _remote((r) => r.setDarkMode(uid, value));
    _changed();
  }

  // ---------------- getters ----------------
  List<User> get users => _d.users;
  List<ShopItem> get shopItems => _d.shopItems;
  List<Task> get allTasks => _d.tasks;
  int get purchases => _repo == null ? _d.purchases : (_stats?.purchases ?? 0);

  /// Нийт бүртгэлтэй хэрэглэгч (Supabase горимд admin_stats()-аас).
  int get userCount =>
      _repo == null ? _d.users.length : (_stats?.users ?? _d.users.length);

  /// `member` эрхтэй хэрэглэгчийн тоо.
  int get memberCount => _repo == null
      ? _d.users.where((u) => u.role == 'member').length
      : (_stats?.members ?? 0);

  User? get user {
    for (final u in _d.users) {
      if (u.id == userId) return u;
    }
    return null;
  }

  bool get isAdmin => user?.role == 'admin';

  Profile? get profile => userId == null ? null : _d.profiles[userId];

  int _spent(Profile p) => p.spendLog.fold(0, (t, e) => t + e.amount);

  /// Нийт цуглуулсан оноо (level үүгээр тооцогдоно, худалдан авалтаар буурахгүй).
  int get earnedPoints => profile == null ? 0 : totalPoints(profile!.pointsLog);

  /// Зарцуулж болох үлдэгдэл.
  int get points => profile == null ? 0 : earnedPoints - _spent(profile!);

  int balanceOf(String uid) {
    final p = _d.profiles[uid];
    return p == null ? 0 : totalPoints(p.pointsLog) - _spent(p);
  }

  List<Lesson> get lessons =>
      _d.lessons.where((l) => l.userId == userId).toList();
  List<Task> get tasks => _d.tasks.where((t) => t.userId == userId).toList();
  List<Commitment> get commitments =>
      _d.commitments.where((c) => c.userId == userId).toList();
  List<Block> get blocks => _d.blocks.where((b) => b.userId == userId).toList();
  List<Grade> get grades => _d.grades.where((g) => g.userId == userId).toList();
  List<Session> get sessions =>
      _d.sessions.where((s) => s.userId == userId).toList();
  List<SemesterResult?> get semesters =>
      _d.semesters[userId] ?? List<SemesterResult?>.filled(8, null);

  ShopItem? shopItem(String id) {
    for (final i in _d.shopItems) {
      if (i.id == id) return i;
    }
    return null;
  }

  List<ShopItem> get equippedItems =>
      (profile?.equipped ?? []).map(shopItem).whereType<ShopItem>().toList();

  List<ShopItem> get ownedItems =>
      (profile?.owned ?? []).map(shopItem).whereType<ShopItem>().toList();

  Task? taskById(String id) {
    for (final t in _d.tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  SchedCtx schedCtx() =>
      SchedCtx(lessons: lessons, commitments: commitments, blocks: blocks);

  String _nid(String p) => _repo == null ? '$p${++_d.seq}' : newUuid();

  void _changed() => notifyListeners();

  // ---------------- AUTH ----------------
  Future<ActionResult> login(String email, String password) async {
    final repo = _repo;
    if (repo == null) return _loginLocal(email, password);
    final r = await repo.signIn(email.trim(), password);
    if (!r.ok) return r;
    try {
      await _loadFor(r.data as String);
    } catch (e) {
      await repo.signOut();
      return ActionResult.err(describeError(e), code: 503);
    }
    _changed();
    return ActionResult.ok(data: user);
  }

  Future<ActionResult> signup(
      {required String name,
      required String email,
      required String password}) async {
    final repo = _repo;
    if (repo == null) {
      return _signupLocal(name: name, email: email, password: password);
    }
    final r = await repo.signUp(name.trim(), email.trim(), password);
    if (!r.ok) return r; // 202 = имэйл баталгаажуулалт хүлээж байна
    try {
      await _loadFor(r.data as String);
    } catch (e) {
      await repo.signOut();
      return ActionResult.err(describeError(e), code: 503);
    }
    _changed();
    return const ActionResult.ok(code: 201);
  }

  ActionResult _loginLocal(String email, String password) {
    for (final u in _d.users) {
      if (u.email.toLowerCase() == email.toLowerCase() &&
          u.password == password) {
        userId = u.id;
        _changed();
        return ActionResult.ok(data: u);
      }
    }
    return const ActionResult.err('Имэйл эсвэл нууц үг буруу', code: 401);
  }

  ActionResult _signupLocal(
      {required String name, required String email, required String password}) {
    if (_d.users.any((x) => x.email.toLowerCase() == email.toLowerCase())) {
      return const ActionResult.err('Энэ имэйл бүртгэлтэй байна',
          field: 'email', code: 409);
    }
    final id = _nid('U');
    _d.users
        .add(User(id: id, name: name.trim(), email: email, password: password));
    _d.profiles[id] = Profile();
    _d.semesters[id] = List<SemesterResult?>.filled(8, null);
    userId = id;
    _changed();
    return const ActionResult.ok(code: 201);
  }

  int profileTabIndex = 0;

  void setProfileTab(int index) {
    if (profileTabIndex == index) return;
    profileTabIndex = index;
    _changed();
  }

  void logout() {
    final wasRemote = _repo != null;
    _clearSession();
    if (wasRemote) {
      // Дараалалд үлдсэн бичилтүүд дууссаны дараа session-г хаана.
      final repo = _repo!;
      _writeChain = _writeChain.then((_) => repo.signOut());
    }
  }

  ActionResult updateProfile({required String name, required String email}) {
    if (_d.users.any((x) =>
        x.id != userId && x.email.toLowerCase() == email.toLowerCase())) {
      return const ActionResult.err('Энэ имэйл бүртгэлтэй байна',
          field: 'email', code: 409);
    }
    final u = user;
    if (u == null) {
      return const ActionResult.err('Нэвтрэх шаардлагатай', code: 401);
    }
    final emailChanged = u.email.toLowerCase() != email.toLowerCase();
    u.name = name.trim();
    u.email = email;
    final uid = u.id;
    final newName = u.name;
    _remote((r) =>
        r.updateProfile(uid, newName, newEmail: emailChanged ? email : null));
    _changed();
    return const ActionResult.ok();
  }

  // ---------------- COURSE GRADES ----------------
  ActionResult addGrade(String courseName, int credits) {
    if (_d.grades.any((g) =>
        g.userId == userId &&
        g.courseName.toLowerCase() == courseName.trim().toLowerCase())) {
      return const ActionResult.err('Энэ хичээл бүртгэлтэй байна',
          field: 'courseName', code: 409);
    }
    final g = Grade(
        id: _nid('G'),
        userId: userId!,
        courseName: courseName.trim(),
        credits: credits);
    _d.grades.add(g);
    _remote((r) => r.upsertGrade(g));
    _changed();
    return ActionResult.ok(code: 201, data: g);
  }

  ActionResult updateGrade(String id,
      {required int attendance,
      required int lab,
      required int quiz,
      int? exam,
      List<GradeComponent>? components,
      String? examName,
      int? examMax}) {
    final g =
        _d.grades.where((x) => x.id == id && x.userId == userId).firstOrNull;
    if (g == null) return const ActionResult.err('Хичээл олдсонгүй', code: 404);
    // Шалгалтын оноо шинээр орсон/өөрчлөгдсөн үед тэмдэглэнэ (муур дүнд хариу үйлдэл үзүүлнэ).
    if (exam != null && exam != g.exam) {
      g.examEnteredAt =
          dateFromTimestamp(DateTime.now().millisecondsSinceEpoch);
    }
    g.attendance = attendance;
    g.lab = lab;
    g.quiz = quiz;
    g.exam = exam;
    if (components != null) g.components = components;
    if (examName != null) g.examName = examName;
    if (examMax != null) g.examMax = examMax;
    _remote((r) => r.upsertGrade(g));
    _changed();
    return const ActionResult.ok();
  }

  ActionResult deleteGrade(String id) {
    final before = _d.grades.length;
    _d.grades.removeWhere((g) => g.id == id && g.userId == userId);
    if (_d.grades.length == before) {
      return const ActionResult.err('Хичээл олдсонгүй', code: 404);
    }
    _remote((r) => r.deleteGrade(id));
    _changed();
    return const ActionResult.ok();
  }

  ActionResult saveGpa(List<SemesterResult?> semesters, double target,
      {int targetCredits = 130, int targetSemesters = 9}) {
    if (userId == null) {
      return const ActionResult.err('Нэвтрэх шаардлагатай', code: 401);
    }
    _d.semesters[userId!] = semesters;
    final profile = _d.profiles[userId!]!;
    profile.gpaTarget = target;
    profile.targetCredits = targetCredits;
    profile.targetSemesters = targetSemesters;
    final saved = [...semesters];
    _remote(
        (r) => r.saveGpaGoal(saved, target, targetCredits, targetSemesters));
    _changed();
    return const ActionResult.ok();
  }

  // ---------------- COMMITMENTS ----------------
  ActionResult addCommitment(
      {required String title,
      required String type,
      required List<int> days,
      required String start,
      required String end}) {
    if (userId == null) {
      return const ActionResult.err('Нэвтрэх шаардлагатай', code: 401);
    }
    final c = Commitment(
      id: _nid('C'),
      userId: userId!,
      title: title.trim(),
      type: type,
      days: [...days]..sort(),
      start: start,
      end: end,
    );
    _d.commitments.add(c);
    _remote((r) => r.upsertCommitment(c));
    _changed();
    return ActionResult.ok(code: 201, data: c);
  }

  ActionResult updateCommitment(String id,
      {required String title,
      required String type,
      required List<int> days,
      required String start,
      required String end}) {
    final c = _d.commitments
        .where((x) => x.id == id && x.userId == userId)
        .firstOrNull;
    if (c == null) {
      return const ActionResult.err('Ачаалал олдсонгүй', code: 404);
    }
    c
      ..title = title.trim()
      ..type = type
      ..days = ([...days]..sort())
      ..start = start
      ..end = end;
    _remote((r) => r.upsertCommitment(c));
    _changed();
    return const ActionResult.ok();
  }

  ActionResult deleteCommitment(String id) {
    final before = _d.commitments.length;
    _d.commitments.removeWhere((c) => c.id == id && c.userId == userId);
    if (_d.commitments.length == before) {
      return const ActionResult.err('Ачаалал олдсонгүй', code: 404);
    }
    _remote((r) => r.deleteCommitment(id));
    _changed();
    return const ActionResult.ok();
  }

  // ---------------- STUDY BLOCKS ----------------
  ActionResult addBlock(
      {required String taskId,
      required String date,
      required String start,
      required String end}) {
    final t =
        _d.tasks.where((x) => x.id == taskId && x.userId == userId).firstOrNull;
    if (t == null) {
      return const ActionResult.err('Даалгавар олдсонгүй', code: 404);
    }
    if (!isFree(date, start, end, schedCtx())) {
      return const ActionResult.err('Энэ цагт өөр үйл ажиллагаа байна',
          code: 409);
    }
    final b = Block(
        id: _nid('B'),
        userId: userId!,
        taskId: taskId,
        date: date,
        start: start,
        end: end);
    _d.blocks.add(b);
    _remote((r) => r.upsertBlock(b));
    _changed();
    return ActionResult.ok(code: 201, data: b);
  }

  ActionResult updateBlockStatus(String id, String status) {
    final b =
        _d.blocks.where((x) => x.id == id && x.userId == userId).firstOrNull;
    if (b == null) return const ActionResult.err('Блок олдсонгүй', code: 404);
    final p = _d.profiles[userId!]!;

    final isCompleting = status == 'done' && b.status != 'done';
    final focused = _d.sessions
        .where((s) => s.blockId == id && s.status != 'running')
        .fold<int>(0, (t, s) => t + s.minutes);
    final earns = isCompleting &&
        !b.pointsRewarded &&
        !p.pointsLog.any((e) => e.key == 'block:$id') &&
        focused >= (durationMin(b.start, b.end) * 0.8).ceil();

    b.status = status;
    var earned = 0;
    PointEntry? entry;
    if (earns) {
      b.pointsRewarded = true;
      earned = 15;
      entry = PointEntry(
        date: dateFromTimestamp(DateTime.now().millisecondsSinceEpoch),
        amount: 15,
        reason: 'Study block биелүүлсэн',
        key: 'block:$id',
        sourceId: id,
      );
      p.pointsLog.add(entry);
    }
    _remote((r) => r.upsertBlock(b));
    if (entry != null) _earn(entry);
    _changed();
    return ActionResult.ok(pointsEarned: earned);
  }

  // ---------------- TASKS ----------------
  ActionResult addTask({
    required String title,
    String course = '',
    String kind = 'assignment',
    required String deadline,
    required String priority,
    required String estimatedMinutes,
    String notes = '',
  }) {
    if (userId == null) {
      return const ActionResult.err('Нэвтрэх шаардлагатай', code: 401);
    }
    final errs = validateTask(
        title: title,
        deadline: deadline,
        estimatedMinutes: estimatedMinutes,
        priority: priority,
        todayDate: today);
    if (errs.isNotEmpty) {
      final f = errs.keys.first;
      return ActionResult.err(errs[f], field: f);
    }
    final t = Task(
      id: _nid('T'),
      userId: userId!,
      title: title.trim(),
      course: course.trim(),
      kind: kind,
      deadline: deadline,
      priority: priority,
      estimatedMinutes: int.parse(estimatedMinutes.trim()),
      notes: notes,
    );
    _d.tasks.add(t);
    _remote((r) => r.upsertTask(t));
    _changed();
    return ActionResult.ok(code: 201, data: t);
  }

  ActionResult updateTask(
    String id, {
    required String title,
    String course = '',
    String? kind,
    required String deadline,
    required String priority,
    required String estimatedMinutes,
    String? notes,
  }) {
    final t = taskById(id);
    if (t == null) {
      return const ActionResult.err('Даалгавар олдсонгүй', code: 404);
    }
    if (t.userId != userId) {
      return const ActionResult.err('Энэ даалгаварт эрх байхгүй', code: 403);
    }
    final errs = validateTask(
        title: title,
        deadline: deadline,
        estimatedMinutes: estimatedMinutes,
        priority: priority,
        allowPast: true);
    if (errs.isNotEmpty) {
      final f = errs.keys.first;
      return ActionResult.err(errs[f], field: f);
    }
    t
      ..title = title.trim()
      ..course = course.trim()
      ..kind = kind ?? t.kind
      ..deadline = deadline
      ..priority = priority
      ..estimatedMinutes = int.parse(estimatedMinutes.trim())
      ..notes = notes ?? t.notes;
    _remote((r) => r.upsertTask(t));
    _changed();
    return const ActionResult.ok();
  }

  ActionResult completeTask(String id) {
    final t =
        _d.tasks.where((x) => x.id == id && x.userId == userId).firstOrNull;
    if (t == null) {
      return const ActionResult.err('Даалгавар олдсонгүй', code: 404);
    }
    if (t.status == 'completed') return const ActionResult.ok();

    final date = dateFromTimestamp(DateTime.now().millisecondsSinceEpoch);
    final p = _d.profiles[userId!]!;
    const prio = {'low': 10, 'med': 20, 'high': 30};
    final deadlineBonus = date.compareTo(t.deadline) < 0 ? 10 : 0;
    final already = p.pointsLog.any((e) => e.key == 'task:$id');
    final earned = already ? 0 : (prio[t.priority] ?? 0) + deadlineBonus;

    t
      ..status = 'completed'
      ..completedAt = date
      ..pointsRewarded = true;
    _remote((r) => r.upsertTask(t));
    if (earned > 0) {
      final entry = PointEntry(
        date: date,
        amount: earned,
        reason: 'Даалгавар дуусгасан: ${t.title}',
        key: 'task:$id',
        sourceId: id,
      );
      p.pointsLog.add(entry);
      _earn(entry);
    }
    _changed();
    return ActionResult.ok(pointsEarned: earned);
  }

  ActionResult deleteTask(String id) {
    final t = taskById(id);
    if (t == null) {
      return const ActionResult.err('Даалгавар олдсонгүй', code: 404);
    }
    if (t.userId != userId) {
      return const ActionResult.err('Энэ даалгаварт эрх байхгүй', code: 403);
    }
    _d.tasks.removeWhere((x) => x.id == id);
    _d.blocks
        .removeWhere((b) => b.taskId == id); // planner-д өнчин блок үлдэхгүй
    _remote((r) => r.deleteTask(id)); // блокууд серверт cascade-аар устна
    _changed();
    return const ActionResult.ok();
  }

  // ---------------- FOCUS TIMER ----------------
  Session? get runningSession {
    for (final s in _d.sessions) {
      if (s.userId == userId && s.status == 'running') return s;
    }
    return null;
  }

  ActionResult startFocus(
      {required String taskId,
      required String plannedMinutes,
      String? blockId}) {
    if (userId == null) {
      return const ActionResult.err('Нэвтрэх шаардлагатай', code: 401);
    }
    if (runningSession != null) {
      return const ActionResult.err('Timer аль хэдийн ажиллаж байна',
          code: 409);
    }
    final task =
        _d.tasks.where((x) => x.id == taskId && x.userId == userId).firstOrNull;
    if (task == null) {
      return const ActionResult.err('Даалгавар олдсонгүй',
          field: 'taskId', code: 404);
    }
    if (blockId != null) {
      final b = _d.blocks
          .where((x) => x.id == blockId && x.userId == userId)
          .firstOrNull;
      if (b == null || b.taskId != taskId || b.status != 'scheduled') {
        return const ActionResult.err(
            'Study block олдсонгүй эсвэл эхлүүлэх боломжгүй',
            field: 'blockId',
            code: 404);
      }
    }
    final planned = int.tryParse(plannedMinutes.trim());
    if (planned == null || planned < 1 || planned > 480) {
      return const ActionResult.err('Хугацаа 1–480 минут байна',
          field: 'plannedMinutes');
    }
    final now = DateTime.now().millisecondsSinceEpoch;
    final s = Session(
      id: _nid('F'),
      userId: userId!,
      taskId: taskId,
      blockId: blockId,
      date: dateFromTimestamp(now),
      startedAt: now,
      plannedMinutes: planned,
      status: 'running',
    );
    _d.sessions.add(s);
    _remote((r) => r.upsertSession(s));
    _changed();
    return ActionResult.ok(code: 201, data: s);
  }

  ActionResult stopFocus(String id) {
    final s = _d.sessions.where((x) => x.id == id).firstOrNull;
    if (s == null) {
      return const ActionResult.err('Session олдсонгүй', code: 404);
    }
    if (s.userId != userId) {
      return const ActionResult.err('Эрх байхгүй', code: 403);
    }
    if (s.status != 'running') {
      return const ActionResult.err('Session аль хэдийн зогссон', code: 409);
    }

    final endedAt = DateTime.now().millisecondsSinceEpoch;
    final minutes = (endedAt - s.startedAt) ~/ 60000;
    final usedToday = _d.sessions
        .where((x) =>
            x.userId == userId && x.date == s.date && x.status != 'running')
        .fold<int>(0, (t, x) => t + x.minutes);

    final remaining = maxDailyFocusMinutes - usedToday;
    final focusPoints = minutes >= minRewardedSessionMinutes
        ? (minutes < (remaining < 0 ? 0 : remaining)
            ? minutes
            : (remaining < 0 ? 0 : remaining))
        : 0;
    final bonusThreshold = s.plannedMinutes > minRewardedSessionMinutes
        ? s.plannedMinutes
        : minRewardedSessionMinutes;
    final completionBonus =
        minutes >= bonusThreshold ? (s.plannedMinutes * 0.2).round() : 0;

    s
      ..status = 'stopped'
      ..endedAt = endedAt
      ..minutes = minutes;

    final p = _d.profiles[userId!]!;
    var earned = 0;
    final newEntries = <PointEntry>[];
    void addEntry(PointEntry e) {
      p.pointsLog.add(e);
      newEntries.add(e);
      earned += e.amount;
    }

    if (focusPoints > 0) {
      addEntry(PointEntry(
          date: s.date,
          amount: focusPoints,
          reason: 'Focus хийсэн ($focusPoints мин)',
          key: 'focus:$id',
          sourceId: id));
    }
    if (completionBonus > 0) {
      addEntry(PointEntry(
          date: s.date,
          amount: completionBonus,
          reason:
              'Төлөвлөсөн focus хугацаа биелүүлсэн (${s.plannedMinutes} мин)',
          key: 'focus-bonus:$id',
          sourceId: id));
    }

    final mySessions = sessions;
    final focusDays = productiveFocusDates(mySessions);
    final todayMinutes = mySessions
        .where((x) => x.date == s.date && x.status != 'running')
        .fold<int>(0, (t, x) => t + x.minutes);
    final streakKey = 'focus-streak:${s.date}';
    if (todayMinutes >= 25 && !p.pointsLog.any((e) => e.key == streakKey)) {
      final streak = currentFocusStreak(s.date, focusDays);
      addEntry(PointEntry(
          date: s.date,
          amount: 5 * (streak < 7 ? streak : 7),
          reason: 'Focus streak bonus ($streak өдөр)',
          key: streakKey));
    }

    final week = focusWeekStart(s.date);
    final activeDaysThisWeek =
        focusDays.where((d) => focusWeekStart(d) == week).length;
    final weeklyKey = 'focus-week:$week';
    if (activeDaysThisWeek >= 5 &&
        !p.pointsLog.any((e) => e.key == weeklyKey)) {
      addEntry(PointEntry(
          date: s.date,
          amount: 50,
          reason: '7 хоногт 5 өдөр focus хийсэн',
          key: weeklyKey));
    }

    s.pointsEarned = earned;
    final task = taskById(s.taskId);
    if (task != null) task.actualMinutes += minutes;
    _remote((r) => r.upsertSession(s));
    if (task != null) _remote((r) => r.upsertTask(task));
    newEntries.forEach(_earn);
    _changed();
    return ActionResult.ok(pointsEarned: earned, data: s);
  }

  // ---------------- SHOP / AVATAR ----------------
  ActionResult buyItem(String id) {
    if (userId == null) {
      return const ActionResult.err('Нэвтрэх шаардлагатай', code: 401);
    }
    final item =
        _d.shopItems.where((i) => i.id == id && i.isActive).firstOrNull;
    if (item == null) {
      return const ActionResult.err('Бараа олдсонгүй', code: 404);
    }
    final p = _d.profiles[userId!];
    if (p == null) {
      return const ActionResult.err('Профайл олдсонгүй', code: 404);
    }
    if (p.owned.contains(id)) {
      return const ActionResult.err('Энэ бараа аль хэдийн авсан байна',
          code: 409);
    }
    if (balanceOf(userId!) < item.pricePoints) {
      return const ActionResult.err('Оноо хүрэхгүй байна', field: 'points');
    }
    p.owned.add(id);
    p.spendLog.add(PointEntry(
      date: dateFromTimestamp(DateTime.now().millisecondsSinceEpoch),
      amount: item.pricePoints,
      reason: 'Дэлгүүрээс авсан: ${item.name}',
      key: 'purchase:$id',
      sourceId: id,
    ));
    _d.purchases++;
    // Серверт баланс дахин шалгагдаж, оноо хасах мөр + өмчлөл атомикаар үүснэ.
    _remote((r) => r.buyItem(id));
    _changed();
    return const ActionResult.ok();
  }

  /// Авсан барааг өмсөх / тайлах. Нэг төрөлд нэг бараа өмсөнө.
  ActionResult toggleEquip(String id) {
    if (userId == null) {
      return const ActionResult.err('Нэвтрэх шаардлагатай', code: 401);
    }
    final p = _d.profiles[userId!];
    if (p == null || !p.owned.contains(id)) {
      return const ActionResult.err('Энэ бараа танд байхгүй', code: 403);
    }
    final item = shopItem(id);
    if (item == null) {
      return const ActionResult.err('Бараа олдсонгүй', code: 404);
    }
    final on = p.equipped.contains(id);
    if (on) {
      p.equipped.remove(id);
    } else {
      p.equipped.removeWhere((x) => shopItem(x)?.type == item.type);
      p.equipped.add(id);
    }
    _remote((r) => r.toggleEquip(id));
    _changed();
    return const ActionResult.ok();
  }

  // ---------------- ADMIN ----------------
  ActionResult _adminGuard() {
    if (userId == null) {
      return const ActionResult.err('Нэвтрэх шаардлагатай', code: 401);
    }
    if (!isAdmin) {
      return const ActionResult.err('Админ эрх шаардлагатай', code: 403);
    }
    return const ActionResult.ok();
  }

  ActionResult addShopItem(
      {required String name,
      required String type,
      required String pricePoints,
      required Look look}) {
    final g = _adminGuard();
    if (!g.ok) return g;
    final errs =
        validateShopItem(name: name, type: type, pricePoints: pricePoints);
    if (errs.isNotEmpty) {
      final f = errs.keys.first;
      return ActionResult.err(errs[f], field: f);
    }
    final n = name.trim();
    if (_d.shopItems
        .any((i) => i.isActive && i.name.toLowerCase() == n.toLowerCase())) {
      return const ActionResult.err('Энэ нэртэй бараа байна',
          field: 'name', code: 409);
    }
    final item = ShopItem(
        id: _nid('S'),
        name: n,
        type: type,
        pricePoints: int.parse(pricePoints.trim()),
        look: look);
    _d.shopItems.add(item);
    _remote((r) => r.upsertShopItem(item));
    _changed();
    return ActionResult.ok(code: 201, data: item);
  }

  ActionResult updateShopItem(String id,
      {required String name,
      required String type,
      required String pricePoints,
      required Look look}) {
    final g = _adminGuard();
    if (!g.ok) return g;
    final existing = shopItem(id);
    if (existing == null) {
      return const ActionResult.err('Бараа олдсонгүй', code: 404);
    }
    final errs =
        validateShopItem(name: name, type: type, pricePoints: pricePoints);
    if (errs.isNotEmpty) {
      final f = errs.keys.first;
      return ActionResult.err(errs[f], field: f);
    }
    final n = name.trim();
    if (_d.shopItems.any((i) =>
        i.id != id && i.isActive && i.name.toLowerCase() == n.toLowerCase())) {
      return const ActionResult.err('Энэ нэртэй бараа байна',
          field: 'name', code: 409);
    }
    existing
      ..name = n
      ..type = type
      ..pricePoints = int.parse(pricePoints.trim())
      ..look = look;
    _remote((r) => r.upsertShopItem(existing));
    _changed();
    return const ActionResult.ok();
  }

  /// Soft delete: аль хэдийн авсан хэрэглэгчдийн аватар эвдрэхгүй.
  ActionResult deleteShopItem(String id) {
    final g = _adminGuard();
    if (!g.ok) return g;
    final item = shopItem(id);
    if (item == null) {
      return const ActionResult.err('Бараа олдсонгүй', code: 404);
    }
    item.isActive = false;
    _remote((r) => r.upsertShopItem(item));
    _changed();
    return const ActionResult.ok();
  }
}

/// Widget мод руу AppState-ийг түгээнэ.
class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
      : super(notifier: state);

  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;

  /// initState дотор ашиглах (dependOn... тэнд зөвшөөрөгддөггүй).
  static AppState read(BuildContext context) =>
      context.getInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
