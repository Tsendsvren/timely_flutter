// lib/gradeCalc.js ба lib/gpaCalc.js-ийн Dart хувилбар.
import 'models.dart';

class ScaleRow {
  final String letter;
  final int min;
  final double gp;
  const ScaleRow(this.letter, this.min, this.gp);
}

const List<ScaleRow> gradeScale = [
  ScaleRow('A+', 95, 4.0),
  ScaleRow('A', 90, 3.7),
  ScaleRow('B+', 87, 3.3),
  ScaleRow('B', 83, 3.0),
  ScaleRow('B-', 80, 2.7),
  ScaleRow('C+', 77, 2.3),
  ScaleRow('C', 73, 2.0),
  ScaleRow('C-', 70, 1.7),
  ScaleRow('D', 65, 1.3),
  ScaleRow('D-', 60, 1.0),
  ScaleRow('F', 0, 0),
];

ScaleRow letterOf(int total) => gradeScale.firstWhere((s) => total >= s.min);

class GradeCalc {
  final int base, exam, total;
  final String letter;
  final double gradePoint;
  const GradeCalc(
      this.base, this.exam, this.total, this.letter, this.gradePoint);
}

GradeCalc calcGrade(int attendance, int lab, int quiz, int? exam) {
  final base = attendance + lab + quiz;
  final e = exam ?? 0;
  final total = base + e;
  final l = letterOf(total);
  return GradeCalc(base, e, total, l.letter, l.gp);
}

GradeCalc calcGradeOf(Grade g, {int? examOverride}) => g.components.isEmpty
    ? calcGrade(g.attendance, g.lab, g.quiz, examOverride ?? g.exam)
    : calcGradeComponents(
        g.components,
        examOverride ?? g.exam,
        examMax: g.examMax,
      );

GradeCalc calcGradeComponents(List<GradeComponent> components, int? exam,
    {int examMax = 30}) {
  final base =
      components.fold<int>(0, (sum, component) => sum + component.score);
  final maxTotal =
      components.fold<int>(0, (sum, component) => sum + component.maxScore) +
          examMax;
  final e = exam ?? 0;
  final total = maxTotal <= 0 ? 0 : (((base + e) / maxTotal * 100).round());
  final l = letterOf(total);
  return GradeCalc(base, e, total, l.letter, l.gp);
}

List<NeededExam> neededExamForComponents(
    List<GradeComponent> components, int examMax) {
  final base =
      components.fold<int>(0, (sum, component) => sum + component.score);
  final componentMax =
      components.fold<int>(0, (sum, component) => sum + component.maxScore);
  final totalMax = componentMax + examMax;
  return gradeScale.where((s) => s.letter != 'F').map((s) {
    final needed =
        totalMax <= 0 ? examMax + 1 : ((s.min / 100 * totalMax) - base).ceil();
    final exam = needed < 0 ? 0 : needed;
    return NeededExam(s.letter, s.gp, s.min, exam, exam <= examMax);
  }).toList();
}

class NeededExam {
  final String letter;
  final double gradePoint;
  final int min, exam;
  final bool possible;
  const NeededExam(
      this.letter, this.gradePoint, this.min, this.exam, this.possible);
}

/// Үсгэн дүн бүрт шалгалтаас хэдэн оноо хэрэгтэй вэ.
List<NeededExam> neededExam(int attendance, int lab, int quiz) {
  final base = attendance + lab + quiz;
  return gradeScale.where((s) => s.letter != 'F').map((s) {
    final exam = (s.min - base) < 0 ? 0 : s.min - base;
    return NeededExam(s.letter, s.gp, s.min, exam, exam <= 30);
  }).toList();
}

// ---------------- GPA ----------------

class GpaNow {
  final double gpa;
  final int credits, count;
  const GpaNow(this.gpa, this.credits, this.count);
}

GpaNow currentGPA(List<SemesterResult?> list) {
  final done =
      list.whereType<SemesterResult>().where((s) => s.credits > 0).toList();
  final cr = done.fold<int>(0, (a, s) => a + s.credits);
  if (cr == 0) return const GpaNow(0, 0, 0);
  final pts = done.fold<double>(0, (a, s) => a + s.gpa * s.credits);
  return GpaNow((pts / cr * 100).round() / 100, cr, done.length);
}

GpaNow courseGPA(List<Grade> list,
    {String? overrideId, GradeCalc? overrideResult}) {
  final valid = list.where((grade) => grade.credits > 0).toList();
  final cr = valid.fold<int>(0, (sum, grade) => sum + grade.credits);
  if (cr == 0) return const GpaNow(0, 0, 0);

  final pts = valid.fold<double>(0, (sum, grade) {
    final result = grade.id == overrideId && overrideResult != null
        ? overrideResult
        : calcGradeOf(grade);
    return sum + result.gradePoint * grade.credits;
  });
  return GpaNow((pts / cr * 100).round() / 100, cr, valid.length);
}

class GpaRequired {
  final double gpa;
  final int credits, count, remaining;
  final int remainingCredits;
  final double? required;
  final bool feasible;
  const GpaRequired(this.gpa, this.credits, this.count, this.remaining,
      this.remainingCredits, this.required, this.feasible);
}

/// Төгсөх нийт кредит болон улирлын тохиргоогоор үлдсэн GPA-г тооцно.
GpaRequired requiredAverage(List<SemesterResult?> list, double target,
    {int totalSemesters = 9, int totalCredits = 130}) {
  final cur = currentGPA(list);
  final remaining = totalSemesters - cur.count;
  final remainingCredits =
      cur.credits >= totalCredits ? 0 : totalCredits - cur.credits;
  if (remaining <= 0 || remainingCredits <= 0) {
    return GpaRequired(
        cur.gpa, cur.credits, cur.count, 0, 0, null, cur.gpa >= target);
  }
  final required =
      (target * totalCredits - cur.gpa * cur.credits) / remainingCredits;
  final r = (required * 100).round() / 100;
  return GpaRequired(cur.gpa, cur.credits, cur.count, remaining,
      remainingCredits, r, r >= 0 && r <= 4);
}
