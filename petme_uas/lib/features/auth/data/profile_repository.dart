import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import 'models/user_profile.dart';

/// Kontrak abstrak untuk mengakses dan memperbarui profil pengguna.
abstract class BaseProfileRepository {
  Future<UserProfile> fetchProfile();

  Future<UserProfile> updateProfile(UserProfile profile);
}

/// Implementasi repository profil pengguna menggunakan Supabase PostgREST.
/// Mengakses baris `public.profiles` milik `auth.uid()` saat ini (dilindungi RLS).
class ProfileRepository implements BaseProfileRepository {
  ProfileRepository({SupabaseClient? supabaseClient})
      : _client = supabaseClient;

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? SupabaseConfig.client;

  String _requireUserId() {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw const AuthException(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return user.id;
  }

  @override
  Future<UserProfile> fetchProfile() async {
    final userId = _requireUserId();
    final response = await _supabase
        .from('profiles')
        .select()
        .eq('id', userId)
        .single();
    return UserProfile.fromMap(response);
  }

  @override
  Future<UserProfile> updateProfile(UserProfile profile) async {
    final userId = _requireUserId();
    // Menggunakan toUpdatePayload() yang tidak menyertakan wallet_balance.
    final payload = profile.toUpdatePayload();
    final response = await _supabase
        .from('profiles')
        .update(payload)
        .eq('id', userId)
        .select()
        .single();
    return UserProfile.fromMap(response);
  }
}
