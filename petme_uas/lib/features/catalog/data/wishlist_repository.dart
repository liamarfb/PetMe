import 'catalog_repository.dart';
import 'dummy_catalog_repository.dart';
import 'pet_model.dart';

/// Kontrak data favorit (tabel `wishlists`, unik per user_id + pet_id).
///
/// Versi Supabase nanti:
/// - ambil  : `from('wishlists').select('pet:pets(*)').eq('user_id', uid)`
/// - tambah : `from('wishlists').insert({'user_id': uid, 'pet_id': petId})`
/// - hapus  : `from('wishlists').delete().eq('user_id', uid).eq('pet_id', petId)`
/// RLS sudah membatasi supaya user hanya bisa mengelola wishlist miliknya.
abstract class WishlistRepository {
  Future<List<Pet>> fetchFavorites();
  Future<void> add(String petId);
  Future<void> remove(String petId);
}

/// Wishlist di memori, untuk preview & test. Hilang saat aplikasi ditutup.
class DummyWishlistRepository implements WishlistRepository {
  DummyWishlistRepository({this.delay = const Duration(milliseconds: 250)});

  final Duration delay;
  final List<String> _petIds = [];

  @override
  Future<List<Pet>> fetchFavorites() async {
    await Future<void>.delayed(delay);
    return [
      for (final id in _petIds)
        for (final pet in samplePets)
          if (pet.id == id) pet,
    ];
  }

  @override
  Future<void> add(String petId) async {
    await Future<void>.delayed(delay);
    if (!_petIds.contains(petId)) {
      _petIds.insert(0, petId);
    }
  }

  @override
  Future<void> remove(String petId) async {
    await Future<void>.delayed(delay);
    if (!_petIds.remove(petId)) {
      throw const CatalogException('Hewan ini tidak ada di favoritmu.');
    }
  }
}
