// store/AppContext.jsx-ийн Dart хувилбар. Бүх өгөгдөл санах ойд (mock), backend байхгүй.
import 'package:flutter/widgets.dart';
import '../core/dates.dart';
import '../core/models.dart';
import '../core/rewards.dart';
import '../core/scheduler.dart';
import '../core/validate.dart';
import '../data/seed.dart';

class AppState extends ChangeNotifier {
  AppState() : _d = buildSeed();

  final SeedData _d;
  String? userId;
  bool darkMode = false;

  void setDarkMode(bool value) {
    if (darkMode == value) return;
    darkMode = value;
    _changed();
  }

  // ---------------- getters ----------------
  List<User> get users => _d.users;
  List<ShopItem> get shopItems => _d.shopItems;
  List<Task> get allTasks => _d.tasks;
  int get purchases => _d.purchases;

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

  String _nid(String p) => '$p${++_d.seq}';

  void _changed() => notifyListeners();

  // ---------------- AUTH ----------------
  ActionResult login(String email, String password) {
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

  ActionResult signup(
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
    userId = null;
    profileTabIndex = 0;
    _changed();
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
    u.name = name.trim();
    u.email = email;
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
    _changed();
    return const ActionResult.ok();
  }

  ActionResult deleteGrade(String id) {
    final before = _d.grades.length;
    _d.grades.removeWhere((g) => g.id == id && g.userId == userId);
    if (_d.grades.length == before) {
      return const ActionResult.err('Хичээл олдсонгүй', code: 404);
    }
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
    _changed();
    return const ActionResult.ok();
  }

  ActionResult deleteCommitment(String id) {
    final before = _d.commitments.length;
    _d.commitments.removeWhere((c) => c.id == id && c.userId == userId);
    if (_d.commitments.length == before) {
      return const ActionResult.err('Ачаалал олдсонгүй', code: 404);
    }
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
    if (earns) {
      b.pointsRewarded = true;
      earned = 15;
      p.pointsLog.add(PointEntry(
        date: dateFromTimestamp(DateTime.now().millisecondsSinceEpoch),
        amount: 15,
        reason: 'Study block биелүүлсэн',
        key: 'block:$id',
        sourceId: id,
      ));
    }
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
    if (earned > 0) {
      p.pointsLog.add(PointEntry(
        date: date,
        amount: earned,
        reason: 'Даалгавар дуусгасан: ${t.title}',
        key: 'task:$id',
        sourceId: id,
      ));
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
    void addEntry(PointEntry e) {
      p.pointsLog.add(e);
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
