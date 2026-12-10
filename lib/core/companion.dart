// lib/companion/*.js-ийн Dart хувилбар: муурын сэтгэл санаа, эрч хүч, дотно байдал, үг.
import 'dates.dart';
import 'grade_calc.dart';
import 'models.dart';
import 'rewards.dart';

int _clamp(int n, int a, int b) => n < a ? a : (n > b ? b : n);

// ---------------- mood ----------------
const int focusGoalMin = 90;
const int slipGraceMin = 30;

String moodLabel(int score) {
  if (score >= 80) return 'Гайхалтай';
  if (score >= 60) return 'Сайн';
  if (score >= 45) return 'Дунд';
  return 'Хүнд';
}

class Mood {
  final int score, planned, done, slipped, overdue;
  final bool allDone, restDay;
  const Mood(this.score, this.planned, this.done, this.slipped, this.overdue,
      this.allDone, this.restDay);
}

Mood computeMood({
  required String todayDate,
  required int minuteOfDay,
  required List<Task> tasks,
  required List<Block> blocks,
  int focusMinutesToday = 0,
  int completedToday = 0,
  int streak = 0,
}) {
  final todays = blocks.where((b) => b.date == todayDate).toList();
  final planned = todays.length;
  final done = todays.where((b) => b.status == 'done').length;
  final slipped = todays
      .where((b) =>
          b.status == 'missed' ||
          (b.status == 'scheduled' &&
              minuteOfDay >= toMin(b.end) + slipGraceMin))
      .length;
  final overdue = tasks
      .where(
          (t) => t.status != 'completed' && t.deadline.compareTo(todayDate) < 0)
      .length;

  var slipPenalty = (slipped * 12) > 36 ? 36 : slipped * 12;
  if (done > 0) slipPenalty = (slipPenalty * 0.6).round();
  final overduePenalty = (overdue * 8) > 24 ? 24 : overdue * 8;

  var score = 60;
  score += planned > 0 ? (30 * done / planned).round() : 0;
  score -= slipPenalty;
  score -= overduePenalty;
  final f = focusMinutesToday / focusGoalMin;
  score += (20 * (f > 1 ? 1 : f)).round();
  score += (completedToday * 10) > 20 ? 20 : completedToday * 10;
  score +=
      ((streak > 7 ? 7 : streak) * 2) > 14 ? 14 : (streak > 7 ? 7 : streak) * 2;

  final restDay = planned == 0 && overdue == 0;
  if (restDay && score < 60) score = 60;

  return Mood(_clamp(score, 0, 100), planned, done, slipped, overdue,
      planned > 0 && done == planned, restDay);
}

// ---------------- energy ----------------
int baseEnergy(int hour) {
  if (hour < 5) return 15;
  if (hour < 6) return 25;
  if (hour < 9) return 80;
  if (hour < 12) return 90;
  if (hour < 14) return 60;
  if (hour < 18) return 75;
  if (hour < 21) return 60;
  if (hour < 23) return 35;
  return 15;
}

String energyLabel(int v) {
  if (v < 30) return 'sleepy';
  if (v < 55) return 'tired';
  if (v < 80) return 'steady';
  return 'fresh';
}

const Map<String, String> energyText = {
  'sleepy': 'Нойрмог',
  'tired': 'Ядарсан',
  'steady': 'Хэвийн',
  'fresh': 'Сэргэг',
};

class Energy {
  final int value;
  final String label;
  const Energy(this.value, this.label);
  String get text => energyText[label] ?? label;
}

Energy computeEnergy({required int hour, int focusMinutesToday = 0}) {
  final fatigue = ((focusMinutesToday / 240) * 25).clamp(0, 25).toDouble();
  final v = _clamp((baseEnergy(hour) - fatigue).round(), 0, 100);
  return Energy(v, energyLabel(v));
}

// ---------------- bond ----------------
class BondStage {
  final String id, name;
  final int min;
  const BondStage(this.id, this.name, this.min);
}

const List<BondStage> bondStages = [
  BondStage('new', 'Танилцаж байна', 0),
  BondStage('friend', 'Найз', 60),
  BondStage('close', 'Дотны найз', 200),
  BondStage('partner', 'Салшгүй хамтрагч', 500),
];

