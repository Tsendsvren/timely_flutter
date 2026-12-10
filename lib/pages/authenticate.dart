// pages/Authenticate.jsx-ийн Dart хувилбар: муур бичсэн зүйлд хариу үйлдэл үзүүлнэ.
import 'dart:async';
import 'package:flutter/material.dart';
import '../core/models.dart';
import '../core/validate.dart';
import '../state/app_state.dart';
import '../widgets/cat_avatar.dart';
import '../widgets/common.dart';
import '../widgets/theme.dart';

const _coverMs = 1900; // нүдээ бүрхсэн хугацаа
const _peekMs = 1400; // нэг нүдээ нээж шагайх хугацаа
const _catLook = Look(color: Color(0xFF6F8CFF)); // Timo — цэнхэр муур
const _providers = ['Google', 'GitHub', 'Facebook', 'Apple', 'LinkedIn'];

class _Reaction {
  final String emotion, text;
  const _Reaction(this.emotion, this.text);
}

_Reaction _reaction({
  required bool isLogin,
  required String? focus,
  required Map<String, String> v,
  required Errors err,
  required String serverErr,
  required Set<String> touched,
  required bool peeking,
}) {
  final name = v['name']!.trim();
  final first = name.isEmpty ? '' : name.split(RegExp(r'\s+')).first;
  final email = v['email']!.trim();
  final local = email.split('@').first;

  if (focus == 'password' || focus == 'confirm') {
    final val = focus == 'password' ? v['password']! : v['confirm']!;
    if (!peeking)
      return const _Reaction('shy', 'Нүдээ дарлаа, би юу ч харахгүй шүү 🙈');
    if (focus == 'confirm' && v['confirm']!.isNotEmpty) {
      return v['confirm'] == v['password']
          ? const _Reaction(
              'peek', 'Хөөх, нэг шагайчихлаа. Хоёулаа таарч байна 👀')
          : const _Reaction(
              'peek', 'Нэг шагайхад хоёр нууц үг таарахгүй байна шүү 👀');
    }
    if (val.isEmpty)
      return const _Reaction('peek', 'Юу ч бичээгүй байна шүү 👀');
    if (focus == 'password' && val.length < 8) {
      return const _Reaction('peek',
          'Шагайгаад харчлаа, нууц үг богино юмаа. 8+ тэмдэгт хэрэгтэй 👀');
    }
    return const _Reaction(
        'peek', 'Нэг шагайчихлаа, сайн нууц үг байна. Хэнд ч хэлэхгүй 🤫');
  }

  if (focus == 'name') {
    if (name.isEmpty)
      return const _Reaction('happy', 'Чамайг юу гэж дуудах вэ?');
    if (name.length < 2)
      return const _Reaction('happy', 'Нэр чинь жаахан богино юмаа…');
    return _Reaction(
        'excited', 'Аан, нэр чинь $first юм уу? Сайхан нэр байна!');
  }

  if (focus == 'email') {
    if (email.isEmpty)
      return const _Reaction('happy', 'Имэйлээ бич, би шалгаад өгье.');
    if (isEmail(email)) {
      return isLogin
          ? _Reaction('excited', 'Аан, $local сайн уу? Тавтай морил!')
          : const _Reaction('excited', 'Имэйл зөв байна, гоё!');
    }
    if (!email.contains('@')) {
      return const _Reaction('happy', 'Имэйл чинь @ тэмдэггүй байна шүү…');
    }
    return const _Reaction(
        'happy', '@-ийн ард домэйнээ бич (жишээ нь must.edu.mn).');
  }

  if (serverErr.isNotEmpty)
    return _Reaction('sad', '$serverErr. Дахин оролдоод үз.');
  if (err.containsKey('email') ||
      (touched.contains('email') && email.isNotEmpty && !isEmail(email))) {
    return const _Reaction('sad', 'Имэйл чинь буруу бичигдсэн юм биш үү?');
  }
  if (err.containsKey('password')) {
    return const _Reaction(
        'sad', 'Нууц үг 8-аас дээш тэмдэгттэй байх ёстой шүү.');
  }
  if (err.containsKey('confirm')) {
    return const _Reaction(
        'sad', 'Хоёр нууц үг таарахгүй байна, дахин нягтлаарай.');
  }
  if (err.containsKey('name')) {
    return const _Reaction('sad', 'Нэрээ оруулахаа мартчихсан бололтой.');
  }
  return isLogin
      ? const _Reaction('wave', 'Сайн уу! Нэвтэрч орох уу?')
      : const _Reaction('happy', 'Мяу! Шинэ найз болъё 🐾');
}

