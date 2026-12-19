import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import 'catalog_repository.dart';
import 'pet_model.dart';
import 'supabase_catalog_repository.dart';
import 'wishlist_repository.dart';

/// Favorit dari tabel `wishlists` di Supabase (T06, US07-AC1).
///
/// RLS `wishlists_*_own` memastikan pengguna hanya bisa melihat, menambah,
/// dan menghapus favorit miliknya sendiri (user_id = auth.uid()).
class SupabaseWishlistRepository implements WishlistRepository {
  SupabaseWishlistRepository({this.client});

  /// Klien Supabase untuk tes; kosong = pakai klien utama aplikasi.
  final SupabaseClient? client;

  SupabaseClient get _db => client ?? SupabaseConfig.client;

  String _userId() {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw const CatalogException('Masuk dulu untuk menyimpan favorit.');
    }
    return user.id;
  }

  @override
  Future<List<Pet>> fetchFavorites() async {
    try {
      final user = _db.auth.currentUser;
      if (user == null) return const []; // Guest: belum punya favorit.
      final rows = await _db
          .from('wishlists')
          .select('created_at, pet:pets(*)')
          .eq('user_id', user.id)
          .order('created_at', ascending: false);
      return [
        for (final row in rows)
          if (row['pet'] is Map<String, dynamic>) Pet.fromJson(row['pet'] as Map<String, dynamic>),
      ];
    } catch (error) {
      throw toCatalogException(error);
    }
  }

  @override
  Future<void> add(String petId) async {
    try {
      // upsert + ignoreDuplicates: gunakan ON CONFLICT DO NOTHING agar tidak
      // memerlukan hak UPDATE / policy UPDATE pada tabel wishlists.
      await _db.from('wishlists').upsert(
        {'user_id': _userId(), 'pet_id': petId},
        onConflict: 'user_id,pet_id',
        ignoreDuplicates: true,
      );
    } catch (error) {
      throw toCatalogException(error);
    }
  }

  @override
  Future<void> remove(String petId) async {
    try {
      await _db.from('wishlists').delete().eq('user_id', _userId()).eq('pet_id', petId);
    } catch (error) {
      throw toCatalogException(error);
    }
  }
}
