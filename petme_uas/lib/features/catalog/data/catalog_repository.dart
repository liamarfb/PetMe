import 'pet_model.dart';
import 'pet_query.dart';

/// Error yang ditampilkan ke pengguna (pesannya sudah bahasa manusia).
class CatalogException implements Exception {
  const CatalogException(this.message, {this.isNetwork = false});

  final String message;

  /// `true` kalau penyebabnya koneksi internet, supaya layar bisa
  /// menampilkan tampilan "offline" + tombol Coba lagi.
  final bool isNetwork;

  @override
  String toString() => message;
}

/// Kontrak data katalog. Layar & provider hanya kenal kelas ini,
/// jadi sumber datanya bisa diganti tanpa mengubah tampilan.
///
/// - Sekarang: [DummyCatalogRepository] (data contoh, untuk preview).
/// - Supabase: [SupabaseCatalogRepository] (`supabase_catalog_repository.dart`), query ke tabel `pets`.
abstract class CatalogRepository {
  /// Ambil hewan berstatus `available` yang cocok dengan [query].
  Future<List<Pet>> fetchPets(PetQuery query);

  /// Ambil satu hewan berdasarkan id.
  Future<Pet> fetchPetDetail(String id);
}
