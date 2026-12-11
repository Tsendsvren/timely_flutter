/// Supabase төслийн тохиргоо. Утгыг build үед `--dart-define`-аар дамжуулна
/// (түлхүүрийг кодонд бичихгүй):
///
///   flutter run --dart-define-from-file=env.json
///   # эсвэл
///   flutter run \
///     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
///     --dart-define=SUPABASE_ANON_KEY=eyJ...
///
/// Утга өгөөгүй бол апп өмнөх шиг санах ойн (mock) горимд ажиллана.
class SupabaseConfig {
  const SupabaseConfig._();

  static const String url = String.fromEnvironment('SUPABASE_URL');

  /// "anon" / "publishable" түлхүүр. Нийтэд ил байхаар зохиогдсон —
  /// өгөгдлийг RLS хамгаална. `service_role` түлхүүрийг ХЭЗЭЭ Ч энд бүү тавь.
  static const String anonKey = String.fromEnvironment('SUPABASE_ANON_KEY');

  static bool get isConfigured => url.isNotEmpty && anonKey.isNotEmpty;
}
