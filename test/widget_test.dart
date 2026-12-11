import 'package:flutter_test/flutter_test.dart';
import 'package:timely_flutter/main.dart';
import 'package:timely_flutter/core/grade_calc.dart';
import 'package:timely_flutter/core/models.dart';
import 'package:timely_flutter/core/dates.dart';
import 'package:timely_flutter/state/app_state.dart';
import 'package:timely_flutter/widgets/theme.dart';
import 'package:timely_flutter/pages/authenticate.dart';
import 'package:timely_flutter/pages/profile.dart';
import 'package:flutter/material.dart';

void main() {
  testWidgets('app starts at the auth page', (tester) async {
    await tester.pumpWidget(const TimelyApp());
    await tester.pump();
    expect(find.byType(TimelyApp), findsOneWidget);
  });

  testWidgets('login page exposes password recovery', (tester) async {
    final app = AppState();
    await tester.pumpWidget(AppScope(
      state: app,
      child: const MaterialApp(
        home: Scaffold(body: AuthenticatePage()),
      ),
    ));

    expect(find.text('Нууц үг мартсан уу?'), findsOneWidget);
    final passwordField = find.byType(TextField).last;
    expect(tester.widget<TextField>(passwordField).obscureText, isTrue);
    final revealPassword = find.byTooltip('Нууц үг харуулах');
    await tester.ensureVisible(revealPassword);
    await tester.tap(revealPassword);
    await tester.pump();
    expect(tester.widget<TextField>(passwordField).obscureText, isFalse);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets('password recovery dialog closes safely after submit',
      (tester) async {
    final app = AppState();
    await tester.pumpWidget(AppScope(
      state: app,
      child: const MaterialApp(
        home: Scaffold(body: AuthenticatePage()),
      ),
    ));

    final recoveryLink = find.text('Нууц үг мартсан уу?');
    await tester.ensureVisible(recoveryLink);
    await tester.tap(recoveryLink);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final dialogEmail = find.descendant(
      of: find.byType(AlertDialog),
      matching: find.byType(TextFormField),
    );
    await tester.enterText(dialogEmail, 'student@example.com');
    await tester.tap(find.text('Холбоос илгээх'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));

    expect(find.byType(AlertDialog), findsNothing);
    expect(find.text('Нууц үг сэргээхэд Supabase холболт шаардлагатай'),
        findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
  });

  testWidgets('profile exposes password and account controls', (tester) async {
    final app = AppState();
    await app.login('bolormaa@must.edu.mn', 'Secret123');
    await tester.pumpWidget(AppScope(
      state: app,
      child: MaterialApp(
        theme: buildTheme(Brightness.light),
        home: const Scaffold(
          body: SingleChildScrollView(child: ProfilePage()),
        ),
      ),
    ));
    await tester.pump();

    expect(find.text('Нууц үг солих'), findsNWidgets(2));
    expect(find.text('Бүртгэл устгах'), findsNWidgets(2));
    var revealPassword = find.byTooltip('Нууц үг харуулах');
    expect(revealPassword, findsNWidgets(3));
    await tester.ensureVisible(revealPassword.first);
    await tester.tap(revealPassword.first);
    await tester.pump();
    expect(find.byTooltip('Нууц үг харуулах'), findsNWidgets(2));
    expect(find.byTooltip('Нууц үг нуух'), findsOneWidget);

    final deleteButton = find.text('Бүртгэл устгах').last;
    await tester.ensureVisible(deleteButton);
    await tester.tap(deleteButton);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    final dialog = find.byType(AlertDialog);
    final deletePassword = find
        .descendant(
          of: dialog,
          matching: find.byType(TextField),
        )
        .first;
    expect(tester.widget<TextField>(deletePassword).obscureText, isTrue);
    final dialogRevealPassword = find.descendant(
      of: dialog,
      matching: find.byTooltip('Нууц үг харуулах'),
    );
    await tester.ensureVisible(dialogRevealPassword);
    await tester.tap(dialogRevealPassword);
    await tester.pump();
    expect(tester.widget<TextField>(deletePassword).obscureText, isFalse);

    await tester.pumpWidget(const SizedBox.shrink());
    app.dispose();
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

  test('today uses the current local date', () {
    final now = DateTime.now();
    final expected =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    expect(today, expected);
  });

  test('app state toggles dark mode', () {
    final app = AppState();

    expect(app.darkMode, isFalse);
    app.setDarkMode(true);
    expect(app.darkMode, isTrue);
  });

  test('dark theme uses dark brightness', () {
    final theme = buildTheme(Brightness.dark);

    expect(theme.brightness, Brightness.dark);
  });

  testWidgets('dark mode notification rebuilds theme host', (tester) async {
    final app = AppState();
    await tester.pumpWidget(AppScope(
      state: app,
      child: Builder(builder: (context) {
        final state = AppScope.of(context);
        return MaterialApp(
          theme: buildTheme(Brightness.light),
          darkTheme: buildTheme(Brightness.dark),
          themeMode: state.darkMode ? ThemeMode.dark : ThemeMode.light,
          home: Builder(builder: (context) {
            return Text(
              Theme.of(context).brightness == Brightness.dark
                  ? 'dark'
                  : 'light',
            );
          }),
        );
      }),
    ));

    expect(find.text('light'), findsOneWidget);
    app.setDarkMode(true);
    await tester.pumpAndSettle();
    expect(find.text('dark'), findsOneWidget);
  });
}
