import 'package:flutter/material.dart';

/// styles/app.css-ийн өнгөний токенууд.
class C {
  static const bg = Color(0xFFF5F2FF); // lavender off-white
  static const card = Colors.white;
  static const ink = Color(0xFF1E1B3A);
  static const mut = Color(0xFF6B7280);
  static const line = Color(0xFFE7E1FA);
  static const pri = Color(0xFF7C5CFC); // violet
  static const pri2 = Color(0xFF9B7BFF); // gradient-ийн хоёр дахь өнгө
  static const priL = Color(0xFFEDE8FF);
  static const mint = Color(0xFFBFF0DD);
  static const peach = Color(0xFFFFD9C2);
  static const skyL = Color(0xFFDCEBFF);
  // Үйл явдлын төрлөөр тогтмол өнгө
  static const lesson = Color(0xFF4C8DFF),
      lessonL = Color(0xFFE1ECFF); // Хичээл – Blue
  static const task = Color(0xFF7C5CFC),
      taskL = Color(0xFFEDE8FF); // Даалгавар – Purple
  static const friend = Color(0xFFFF6FA5),
      friendL = Color(0xFFFFE3EE); // Уулзалт – Pink
  static const job = Color(0xFFFF9340),
      jobL = Color(0xFFFFEBD6); // Ажил – Orange
  static const club = Color(0xFF22C58B),
      clubL = Color(0xFFDDF7EC); // Дадал/клуб – Green
  static const free = Color(0xFF9CA3AF),
      freeL = Color(0xFFEEF0F4); // Чөлөөт цаг – Gray
  static const gradient = LinearGradient(
      colors: [pri, pri2],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight);
  static const amb = Color(0xFFF5A524);
  static const ambL = Color(0xFFFFF4DC);
  static const ambD = Color(0xFFB7791F);
  static const grn = Color(0xFF16A34A);
  static const grnL = Color(0xFFDDF7E6);
  static const red = Color(0xFFEF4444);
  static const redL = Color(0xFFFDE4E4);
  static const blu = Color(0xFF6F93EA);
  static const bluL = Color(0xFFE8EFFF);
  static const grayL = Color(0xFFEEF0F4);
}

Color toneFg(String tone) {
  switch (tone) {
    case 'lesson':
      return C.lesson;
    case 'task':
      return C.task;
    case 'friend':
      return C.friend;
    case 'job':
      return C.job;
    case 'club':
      return C.club;
    case 'free':
      return C.mut;
    case 'red':
      return C.red;
    case 'amb':
      return C.ambD;
    case 'grn':
      return C.grn;
    case 'blu':
      return C.blu;
    case 'gray':
      return C.mut;
    default:
      return C.pri;
  }
}

Color toneBg(String tone) {
  switch (tone) {
    case 'lesson':
      return C.lessonL;
    case 'task':
      return C.taskL;
    case 'friend':
      return C.friendL;
    case 'job':
      return C.jobL;
    case 'club':
      return C.clubL;
    case 'free':
      return C.freeL;
    case 'red':
      return C.redL;
    case 'amb':
      return C.ambL;
    case 'grn':
      return C.grnL;
    case 'blu':
      return C.bluL;
    case 'gray':
      return C.grayL;
    default:
      return C.priL;
  }
}

/// Сүлжээний үндсэн өнгө (progress, bar гэх мэт).
Color toneSolid(String tone) {
  switch (tone) {
    case 'lesson':
      return C.lesson;
    case 'task':
      return C.task;
    case 'friend':
      return C.friend;
    case 'job':
      return C.job;
    case 'club':
      return C.club;
    case 'free':
      return C.free;
    case 'red':
      return C.red;
    case 'amb':
      return C.amb;
    case 'grn':
      return C.grn;
    default:
      return C.pri;
  }
}

Color surfaceColor(BuildContext context) =>
    Theme.of(context).colorScheme.surface;

Color backgroundColor(BuildContext context) =>
    Theme.of(context).scaffoldBackgroundColor;

Color textColor(BuildContext context) =>
    Theme.of(context).colorScheme.onSurface;

Color mutedColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? const Color(0xFFAAAFC7)
        : C.mut;

Color softPrimaryColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? C.pri.withValues(alpha: 0.22)
        : C.priL;

Color softAmberColor(BuildContext context) =>
    Theme.of(context).brightness == Brightness.dark
        ? C.amb.withValues(alpha: 0.18)
        : C.ambL;

ThemeData buildTheme(Brightness brightness) {
  final dark = brightness == Brightness.dark;
  final bg = dark ? const Color(0xFF151326) : C.bg;
  final card = dark ? const Color(0xFF211F38) : C.card;
  final ink = dark ? const Color(0xFFF4F2FF) : C.ink;
  final line = dark ? const Color(0xFF3A3658) : C.line;
  final base = ThemeData(
    useMaterial3: true,
    brightness: brightness,
    colorScheme: ColorScheme.fromSeed(
      seedColor: C.pri,
      primary: C.pri,
      brightness: brightness,
      surface: card,
    ),
    scaffoldBackgroundColor: bg,
    fontFamily: null,
  );
  return base.copyWith(
    scaffoldBackgroundColor: bg,
    cardColor: card,
    dividerColor: line,
    appBarTheme: AppBarTheme(
      backgroundColor: bg,
      foregroundColor: ink,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    inputDecorationTheme: InputDecorationTheme(
      isDense: true,
      filled: true,
      fillColor: card,
      contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: line),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: line),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: C.pri, width: 1.5),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        backgroundColor: C.pri,
        foregroundColor: Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        shape: const StadiumBorder(),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: ink,
        side: BorderSide(color: line),
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        shape: const StadiumBorder(),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: C.pri,
      inactiveTrackColor: line,
      thumbColor: C.pri,
      overlayColor: C.pri.withValues(alpha: 0.16),
      valueIndicatorColor: C.pri,
    ),
  );
}
