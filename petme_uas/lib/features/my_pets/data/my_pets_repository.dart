import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import 'models/my_pet.dart';

/// Kontrak abstrak untuk mengakses dan mengelola listing hewan milik pengguna.
abstract class BaseMyPetsRepository {
  Future<List<MyPet>> fetchMyPets();

  Future<void> deletePet(String petId);
}

/// Implementasi repository Hewan Saya menggunakan Supabase PostgREST.
/// Seluruh query difilter berdasarkan `owner_id` milik `auth.uid()` saat ini
/// dan dilindungi kebijakan RLS pada tabel `public.pets`.
class MyPetsRepository implements BaseMyPetsRepository {
  MyPetsRepository({SupabaseClient? supabaseClient}) : _client = supabaseClient;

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
  Future<List<MyPet>> fetchMyPets() async {
    final userId = _requireUserId();
    final response = await _supabase
        .from('pets')
        .select()
        .eq('owner_id', userId)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((row) => MyPet.fromMap(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  @override
  Future<void> deletePet(String petId) async {
    final userId = _requireUserId();
    await _supabase
        .from('pets')
        .delete()
        .eq('id', petId)
        .eq('owner_id', userId);
  }
}
