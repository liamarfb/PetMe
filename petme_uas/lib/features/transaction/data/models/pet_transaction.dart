/// Status alur Rekening Bersama (Rekber) sesuai tabel `public.transactions`.
enum TransactionStatus {
  pending('pending', 'Menunggu Pembayaran'),
  escrowHeld('escrow_held', 'Dana Ditahan Rekber'),
  delivered('delivered', 'Hewan Dikirim'),
  completed('completed', 'Transaksi Selesai'),
  disputed('disputed', 'Komplain (Dana Ditahan)'),
  refunded('refunded', 'Dana Dikembalikan');

  const TransactionStatus(this.dbValue, this.label);

  final String dbValue;
  final String label;

  static TransactionStatus fromDb(String? value) {
    for (final status in TransactionStatus.values) {
      if (status.dbValue == value) return status;
    }
    return TransactionStatus.pending;
  }
}

/// Pilihan metode pembayaran simulasi pada halaman Checkout (T13).
class PaymentMethodOption {
  const PaymentMethodOption({
    required this.code,
    required this.title,
    required this.subtitle,
  });

  final String code;
  final String title;
  final String subtitle;

  static const List<PaymentMethodOption> defaults = [
    PaymentMethodOption(
      code: 'VA',
      title: 'Virtual Account (Simulasi)',
      subtitle: 'BCA, BRI, Mandiri, BNI • Verifikasi otomatis',
    ),
    PaymentMethodOption(
      code: 'QRIS',
      title: 'QRIS (Simulasi)',
      subtitle: 'Pindai QR dari semua Mobile Banking & E-Wallet',
    ),
    PaymentMethodOption(
      code: 'E-Wallet',
      title: 'E-Wallet (Simulasi)',
      subtitle: 'GoPay, OVO, DANA, ShopeePay',
    ),
  ];
}

/// Ringkasan hewan terkait transaksi dari join `public.pets`.
class TransactionPetSummary {
  const TransactionPetSummary({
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

  factory TransactionPetSummary.fromMap(Map<String, dynamic> map) {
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

    return TransactionPetSummary(
      id: map['id']?.toString() ?? '',
      name: map['name']?.toString() ?? 'Hewan PetMe',
      category: map['category']?.toString() ?? '',
      listingType: map['listing_type']?.toString() ?? 'sale',
      price: parsedPrice,
      status: map['status']?.toString() ?? 'available',
      province: map['province']?.toString() ?? '',
      city: map['city']?.toString() ?? '',
      images: parsedImages,
    );
  }
}

/// Model transaksi Rekber yang memetakan tabel `public.transactions`.
class PetTransaction {
  const PetTransaction({
    required this.id,
    required this.petId,
    required this.buyerId,
    required this.sellerId,
    this.adoptionRequestId,
    required this.amount,
    required this.paymentMethod,
    required this.status,
    this.deliveredAt,
    this.autoReleaseAt,
    this.complaintReason,
    required this.createdAt,
    this.updatedAt,
    this.pet,
  });

  final String id;
  final String petId;
  final String buyerId;
  final String sellerId;
  final String? adoptionRequestId;
  final double amount;
  final String paymentMethod;
  final TransactionStatus status;
  final DateTime? deliveredAt;
  final DateTime? autoReleaseAt;
  final String? complaintReason;
  final DateTime createdAt;
  final DateTime? updatedAt;
  final TransactionPetSummary? pet;

  bool isBuyer(String? userId) => userId != null && userId == buyerId;

  bool isSeller(String? userId) => userId != null && userId == sellerId;

  bool isParticipant(String? userId) => isBuyer(userId) || isSeller(userId);

  bool canSellerMarkDelivered(String? userId) =>
      isSeller(userId) && status == TransactionStatus.escrowHeld;

  bool canBuyerConfirmReceived(String? userId) =>
      isBuyer(userId) && status == TransactionStatus.delivered;

  bool canBuyerDispute(String? userId, {DateTime? now}) {
    if (!isBuyer(userId) || status != TransactionStatus.delivered) {
      return false;
    }
    if (autoReleaseAt == null) return true;
    final reference = now ?? DateTime.now();
    return reference.isBefore(autoReleaseAt!);
  }

  bool isAutoReleaseOverdue({DateTime? now}) {
    if (status != TransactionStatus.delivered || autoReleaseAt == null) {
      return false;
    }
    final reference = now ?? DateTime.now();
    return !reference.isBefore(autoReleaseAt!);
  }

  Duration remainingAutoRelease({DateTime? now}) {
    if (autoReleaseAt == null) return Duration.zero;
    final reference = now ?? DateTime.now();
    final diff = autoReleaseAt!.difference(reference);
    return diff.isNegative ? Duration.zero : diff;
  }

  factory PetTransaction.fromMap(Map<String, dynamic> map) {
    final rawAmount = map['amount'];
    final parsedAmount = rawAmount is num
        ? rawAmount.toDouble()
        : double.tryParse(rawAmount?.toString() ?? '') ?? 0.0;

    final petRaw = map['pets'];
    TransactionPetSummary? parsedPet;
    if (petRaw is Map<String, dynamic>) {
      parsedPet = TransactionPetSummary.fromMap(petRaw);
    } else if (petRaw is Map) {
      parsedPet = TransactionPetSummary.fromMap(
        Map<String, dynamic>.from(petRaw),
      );
    }

    return PetTransaction(
      id: map['id']?.toString() ?? '',
      petId: map['pet_id']?.toString() ?? '',
      buyerId: map['buyer_id']?.toString() ?? '',
      sellerId: map['seller_id']?.toString() ?? '',
      adoptionRequestId: map['adoption_request_id']?.toString(),
      amount: parsedAmount,
      paymentMethod: map['payment_method']?.toString() ?? '',
      status: TransactionStatus.fromDb(map['status']?.toString()),
      deliveredAt: DateTime.tryParse(map['delivered_at']?.toString() ?? ''),
      autoReleaseAt: DateTime.tryParse(
        map['auto_release_at']?.toString() ?? '',
      ),
      complaintReason: map['complaint_reason']?.toString(),
      createdAt:
          DateTime.tryParse(map['created_at']?.toString() ?? '') ??
          DateTime.now(),
      updatedAt: DateTime.tryParse(map['updated_at']?.toString() ?? ''),
      pet: parsedPet,
    );
  }

  PetTransaction copyWith({
    TransactionStatus? status,
    DateTime? deliveredAt,
    DateTime? autoReleaseAt,
    String? complaintReason,
    DateTime? updatedAt,
    TransactionPetSummary? pet,
  }) {
    return PetTransaction(
      id: id,
      petId: petId,
      buyerId: buyerId,
      sellerId: sellerId,
      adoptionRequestId: adoptionRequestId,
      amount: amount,
      paymentMethod: paymentMethod,
      status: status ?? this.status,
      deliveredAt: deliveredAt ?? this.deliveredAt,
      autoReleaseAt: autoReleaseAt ?? this.autoReleaseAt,
      complaintReason: complaintReason ?? this.complaintReason,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      pet: pet ?? this.pet,
    );
  }
}
