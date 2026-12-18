/// Model data listing hewan pada tabel `public.pets` untuk fitur Hewan Saya.
class MyPet {
  const MyPet({
    required this.id,
    required this.ownerId,
    required this.name,
    required this.category,
    this.breed,
    required this.listingType,
    required this.price,
    required this.status,
    this.description,
    this.medicalInfo,
    required this.isVaccinated,
    required this.province,
    required this.city,
    required this.images,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String ownerId;
  final String name;
  final String category;
  final String? breed;
  final String listingType; // 'adoption' | 'sale'
  final double price;
  final String status; // 'available' | 'reserved' | 'adopted' | 'sold'
  final String? description;
  final String? medicalInfo;
  final bool isVaccinated;
  final String province;
  final String city;
  final List<String> images;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  bool get isAdoption => listingType == 'adoption';
  bool get isSale => listingType == 'sale';

  String get primaryImageUrl => images.isNotEmpty ? images.first : '';

  factory MyPet.fromMap(Map<String, dynamic> map) {
    final rawImages = map['images'];
    final parsedImages = rawImages is List
        ? rawImages
              .map((item) => item?.toString() ?? '')
              .where((url) => url.isNotEmpty)
              .toList()
        : const <String>[];

    final rawPrice = map['price'];
    final parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse(rawPrice?.toString() ?? '') ?? 0.0;

    return MyPet(
      id: map['id']?.toString() ?? '',
      ownerId: map['owner_id']?.toString() ?? '',
      name: map['name']?.toString() ?? '',
      category: map['category']?.toString() ?? '',
      breed: map['breed']?.toString(),
      listingType: map['listing_type']?.toString() ?? 'adoption',
      price: parsedPrice,
      status: map['status']?.toString() ?? 'available',
      description: map['description']?.toString(),
      medicalInfo: map['medical_info']?.toString(),
      isVaccinated: map['is_vaccinated'] == true,
      province: map['province']?.toString() ?? '',
      city: map['city']?.toString() ?? '',
      images: parsedImages,
      createdAt: DateTime.tryParse(map['created_at']?.toString() ?? ''),
      updatedAt: DateTime.tryParse(map['updated_at']?.toString() ?? ''),
    );
  }

  MyPet copyWith({
    String? id,
    String? ownerId,
    String? name,
    String? category,
    String? breed,
    String? listingType,
    double? price,
    String? status,
    String? description,
    String? medicalInfo,
    bool? isVaccinated,
    String? province,
    String? city,
    List<String>? images,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return MyPet(
      id: id ?? this.id,
      ownerId: ownerId ?? this.ownerId,
      name: name ?? this.name,
      category: category ?? this.category,
      breed: breed ?? this.breed,
      listingType: listingType ?? this.listingType,
      price: price ?? this.price,
      status: status ?? this.status,
      description: description ?? this.description,
      medicalInfo: medicalInfo ?? this.medicalInfo,
      isVaccinated: isVaccinated ?? this.isVaccinated,
      province: province ?? this.province,
      city: city ?? this.city,
      images: images ?? this.images,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