Set<String> activeDates(
    {required List<Session> sessions,
    required List<PointEntry> pointsLog,
    required List<Task> tasks}) {
  final d = <String>{};
  for (final s
      in sessions.where((s) => s.status != 'running' && s.minutes > 0)) {
    d.add(s.date);
  }
  for (final e
      in pointsLog.where((e) => !(e.key ?? '').startsWith('legacy-balance'))) {
    d.add(e.date);
  }
  for (final t in tasks.where((t) => t.completedAt != null)) {
    d.add(t.completedAt!);
  }
  return d;
}

class Bond {
  final int xp, days, focusMinutes, stageIndex, progress, required;
  final BondStage stage;
  final BondStage? next;
  const Bond(this.xp, this.days, this.focusMinutes, this.stageIndex, this.stage,
      this.next, this.progress, this.required);
}

Bond computeBond(
    {required List<Session> sessions,
    required List<PointEntry> pointsLog,
    required List<Task> tasks}) {
  final days =
      activeDates(sessions: sessions, pointsLog: pointsLog, tasks: tasks);
  final focusMinutes = sessions
      .where((s) => s.status != 'running')
      .fold<int>(0, (a, s) => a + s.minutes);
  final xp = days.length * 10 + focusMinutes ~/ 6;
  var idx = 0;
  for (var i = 0; i < bondStages.length; i++) {
    if (xp >= bondStages[i].min) idx = i;
  }
  final stage = bondStages[idx];
  final next = idx + 1 < bondStages.length ? bondStages[idx + 1] : null;
  return Bond(
      xp,
      days.length,
      focusMinutes,
      idx,
      stage,
      next,
      next != null ? xp - stage.min : 1,
      next != null ? next.min - stage.min : 1);
}

// ---------------- context ----------------
const Map<String, int> _prioRank = {'high': 0, 'med': 1, 'low': 2};

String dayPhrase(int n) =>
    n <= 0 ? 'өнөөдөр' : (n == 1 ? 'маргааш' : '$n хоногийн дараа');

class ExamSoon {
  final Task task;
  final int daysLeft;
  const ExamSoon(this.task, this.daysLeft);
}

ExamSoon? findExamSoon(List<Task> tasks, String todayDate,
    {int windowDays = 7}) {
  final soon = tasks
      .where((t) =>
          (t.kind == 'quiz' || t.kind == 'exam') &&
          t.status != 'completed' &&
          t.deadline.compareTo(todayDate) >= 0 &&
          t.deadline.compareTo(addDays(todayDate, windowDays)) <= 0)
      .toList()
    ..sort((a, b) => a.deadline.compareTo(b.deadline));
  if (soon.isEmpty) return null;
  return ExamSoon(soon.first, daysBetween(todayDate, soon.first.deadline));
}

class GradeReaction {
  final String kind, course, letter;
  const GradeReaction(this.kind, this.course, this.letter);
}

GradeReaction? gradeReaction(List<Grade> grades, List<String> refDates,
    {int windowDays = 2}) {
  final recent = grades
      .where((g) =>
          g.examEnteredAt != null &&
          g.exam != null &&
          refDates.any((d) {
            final diff = daysBetween(g.examEnteredAt!, d);
            return diff >= 0 && diff <= windowDays;
          }))
      .toList()
    ..sort((a, b) => b.examEnteredAt!.compareTo(a.examEnteredAt!));
  if (recent.isEmpty) return null;
  final g = recent.first;
  final c = calcGradeOf(g);
  if (c.gradePoint < 2.0) return GradeReaction('bad', g.courseName, c.letter);
  if (c.gradePoint >= 3.3) return GradeReaction('good', g.courseName, c.letter);
  return null;
}

class GpaStatus {
  final String kind;
  final double gap;
  const GpaStatus(this.kind, this.gap);
}

GpaStatus? gpaStatus(List<SemesterResult?> semesters, double? target,
    {int totalSemesters = 9, int totalCredits = 130}) {
  final cur = currentGPA(semesters);
  if (cur.count == 0 || target == null || target == 0) return null;
  final gap = ((target - cur.gpa) * 100).round() / 100;
  if (gap <= 0) return GpaStatus('reached', gap);
  if (gap <= 0.1) return GpaStatus('close', gap);
  final need = requiredAverage(semesters, target,
      totalSemesters: totalSemesters, totalCredits: totalCredits);
  if (!need.feasible) return GpaStatus('hard', gap);
  return null;
}

