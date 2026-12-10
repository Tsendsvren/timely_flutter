import 'package:flutter_test/flutter_test.dart';
import 'package:timely_flutter/main.dart';
import 'package:timely_flutter/core/grade_calc.dart';
import 'package:timely_flutter/core/models.dart';
import 'package:timely_flutter/core/dates.dart';

void main() {
  testWidgets('app starts at the auth page', (tester) async {
    await tester.pumpWidget(const TimelyApp());
    await tester.pump();
    expect(find.byType(TimelyApp), findsOneWidget);
  });

  test('custom grade breakdown is normalized to 100', () {
    final result = calcGradeComponents([
      GradeComponent(id: 'c1', name: 'Лаб', maxScore: 40, score: 36),
      GradeComponent(id: 'c2', name: 'Сорил', maxScore: 20, score: 18),
    ], 25, examMax: 40);

    expect(result.total, 79);
    expect(result.letter, 'C+');
  });

  test('course GPA is weighted by credits', () {
    final grades = [
      Grade(
        id: 'g1',
        userId: 'u1',
        courseName: 'A',
        credits: 3,
        attendance: 10,
        lab: 30,
        quiz: 30,
        exam: 25,
      ),
      Grade(
        id: 'g2',
        userId: 'u1',
        courseName: 'B',
        credits: 1,
        attendance: 0,
        lab: 0,
        quiz: 0,
        exam: 0,
      ),
    ];

    final gpa = courseGPA(grades);

    expect(gpa.credits, 4);
    expect(gpa.count, 2);
    expect(gpa.gpa, 3.0);
  });

  test('GPA target uses configured credits and semesters', () {
    final semesters = [
      SemesterResult(semester: 1, gpa: 3.2, credits: 15),
      SemesterResult(semester: 2, gpa: 3.4, credits: 16),
      SemesterResult(semester: 3, gpa: 3.5, credits: 16),
      SemesterResult(semester: 4, gpa: 3.6, credits: 15),
      null,
      null,
      null,
      null,
      null,
    ];

    final result = requiredAverage(
      semesters,
      3.5,
      totalSemesters: 9,
      totalCredits: 130,
    );

    expect(result.remaining, 5);
    expect(result.remainingCredits, 68);
    expect(result.required, closeTo(3.57, 0.01));
  });

  test('today returns the local device date', () {
    final now = DateTime.now();
    final expected =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    expect(today, expected);
  });

  test('custom grade components are normalized without a fixed 70-point base',
      () {
    final result = calcGradeComponents([
      GradeComponent(id: 'c1', name: 'Ирц', maxScore: 20, score: 18),
      GradeComponent(id: 'c2', name: 'Лаб', maxScore: 50, score: 44),
    ], 36, examMax: 50);

    expect(result.total, 82);
    expect(result.letter, 'B-');
  });
}
