// App.jsx-ийн Guard + components/Layout.jsx-ийн Dart хувилбар.
import 'package:curved_labeled_navigation_bar/curved_navigation_bar.dart';
import 'package:curved_labeled_navigation_bar/curved_navigation_bar_item.dart';
import 'package:flutter/material.dart';
import 'state/app_state.dart';
import 'widgets/cat_avatar.dart';
import 'widgets/companion_card.dart';
import 'widgets/common.dart';
import 'widgets/theme.dart';

const _memberNav = [
  ('/', 'Dashboard', Icons.dashboard_outlined),
  ('/planner', 'Цаг төлөвлөгч', Icons.calendar_month_outlined),
  ('/tasks/new', 'Даалгавар нэмэх', Icons.add_task),
  ('/commitments', 'Гадуурх ачаалал', Icons.work_outline),
  ('/focus-timer', 'Focus Timer', Icons.timer_outlined),
  ('/grades', 'Дүн (What-if)', Icons.grading_outlined),
  ('/gpa-goal', 'GPA зорилго', Icons.school_outlined),
  ('/gamification/shop', 'Аватарын дэлгүүр', Icons.storefront_outlined),
  ('/profile', 'Профайл', Icons.person_outline),
];
// Доод navigation-д гарах үндсэн 4 хэсэг (бусад нь drawer-т).
const _memberBottom = [
  ('/', 'Нүүр', Icons.home_rounded),
  ('/planner', 'Төлөвлөгч', Icons.calendar_month_rounded),
  ('/focus-timer', 'Focus', Icons.timer_rounded),
  ('/grades', 'Дүн', Icons.grading_rounded),
];
const _adminNav = [
  ('/', 'Dashboard', Icons.dashboard_outlined),
  ('/admin/shop', 'Админ: Дэлгүүр', Icons.admin_panel_settings_outlined),
  ('/profile', 'Профайл', Icons.person_outline),
];

/// Нэвтрээгүй бол /authenticate руу, admin биш бол / руу шилжүүлнэ.
class Guard extends StatefulWidget {
  final String access, route;
  final Widget child;
  const Guard(
      {super.key,
      required this.access,
      required this.route,
      required this.child});

  @override
  State<Guard> createState() => _GuardState();
}

class _GuardState extends State<Guard> {
  String? _redirect(AppState app) {
    if (app.passwordRecoveryPending && widget.route != '/authenticate') {
      return '/authenticate?recovery=1';
    }
    final u = app.user;
    if (u == null) return '/authenticate';
    if (widget.access == 'admin' && u.role != 'admin') return '/';
    return null;
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    // Supabase session сэргээгдэх хүртэл /authenticate руу буруу үсрэхгүй.
    if (!app.ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final to = _redirect(app);
    if (to != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          Navigator.of(context).pushNamedAndRemoveUntil(to, (_) => false);
        }
      });
      return const Scaffold(body: SizedBox.shrink());
    }
    return AppShell(route: widget.route, child: widget.child);
  }
}

class AppShell extends StatelessWidget {
  final String route;
  final Widget child;
  const AppShell({super.key, required this.route, required this.child});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final user = app.user!;
    final isMember = user.role == 'member';
    final items = user.role == 'admin' ? _adminNav : _memberNav;
    final wide = MediaQuery.sizeOf(context).width >= 900;
    final scaffoldKey = GlobalKey<ScaffoldState>();

    final sidebar = _Sidebar(
        items: items,
        route: route,
        app: app,
        onNavigate: (r) {
          if (!wide) Navigator.of(context).pop(); // drawer хаах
          if (r != route) Navigator.of(context).pushReplacementNamed(r);
        });

    final body = SingleChildScrollView(
      padding: EdgeInsets.symmetric(
          horizontal: wide ? 28 : 14, vertical: wide ? 20 : 12),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1180),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (isMember && wide)
                Align(
                  alignment: Alignment.centerRight,
                  child: _PointsChip('★ ${_fmt(app.points)} оноо'),
                ),
              child,
            ],
          ),
        ),
      ),
    );

    if (wide) {
      return Scaffold(
        body: Row(children: [
          SizedBox(width: 240, child: sidebar),
          VerticalDivider(width: 1, color: Theme.of(context).dividerColor),
          Expanded(child: body),
        ]),
      );
    }
    // Гар утас: дугуй "floating" доод navigation + бусад хэсгийг drawer-ээр.
    final bottomItems = user.role == 'admin' ? _adminNav : _memberBottom;
    return Scaffold(
      key: scaffoldKey,
      appBar: AppBar(
        title:
            const Text('Timely', style: TextStyle(fontWeight: FontWeight.w700)),
        actions: [
          if (isMember)
            Padding(
                padding: const EdgeInsets.only(right: 12),
                child: _PointsChip('★ ${_fmt(app.points)}')),
        ],
        bottom: PreferredSize(
            preferredSize: const Size.fromHeight(1),
            child: Divider(height: 1, color: Theme.of(context).dividerColor)),
      ),
      drawer: Drawer(child: sidebar),
      body: body,
      bottomNavigationBar: Builder(
        builder: (ctx) => _BottomNav(
          items: bottomItems,
          route: route,
          showMore: user.role != 'admin',
          onMore: () => scaffoldKey.currentState?.openDrawer(),
          onTap: (r) {
            if (r != route) Navigator.of(context).pushReplacementNamed(r);
          },
        ),
      ),
    );
  }
}

