import 'package:supabase_flutter/supabase_flutter.dart';

class SupabaseConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');

  /// Mendukung flag `--dart-define=SUPABASE_PUBLISHABLE_KEY=...` maupun
  /// `--dart-define=SUPABASE_ANON_KEY=...` tanpa hardcode di kode sumber.
  static String get activePublishableKey => supabasePublishableKey.isNotEmpty
      ? supabasePublishableKey
      : supabaseAnonKey;

  /// Menormalisasi Project URL agar tetap valid meskipun pengguna tidak sengaja
  /// menyertakan akhiran seperti `/rest/v1/`.
  static String get normalizedUrl {
    final trimmed = supabaseUrl.trim();
    if (trimmed.isEmpty) return '';
    final uri = Uri.tryParse(trimmed);
    if (uri != null && uri.hasScheme && uri.host.isNotEmpty) {
      return uri.origin;
    }
    return trimmed;
  }

  static Future<void> initialize() async {
    final url = normalizedUrl;
    final key = activePublishableKey;

    if (url.isEmpty || key.isEmpty) {
      throw Exception(
        'SUPABASE_URL dan SUPABASE_PUBLISHABLE_KEY (atau SUPABASE_ANON_KEY) '
        'wajib diisi melalui --dart-define.',
      );
    }

    await Supabase.initialize(
      url: url,
      publishableKey: key,
    );
  }

  static SupabaseClient get client => Supabase.instance.client;
}
