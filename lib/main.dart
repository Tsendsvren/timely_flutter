import 'package:flutter/material.dart';
import 'state/app_state.dart';
import 'widgets/theme.dart';
import 'shell.dart';
import 'pages/authenticate.dart';
import 'pages/dashboard.dart';
import 'pages/planner.dart';
import 'pages/task_form_page.dart';
import 'pages/commitments.dart';
import 'pages/focus_timer.dart';
import 'pages/grades.dart';
import 'pages/gpa_goal.dart';
import 'pages/shop.dart';
import 'pages/profile.dart';
import 'pages/admin_shop.dart';

void main() => runApp(const TimelyApp());

class TimelyApp extends StatefulWidget {
  const TimelyApp({super.key});

  @override
  State<TimelyApp> createState() => _TimelyAppState();
}

class _TimelyAppState extends State<TimelyApp> {
  final AppState state = AppState();

  @override
  void dispose() {
    state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: const _TimelyMaterialApp(),
    );
  }
}

class _TimelyMaterialApp extends StatelessWidget {
  const _TimelyMaterialApp();

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return MaterialApp(
      title: 'Timely',
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: state.darkMode ? ThemeMode.dark : ThemeMode.light,
      initialRoute: '/',
      onGenerateRoute: _onGenerateRoute,
    );
  }
}

/// routes.js-тэй таарсан маршрутууд. access: guest | member | admin
Route<dynamic> _onGenerateRoute(RouteSettings settings) {
  final uri = Uri.parse(settings.name ?? '/');
  final path = uri.path;

  Widget page;
  var access = 'member';

  if (path == '/authenticate') {
    access = 'guest';
    page = const AuthenticatePage();
  } else if (path == '/') {
    page = const DashboardPage();
  } else if (path == '/planner') {
    page = const PlannerPage();
  } else if (path == '/tasks/new') {
    page = const TaskFormPage();
  } else if (path.startsWith('/tasks/')) {
    page = TaskFormPage(taskId: path.substring('/tasks/'.length));
  } else if (path == '/commitments') {
    page = const CommitmentsPage();
  } else if (path == '/focus-timer') {
    page = FocusTimerPage(
      taskId: uri.queryParameters['task'],
      blockId: uri.queryParameters['block'],
    );
  } else if (path == '/grades') {
    page = const GradesPage();
  } else if (path == '/gpa-goal') {
    page = const GpaGoalPage();
  } else if (path == '/gamification/shop') {
    page = const ShopPage();
  } else if (path == '/profile') {
    page = const ProfilePage();
  } else if (path == '/admin/shop') {
    access = 'admin';
    page = const AdminShopPage();
  } else {
    page = const NotFoundPage();
  }

  return MaterialPageRoute(
    settings: settings,
    builder: (_) => access == 'guest'
        ? page
        : Guard(access: access, route: path, child: page),
  );
}

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('404',
              style: TextStyle(fontSize: 48, fontWeight: FontWeight.w800)),
          const Text('Хуудас олдсонгүй'),
          const SizedBox(height: 12),
          FilledButton(
              onPressed: () => Navigator.of(context).pushReplacementNamed('/'),
              child: const Text('Нүүр рүү')),
        ],
      ),
    );
  }
}
