import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';

/// Kontrak abstrak untuk layanan autentikasi agar mudah diuji (testable)
/// tanpa bergantung langsung pada koneksi Supabase.
abstract class BaseAuthRepository {
  User? get currentUser;

  Stream<AuthState> get authStateChanges;

  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
  });

  Future<AuthResponse> signIn({
    required String email,
    required String password,
  });

  Future<void> signOut();
}

/// Implementasi autentikasi menggunakan Supabase Auth melalui [SupabaseConfig].
class AuthRepository implements BaseAuthRepository {
  AuthRepository({SupabaseClient? supabaseClient}) : _client = supabaseClient;

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? SupabaseConfig.client;

  @override
  User? get currentUser => _supabase.auth.currentUser;

  @override
  Stream<AuthState> get authStateChanges => _supabase.auth.onAuthStateChange;

  @override
  Future<AuthResponse> signUp({
    required String email,
    required String password,
    required String fullName,
  }) {
    // Mengirim full_name ke user metadata agar trigger public.handle_new_user()
    // otomatis mengisi baris baru di tabel public.profiles.
    return _supabase.auth.signUp(
      email: email.trim(),
      password: password,
      data: {'full_name': fullName.trim()},
    );
  }

  @override
  Future<AuthResponse> signIn({
    required String email,
    required String password,
  }) {
    return _supabase.auth.signInWithPassword(
      email: email.trim(),
      password: password,
    );
  }

  @override
  Future<void> signOut() {
    return _supabase.auth.signOut();
  }
}
