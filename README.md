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

## Supabase холболт

Апп хоёр горимтой:

| Горим | Хэзээ | Өгөгдөл |
|---|---|---|
| **Supabase** | `SUPABASE_URL` + `SUPABASE_ANON_KEY` өгсөн | Postgres + Supabase Auth, хэрэглэгч бүрийн өгөгдөл RLS-ээр тусгаарлагдсан |
| **Demo (mock)** | түлхүүр өгөөгүй, мөн unit тестүүд | Санах ойд (өмнөх шиг) |

### 1. Өгөгдлийн сан бэлтгэх
[supabase.com](https://supabase.com)-д төсөл үүсгээд **SQL Editor**-т `supabase/migrations/` доторх файлуудыг **дарааллаар нь** ажиллуулна:

1. `20261211000001_schema.sql` — хүснэгтүүд, индекс, `auth.users` → `profiles` trigger
2. `20261211000002_security.sql` — Row Level Security, эрх (grants)
3. `20261211000003_functions.sql` — атомик RPC: `buy_item`, `toggle_equip`, `replace_grade_components`, `save_gpa_goal`, `admin_stats`
4. `20261211000004_shop_catalog.sql` — дэлгүүрийн анхны 8 бараа

Эсвэл Supabase CLI-аар: `supabase init && supabase link --project-ref <ref> && supabase db push`.

**Demo өгөгдөл (заавал биш, зөвхөн dev):** `supabase/seed.sql`-г ажиллуулбал дээрх demo бүртгэлүүд (оюутан + админ) болон жишээ өгөгдөл үүснэ. `supabase db reset` үед автоматаар ажиллана. Хэрэв `auth.users` руу шууд INSERT алдаа өгвөл файлын толгой дахь 3 алхамт заавраар (Dashboard-оос хэрэглэгч нэмээд `seed_demo_data()` дуудах) хийнэ.

### 2. Апп-аа холбох
Dashboard → **Project Settings → API**-аас *Project URL* болон *anon (publishable)* түлхүүрийг аваад:

```bash
cp env.example.json env.json      # env.json нь .gitignore-д орсон
# env.json-д утгуудаа бичээд:
flutter pub get
flutter run --dart-define-from-file=env.json
```
VS Code-оос ажиллуулахдаа Run and Debug хэсгийн **Timely (Supabase)** тохиргоог сонгоно. Энгийн `flutter run` эсвэл өөр launch тохиргоо ашиглавал `--dart-define-from-file=env.json` дамжихгүй бөгөөд апп mock/demo горимд ажиллаж, бүртгэл Supabase-д хадгалагдахгүй. Тохиргоо сольсны дараа аппыг бүрэн зогсоож дахин асаана.
`service_role` түлхүүрийг аппд **хэзээ ч** бүү тавь.

Authentication → Providers → Email дээр **Confirm email**-ийг dev үед унтрааж болно. Асаалттай бол бүртгүүлсний дараа имэйл баталгаажуулахыг шаардаж, апп мэдэгдэл харуулна.

Mobile дээр бүртгэлийн баталгаажуулалт апп руу буцах redirect (`io.supabase.timely://login-callback`) болон нууц үг сэргээх redirect (`io.supabase.timely://reset-password`)-ийг Authentication → URL Configuration → Redirect URLs-д хоёуланг нь нэмнэ. Web дээр бүртгэлийн холбоос одоо нээгдсэн origin руу буцна; тухайн origin-ийг Redirect URLs-д зөвшөөрч, Supabase-ийн Site URL-ийг мөн Flutter web аппын URL болгоно. Supabase-ийн email template-д `{{ .ConfirmationURL }}` ашигласан эсэхийг шалгана.

Бүртгэл устгахын тулд сервер талын Edge Function-ийг deploy хийнэ:

```bash
supabase functions deploy delete-account
```

Function нь зөвхөн баталгаажсан session-ийн эзэмшигчийн `auth.users` мөрийг устгана; профайл болон хэрэглэгчийн өгөгдөл FK cascade-аар устна. `SUPABASE_SERVICE_ROLE_KEY` зөвхөн Edge Function-ийн сервер талын secret байна — Flutter аппд бүү оруул.

### 3. Админ эрх олгох
`role` нь API-аар өөрчлөгдөхгүй (trigger-ээр хамгаалсан). Зөвхөн SQL Editor-оос:
```sql
update public.profiles set role = 'admin' where email = 'you@example.com';
```

### Хэрхэн ажилладаг вэ
- `lib/data/repository.dart` — Supabase руу хандах цорын ганц давхарга; `lib/data/mappers.dart` — мөр ↔ модель хөрвүүлэлт.
- UI өмнөх шигээ синхрон: `AppState` эхлээд локал төлөвөө шинэчилж (optimistic), дараа нь өөрчлөлтийг **дараалалтай** Supabase руу бичнэ (task → block → session гэх FK-ийн дараалал алдагдахгүй).
- Бичилт амжилтгүй болбол snackbar-аар мэдэгдэж, серверийн бодит төлөвөөр дахин ачаална.
- Оноо хасах худалдан авалт `buy_item` RPC-ээр (баланс серверт шалгагдана); `spend` мөрийг клиент шууд нэмж чадахгүй.
- Апп дахин асахад хадгалагдсан session автоматаар сэргэж, өгөгдөл ачаалагдана.

### Мэдэх зүйл
- Оноо **олгох** логик (даалгавар дуусгах, focus гэх мэт) өмнөх шигээ клиент дээр тооцогдоно. RLS нь зөвхөн өөрийн нэр дээр, нэг мөрөнд ≤500, ижил `entry_key`-ээр давхар олгохгүй гэж хязгаарлана; гэхдээ тохиромжгүй клиент өөртөө оноо нэмэх боломжтой хэвээр. Хатуу хамгаалалт хэрэгтэй бол эдгээр тооцоог RPC/Edge Function руу зөөнө.
- Имэйл өөрчлөхөд Supabase баталгаажуулах имэйл илгээнэ; `profiles.email` нь баталгаажсаны дараа шинэчлэгдэнэ.
- Realtime (олон төхөөрөмж зэрэг шинэчлэгдэх) нэмээгүй: өгөгдөл нэвтрэх/апп асах үед ачаалагдана.

## Анхаарах
- Mock горимд өгөгдөл React хувилбарын адил зөвхөн санах ойд. "Өнөөдөр" утга нь төхөөрөмжийн орон нутгийн огнооноос автоматаар тооцогдоно.
- Профайл хуудаснаас light/dark харагдалтыг солих боломжтой.
- Хялбарчилсан зүйлс: нэвтрэх хуудсан дээрх муурны харц, өнгө сонгогч (swatch), админ dashboard (шинээр зохиосон).

## v2 өөрчлөлт (Flutter_ui.pdf-ийн дагуу)
- Загвар A+D: lavender дэвсгэр, violet primary, 22px карт, дугуй/градиент товч (`GradientButton`).
- Үйл явдлын өнгө: Хичээл=цэнхэр, Даалгавар=нил, Уулзалт=ягаан, Ажил=улбар шар, Клуб=ногоон, Чөлөөт/Дадал=саарал.
- Гар утсанд `curved_labeled_navigation_bar` доод navigation (`flutter pub get` шаардлагатай).
- Timo (цэнхэр муур): angry / surprised / thinking / celebrate / wave нэмэгдсэн; нэвтрэх үед нууц үг дээр нүд дарах/шагайх, амжилттай бол celebrate.
- Хийгдээгүй: dark mode, Rive/Riverpod/Drift/fl_chart зэрэг package шилжилт (одоогийн ChangeNotifier төлөвийг хэвээр хадгалсан).