class AuthenticatePage extends StatefulWidget {
  const AuthenticatePage({super.key});

  @override
  State<AuthenticatePage> createState() => _AuthenticatePageState();
}

class _AuthenticatePageState extends State<AuthenticatePage> {
  bool isLogin = true;
  final c = {
    'name': TextEditingController(),
    'email': TextEditingController(),
    'password': TextEditingController(),
    'confirm': TextEditingController(),
  };
  final nodes = {
    'name': FocusNode(),
    'email': FocusNode(),
    'password': FocusNode(),
    'confirm': FocusNode(),
  };
  Errors err = {};
  String serverErr = '';
  String socialMessage = '';
  bool busy = false;
  bool showPw = false, showConfirm = false;
  String? focus;
  final Set<String> touched = {};
  bool peeking = false;
  bool success = false; // амжилттай нэвтэрсний дараах баяр
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    for (final e in nodes.entries) {
      e.value.addListener(() {
        if (!mounted) return;
        setState(() {
          if (e.value.hasFocus) {
            focus = e.key;
          } else {
            if (focus == e.key) focus = null;
            touched.add(e.key);
          }
        });
        _syncPeek();
      });
    }
    for (final ctl in c.values) {
      ctl.addListener(() {
        if (mounted) setState(() => serverErr = '');
      });
    }
  }

  // Нууц үг бичиж байх үед муур заримдаа нэг нүдээ нээж шагайна.
  void _syncPeek() {
    _timer?.cancel();
    final covering = focus == 'password' || focus == 'confirm';
    if (!covering) {
      if (peeking) setState(() => peeking = false);
      return;
    }
    var on = false;
    void tick() {
      on = !on;
      if (!mounted) return;
      setState(() => peeking = on);
      _timer = Timer(Duration(milliseconds: on ? _peekMs : _coverMs), tick);
    }

    _timer = Timer(const Duration(milliseconds: _coverMs - 600), tick);
  }

  @override
  void dispose() {
    _timer?.cancel();
    for (final x in c.values) {
      x.dispose();
    }
    for (final x in nodes.values) {
      x.dispose();
    }
    super.dispose();
  }

  Map<String, String> get _v =>
      {for (final e in c.entries) e.key: e.value.text};

  void _switch(bool login) {
    if (login == isLogin) return;
    setState(() {
      isLogin = login;
      err = {};
      serverErr = '';
      socialMessage = '';
      showPw = false;
      showConfirm = false;
      touched.clear();
    });
    FocusScope.of(context).unfocus();
  }

  Future<void> _submit() async {
    final v = _v;
    final er = validateAuth(
      name: v['name']!,
      email: v['email']!,
      password: v['password']!,
      confirm: v['confirm']!,
      signup: !isLogin,
    );
    setState(() {
      err = er;
      serverErr = '';
    });
    if (er.isNotEmpty) return;
    setState(() => busy = true);
    await Future<void>.delayed(const Duration(milliseconds: 120));
    if (!mounted) return;
    final app = AppScope.of(context);
    final res = isLogin
        ? app.login(v['email']!, v['password']!)
        : app.signup(
            name: v['name']!, email: v['email']!, password: v['password']!);
    setState(() => busy = false);
    if (!res.ok) {
      setState(() {
        if (res.field != null) {
          err = {res.field!: res.error!};
        } else {
          serverErr = res.error!;
        }
      });
      return;
    }
    setState(() => success = true);
    await Future<void>.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
  }

  Widget _pwField(String key, String label, bool shown, VoidCallback toggle) {
    return FieldBox(
      label: label,
      error: err[key],
      child: TextField(
        controller: c[key],
        focusNode: nodes[key],
        obscureText: !shown,
        decoration: InputDecoration(
          prefixIcon: const Icon(Icons.lock_outline, size: 20),
          suffixIcon: IconButton(
            tooltip: shown ? 'Нууц үг нуух' : 'Нууц үг харуулах',
            icon: Icon(
                shown
                    ? Icons.visibility_off_outlined
                    : Icons.visibility_outlined,
                size: 20),
            onPressed: toggle,
          ),
          enabledBorder: err[key] != null
              ? OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: const BorderSide(color: C.red))
              : null,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    if (app.user != null && !success) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted)
          Navigator.of(context).pushNamedAndRemoveUntil('/', (_) => false);
      });
    }
    final r = success
        ? const _Reaction('celebrate', 'Амжилттай! Тавтай морил 🎉')
        : _reaction(
            isLogin: isLogin,
            focus: focus,
            v: _v,
            err: err,
            serverErr: serverErr,
            touched: touched,
            peeking: peeking,
          );

    final panel = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
            colors: [Color(0xFF7C5CFC), Color(0xFF9B7BFF)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text('Timo · Timely',
              style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w700)),
          const Text('Plan · Focus · Achieve',
              style: TextStyle(color: Colors.white70, fontSize: 12.5)),
          const SizedBox(height: 14),
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: Container(
              key: ValueKey(r.text),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.surface,
                  borderRadius: BorderRadius.circular(14)),
              child: Text(r.text,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13.5, color: textColor(context))),
            ),
          ),
          const SizedBox(height: 8),
          CatAvatar(
              lookOverride: _catLook,
              emotion: r.emotion,
              size: 200,
              animate: true),
          const SizedBox(height: 8),
          Text(isLogin ? 'Сайн байна уу!' : 'Тавтай морил!',
              style: const TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w700)),
          Text(isLogin ? 'Шинэ хэрэглэгч үү?' : 'Аль хэдийн бүртгэлтэй юу?',
              style: const TextStyle(color: Colors.white70)),
          const SizedBox(height: 8),
          OutlinedButton(
            style: OutlinedButton.styleFrom(
                foregroundColor: Colors.white,
                side: const BorderSide(color: Colors.white)),
            onPressed: () => _switch(!isLogin),
            child: Text(isLogin ? 'Бүртгүүлэх' : 'Нэвтрэх'),
          ),
        ],
      ),
    );

    final form = Padding(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isLogin ? 'Нэвтрэх' : 'Бүртгүүлэх',
              style:
                  const TextStyle(fontSize: 26, fontWeight: FontWeight.w800)),
          const SizedBox(height: 14),
          ErrorBanner(serverErr),
          if (!isLogin)
            FieldBox(
              label: 'Нэр',
              error: err['name'],
              child: TextField(
                controller: c['name'],
                focusNode: nodes['name'],
                decoration: const InputDecoration(
                    prefixIcon: Icon(Icons.person_outline, size: 20)),
              ),
            ),
          FieldBox(
            label: 'Имэйл',
            error: err['email'],
            child: TextField(
              controller: c['email'],
              focusNode: nodes['email'],
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                  prefixIcon: Icon(Icons.mail_outline, size: 20)),
            ),
          ),
          _pwField('password', 'Нууц үг', showPw,
              () => setState(() => showPw = !showPw)),
          if (!isLogin)
            _pwField('confirm', 'Нууц үг давтах', showConfirm,
                () => setState(() => showConfirm = !showConfirm)),
          SizedBox(
            width: double.infinity,
            child: GradientButton(
              expand: true,
              onPressed: busy ? null : _submit,
              child: Text(busy
                  ? 'Түр хүлээнэ үү…'
                  : (isLogin ? 'Нэвтрэх' : 'Бүртгүүлэх')),
            ),
          ),
          const SizedBox(height: 16),
          const Center(
              child: Text('эсвэл social хаягаар',
                  style: TextStyle(color: C.mut, fontSize: 12.5))),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final p in _providers)
                OutlinedButton(
                  onPressed: () => setState(() => socialMessage =
                      '$p нэвтрэлт backend холбогдоогүй тул зөвхөн демо товч.'),
                  child: Text(p),
                ),
            ],
          ),
          if (socialMessage.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(socialMessage,
                  style: const TextStyle(color: C.mut, fontSize: 12.5)),
            ),
          const SizedBox(height: 14),
          const Text(
            'Демо: bolormaa@must.edu.mn / Secret123 (оюутан) · admin@must.edu.mn / Admin1234 (админ)',
            style: TextStyle(color: C.mut, fontSize: 12.5),
          ),
        ],
      ),
    );

    return Scaffold(
      body: SafeArea(
        child: LayoutBuilder(builder: (context, box) {
          final wide = box.maxWidth >= 860;
          final card = ClipRRect(
            borderRadius: BorderRadius.circular(wide ? 24 : 0),
            child: Container(
              color: Theme.of(context).colorScheme.surface,
              child: wide
                  ? IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: isLogin
                            ? [Expanded(child: panel), Expanded(child: form)]
                            : [Expanded(child: form), Expanded(child: panel)],
                      ),
                    )
                  : Column(children: [panel, form]),
            ),
          );
          return SingleChildScrollView(
            padding: EdgeInsets.all(wide ? 32 : 0),
            child: Center(
              child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 980),
                  child: card),
            ),
          );
        }),
      ),
    );
  }
}
