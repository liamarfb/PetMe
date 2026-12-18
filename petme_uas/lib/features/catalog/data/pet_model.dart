/// Tipe listing hewan, sesuai kolom `listing_type` di tabel `pets`.
enum ListingType { adoption, sale }

/// Satu baris data dari tabel `pets` (lihat supabase/migrations/001_init.sql).
class Pet {
  const Pet({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.category,
    required this.listingType,
    required this.price,
    required this.province,
    required this.city,
    this.breed,
    this.status = 'available',
    this.description,
    this.medicalInfo,
    this.isVaccinated = false,
    this.imageUrls = const [],
    this.ownerName,
    this.createdAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String category;
  final String? breed;
  final ListingType listingType;
  final double price;
  final String status;
  final String? description;
  final String? medicalInfo;
  final bool isVaccinated;
  final String province;
  final String city;
  final List<String> imageUrls;

  /// Nama pemilik. Diisi kalau query ikut mengambil relasi `profiles`.
  final String? ownerName;
  final DateTime? createdAt;

  bool get isAdoption => listingType == ListingType.adoption;
  bool get isFree => price == 0;

  factory Pet.fromJson(Map<String, dynamic> json) {
    final owner = json['owner'];
    return Pet(
      id: json['id'] as String,
      ownerId: json['owner_id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      breed: json['breed'] as String?,
      listingType: json['listing_type'] == 'sale'
          ? ListingType.sale
          : ListingType.adoption,
      price: _toDouble(json['price']),
      status: json['status'] as String? ?? 'available',
      description: json['description'] as String?,
      medicalInfo: json['medical_info'] as String?,
      isVaccinated: json['is_vaccinated'] as bool? ?? false,
      province: json['province'] as String? ?? '',
      city: json['city'] as String? ?? '',
      imageUrls:
          // Kolom foto bernama `images` sejak migrasi Anggota 1 (dulu `image_urls`).
          ((json['images'] ?? json['image_urls']) as List<dynamic>?)
              ?.map((url) => url.toString())
              .toList() ??
          const [],
      ownerName: owner is Map<String, dynamic>
          ? owner['full_name'] as String?
          : null,
      createdAt: json['created_at'] == null
          ? null
          : DateTime.tryParse(json['created_at'].toString()),
    );
  }

  /// Kolom NUMERIC dari Supabase bisa datang sebagai angka atau teks.
  static double _toDouble(Object? value) {
    if (value is num) {
      return value.toDouble();
    }
    if (value is String) {
      return double.tryParse(value) ?? 0;
    }
    return 0;
  }
}
