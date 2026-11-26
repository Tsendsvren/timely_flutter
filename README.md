# Timely — Flutter хувилбар

`timely_2` React/Vite төслийн Flutter/Dart порт (Material 3, `ChangeNotifier` төлөв).

## Ажиллуулах
```bash
cd flutter_app
flutter create . --project-name timely_flutter   # android/ios/web хавтас үүсгэнэ (lib/, pubspec.yaml-г хөндөхгүй)
flutter pub get
flutter analyze
flutter run            # эсвэл: flutter run -d chrome
```
Шаардлага: Flutter ≥ 3.27 (Dart ≥ 3.6).

## Demo бүртгэл
- Оюутан: `bolormaa@must.edu.mn` / `Secret123`
- Админ: `admin@must.edu.mn` / `Admin1234`

## Бүтэц
`lib/core` (логик: scheduler, grade_calc, rewards, validate, companion) · `lib/data/seed.dart` · `lib/state/app_state.dart` · `lib/widgets` · `lib/pages` · `lib/main.dart` (маршрут), `lib/shell.dart` (Guard + sidebar/drawer).

## Анхаарах
- Өгөгдөл React хувилбарын адил зөвхөн санах ойд (апп дахин асахад сэргэнэ), "өнөөдөр" = 2026-10-22.
- Энэ код Flutter SDK байхгүй орчинд бичигдсэн тул **compile/analyze хийгдээгүй**. Эхний ажиллуулалтад жижиг алдаа гарч болно.
- Хялбарчилсан зүйлс: нэвтрэх хуудсан дээрх муурны харц, social login (demo), өнгө сонгогч (swatch), админ dashboard (шинээр зохиосон).

## v2 өөрчлөлт (Flutter_ui.pdf-ийн дагуу)
- Загвар A+D: lavender дэвсгэр, violet primary, 22px карт, дугуй/градиент товч (`GradientButton`).
- Үйл явдлын өнгө: Хичээл=цэнхэр, Даалгавар=нил, Уулзалт=ягаан, Ажил=улбар шар, Клуб=ногоон, Чөлөөт/Дадал=саарал.
- Гар утсанд `curved_labeled_navigation_bar` доод navigation (`flutter pub get` шаардлагатай).
- Timo (цэнхэр муур): angry / surprised / thinking / celebrate / wave нэмэгдсэн; нэвтрэх үед нууц үг дээр нүд дарах/шагайх, амжилттай бол celebrate.
- Хийгдээгүй: dark mode, Rive/Riverpod/Drift/fl_chart зэрэг package шилжилт (одоогийн ChangeNotifier төлөвийг хэвээр хадгалсан).
