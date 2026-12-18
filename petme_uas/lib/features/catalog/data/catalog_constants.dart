import '../../../core/constants/indonesia_regions.dart';
import 'pet_model.dart';

/// Daftar kategori hewan. Nilainya HARUS sama dengan yang disimpan form
/// Tambah Hewan (Anggota 3, `pet_form_screen.dart`), karena filter mencocokkan teks persis.
const petCategories = <String>[
  'Kucing',
  'Anjing',
  'Kelinci',
  'Burung',
  'Hamster',
  'Ikan',
  'Reptil',
  'Lainnya',
];

/// Daftar Provinsi -> Kota/Kabupaten bersama milik Anggota 1
/// (`lib/core/constants/indonesia_regions.dart`), dipakai juga Profil & form Hewan Saya.
const locationOptions = IndonesiaRegions.provincesWithCities;

/// Format angka jadi Rupiah, contoh 1500000 -> "Rp1.500.000".
String formatRupiah(double value) {
  final digits = value.round().toString();
  final buffer = StringBuffer();
  for (var i = 0; i < digits.length; i++) {
    final remaining = digits.length - i;
    if (i > 0 && remaining % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(digits[i]);
  }
  return 'Rp$buffer';
}

/// Teks harga untuk kartu & detail: "Gratis" kalau Rp0.
String priceLabel(Pet pet) => pet.isFree ? 'Gratis' : formatRupiah(pet.price);
