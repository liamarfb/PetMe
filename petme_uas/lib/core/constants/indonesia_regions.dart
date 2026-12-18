/// Daftar provinsi dan kota/kabupaten di Indonesia untuk kebutuhan dropdown
/// lokasi pada halaman Profil, Katalog (Anggota 2), dan Listing Hewan (Anggota 3).
class IndonesiaRegions {
  IndonesiaRegions._();

  static const Map<String, List<String>> provincesWithCities = {
    'Bali': [
      'Kota Denpasar',
      'Kab. Badung',
      'Kab. Bangli',
      'Kab. Buleleng',
      'Kab. Gianyar',
      'Kab. Jembrana',
      'Kab. Karangasem',
      'Kab. Klungkung',
      'Kab. Tabanan',
    ],
    'DKI Jakarta': [
      'Jakarta Pusat',
      'Jakarta Barat',
      'Jakarta Selatan',
      'Jakarta Timur',
      'Jakarta Utara',
      'Kepulauan Seribu',
    ],
    'Jawa Barat': [
      'Kota Bandung',
      'Kab. Bandung',
      'Kota Bekasi',
      'Kab. Bekasi',
      'Kota Bogor',
      'Kab. Bogor',
      'Kota Cimahi',
      'Kota Cirebon',
      'Kota Depok',
      'Kab. Karawang',
      'Kota Sukabumi',
      'Kota Tasikmalaya',
    ],
    'Banten': [
      'Kota Serang',
      'Kota Cilegon',
      'Kota Tangerang',
      'Kota Tangerang Selatan',
      'Kab. Tangerang',
      'Kab. Lebak',
      'Kab. Pandeglang',
    ],
    'Jawa Tengah': [
      'Kota Semarang',
      'Kota Surakarta',
      'Kota Magelang',
      'Kota Pekalongan',
      'Kota Salatiga',
      'Kota Tegal',
      'Kab. Banyumas',
      'Kab. Cilacap',
      'Kab. Klaten',
      'Kab. Kudus',
    ],
    'DI Yogyakarta': [
      'Kota Yogyakarta',
      'Kab. Bantul',
      'Kab. Gunungkidul',
      'Kab. Kulon Progo',
      'Kab. Sleman',
    ],
    'Jawa Timur': [
      'Kota Surabaya',
      'Kota Malang',
      'Kab. Malang',
      'Kab. Sidoarjo',
      'Kab. Gresik',
      'Kota Batu',
      'Kota Kediri',
      'Kota Madiun',
      'Kab. Banyuwangi',
      'Kab. Jember',
    ],
    'Nusa Tenggara Barat': [
      'Kota Mataram',
      'Kota Bima',
      'Kab. Lombok Barat',
      'Kab. Lombok Tengah',
      'Kab. Lombok Timur',
      'Kab. Lombok Utara',
      'Kab. Sumbawa',
    ],
    'Nusa Tenggara Timur': [
      'Kota Kupang',
      'Kab. Ende',
      'Kab. Flores Timur',
      'Kab. Manggarai Barat',
      'Kab. Sikka',
    ],
    'Sumatera Utara': [
      'Kota Medan',
      'Kota Binjai',
      'Kota Pematangsiantar',
      'Kota Tebing Tinggi',
      'Kab. Deli Serdang',
      'Kab. Karo',
    ],
    'Sumatera Barat': [
      'Kota Padang',
      'Kota Bukittinggi',
      'Kota Payakumbuh',
      'Kota Pariaman',
      'Kab. Agam',
    ],
    'Riau': [
      'Kota Pekanbaru',
      'Kota Dumai',
      'Kab. Kampar',
      'Kab. Siak',
    ],
    'Sumatera Selatan': [
      'Kota Palembang',
      'Kota Lubuklinggau',
      'Kota Prabumulih',
      'Kab. Banyuasin',
    ],
    'Lampung': [
      'Kota Bandar Lampung',
      'Kota Metro',
      'Kab. Lampung Selatan',
      'Kab. Pesawaran',
    ],
    'Kalimantan Selatan': [
      'Kota Banjarmasin',
      'Kota Banjarbaru',
      'Kab. Banjar',
    ],
    'Kalimantan Timur': [
      'Kota Samarinda',
      'Kota Balikpapan',
      'Kota Bontang',
      'Kab. Kutai Kartanegara',
    ],
    'Sulawesi Selatan': [
      'Kota Makassar',
      'Kota Parepare',
      'Kota Palopo',
      'Kab. Gowa',
      'Kab. Maros',
    ],
    'Sulawesi Utara': [
      'Kota Manado',
      'Kota Bitung',
      'Kota Tomohon',
      'Kab. Minahasa',
    ],
    'Papua': [
      'Kota Jayapura',
      'Kab. Jayapura',
      'Kab. Biak Numfor',
    ],
  };

  static List<String> get provinces =>
      provincesWithCities.keys.toList(growable: false);

  static List<String> citiesForProvince(String? province) {
    if (province == null) return const [];
    return provincesWithCities[province] ?? const [];
  }

  static bool isValidProvince(String? province) {
    if (province == null) return false;
    return provincesWithCities.containsKey(province);
  }

  static bool isValidCity(String? province, String? city) {
    if (province == null || city == null) return false;
    final cities = provincesWithCities[province];
    return cities != null && cities.contains(city);
  }
}
