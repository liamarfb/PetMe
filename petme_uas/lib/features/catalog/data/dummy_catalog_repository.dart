import 'catalog_repository.dart';
import 'pet_model.dart';
import 'pet_query.dart';
import 'sample_photos.dart';

/// Mode data untuk mencoba semua kondisi layar tanpa Supabase.
enum DemoMode { normal, empty, offline }

/// Repository berisi data contoh. Dipakai sebelum Supabase siap (T01),
/// dan untuk unit test. Bisa dipaksa kosong / offline lewat [mode].
class DummyCatalogRepository implements CatalogRepository {
  DummyCatalogRepository({
    this.delay = const Duration(milliseconds: 700),
    this.mode = DemoMode.normal,
  });

  /// Jeda buatan supaya tampilan loading kelihatan.
  final Duration delay;
  DemoMode mode;

  @override
  Future<List<Pet>> fetchPets(PetQuery query) async {
    await Future<void>.delayed(delay);
    _throwIfOffline();
    if (mode == DemoMode.empty) {
      return [];
    }
    return samplePets.where(query.matches).toList();
  }

  @override
  Future<Pet> fetchPetDetail(String id) async {
    await Future<void>.delayed(delay);
    _throwIfOffline();
    for (final pet in samplePets) {
      if (pet.id == id) {
        return pet;
      }
    }
    throw const CatalogException('Hewan ini sudah tidak tersedia.');
  }

  void _throwIfOffline() {
    if (mode == DemoMode.offline) {
      throw const CatalogException(
        'Gagal memuat data. Cek koneksi internetmu, lalu coba lagi.',
        isNetwork: true,
      );
    }
  }
}

