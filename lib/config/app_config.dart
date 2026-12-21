/// Konfigurasi lingkungan aplikasi yang dibaca dari `--dart-define`.
///
/// Tidak ada URL, API key, atau token yang ditulis langsung di kode sumber.
class AppConfig {
  const AppConfig._();

  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabaseAnonKey = String.fromEnvironment(
    'SUPABASE_ANON_KEY',
  );

  /// Memvalidasi nilai konfigurasi Supabase yang dibaca dari `--dart-define`.
  ///
  /// Melempar [StateError] bila URL atau anon key kosong, atau bila format URL
  /// tidak menggunakan skema `http`/`https` yang valid.
  static void validate({required String url, required String anonKey}) {
    final trimmedUrl = url.trim();
    final trimmedKey = anonKey.trim();

    if (trimmedUrl.isEmpty || trimmedKey.isEmpty) {
      throw StateError(
        'Konfigurasi Supabase belum lengkap. '
        'Jalankan aplikasi dengan --dart-define=SUPABASE_URL=... '
        'dan --dart-define=SUPABASE_ANON_KEY=...',
      );
    }

    final uri = Uri.tryParse(trimmedUrl);
    final hasValidScheme = uri != null &&
        (uri.scheme == 'http' || uri.scheme == 'https') &&
        uri.host.isNotEmpty;

    if (!hasValidScheme) {
      throw StateError(
        'SUPABASE_URL tidak valid. Gunakan alamat http:// atau https:// yang benar.',
      );
    }
  }

  /// Memastikan konfigurasi dari `--dart-define` sudah siap dipakai.
  static void ensureConfigured() {
    validate(url: supabaseUrl, anonKey: supabaseAnonKey);
  }
}
