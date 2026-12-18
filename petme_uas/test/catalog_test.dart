import 'package:flutter_test/flutter_test.dart';
import 'package:petme_uas/features/catalog/data/catalog_constants.dart';
import 'package:petme_uas/features/catalog/data/dummy_catalog_repository.dart';
import 'package:petme_uas/features/catalog/data/pet_model.dart';
import 'package:petme_uas/features/catalog/data/pet_query.dart';
import 'package:petme_uas/features/catalog/data/wishlist_repository.dart';
import 'package:petme_uas/features/catalog/providers/catalog_provider.dart';
import 'package:petme_uas/features/catalog/providers/wishlist_provider.dart';

const _cat = Pet(
  id: 'a',
  ownerId: 'u1',
  name: 'Milo',
  category: 'Kucing',
  breed: 'Persia',
  listingType: ListingType.adoption,
  price: 0,
  province: 'Bali',
  city: 'Gianyar',
);

const _dog = Pet(
  id: 'b',
  ownerId: 'u2',
  name: 'Bruno',
  category: 'Anjing',
  breed: 'Golden Retriever',
  listingType: ListingType.sale,
  price: 1500000,
  province: 'Bali',
  city: 'Denpasar',
);

/// Repository wishlist yang selalu gagal, untuk menguji pembatalan (rollback).
class _FailingWishlistRepository implements WishlistRepository {
  @override
  Future<void> add(String petId) async => throw Exception('server mati');

  @override
  Future<List<Pet>> fetchFavorites() async => [];

  @override
  Future<void> remove(String petId) async => throw Exception('server mati');
}

void main() {
  group('Harga (T05)', () {
    test('parsePriceInput membaca titik ribuan dan teks Rp', () {
      expect(parsePriceInput('250.000'), 250000);
      expect(parsePriceInput('Rp 50000'), 50000);
      expect(parsePriceInput(''), isNull);
      expect(parsePriceInput('abc'), isNull);
    });

    test('validatePriceRange menolak minimum di atas maksimum', () {
      expect(validatePriceRange(500000, 100000), isNotNull);
      expect(validatePriceRange(100000, 500000), isNull);
      expect(validatePriceRange(null, 500000), isNull);
    });

    test('formatRupiah memakai titik ribuan', () {
      expect(formatRupiah(1500000), 'Rp1.500.000');
      expect(formatRupiah(85000), 'Rp85.000');
      expect(formatRupiah(500), 'Rp500');
    });
  });

  group('Pencarian & filter (T05, US02)', () {
    test('pencarian tidak peduli huruf besar/kecil: "kucing" = "Kucing"', () {
      // Cari berdasarkan ras.
      expect(const PetQuery(keyword: 'persia').matches(_cat), isTrue);
      expect(const PetQuery(keyword: 'PERSIA').matches(_cat), isTrue);
      // Cari berdasarkan nama.
      expect(const PetQuery(keyword: 'milo').matches(_cat), isTrue);
      expect(const PetQuery(keyword: 'kukang').matches(_cat), isFalse);
    });

    test('kombinasi kategori + tipe + kota harus cocok semua (US02-AC1)', () {
      const query = PetQuery(
        category: 'Kucing',
        listingType: ListingType.adoption,
        province: 'Bali',
        city: 'Gianyar',
      );
      expect(query.matches(_cat), isTrue);
      expect(query.matches(_dog), isFalse);
      expect(query.copyWith(city: 'Badung').matches(_cat), isFalse);
    });

    test('boleh pilih lebih dari satu kategori (Kucing + Anjing)', () {
      const both = PetQuery(categories: {'Kucing', 'Anjing'});
      expect(both.matches(_cat), isTrue);
      expect(both.matches(_dog), isTrue);
      expect(const PetQuery(categories: {'Burung'}).matches(_cat), isFalse);
      // Menghapus kategori mengosongkan pilihan ganda juga.
      expect(both.copyWith(category: null).selectedCategories, isEmpty);
    });

        test('rentang harga menyaring hewan dijual', () {
      const query = PetQuery(minPrice: 100000, maxPrice: 1000000);
      expect(query.matches(_dog), isFalse);
      expect(query.copyWith(maxPrice: 2000000).matches(_dog), isTrue);
    });

    test('hewan yang bukan available tidak pernah tampil', () {
      const reserved = Pet(
        id: 'c',
        ownerId: 'u1',
        name: 'Oyen',
        category: 'Kucing',
        listingType: ListingType.sale,
        price: 300000,
        status: 'reserved',
        province: 'Bali',
        city: 'Denpasar',
      );
      expect(PetQuery.empty.matches(reserved), isFalse);
    });

    test('copyWith(null) menghapus filter', () {
      const query = PetQuery(category: 'Kucing');
      expect(query.copyWith(category: null).category, isNull);
      expect(query.copyWith(keyword: 'x').category, 'Kucing');
    });
  });

  group('CatalogProvider (T04, US01)', () {
    test('memuat data contoh tanpa hewan reserved', () async {
      final provider = CatalogProvider(DummyCatalogRepository(delay: Duration.zero));
      await provider.loadPets();
      expect(provider.status, LoadStatus.loaded);
      expect(provider.pets, isNotEmpty);
      expect(provider.pets.any((pet) => pet.status != 'available'), isFalse);
    });

    test('database kosong -> isEmpty, bukan karena pencarian (US01-AC2)', () async {
      final provider = CatalogProvider(
        DummyCatalogRepository(delay: Duration.zero, mode: DemoMode.empty),
      );
      await provider.loadPets();
      expect(provider.isEmpty, isTrue);
      expect(provider.isEmptyBecauseOfSearch, isFalse);
    });

    test('offline -> status error dengan pesan jaringan (US01-AC3)', () async {
      final provider = CatalogProvider(
        DummyCatalogRepository(delay: Duration.zero, mode: DemoMode.offline),
      );
      await provider.loadPets();
      expect(provider.hasError, isTrue);
      expect(provider.isNetworkError, isTrue);
      expect(provider.errorMessage, isNotNull);
    });

    test('filter tanpa hasil -> isEmptyBecauseOfSearch (US02-AC2)', () async {
      final provider = CatalogProvider(DummyCatalogRepository(delay: Duration.zero));
      provider.applyFilters(const PetQuery(category: 'Reptil'));
      await provider.loadPets();
      expect(provider.isEmptyBecauseOfSearch, isTrue);
    });
  });

  group('WishlistProvider (T06, US07)', () {
    test('toggle menambah lalu menghapus favorit', () async {
      final provider = WishlistProvider(DummyWishlistRepository(delay: Duration.zero));
      expect(await provider.toggle(_cat), isTrue);
      expect(provider.isFavorite(_cat.id), isTrue);
      expect(await provider.toggle(_cat), isFalse);
      expect(provider.isFavorite(_cat.id), isFalse);
    });

    test('kalau server gagal, ikon hati kembali seperti semula', () async {
      final provider = WishlistProvider(_FailingWishlistRepository());
      await expectLater(provider.toggle(_cat), throwsException);
      expect(provider.isFavorite(_cat.id), isFalse);
    });
  });
}
