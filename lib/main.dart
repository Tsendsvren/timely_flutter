import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart' show Supabase;
import 'config/supabase_config.dart';
import 'data/repository.dart';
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

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  TimelyRepository? repository;
  if (SupabaseConfig.isConfigured) {
    await Supabase.initialize(
      url: SupabaseConfig.url,
      anonKey: SupabaseConfig.anonKey,
    );
    repository = TimelyRepository(Supabase.instance.client);
  } else {
    debugPrint('Supabase тохируулаагүй (SUPABASE_URL / SUPABASE_ANON_KEY) — '
        'санах ойн demo горимоор ажиллаж байна.');
  }
  runApp(TimelyApp(repository: repository));
}

class TimelyApp extends StatefulWidget {
  /// null бол санах ойн (mock) горим — тест болон Supabase-гүй ажиллуулалтад.
  final TimelyRepository? repository;
  const TimelyApp({super.key, this.repository});

  @override
  State<TimelyApp> createState() => _TimelyAppState();
}

class _TimelyAppState extends State<TimelyApp> {
  late final AppState state;
  final GlobalKey<ScaffoldMessengerState> messengerKey =
      GlobalKey<ScaffoldMessengerState>();

  @override
  void initState() {
    super.initState();
    state = AppState(repository: widget.repository)
      ..onSyncError = (message) {
        messengerKey.currentState
          ?..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(
            content: Text('Хадгалж чадсангүй: $message'),
            behavior: SnackBarBehavior.floating,
          ));
      };
    unawaited(state.init());
  }

  @override
  void dispose() {
    state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AppScope(
      state: state,
      child: _TimelyMaterialApp(messengerKey: messengerKey),
    );
  }
}

class _TimelyMaterialApp extends StatelessWidget {
  final GlobalKey<ScaffoldMessengerState> messengerKey;
  const _TimelyMaterialApp({required this.messengerKey});

  @override
  Widget build(BuildContext context) {
    final state = AppScope.of(context);
    return MaterialApp(
      title: 'Timely',
      scaffoldMessengerKey: messengerKey,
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