Task? nextTask(List<Task> tasks) {
  final open = tasks.where((t) => t.status != 'completed').toList()
    ..sort((a, b) {
      final c = a.deadline.compareTo(b.deadline);
      if (c != 0) return c;
      return (_prioRank[a.priority] ?? 3).compareTo(_prioRank[b.priority] ?? 3);
    });
  return open.isEmpty ? null : open.first;
}

// ---------------- lines ----------------
const Map<String, List<String>> lines = {
  'happy_plan': [
    'Сайн уу{, name}! Өнөөдөр {planned} Study block байна, {left} нь үлдсэн.',
    'Мяу! Өнөөдрийн төлөвлөгөө эв дүйтэй харагдаж байна. Хамт эхэлье.',
    'Би бэлэн байна{, name}. Эхний блокоосоо эхлэх үү?',
  ],
  'happy_idle': [
    'Сайн уу{, name}! Өнөөдөр юунаас эхлэх вэ?',
    'Мяу! Өнөөдөр чөлөөтэй юм байна. Шинэ даалгавраа төлөвлөх үү?',
    'Тайван өдөр байна. Хэрэв хүсвэл ирээдүйн даалгавраа урьдчилж бэлдэж болно.',
  ],
  'excited': [
    'Сайн явж байна{, name}, үргэлжлүүлээрэй!',
    'Энэ хурдаараа өнөөдөр амархан дуусна!',
    'Чамтай хамт ажиллахад таатай байна. Бидний хурд сайн байна!',
  ],
  'proud': [
    'Өнөөдрийн бүх блокийг биелүүллээ! Би чамаар бахархаж байна{, name}.',
    'Бүгдийг хийчихлээ. Өнөөдөр үнэхээр сайн ажиллалаа!',
    'Төлөвлөсөн бүхнээ дуусгалаа. Одоо өөрийгөө урамшуулаарай.',
  ],
  'proud_tired': [
    'Ядарсан ч бүгдийг дуусгалаа{, name}. Одоо амар, чи сайн ажиллалаа.',
    'Өнөөдрийн ажил дууссан, жаахан ядарсан ч бахархаж байна. Амрах цаг боллоо.',
  ],
  'tired': [
    'Жаахан ядарч байна… Богино завсарлага аваад ус уух уу?',
    'Эрч хүч багасаж байна. Нэг 25 минутын session хийгээд амарья.',
    'Ядарсан үед жижиг алхам л хангалттай. Нэг зүйлийг сонгоё.',
  ],
  'sleepy': [
    'Zzz… Нойр хүрч байна. Маргааш шинэ эрч хүчээр эхэлье.',
    'Орой болчихлоо. Үлдсэнийг нь маргааш шилжүүлж болно, одоо амар.',
  ],
  'slipped': [
    'Өнөөдрийн {slipped} блок өнгөрчихлөө. Харамсах хэрэггүй, 25 минутаар эхэлбэл би сэргэнэ. Эхлэх даалгавар: "{task}".',
    'Жаахан гунигтай байна, гэхдээ чамд итгэж байна. Хамт 25 минут эхлэх үү? Даалгавар: "{task}".',
    'Блок өнгөрсөн ч өдөр дуусаагүй байна. Нэг жижиг алхмаар эхэлье. Даалгавар: "{task}".',
  ],
  'slipped_generic': [
    'Өнөөдрийн {slipped} блок өнгөрчихлөө. Дахин төлөвлөөд, жижиг алхмаар эхэлье.',
    'Жаахан гунигтай байна, гэхдээ чамд итгэж байна. Хамт дахин төлөвлөе.',
  ],
  'overdue': [
    '"{task}" хугацаа нь хэтэрчихсэн байна. Хамт жижиг алхам хийе, би дэргэд чинь байна.',
    'Хугацаа нь өнгөрсөн даалгавар байна: "{task}". 25 минутаар эхэлвэл бүх юм хөнгөрнө.',
  ],
  'overload': [
    'Сүүлийн үед ачаалал ихэдсэн бололтой. Бүгдийг өнөөдөр хийх шаардлагагүй, хамгийн чухал нэгийг сонгоод бусдыг нь шилжүүлье.',
    'Би чамайг шүүмжлэхгүй, дэргэд чинь байна. Төлөвлөгөөгөө хөнгөлөөд дахин зохиоё.',
    'Хэт олон юм хуримтлагдсан үед хэнд ч хэцүү байдаг. Хамт эрэмбэлээд, хөнгөн хэсгээс нь эхэлье.',
  ],
  'grade_bad': [
    'Энэ удаа хэцүү байжээ ({course}: {letter}). Нэг дүн чамайг тодорхойлохгүй. Дараагийн алхмыг хамт бодоод үзье.',
    '{course}-н дүн таалагдаагүй байж болно. Би дэргэд чинь байна. GPA зорилгод юу хэрэгтэйг хамт тооцоолъё.',
  ],
  'grade_good': [
    '{course}-д {letter} авлаа! Чамаар үнэхээр бахархаж байна{, name}!',
    '{course}: {letter}! Шаргуу ажилласны үр дүн шүү!',
  ],
  'exam_soon': [
    '"{task}" {when}. Өнөөдөр 40 минут бэлдвэл тайван байна.',
    '{when} "{task}" байна. Жижиг session-уудаар бэлдэж болно, хамт эхэлье.',
    'Ойрхон сорил: "{task}" ({when}). Одоо 25 минут эхлэх үү?',
  ],
  'gpa_close': [
    'GPA зорилгоосоо ердөө {gap} дутуу байна{, name}. Бага зэрэг түлхвэл хүрнэ!',
    'Зорилго маш ойрхон байна, ердөө {gap} дутуу. Бүү зогс!',
  ],
  'gpa_hard': [
    'GPA зорилго жаахан хэцүү харагдаж байна, гэхдээ тооцоолж, хүрэх зам олж болно. Хамт харъя.',
  ],
  'gpa_reached': [
    'GPA зорилгоо давчихсан байна{, name}! Одоо шинэ зорилго тавьж болно.',
  ],
  'welcome_back': [
    'Чамайг санлаа{, name}! Дахин уулзсандаа баяртай байна.',
    'Эргэж ирсэнд баяртай байна. Жижиг алхмаар зөөлөн эхэлье.',
  ],
};

