import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import 'dummy_catalog_repository.dart';
import 'pet_model.dart';

/// ALAT PENGEMBANG: memasukkan data contoh (16 hewan + foto) ke tabel `pets`.
///
/// - Harus sudah MASUK dengan akun Supabase, karena RLS `pets_insert_own`
///   hanya membolehkan insert dengan owner_id = akun yang sedang login.
///   Jadi semua hewan contoh akan tercatat sebagai milik akun itu.
/// - Foto contoh disimpan sebagai data URI di kolom `images`. Nanti, foto asli
///   diunggah ke Supabase Storage lewat form Hewan Saya (Anggota 3).
/// - Hanya dipanggil dari panel uji preview, tidak ada di aplikasi utama.
class CatalogSeeder {
  CatalogSeeder({this.client});

  /// Klien Supabase untuk tes; kosong = pakai klien utama aplikasi.
  final SupabaseClient? client;

  SupabaseClient get _db => client ?? SupabaseConfig.client;

  /// Mengembalikan jumlah hewan yang dimasukkan.
  /// Hewan dengan nama yang sudah ada milik akun ini dilewati (tidak dobel).
  Future<int> seedSamplePets() async {
    final user = _db.auth.currentUser;
    if (user == null) {
      throw StateError('Masuk dulu dengan akun Supabase sebelum mengisi data contoh.');
    }
    final existing = await _db.from('pets').select('name').eq('owner_id', user.id);
    final taken = {for (final row in existing) row['name'] as String};

    final rows = [
      for (final pet in samplePets)
        if (!taken.contains(pet.name))
          {
            'owner_id': user.id,
            'name': pet.name,
            'category': pet.category,
            'breed': pet.breed,
            'listing_type': pet.listingType == ListingType.sale ? 'sale' : 'adoption',
            'price': pet.price,
            'status': pet.status,
            'description': pet.description,
            'medical_info': pet.medicalInfo,
            'is_vaccinated': pet.isVaccinated,
            'province': pet.province,
            'city': pet.city,
            'images': pet.imageUrls,
          },
    ];
    if (rows.isEmpty) return 0;
    await _db.from('pets').insert(rows);
    return rows.length;
  }
}
