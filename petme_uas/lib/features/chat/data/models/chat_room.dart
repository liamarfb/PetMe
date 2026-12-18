/// Ringkasan data hewan untuk kartu konteks di atas ruang obrolan (T12).
class ChatPetSummary {
  const ChatPetSummary({
    required this.id,
    required this.name,
    required this.category,
    required this.listingType,
    required this.price,
    required this.status,
    required this.province,
    required this.city,
    this.images = const [],
  });

  final String id;
  final String name;
  final String category;
  final String listingType; // 'adoption' | 'sale'
  final double price;
  final String status; // 'available' | 'reserved' | 'adopted' | 'sold'
  final String province;
  final String city;
  final List<String> images;

  bool get isAdoption => listingType == 'adoption';
  bool get isSale => listingType == 'sale';
  String get primaryImageUrl => images.isNotEmpty ? images.first : '';

  String get locationLabel {
    if (city.isNotEmpty && province.isNotEmpty) return '$city, $province';
    if (city.isNotEmpty) return city;
    return province;
  }

  factory ChatPetSummary.fromMap(Map<String, dynamic> map) {
    final rawImages = map['images'];
    final parsedImages = rawImages is List
        ? rawImages
            .map((e) => e?.toString() ?? '')
            .where((url) => url.isNotEmpty)
            .toList()
        : const <String>[];

    final rawPrice = map['price'];
    final parsedPrice = rawPrice is num
        ? rawPrice.toDouble()
        : double.tryParse(rawPrice?.toString() ?? '') ?? 0.0;

    return ChatPetSummary(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Hewan PetMe',
      category: map['category']?.toString() ?? '',
      listingType: map['listing_type']?.toString() ?? 'adoption',
      price: parsedPrice,
      status: map['status']?.toString() ?? 'available',
      province: map['province']?.toString() ?? '',
      city: map['city']?.toString() ?? '',
      images: parsedImages,
    );
  }
}

/// Model ruang obrolan per hewan yang memetakan tabel `public.chat_rooms`.
class ChatRoom {
  const ChatRoom({
    required this.id,
    required this.petId,
    required this.buyerId,
    required this.sellerId,
    required this.createdAt,
    this.pet,
    this.lastMessage,
    this.lastMessageAt,
  });

  final String id;
  final String petId;
  final String buyerId;
  final String sellerId;
  final DateTime createdAt;
  final ChatPetSummary? pet;
  final String? lastMessage;
  final DateTime? lastMessageAt;

  bool isBuyer(String? userId) => userId != null && userId == buyerId;

  bool isSeller(String? userId) => userId != null && userId == sellerId;

  bool isParticipant(String? userId) => isBuyer(userId) || isSeller(userId);

  String counterpartRoleLabel(String? currentUserId) {
    if (isBuyer(currentUserId)) {
      return 'Pemilik Hewan';
    }
    if (isSeller(currentUserId)) {
      return 'Calon Adopter / Pembeli';
    }
    return 'Peserta Obrolan';
  }

  DateTime get sortTimestamp => lastMessageAt ?? createdAt;

  factory ChatRoom.fromMap(Map<String, dynamic> map) {
    final petMap = map['pets'];
    ChatPetSummary? parsedPet;
    if (petMap is Map<String, dynamic>) {
      parsedPet = ChatPetSummary.fromMap(petMap);
    } else if (petMap is Map) {
      parsedPet = ChatPetSummary.fromMap(Map<String, dynamic>.from(petMap));
    }

    return ChatRoom(
      id: map['id']?.toString() ?? '',
      petId: map['pet_id']?.toString() ?? '',
      buyerId: map['buyer_id']?.toString() ?? '',
      sellerId: map['seller_id']?.toString() ?? '',
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
      pet: parsedPet,
      lastMessage: map['last_message']?.toString(),
      lastMessageAt: DateTime.tryParse(map['last_message_at']?.toString() ?? ''),
    );
  }

  ChatRoom copyWith({
    ChatPetSummary? pet,
    String? lastMessage,
    DateTime? lastMessageAt,
  }) {
    return ChatRoom(
      id: id,
      petId: petId,
      buyerId: buyerId,
      sellerId: sellerId,
      createdAt: createdAt,
      pet: pet ?? this.pet,
      lastMessage: lastMessage ?? this.lastMessage,
      lastMessageAt: lastMessageAt ?? this.lastMessageAt,
    );
  }
}