int hashStr(String str) {
  var h = 5381;
  for (final ch in str.runes) {
    h = ((h << 5) + h + ch) & 0x7fffffff;
  }
  return h;
}

String fillLine(String template, Map<String, Object?> vars) {
  final name = vars['name'];
  var out = template.replaceAll(
      '{, name}', (name != null && '$name'.isNotEmpty) ? ', $name' : '');
  out = out.replaceAllMapped(RegExp(r'\{(\w+)\}'), (m) {
    final v = vars[m.group(1)];
    return v == null ? '' : '$v';
  });
  return out;
}

String pickLine(String situation,
    {String seed = '', int shift = 0, Map<String, Object?> vars = const {}}) {
  final list = lines[situation] ?? lines['happy_idle']!;
  final idx = (hashStr('$seed|$situation') + shift) % list.length;
  return fillLine(list[idx], vars);
}

// ---------------- companion state ----------------
class NextStep {
  final String label, route;
  final String? taskId;
  const NextStep(this.label, this.route, {this.taskId});
}

class CompanionState {
  final String emotion, situation, line;
  final bool glow;
  final String? activity;
  final NextStep? nextStep;
  final List<String> reasons;
  final Mood mood;
  final Energy energy;
  final Bond bond;
  final int streak, focusMinutesToday;
  const CompanionState({
    required this.emotion,
    required this.glow,
    required this.activity,
    required this.line,
    required this.situation,
    required this.nextStep,
    required this.reasons,
    required this.mood,
    required this.energy,
    required this.bond,
    required this.streak,
    required this.focusMinutesToday,
  });

  CompanionState withOverride(
          {String? emotion, bool? glow, String? activity, String? line}) =>
      CompanionState(
        emotion: emotion ?? this.emotion,
        glow: glow ?? this.glow,
        activity: activity,
        line: line ?? this.line,
        situation: situation,
        nextStep: null,
        reasons: reasons,
        mood: mood,
        energy: energy,
        bond: bond,
        streak: streak,
        focusMinutesToday: focusMinutesToday,
      );
}

