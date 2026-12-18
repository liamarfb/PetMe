import 'pet_model.dart';

/// Kumpulan kriteria pencarian & filter katalog (T05).
///
/// Nilai `null` artinya filter itu tidak dipakai.
class PetQuery {
  const PetQuery({
    this.keyword = '',
    this.listingType,
    this.category,
    this.categories = const {},
    this.minPrice,
    this.maxPrice,
    this.province,
    this.city,
  });

  static const empty = PetQuery();

  final String keyword;
  final ListingType? listingType;
  final String? category;

  /// Kategori tambahan kalau pengguna memilih lebih dari satu (Kucing + Anjing, dst).
  /// Hasilnya: hewan dari SALAH SATU kategori yang dipilih.
  final Set<String> categories;

  /// Semua kategori yang sedang dipilih (gabungan [category] dan [categories]).
  Set<String> get selectedCategories => {?category, ...categories};
  final double? minPrice;
  final double? maxPrice;
  final String? province;
  final String? city;

  /// Jumlah filter di panel Filter yang sedang aktif (untuk angka di ikon filter).
  int get activeFilterCount {
    var count = 0;
    if (selectedCategories.isNotEmpty) count++;
    if (minPrice != null || maxPrice != null) count++;
    if (province != null) count++;
    return count;
  }

  bool get hasAnyCriteria =>
      keyword.trim().isNotEmpty || listingType != null || activeFilterCount > 0;

  static const Object _unset = Object();

  /// Salin query dengan beberapa nilai diganti.
  /// Kirim `null` secara eksplisit untuk menghapus sebuah filter.
  PetQuery copyWith({
    String? keyword,
    Object? listingType = _unset,
    Object? category = _unset,
    Set<String>? categories,
    Object? minPrice = _unset,
    Object? maxPrice = _unset,
    Object? province = _unset,
    Object? city = _unset,
  }) {
    return PetQuery(
      keyword: keyword ?? this.keyword,
      listingType: identical(listingType, _unset)
          ? this.listingType
          : listingType as ListingType?,
      category: identical(category, _unset)
          ? this.category
          : category as String?,
      // Menghapus kategori (category: null) juga mengosongkan pilihan ganda,
      // kecuali pilihan ganda baru dikirim.
      categories: categories ??
          (identical(category, _unset) ? this.categories : const <String>{}),
      minPrice: identical(minPrice, _unset)
          ? this.minPrice
          : (minPrice as num?)?.toDouble(),
      maxPrice: identical(maxPrice, _unset)
          ? this.maxPrice
          : (maxPrice as num?)?.toDouble(),
      province: identical(province, _unset)
          ? this.province
          : province as String?,
      city: identical(city, _unset) ? this.city : city as String?,
    );
  }

  /// Apakah [pet] lolos semua kriteria.
  ///
  /// Dipakai repository contoh. Di Supabase aturan yang sama ditulis sebagai
  /// query: `.eq('status','available')`, `.or('name.ilike.%kata%,breed.ilike.%kata%')`,
  /// `.eq('listing_type', ...)`, `.gte('price', min)`, `.lte('price', max)`, dst.
  bool matches(Pet pet) {
    if (pet.status != 'available') {
      return false;
    }

    final word = keyword.trim().toLowerCase();
    if (word.isNotEmpty) {
      final inName = pet.name.toLowerCase().contains(word);
      final inBreed = (pet.breed ?? '').toLowerCase().contains(word);
      if (!inName && !inBreed) {
        return false;
      }
    }

    if (listingType != null && pet.listingType != listingType) {
      return false;
    }
    final wanted = selectedCategories;
    if (wanted.isNotEmpty &&
        !wanted.any((c) => c.toLowerCase() == pet.category.toLowerCase())) {
      return false;
    }
    if (minPrice != null && pet.price < minPrice!) {
      return false;
    }
    if (maxPrice != null && pet.price > maxPrice!) {
      return false;
    }
    if (province != null && pet.province != province) {
      return false;
    }
    if (city != null && pet.city != city) {
      return false;
    }
    return true;
  }
}

/// Ubah isi kolom harga ("250.000", "Rp 50000") jadi angka.
/// Kolom kosong menghasilkan `null` (artinya tanpa batas).
double? parsePriceInput(String input) {
  final digits = input.replaceAll(RegExp(r'[^0-9]'), '');
  if (digits.isEmpty) {
    return null;
  }
  return double.parse(digits);
}

/// Pesan error kalau rentang harga tidak masuk akal, `null` kalau aman.
String? validatePriceRange(double? min, double? max) {
  if (min != null && max != null && min > max) {
    return 'Harga minimum tidak boleh lebih besar dari maksimum';
  }
  return null;
}
