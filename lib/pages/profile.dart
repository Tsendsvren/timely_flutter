// pages/Profile.jsx-ийн Dart хувилбар.
import 'package:flutter/material.dart';
import '../core/validate.dart';
import '../state/app_state.dart';
import '../widgets/cat_avatar.dart';
import '../widgets/common.dart';
import '../widgets/theme.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  late final TextEditingController name;
  late final TextEditingController email;
  Errors err = {};
  String serverErr = '';
  String msg = '';

  @override
  void initState() {
    super.initState();
    final u = AppScope.read(context).user!;
    name = TextEditingController(text: u.name);
    email = TextEditingController(text: u.email);
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    super.dispose();
  }

  Future<void> _submit(AppState app) async {
    final er = validateProfile(name.text, email.text);
    setState(() {
      err = er;
      serverErr = '';
      msg = '';
    });
    if (er.isNotEmpty) return;
    final confirmed = await confirmAction(
      context,
      title: 'Өөрчлөлт хадгалах уу?',
      message: 'Профайлын нэр болон имэйл шинэчлэгдэнэ.',
      confirmLabel: 'Тийм, хадгалах',
    );
    if (!confirmed || !mounted) return;
    final r = app.updateProfile(name: name.text, email: email.text);
    setState(() {
      if (!r.ok) {
        if (r.field != null) {
          err = {r.field!: r.error!};
        } else {
          serverErr = r.error!;
        }
      } else {
        msg = 'Хадгалагдлаа';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final user = app.user!;
    final profile = app.profile!;
    final equipped = app.equippedItems;
    final owned = app.ownedItems;
    final log = profile.pointsLog.reversed.take(10).toList();

    final appearanceCard = CardBox(
      child: Row(
        children: [
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SectionTitle('Харагдалт'),
                Text('Dark mode'),
              ],
            ),
          ),
          Switch(
            value: app.darkMode,
            onChanged: app.setDarkMode,
          ),
        ],
      ),
    );

    final form = CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Хувийн мэдээлэл'),
        ErrorBanner(serverErr),
        Notice(msg),
        FieldBox(
            label: 'Нэр',
            error: err['name'],
            child: AppField(controller: name, error: err['name'])),
        FieldBox(
            label: 'Имэйл',
            error: err['email'],
            child: AppField(
                controller: email,
                error: err['email'],
                keyboardType: TextInputType.emailAddress)),
        FieldBox(
          label: 'Эрх (role)',
          child: TextField(
              enabled: false,
              controller: TextEditingController(text: user.role)),
        ),
        Row(mainAxisAlignment: MainAxisAlignment.end, children: [
          OutlinedButton(
            onPressed: () async {
              final navigator = Navigator.of(context);
              final confirmed = await confirmAction(
                context,
                title: 'Гарах уу?',
                message: 'Системээс гарахыг хүсэж байна уу?',
                confirmLabel: 'Тийм, гарах',
                dangerous: true,
              );
              if (!confirmed || !mounted) return;
              app.logout();
              navigator.pushNamedAndRemoveUntil('/authenticate', (_) => false);
            },
            child: const Text('Гарах'),
          ),
          const SizedBox(width: 8),
          FilledButton(
              onPressed: () => _submit(app), child: const Text('Хадгалах')),
        ]),
      ]),
    );

    final avatarCard = CardBox(
      child: Column(children: [
        Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
              color: Theme.of(context).scaffoldBackgroundColor,
              borderRadius: BorderRadius.circular(14)),
          child: CatAvatar(items: equipped, size: 170),
        ),
        const SizedBox(height: 8),
        Text(
            'Одоо өмсөж буй: ${equipped.isEmpty ? 'юу ч үгүй' : equipped.map((i) => i.name).join(', ')}',
            textAlign: TextAlign.center,
            style: TextStyle(color: mutedColor(context), fontSize: 12.5)),
      ]),
    );

    final logCard = CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Яагаад оноо авсан бэ?'),
        if (log.isEmpty)
          Text('Онооны түүх одоогоор алга.',
              style: TextStyle(color: mutedColor(context), fontSize: 13))
        else
          for (final e in log)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: RowItem(
                child: Row(children: [
                  Expanded(
                    child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.reason,
                              style:
                                  const TextStyle(fontWeight: FontWeight.w700)),
                          Text(e.date,
                              style: TextStyle(
                                  color: mutedColor(context), fontSize: 12.5)),
                        ]),
                  ),
                  Text('+${e.amount}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                ]),
              ),
            ),
      ]),
    );

    final ownedCard = CardBox(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const SectionTitle('Худалдаж авсан зүйлс'),
        if (owned.isEmpty)
          const EmptyState(
              title: 'Одоогоор зүйл алга',
              child: Text('Дэлгүүрээс оноогоор хувцас аваарай.'))
        else
          for (final i in owned)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: RowItem(
                child: Row(children: [
                  CatAvatar(items: [i], size: 40),
                  const SizedBox(width: 10),
                  Expanded(
                      child: Text(i.name,
                          style: const TextStyle(fontWeight: FontWeight.w700))),
                  profile.equipped.contains(i.id)
                      ? FilledButton.tonal(
                          onPressed: () => app.toggleEquip(i.id),
                          child: const Text('✓ Өмссөн'))
                      : OutlinedButton(
                          onPressed: () => app.toggleEquip(i.id),
                          child: const Text('Өмсөх')),
                ]),
              ),
            ),
      ]),
    );

    final side = Column(children: [
      appearanceCard,
      const SizedBox(height: 16),
      avatarCard,
      const SizedBox(height: 16),
      logCard,
      const SizedBox(height: 16),
      ownedCard,
    ]);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const PageHeader(
            title: 'Профайл & Аватар тохиргоо',
            sub: 'Хувийн мэдээллээ засаж, худалдаж авсан хувцсаа өмсүүлнэ'),
        const SizedBox(height: 16),
        // Гар утас: Мэдээлэл | Аватар | Оноо гэсэн 3 таб.
        SectionTabs(
          index: app.profileTabIndex,
          onChanged: (i) => app.setProfileTab(i),
          wide: TwoCol(left: form, right: side, leftFlex: 1, rightFlex: 1),
          sections: [
            TabSection('Мэдээлэл', form, icon: Icons.person_outline),
            TabSection(
                'Аватар',
                Column(children: [
                  appearanceCard,
                  const SizedBox(height: 16),
                  avatarCard,
                  const SizedBox(height: 16),
                  ownedCard
                ]),
                icon: Icons.pets_outlined),
            TabSection('Оноо', logCard, icon: Icons.star_outline_rounded),
          ],
        ),
      ],
    );
  }
}
