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
  final currentPassword = TextEditingController();
  final newPassword = TextEditingController();
  final confirmPassword = TextEditingController();
  Errors err = {};
  Errors passwordErr = {};
  String serverErr = '';
  String msg = '';
  String passwordMsg = '';
  String accountErr = '';
  bool passwordBusy = false;
  bool accountBusy = false;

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
    currentPassword.dispose();
    newPassword.dispose();
    confirmPassword.dispose();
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

  Future<void> _changePassword(AppState app) async {
    final errors = <String, String>{};
    if (currentPassword.text.isEmpty) {
      errors['current'] = 'Одоогийн нууц үгээ оруулна уу';
    }
    if (newPassword.text.length < 8) {
      errors['new'] = 'Шинэ нууц үг 8-аас дээш тэмдэгт байна';
    }
    if (newPassword.text != confirmPassword.text) {
      errors['confirm'] = 'Нууц үг таарахгүй байна';
    }
    setState(() {
      passwordErr = errors;
      passwordMsg = '';
      accountErr = '';
    });
    if (errors.isNotEmpty) return;

    setState(() => passwordBusy = true);
    final result = await app.changePassword(
      currentPassword: currentPassword.text,
      newPassword: newPassword.text,
    );
    if (!mounted) return;
    setState(() {
      passwordBusy = false;
      if (result.ok) {
        currentPassword.clear();
        newPassword.clear();
        confirmPassword.clear();
        passwordErr = {};
        passwordMsg = 'Нууц үг амжилттай солигдлоо';
      } else {
        if (result.field == 'currentPassword') {
          passwordErr = {'current': result.error!};
        } else {
          accountErr = result.error ?? 'Нууц үг сольж чадсангүй';
        }
      }
    });
  }

  Future<void> _deleteAccount(AppState app) async {
    final password = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _DeleteAccountDialog(),
    );
    if (password == null || !mounted) return;
    setState(() {
      accountBusy = true;
      accountErr = '';
    });
    final result = await app.deleteAccount(password);
    if (!mounted) return;
    setState(() => accountBusy = false);
    if (!result.ok) {
      setState(() => accountErr = result.error ?? 'Бүртгэл устгаж чадсангүй');
      return;
    }
    Navigator.of(context)
        .pushNamedAndRemoveUntil('/authenticate', (_) => false);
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

    final securityCard = CardBox(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SectionTitle('Нууц үг солих'),
          ErrorBanner(accountErr.isEmpty ? null : accountErr),
          Notice(passwordMsg),
          FieldBox(
            label: 'Одоогийн нууц үг',
            error: passwordErr['current'],
            child: AppField(
              controller: currentPassword,
              obscure: true,
              error: passwordErr['current'],
            ),
          ),
          FieldBox(
            label: 'Шинэ нууц үг',
            error: passwordErr['new'],
            child: AppField(
              controller: newPassword,
              obscure: true,
              error: passwordErr['new'],
            ),
          ),
          FieldBox(
            label: 'Шинэ нууц үг давтах',
            error: passwordErr['confirm'],
            child: AppField(
              controller: confirmPassword,
              obscure: true,
              error: passwordErr['confirm'],
            ),
          ),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton(
              onPressed: passwordBusy ? null : () => _changePassword(app),
              child: Text(passwordBusy ? 'Хадгалж байна…' : 'Нууц үг солих'),
            ),
          ),
          const Divider(height: 32),
          const SectionTitle('Бүртгэл устгах'),
          const Text(
            'Бүртгэл болон түүнтэй холбоотой хуваарь, даалгавар, дүн, онооны мэдээлэл бүрмөсөн устна.',
          ),
          const SizedBox(height: 12),
          Align(
            alignment: Alignment.centerRight,
            child: FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: C.red),
              onPressed: accountBusy ? null : () => _deleteAccount(app),
              icon: const Icon(Icons.delete_forever_outlined),
              label: Text(accountBusy ? 'Устгаж байна…' : 'Бүртгэл устгах'),
            ),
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
          wide: TwoCol(
              left: Column(children: [
                form,
                const SizedBox(height: 16),
                securityCard,
              ]),
              right: side,
              leftFlex: 1,
              rightFlex: 1),
          sections: [
            TabSection(
                'Мэдээлэл',
                Column(children: [
                  form,
                  const SizedBox(height: 16),
                  securityCard,
                ]),
                icon: Icons.person_outline),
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

class _DeleteAccountDialog extends StatefulWidget {
  const _DeleteAccountDialog();

  @override
  State<_DeleteAccountDialog> createState() => _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends State<_DeleteAccountDialog> {
  final password = TextEditingController();
  final confirmation = TextEditingController();
  bool showPassword = false;

  @override
  void dispose() {
    password.dispose();
    confirmation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canDelete =
        password.text.isNotEmpty && confirmation.text.trim() == 'УСТГАХ';
    return AlertDialog(
      title: const Text('Бүртгэлийг бүрмөсөн устгах уу?'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Энэ үйлдлийг буцаах боломжгүй. Баталгаажуулахын тулд нууц үгээ оруулаад УСТГАХ гэж бичнэ үү.',
          ),
          const SizedBox(height: 16),
          TextField(
            controller: password,
            obscureText: !showPassword,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: 'Одоогийн нууц үг',
              suffixIcon: IconButton(
                tooltip: showPassword ? 'Нууц үг нуух' : 'Нууц үг харуулах',
                icon: Icon(showPassword
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined),
                onPressed: () => setState(() => showPassword = !showPassword),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: confirmation,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(labelText: 'УСТГАХ гэж бичнэ үү'),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Болих'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(backgroundColor: C.red),
          onPressed:
              canDelete ? () => Navigator.pop(context, password.text) : null,
          child: const Text('Бүрмөсөн устгах'),
        ),
      ],
    );
  }
}
