/// Hasil temuan pelanggaran satwa dilindungi pada suatu field input.
class ProtectedWildlifeViolation {
  const ProtectedWildlifeViolation({
    required this.fieldLabel,
    required this.matchedTerm,
  });

  final String fieldLabel;
  final String matchedTerm;

  String get message =>
      '$fieldLabel mengandung kata terlarang "$matchedTerm" (satwa dilindungi).';
}

/// Exception yang dilempar saat input melanggar aturan satwa dilindungi
/// atau pernyataan deklarasi belum disetujui.
class ProtectedWildlifeException implements Exception {
  const ProtectedWildlifeException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Validator terpusat untuk hard-rule pemblokiran satwa dilindungi (T09).
class ProtectedWildlifeValidator {
  ProtectedWildlifeValidator._();

  static const String declarationText =
      'Saya menyatakan bahwa hewan ini bukan termasuk satwa dilindungi dan tidak dilarang untuk diperjualbelikan atau diadopsikan.';

  static const String declarationRequiredMessage =
      'Anda wajib menyetujui pernyataan ini sebelum menyimpan listing.';

  /// Daftar istilah satwa dilindungi beserta variasi penulisan yang relevan.
  static const List<({String pattern, String displayName})> _blacklistEntries = [
    (pattern: 'kukang', displayName: 'Kukang'),
    (pattern: 'owa', displayName: 'Owa'),
    (pattern: 'orangutan', displayName: 'Orangutan'),
    (pattern: 'orang utan', displayName: 'Orang Utan'),
    (pattern: 'elang', displayName: 'Elang'),
    (pattern: 'trenggiling', displayName: 'Trenggiling'),
    (pattern: 'penyu', displayName: 'Penyu'),
    (pattern: 'komodo', displayName: 'Komodo'),
    (pattern: 'kasuari', displayName: 'Kasuari'),
    (pattern: 'cenderawasih', displayName: 'Cenderawasih'),
    (pattern: 'cendrawasih', displayName: 'Cendrawasih'),
    (pattern: 'tarsius', displayName: 'Tarsius'),
  ];

  /// Menormalisasi teks: huruf kecil, menghapus tanda baca menjadi spasi,
  /// dan merapikan spasi berlebih.
  static String normalize(String input) {
    return input
        .toLowerCase()
        .replaceAll(RegExp(r'[^a-z0-9\s]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Memeriksa satu field (`name` atau `breed`) terhadap blacklist satwa dilindungi.
  /// Menggunakan pencocokan kata/frasa utuh agar tidak terjadi false positive substring.
  static ProtectedWildlifeViolation? validateField({
    required String? value,
    required String fieldLabel,
  }) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    final normalized = normalize(value);
    if (normalized.isEmpty) {
      return null;
    }

    for (final entry in _blacklistEntries) {
      final regex = RegExp('\\b${RegExp.escape(entry.pattern)}\\b');
      if (regex.hasMatch(normalized)) {
        return ProtectedWildlifeViolation(
          fieldLabel: fieldLabel,
          matchedTerm: entry.displayName,
        );
      }
    }

    return null;
  }

  /// Memvalidasi seluruh input listing (nama, ras, dan persetujuan deklarasi).
  /// Melempar [ProtectedWildlifeException] jika ada pelanggaran.
  static void validateOrThrow({
    required String name,
    String? breed,
    required bool isDeclarationAccepted,
  }) {
    final nameViolation = validateField(
      value: name,
      fieldLabel: 'Nama hewan',
    );
    if (nameViolation != null) {
      throw ProtectedWildlifeException(nameViolation.message);
    }

    final breedViolation = validateField(
      value: breed,
      fieldLabel: 'Ras / Breed',
    );
    if (breedViolation != null) {
      throw ProtectedWildlifeException(breedViolation.message);
    }

    if (!isDeclarationAccepted) {
      throw const ProtectedWildlifeException(declarationRequiredMessage);
    }
  }
}