/// Data contoh. Bentuknya sama dengan baris tabel `pets`.
final samplePets = <Pet>[
  const Pet(
    id: 'pet-1',
    ownerId: 'user-wayan',
    ownerName: 'Wayan',
    name: 'Milo',
    category: 'Kucing',
    breed: 'Kucing kampung oranye',
    listingType: ListingType.adoption,
    price: 0,
    province: 'Bali',
    city: 'Kab. Gianyar',
    isVaccinated: true,
    medicalInfo: 'Sehat, rutin obat cacing tiap 3 bulan.',
    description:
        'Jinak dan suka tidur di pangkuan. Cocok untuk rumah dengan anak.',
    imageUrls: [photoMilo1, photoMilo2],
  ),
  const Pet(
    id: 'pet-2',
    ownerId: 'user-made',
    ownerName: 'Made',
    name: 'Bruno',
    category: 'Anjing',
    breed: 'Labrador Retriever',
    listingType: ListingType.sale,
    price: 1500000,
    province: 'Bali',
    city: 'Kota Denpasar',
    isVaccinated: true,
    medicalInfo: 'Vaksin lengkap, buku vaksin tersedia.',
    description: 'Umur 4 bulan, aktif, sudah bisa duduk saat dipanggil.',
    imageUrls: [photoBruno1],
  ),
  const Pet(
    id: 'pet-3',
    ownerId: 'user-komang',
    ownerName: 'Komang',
    name: 'Kiki',
    category: 'Kelinci',
    breed: 'Kelinci lokal',
    listingType: ListingType.sale,
    price: 250000,
    province: 'Bali',
    city: 'Kab. Buleleng',
    description: 'Telinga turun, makan sayur dan pelet.',
    imageUrls: [photoKiki1],
  ),
  const Pet(
    id: 'pet-4',
    ownerId: 'user-ketut',
    ownerName: 'Ketut',
    name: 'Luna',
    category: 'Kucing',
    breed: 'Kucing kampung tabby',
    listingType: ListingType.adoption,
    price: 50000,
    province: 'Bali',
    city: 'Kab. Badung',
    isVaccinated: true,
    medicalInfo: 'Biaya Rp50.000 untuk pengganti pakan dan pasir.',
    description: 'Bulu panjang, perlu disisir dua kali seminggu.',
    imageUrls: [photoLuna1],
  ),
  const Pet(
    id: 'pet-5',
    ownerId: 'user-putu',
    ownerName: 'Putu',
    name: 'Coco',
    category: 'Burung',
    breed: 'Lovebird',
    listingType: ListingType.sale,
    price: 175000,
    province: 'Bali',
    city: 'Kab. Tabanan',
    description: 'Sepasang, sudah jinak dan sering berkicau pagi hari.',
    imageUrls: [photoCoco1],
  ),
  const Pet(
    id: 'pet-6',
    ownerId: 'user-gede',
    ownerName: 'Gede',
    name: 'Mochi',
    category: 'Hamster',
    breed: 'Syrian',
    listingType: ListingType.adoption,
    price: 0,
    province: 'Bali',
    city: 'Kab. Gianyar',
    description: 'Lengkap dengan kandang kecil dan roda.',
    imageUrls: [photoMochi1],
  ),
  const Pet(
    id: 'pet-7',
    ownerId: 'user-ayu',
    ownerName: 'Ayu',
    name: 'Rocky',
    category: 'Anjing',
    breed: 'Anjing kampung',
    listingType: ListingType.adoption,
    price: 0,
    province: 'Jawa Timur',
    city: 'Kota Malang',
    isVaccinated: true,
    medicalInfo: 'Sudah steril, vaksin rabies Mei lalu.',
    description: 'Penjaga rumah yang setia, ramah ke orang baru.',
    imageUrls: [photoRocky1],
  ),
  const Pet(
    id: 'pet-8',
    ownerId: 'user-dewa',
    ownerName: 'Dewa',
    name: 'Nemo',
    category: 'Ikan',
    breed: 'Mas koki',
    listingType: ListingType.sale,
    price: 85000,
    province: 'Bali',
    city: 'Kota Denpasar',
    description: 'Oranye cerah dan rakus makan. Sepasang dengan anaknya.',
    imageUrls: [photoNemo1],
  ),
  const Pet(
    id: 'pet-10',
    ownerId: 'user-ketut',
    ownerName: 'Ketut',
    name: 'Bos',
    category: 'Kucing',
    breed: 'Kucing kampung',
    listingType: ListingType.sale,
    price: 350000,
    province: 'Bali',
    city: 'Kab. Badung',
    isVaccinated: true,
    medicalInfo: 'Vaksin tricat lengkap\nSudah steril',
    description: 'Percaya diri dan suka minta perhatian. Sudah terbiasa pakai pasir.',
    imageUrls: [photoBos1],
  ),
  const Pet(
    id: 'pet-11',
    ownerId: 'user-wayan',
    ownerName: 'Wayan',
    name: 'Kembar Susu',
    category: 'Kucing',
    breed: 'Kucing kampung (sepasang)',
    listingType: ListingType.adoption,
    price: 0,
    province: 'Bali',
    city: 'Kota Denpasar',
    isVaccinated: false,
    medicalInfo: 'Umur 3 bulan, belum vaksin\nSudah obat cacing',
    description: 'Sepasang saudara yang tidak bisa dipisah. Diadopsi berdua ya.',
    imageUrls: [photoKembar1],
  ),
  const Pet(
    id: 'pet-12',
    ownerId: 'user-putu',
    ownerName: 'Putu',
    name: 'Ubi',
    category: 'Kucing',
    breed: 'Scottish Fold',
    listingType: ListingType.sale,
    price: 2500000,
    province: 'Bali',
    city: 'Kab. Gianyar',
    isVaccinated: true,
    medicalInfo: 'Vaksin lengkap, buku vaksin tersedia\nCek jantung rutin',
    description: 'Gembul, kalem, dan suka ngemil. Cocok untuk apartemen.',
    imageUrls: [photoUbi1],
  ),
  const Pet(
    id: 'pet-13',
    ownerId: 'user-komang',
    ownerName: 'Komang',
    name: 'Jelaga',
    category: 'Kucing',
    breed: 'Kucing kampung hitam',
    listingType: ListingType.adoption,
    price: 0,
    province: 'Bali',
    city: 'Kab. Buleleng',
    isVaccinated: true,
    medicalInfo: 'Vaksin rabies\nSudah steril',
    description: 'Mukanya galak, aslinya manja. Suka tidur di sofa.',
    imageUrls: [photoJelaga1],
  ),
  const Pet(
    id: 'pet-14',
    ownerId: 'user-made',
    ownerName: 'Made',
    name: 'Sosis',
    category: 'Anjing',
    breed: 'Dachshund',
    listingType: ListingType.sale,
    price: 1800000,
    province: 'Bali',
    city: 'Kab. Tabanan',
    isVaccinated: true,
    medicalInfo: 'Vaksin lengkap\nRutin grooming',
    description: 'Pintar, sedikit drama, dan setia menunggu di pintu.',
    imageUrls: [photoSosis1],
  ),
  const Pet(
    id: 'pet-15',
    ownerId: 'user-gede',
    ownerName: 'Gede',
    name: 'Bima',
    category: 'Anjing',
    breed: 'Siberian Husky',
    listingType: ListingType.sale,
    price: 3500000,
    province: 'Bali',
    city: 'Kab. Badung',
    isVaccinated: true,
    medicalInfo: 'Vaksin lengkap\nPerlu ruangan sejuk',
    description: 'Energik dan suka diajak jalan malam. Butuh halaman luas.',
    imageUrls: [photoBima1],
  ),
  const Pet(
    id: 'pet-16',
    ownerId: 'user-putu',
    ownerName: 'Putu',
    name: 'Gupi',
    category: 'Ikan',
    breed: 'Guppy',
    listingType: ListingType.sale,
    price: 25000,
    province: 'Bali',
    city: 'Kab. Gianyar',
    medicalInfo: 'Sehat, sudah karantina 1 minggu',
    description: 'Warnanya berkilau kalau kena lampu akuarium. Cocok untuk pemula.',
    imageUrls: [photoGupi1],
  ),
  // Sengaja berstatus 'reserved': TIDAK boleh muncul di katalog (US01).
  const Pet(
    id: 'pet-9',
    ownerId: 'user-made',
    ownerName: 'Made',
    name: 'Oyen',
    category: 'Kucing',
    breed: 'Kucing kampung',
    listingType: ListingType.sale,
    price: 300000,
    status: 'reserved',
    province: 'Bali',
    city: 'Kota Denpasar',
  ),
];
