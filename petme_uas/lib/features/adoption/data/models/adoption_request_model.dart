class AdoptionRequest {
  final String id;
  final String petId;
  final String adopterId;
  final String ownerId;
  final Map<String, dynamic> questionnaire;
  final String status;
  final DateTime createdAt;

  // Informasi opsional hewan dari relasi `pets(...)` untuk Pengajuan Keluar.
  final String? petName;
  final String? petCategory;
  final String? petListingType;
  final double? petPrice;
  final String? petStatus;
  final String? petProvince;
  final String? petCity;
  final List<String> petImages;

  const AdoptionRequest({
    required this.id,
    required this.petId,
    required this.adopterId,
    required this.ownerId,
    required this.questionnaire,
    required this.status,
    required this.createdAt,
    this.petName,
    this.petCategory,
    this.petListingType,
    this.petPrice,
    this.petStatus,
    this.petProvince,
    this.petCity,
    this.petImages = const [],
  });

  bool get isPending => status == 'pending';
  bool get isApproved => status == 'approved';
  bool get isRejected => status == 'rejected';
  bool get isPaidAdoption => (petPrice ?? 0) > 0;

  AdoptionRequest copyWith({
    String? status,
    String? petStatus,
  }) {
    return AdoptionRequest(
      id: id,
      petId: petId,
      adopterId: adopterId,
      ownerId: ownerId,
      questionnaire: questionnaire,
      status: status ?? this.status,
      createdAt: createdAt,
      petName: petName,
      petCategory: petCategory,
      petListingType: petListingType,
      petPrice: petPrice,
      petStatus: petStatus ?? this.petStatus,
      petProvince: petProvince,
      petCity: petCity,
      petImages: petImages,
    );
  }

  factory AdoptionRequest.fromMap(Map<String, dynamic> map) {
    final rawQ = map['questionnaire_answers'] ?? map['questionnaire'];
    final rawPet = map['pets'];
    final petMap = rawPet is Map
        ? Map<String, dynamic>.from(rawPet)
        : null;

    final rawImages = petMap?['images'];
    final parsedImages = rawImages is List
        ? rawImages.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
        : const <String>[];

    final rawPrice = petMap?['price'];
    final parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse(rawPrice?.toString() ?? '');

    return AdoptionRequest(
      id: map['id'] as String,
      petId: map['pet_id'] as String,
      adopterId: map['adopter_id'] as String,
      ownerId: map['owner_id'] as String,
      questionnaire: rawQ is Map<String, dynamic>
          ? rawQ
          : Map<String, dynamic>.from(rawQ as Map? ?? {}),
      status: (map['status'] as String?) ?? 'pending',
      createdAt: DateTime.parse(map['created_at'] as String),
      petName: petMap?['name']?.toString(),
      petCategory: petMap?['category']?.toString(),
      petListingType: petMap?['listing_type']?.toString(),
      petPrice: parsedPrice,
      petStatus: petMap?['status']?.toString(),
      petProvince: petMap?['province']?.toString(),
      petCity: petMap?['city']?.toString(),
      petImages: parsedImages,
    );
  }
}