CompanionState getCompanionState({
  required String todayDate,
  required String realToday,
  required int hour,
  required int minute,
  String name = '',
  required List<Task> tasks,
  required List<Block> blocks,
  required List<Session> sessions,
  required List<Grade> grades,
  required List<SemesterResult?> semesters,
  double? gpaTarget,
  int gpaTargetCredits = 130,
  int gpaTargetSemesters = 9,
  required List<PointEntry> pointsLog,
  int shift = 0,
}) {
  final dates = {todayDate, realToday}.toList();
  final finished = sessions.where((s) => s.status != 'running').toList();
  final focusMinutesToday = finished
      .where((s) => dates.contains(s.date))
      .fold<int>(0, (a, s) => a + s.minutes);
  final completedToday = tasks
      .where((t) => t.completedAt != null && dates.contains(t.completedAt))
      .length;

  final productive = productiveFocusDates(sessions);
  final sortedDates = [...dates]..sort();
  final reference = sortedDates.last;
  final prodSorted = productive.toList()..sort();
  final lastProductive = prodSorted.isEmpty ? null : prodSorted.last;
  final streak =
      lastProductive != null && daysBetween(lastProductive, reference) <= 1
          ? currentFocusStreak(lastProductive, productive)
          : 0;

  final minuteOfDay = hour * 60 + minute;
  final mood = computeMood(
    todayDate: todayDate,
    minuteOfDay: minuteOfDay,
    tasks: tasks,
    blocks: blocks,
    focusMinutesToday: focusMinutesToday,
    completedToday: completedToday,
    streak: streak,
  );
  final energy =
      computeEnergy(hour: hour, focusMinutesToday: focusMinutesToday);
  final bond =
      computeBond(sessions: sessions, pointsLog: pointsLog, tasks: tasks);

  final exam = findExamSoon(tasks, todayDate);
  final grade = gradeReaction(grades, dates);
  final gpa = gpaStatus(semesters, gpaTarget,
      totalSemesters: gpaTargetSemesters, totalCredits: gpaTargetCredits);
  final act =
      activeDates(sessions: sessions, pointsLog: pointsLog, tasks: tasks)
          .toList()
        ..sort();
  final away = act.isEmpty ? 0 : daysBetween(act.last, todayDate);
  final task = nextTask(tasks);

  // ---- сэтгэл хөдлөл ----
  final overloaded = mood.overdue >= 3 ||
      mood.slipped >= 3 ||
      (mood.slipped >= 2 && mood.overdue >= 1);
  final troubled = (mood.slipped > 0 || mood.overdue > 0) && mood.score <= 50;
  var emotion = 'happy';
  if (grade?.kind == 'bad' || overloaded) {
    emotion = 'comfort';
  } else if (grade?.kind == 'good') {
    emotion = 'excited';
  } else if (troubled) {
    emotion = 'sad';
  } else if (mood.allDone) {
    emotion = 'proud';
  } else if (energy.label == 'sleepy') {
    emotion = 'sleepy';
  } else if (mood.score >= 80) {
    emotion = 'excited';
  } else if (energy.label == 'tired' && mood.score < 75) {
    emotion = 'tired';
  }

  final glow = (grade?.kind == 'good' || mood.score >= 80) &&
      (grade?.kind == 'good' ||
          mood.allDone ||
          streak >= 3 ||
          focusMinutesToday >= focusGoalMin) &&
      ['proud', 'excited', 'happy'].contains(emotion);
  final activity =
      (emotion == 'tired' || (emotion == 'proud' && energy.value < 55))
          ? 'cup'
          : null;

  // ---- нөхцөл ----
  String situation;
  if (grade?.kind == 'bad') {
    situation = 'grade_bad';
  } else if (emotion == 'comfort') {
    situation = 'overload';
  } else if (grade?.kind == 'good') {
    situation = 'grade_good';
  } else if (emotion == 'sad') {
    situation = mood.slipped > 0
        ? (task != null ? 'slipped' : 'slipped_generic')
        : 'overdue';
  } else if (emotion == 'proud') {
    situation = energy.value < 55 ? 'proud_tired' : 'proud';
  } else if (away >= 3) {
    situation = 'welcome_back';
  } else if (exam != null && !mood.allDone) {
    situation = 'exam_soon';
  } else if (gpa?.kind == 'close') {
    situation = 'gpa_close';
  } else if (gpa?.kind == 'hard') {
    situation = 'gpa_hard';
  } else if (gpa?.kind == 'reached') {
    situation = 'gpa_reached';
  } else if (['excited', 'tired', 'sleepy'].contains(emotion)) {
    situation = emotion;
  } else {
    situation = mood.planned > 0 ? 'happy_plan' : 'happy_idle';
  }

  final overdueList = tasks
      .where(
          (t) => t.status != 'completed' && t.deadline.compareTo(todayDate) < 0)
      .toList()
    ..sort((a, b) => a.deadline.compareTo(b.deadline));
  final overdueTask = overdueList.isEmpty ? null : overdueList.first;
  final first = name.trim().split(RegExp(r'\s+')).first;
  final vars = <String, Object?>{
    'name': bond.stageIndex >= 1 ? first : '',
    'planned': mood.planned,
    'left': (mood.planned - mood.done) < 0 ? 0 : mood.planned - mood.done,
    'slipped': mood.slipped,
    'task': situation == 'overdue'
        ? overdueTask?.title
        : (exam != null && situation == 'exam_soon'
            ? exam.task.title
            : task?.title),
    'when': exam != null ? dayPhrase(exam.daysLeft) : '',
    'course': grade?.course,
    'letter': grade?.letter,
    'gap': gpa?.gap.toStringAsFixed(2),
  };
  final line = pickLine(situation,
      seed: '$todayDate|${hour ~/ 4}', shift: shift, vars: vars);

  // ---- дараагийн жижиг алхам ----
  NextStep? nextStep;
  NextStep focusOn(Task t) =>
      NextStep('25 минут эхлэх', '/focus-timer', taskId: t.id);
  if (situation == 'overload') {
    nextStep = const NextStep('Дахин төлөвлөх', '/planner');
  } else if (situation == 'grade_bad' || situation == 'gpa_hard') {
    nextStep = const NextStep('GPA зорилго харах', '/gpa-goal');
  } else if (situation == 'exam_soon') {
    nextStep = focusOn(exam!.task);
  } else if (situation == 'overdue' && overdueTask != null) {
    nextStep = focusOn(overdueTask);
  } else if (['slipped', 'tired', 'welcome_back'].contains(situation) &&
      task != null) {
    nextStep = focusOn(task);
  }

  final reasons = <String>[
    if (mood.planned > 0) '${mood.done}/${mood.planned} блок дууссан',
    if (mood.slipped > 0) '${mood.slipped} блок хоцорсон',
    if (mood.overdue > 0) '${mood.overdue} даалгаврын хугацаа хэтэрсэн',
    if (focusMinutesToday > 0) 'Өнөөдөр $focusMinutesToday мин focus',
    if (streak > 0) '$streak өдрийн streak',
  ];

  return CompanionState(
    emotion: emotion,
    glow: glow,
    activity: activity,
    line: line,
    situation: situation,
    nextStep: nextStep,
    reasons: reasons,
    mood: mood,
    energy: energy,
    bond: bond,
    streak: streak,
    focusMinutesToday: focusMinutesToday,
  );
}

