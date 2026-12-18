/// Model data profil pengguna yang memetakan tabel `public.profiles`.
class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    this.phone,
    this.province,
    this.city,
    this.bankName,
    this.bankAccountNumber,
    this.bankAccountName,
    this.walletBalance = 0,
    this.createdAt,
    this.updatedAt,
  });

  final String id;
  final String fullName;
  final String? phone;
  final String? province;
  final String? city;
  final String? bankName;
  final String? bankAccountNumber;
  final String? bankAccountName;

  /// Read-only: saldo dompet Rekber hanya boleh berubah melalui proses backend.
  final double walletBalance;
  final DateTime? createdAt;
  final DateTime? updatedAt;

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      id: (map['id'] as String?) ?? '',
      fullName: (map['full_name'] as String?) ?? '',
      phone: map['phone'] as String?,
      province: map['province'] as String?,
      city: map['city'] as String?,
      bankName: map['bank_name'] as String?,
      bankAccountNumber: map['bank_account_number'] as String?,
      bankAccountName: map['bank_account_name'] as String?,
      walletBalance: _parseBalance(map['wallet_balance']),
      createdAt: _parseDateTime(map['created_at']),
      updatedAt: _parseDateTime(map['updated_at']),
    );
  }

  /// Payload untuk operasi UPDATE profil di Supabase.
  /// Secara eksplisit TIDAK menyertakan `wallet_balance` agar pengguna
  /// tidak dapat memodifikasi saldonya sendiri dari sisi klien.
  Map<String, dynamic> toUpdatePayload() {
    return {
      'full_name': fullName.trim(),
      'phone': _normalizeOptional(phone),
      'province': _normalizeOptional(province),
      'city': _normalizeOptional(city),
      'bank_name': _normalizeOptional(bankName),
      'bank_account_number': _normalizeOptional(bankAccountNumber),
      'bank_account_name': _normalizeOptional(bankAccountName),
      'updated_at': DateTime.now().toUtc().toIso8601String(),
    };
  }

  UserProfile copyWith({
    String? fullName,
    String? phone,
    String? province,
    String? city,
    String? bankName,
    String? bankAccountNumber,
    String? bankAccountName,
    bool clearPhone = false,
    bool clearProvince = false,
    bool clearCity = false,
    bool clearBankName = false,
    bool clearBankAccountNumber = false,
    bool clearBankAccountName = false,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      phone: clearPhone ? null : (phone ?? this.phone),
      province: clearProvince ? null : (province ?? this.province),
      city: clearCity ? null : (city ?? this.city),
      bankName: clearBankName ? null : (bankName ?? this.bankName),
      bankAccountNumber: clearBankAccountNumber
          ? null
          : (bankAccountNumber ?? this.bankAccountNumber),
      bankAccountName: clearBankAccountName
          ? null
          : (bankAccountName ?? this.bankAccountName),
      walletBalance: walletBalance,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static double _parseBalance(dynamic value) {
    if (value == null) return 0;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value) ?? 0;
    return 0;
  }

  static DateTime? _parseDateTime(dynamic value) {
    if (value is String && value.isNotEmpty) {
      return DateTime.tryParse(value);
    }
    return null;
  }

  static String? _normalizeOptional(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }
}
