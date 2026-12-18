import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import 'catalog_repository.dart';
import 'pet_model.dart';
import 'pet_query.dart';

/// Katalog dari tabel `pets` di Supabase (T04 + T05).
///
/// RLS `pets_select_all` membolehkan semua orang (termasuk Guest) membaca.
class SupabaseCatalogRepository implements CatalogRepository {
  SupabaseCatalogRepository({this.client});

  /// Klien Supabase untuk tes; kosong = pakai klien utama aplikasi.
  final SupabaseClient? client;

  SupabaseClient get _db => client ?? SupabaseConfig.client;

  @override
  Future<List<Pet>> fetchPets(PetQuery query) async {
    try {
      // US01: hanya hewan yang masih tersedia.
      var request = _db.from('pets').select().eq('status', 'available');

      // US02 / T05: cari nama ATAU ras, tidak peduli huruf besar-kecil (ilike).
      final keyword = cleanKeyword(query.keyword);
      if (keyword.isNotEmpty) {
        request = request.or('name.ilike.%$keyword%,breed.ilike.%$keyword%');
      }

      final type = query.listingType;
      if (type != null) {
        request = request.eq('listing_type', type == ListingType.sale ? 'sale' : 'adoption');
      }

      final categories = query.selectedCategories.toList();
      if (categories.isNotEmpty) {
        request = request.inFilter('category', categories);
      }

      final min = query.minPrice;
      if (min != null) request = request.gte('price', min);
      final max = query.maxPrice;
      if (max != null) request = request.lte('price', max);

      final province = query.province;
      if (province != null) request = request.eq('province', province);
      final city = query.city;
      if (city != null) request = request.eq('city', city);

      final rows = await request.order('created_at', ascending: false);
      return [for (final row in rows) Pet.fromJson(row)];
    } catch (error) {
      throw toCatalogException(error);
    }
  }

  @override
  Future<Pet> fetchPetDetail(String id) async {
    try {
      final row = await _db.from('pets').select().eq('id', id).maybeSingle();
      if (row == null || row['status'] != 'available') {
        throw const CatalogException('Hewan ini sudah tidak tersedia.');
      }
      return Pet.fromJson(row);
    } catch (error) {
      throw toCatalogException(error);
    }
  }
}

/// Buang karakter yang punya arti khusus di filter PostgREST (`,` `(` `)` `%` `*`),
/// supaya kata kunci pengguna tidak merusak query.
String cleanKeyword(String input) =>
    input.trim().replaceAll(RegExp(r'[,()%*\\]'), ' ').replaceAll(RegExp(r'\s+'), ' ');

/// Ubah error apa pun jadi pesan yang bisa dibaca pengguna.
/// Tidak memakai `dart:io` supaya tetap jalan di Chrome (web).
CatalogException toCatalogException(Object error) {
  if (error is CatalogException) return error;
  final text = error.toString();
  const networkHints = [
    'SocketException',
    'Failed host lookup',
    'ClientException',
    'XMLHttpRequest',
    'Failed to fetch',
    'Connection refused',
    'Network is unreachable',
    'TimeoutException',
  ];
  if (networkHints.any(text.contains)) {
    return const CatalogException(
      'Gagal memuat data. Cek koneksi internetmu, lalu coba lagi.',
      isNetwork: true,
    );
  }
  if (error is PostgrestException) {
    return CatalogException('Gagal memuat data dari server (${error.code ?? 'error'}).');
  }
  if (error is AuthException) {
    return const CatalogException('Sesi login berakhir. Silakan masuk lagi.');
  }
  return const CatalogException('Terjadi kesalahan. Coba lagi sebentar lagi.');
}