/// Focus Timer ажиллах үеийн муурын хариу үйлдэл.
CompanionState timerReaction(CompanionState base,
    {required int elapsed, required int total, String seed = ''}) {
  final ratio = total > 0 ? elapsed / total : 0.0;
  String pick(List<String> l) => l[(seed.length + elapsed ~/ 300) % l.length];
  if (elapsed < 20) {
    return base.withOverride(
        emotion: 'happy',
        activity: 'study',
        glow: false,
        line: 'Явцгаая! Би хажууд чинь ном уншиж суугаад байя.');
  }
  if (ratio < 0.5) {
    return base.withOverride(
        emotion: 'happy',
        activity: 'study',
        glow: false,
        line: pick([
          'Чимээгүй, төвлөрч байна. Би ч бас уншиж байна.',
          'Сайн явж байна. Утсаа хойш тавьсаар л байя.',
          'Жижиг алхам бүр чухал. Үргэлжлүүл.',
        ]));
  }
  if (ratio < 0.8) {
    return base.withOverride(
        emotion: 'excited',
        activity: 'study',
        glow: false,
        line: 'Хагас нь боллоо! Ийм хэмнэлээр үргэлжлүүлээрэй.');
  }
  if (ratio < 1) {
    return base.withOverride(
        emotion: 'excited',
        activity: 'study',
        glow: false,
        line: 'Бараг дууслаа, сүүлийн хэдэн минут!');
  }
  if (ratio < 1.25) {
    return base.withOverride(
        emotion: 'excited',
        activity: null,
        glow: true,
        line: 'Төлөвлөсөн хугацаа биеллээ! Stop дараад оноогоо аваарай.');
  }
  return base.withOverride(
      emotion: 'tired',
      activity: 'cup',
      glow: false,
      line:
          'Хугацаа хэтэрлээ. Ядрахаас өмнө Stop дараад, ус уугаад амарвал дээр.');
}