String _fmt(int n) {
  final s = n.toString();
  final b = StringBuffer();
  for (var i = 0; i < s.length; i++) {
    if (i > 0 && (s.length - i) % 3 == 0) b.write(',');
    b.write(s[i]);
  }
  return b.toString();
}

class _BottomNav extends StatelessWidget {
  final List<(String, String, IconData)> items;
  final String route;
  final bool showMore;
  final VoidCallback onMore;
  final void Function(String route) onTap;
  const _BottomNav(
      {required this.items,
      required this.route,
      required this.showMore,
      required this.onMore,
      required this.onTap});

  @override
  Widget build(BuildContext context) {
    final moreIndex = items.length; // "Бусад" — хамгийн сүүлийн таб
    var current = items.indexWhere((e) => e.$1 == route);
    if (current < 0) {
      current = showMore ? moreIndex : 0; // /profile гэх мэт drawer-ийн хуудас
    }

    const labelStyle =
        TextStyle(color: C.pri, fontSize: 11, fontWeight: FontWeight.w600);
    return CurvedNavigationBar(
      index: current,
      height: 62,
      maxWidth: 600,
      color: Theme.of(context).colorScheme.surface,
      buttonBackgroundColor: C.priL,
      backgroundColor: Theme.of(context).scaffoldBackgroundColor,
      animationCurve: Curves.easeOutCubic,
      animationDuration: const Duration(milliseconds: 380),
      items: [
        for (final it in items)
          CurvedNavigationBarItem(
              child: Icon(it.$3, color: C.pri),
              label: it.$2,
              labelStyle: labelStyle),
        if (showMore)
          const CurvedNavigationBarItem(
              child: Icon(Icons.grid_view_rounded, color: C.pri),
              label: 'Бусад',
              labelStyle: labelStyle),
      ],
      // letIndexChange-ийг true байлгаж callback ажиллах ёстой.
      // "Бусад" callback нь drawer нээнэ; бусад табууд хуудас сольж байна.
      letIndexChange: (_) => true,
      onTap: (i) {
        if (showMore && i == moreIndex) {
          onMore();
        } else {
          onTap(items[i].$1);
        }
      },
    );
  }
}

class _PointsChip extends StatelessWidget {
  final String text;
  const _PointsChip(this.text);

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
        decoration: BoxDecoration(
            color: C.ambL, borderRadius: BorderRadius.circular(99)),
        child: Text(text,
            style: const TextStyle(
                color: C.ambD, fontWeight: FontWeight.w600, fontSize: 13)),
      );
}

class _Sidebar extends StatelessWidget {
  final List<(String, String, IconData)> items;
  final String route;
  final AppState app;
  final void Function(String route) onNavigate;
  const _Sidebar(
      {required this.items,
      required this.route,
      required this.app,
      required this.onNavigate});

  @override
  Widget build(BuildContext context) {
    final user = app.user!;
    final comp = companionFor(app);
    return Container(
      color: Theme.of(context).colorScheme.surface,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 18, 16, 12),
              child: Row(children: [
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      gradient: C.gradient,
                      borderRadius: BorderRadius.circular(12)),
                  child: const Text('T',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.w700)),
                ),
                const SizedBox(width: 10),
                const Text('Timely',
                    style:
                        TextStyle(fontSize: 20, fontWeight: FontWeight.w700)),
              ]),
            ),
            Expanded(
              child: ListView(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                children: [
                  for (final it in items)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 2),
                      child: ListTile(
                        dense: true,
                        selected: it.$1 == route,
                        selectedColor: C.pri,
                        selectedTileColor: C.priL,
                        iconColor: C.mut,
                        textColor: C.mut,
                        shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14)),
                        leading: Icon(it.$3, size: 20),
                        title: Text(it.$2,
                            style: const TextStyle(
                                fontWeight: FontWeight.w600, fontSize: 14)),
                        onTap: () => onNavigate(it.$1),
                      ),
                    ),
                ],
              ),
            ),
            Container(
              margin: const EdgeInsets.all(12),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                  color: Theme.of(context).scaffoldBackgroundColor,
                  borderRadius: BorderRadius.circular(12)),
              child: Row(children: [
                CatAvatar(
                    items: app.equippedItems,
                    size: 40,
                    emotion: comp?.emotion ?? 'happy'),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(user.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(fontWeight: FontWeight.w700)),
                      Text(
                          user.role == 'admin'
                              ? 'role: admin'
                              : 'Оюутан · member',
                          style: const TextStyle(color: C.mut, fontSize: 12)),
                    ],
                  ),
                ),
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
              child: SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () async {
                    final navigator = Navigator.of(context);
                    final confirmed = await confirmAction(
                      context,
                      title: 'Гарах уу?',
                      message: 'Системээс гарахыг хүсэж байна уу?',
                      confirmLabel: 'Тийм, гарах',
                      dangerous: true,
                    );
                    if (!confirmed || !context.mounted) return;
                    app.logout();
                    navigator.pushNamedAndRemoveUntil(
                        '/authenticate', (_) => false);
                  },
                  child: const Text('Гарах'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
