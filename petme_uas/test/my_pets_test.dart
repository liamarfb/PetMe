import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:petme_uas/features/my_pets/data/models/my_pet.dart';
import 'package:petme_uas/features/my_pets/data/my_pets_repository.dart';
import 'package:petme_uas/features/my_pets/presentation/providers/my_pets_provider.dart';
import 'package:petme_uas/features/my_pets/presentation/screens/my_pets_screen.dart';
import 'package:petme_uas/features/my_pets/presentation/screens/pet_form_screen.dart';

class FakeMyPetsRepository implements BaseMyPetsRepository {
  FakeMyPetsRepository({
    List<MyPet>? initialPets,
    this.fetchError,
    this.deleteError,
  }) : _pets = List<MyPet>.from(initialPets ?? const []);

  final List<MyPet> _pets;
  Object? fetchError;
  Object? deleteError;

  @override
  Future<List<MyPet>> fetchMyPets() async {
    if (fetchError != null) {
      throw fetchError!;
    }
    return List<MyPet>.from(_pets);
  }

  @override
  Future<void> deletePet(String petId) async {
    if (deleteError != null) {
      throw deleteError!;
    }
    _pets.removeWhere((pet) => pet.id == petId);
  }
}

MyPet _samplePet({
  String id = 'pet-1',
  String name = 'Mochi',
  String status = 'available',
  String listingType = 'adoption',
  double price = 0,
}) {
  return MyPet(
    id: id,
    ownerId: 'user-a',
    name: name,
    category: 'Kucing',
    breed: 'Domestik',
    listingType: listingType,
    price: price,
    status: status,
    isVaccinated: true,
    province: 'Bali',
    city: 'Denpasar',
    images: const [],
  );
}

void main() {
  group('MyPet model', () {
    test('fromMap parses pets table columns including images', () {
      final pet = MyPet.fromMap({
        'id': 'pet-101',
        'owner_id': 'owner-1',
        'name': 'Bobo',
        'category': 'Anjing',
        'breed': 'Poodle',
        'listing_type': 'sale',
        'price': 1500000,
        'status': 'reserved',
        'description': 'Sehat dan aktif',
        'medical_info': 'Sudah vaksin lengkap',
        'is_vaccinated': true,
        'province': 'Jawa Barat',
        'city': 'Bandung',
        'images': ['https://example.com/bobo.jpg'],
      });

      expect(pet.id, 'pet-101');
      expect(pet.ownerId, 'owner-1');
      expect(pet.name, 'Bobo');
      expect(pet.listingType, 'sale');
      expect(pet.price, 1500000.0);
      expect(pet.status, 'reserved');
      expect(pet.isVaccinated, isTrue);
      expect(pet.images, ['https://example.com/bobo.jpg']);
    });
  });

  group('MyPetsProvider', () {
    test('loadMyPets populates pets on success', () async {
      final repo = FakeMyPetsRepository(
        initialPets: [_samplePet(id: 'pet-1', name: 'Mochi')],
      );
      final provider = MyPetsProvider(repo);

      final result = await provider.loadMyPets();

      expect(result, isTrue);
      expect(provider.pets.length, 1);
      expect(provider.pets.first.name, 'Mochi');
      expect(provider.errorMessage, isNull);
    });

    test('loadMyPets sets errorMessage on SocketException', () async {
      final repo = FakeMyPetsRepository(
        fetchError: const SocketException('No internet'),
      );
      final provider = MyPetsProvider(repo);

      final result = await provider.loadMyPets();

      expect(result, isFalse);
      expect(provider.pets, isEmpty);
      expect(provider.errorMessage, contains('koneksi internet'));
    });

    test('deletePet removes pet on success', () async {
      final repo = FakeMyPetsRepository(
        initialPets: [
          _samplePet(id: 'pet-1', name: 'Mochi'),
          _samplePet(id: 'pet-2', name: 'Kiko'),
        ],
      );
      final provider = MyPetsProvider(repo);
      await provider.loadMyPets();

      final deleted = await provider.deletePet('pet-1');

      expect(deleted, isTrue);
      expect(provider.pets.length, 1);
      expect(provider.pets.first.id, 'pet-2');
    });

    test('deletePet keeps pet and sets errorMessage when RLS denies', () async {
      final repo = FakeMyPetsRepository(
        initialPets: [_samplePet(id: 'pet-1', name: 'Mochi')],
        deleteError: const PostgrestException(
          message: 'new row violates row-level security policy',
        ),
      );
      final provider = MyPetsProvider(repo);
      await provider.loadMyPets();

      final deleted = await provider.deletePet('pet-1');

      expect(deleted, isFalse);
      expect(provider.pets.length, 1);
      expect(provider.errorMessage, contains('Gagal menghapus listing'));
    });
  });

  group('MyPetsScreen widget', () {
    testWidgets('shows empty state when user has no pets', (tester) async {
      final repo = FakeMyPetsRepository(initialPets: const []);
      final provider = MyPetsProvider(repo);

      await tester.pumpWidget(
        ChangeNotifierProvider<MyPetsProvider>.value(
          value: provider,
          child: const MaterialApp(home: MyPetsScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Belum Ada Hewan Terdaftar'), findsOneWidget);
    });

    testWidgets('shows status badges, triggers edit callback and delete dialog',
        (tester) async {
      MyPet? editedPet;
      final repo = FakeMyPetsRepository(
        initialPets: [
          _samplePet(id: 'pet-1', name: 'Mochi', status: 'available'),
          _samplePet(
            id: 'pet-2',
            name: 'Bobo',
            status: 'sold',
            listingType: 'sale',
            price: 500000,
          ),
        ],
      );
      final provider = MyPetsProvider(repo);

      await tester.pumpWidget(
        ChangeNotifierProvider<MyPetsProvider>.value(
          value: provider,
          child: MaterialApp(
            home: MyPetsScreen(
              onEditPet: (pet) => editedPet = pet,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Mochi'), findsOneWidget);
      expect(find.text('Tersedia'), findsOneWidget);
      expect(find.text('Bobo'), findsOneWidget);
      expect(find.text('Terjual'), findsOneWidget);

      await tester.tap(find.text('Edit').first);
      await tester.pump();
      expect(editedPet?.id, 'pet-1');

      await tester.tap(find.text('Hapus').first);
      await tester.pumpAndSettle();
      expect(find.text('Hapus Listing Hewan?'), findsOneWidget);

      await tester.tap(find.widgetWithText(ElevatedButton, 'Hapus').last);
      await tester.pumpAndSettle();
      expect(find.text('Mochi'), findsNothing);
    });
  });

  group('PetFormScreen (T08-A)', () {
    testWidgets('opens in add mode without status dropdown', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PetFormScreen(),
        ),
      );

      expect(find.text('Tambah Hewan'), findsOneWidget);
      expect(find.text('Simpan Hewan'), findsOneWidget);
      expect(find.byKey(const Key('pet_form_status_dropdown')), findsNothing);
    });

    testWidgets('opens in edit mode and pre-fills initial MyPet data',
        (tester) async {
      final pet = MyPet(
        id: 'pet-edit-1',
        ownerId: 'user-a',
        name: 'Bobo',
        category: 'Anjing',
        breed: 'Poodle',
        listingType: 'sale',
        price: 1500000,
        status: 'reserved',
        description: 'Sehat dan aktif',
        medicalInfo: 'Sudah vaksin lengkap',
        isVaccinated: true,
        province: 'Jawa Barat',
        city: 'Kota Bandung',
        images: const [],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PetFormScreen(initialPet: pet),
        ),
      );

      expect(find.text('Edit Hewan'), findsOneWidget);
      expect(find.text('Simpan Perubahan'), findsOneWidget);
      expect(find.text('Bobo'), findsOneWidget);
      expect(find.text('Anjing'), findsOneWidget);
      expect(find.text('Poodle'), findsOneWidget);
      expect(find.text('1500000'), findsOneWidget);
      expect(find.text('Jawa Barat'), findsOneWidget);
      expect(find.text('Kota Bandung'), findsOneWidget);
      expect(find.text('Dipesan'), findsOneWidget);
      expect(find.text('Sudah vaksin lengkap'), findsOneWidget);
      expect(find.text('Sehat dan aktif'), findsOneWidget);
    });

    testWidgets('validates required fields in Indonesian', (tester) async {
      PetFormData? submitted;

      await tester.pumpWidget(
        MaterialApp(
          home: PetFormScreen(
            onSubmit: (data) => submitted = data,
          ),
        ),
      );

      await tester.ensureVisible(
        find.byKey(const Key('pet_form_submit_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pet_form_submit_button')));
      await tester.pumpAndSettle();

      expect(submitted, isNull);
      expect(find.text('Nama hewan wajib diisi.'), findsOneWidget);
      expect(find.text('Kategori wajib diisi.'), findsOneWidget);
      expect(find.text('Provinsi wajib diisi.'), findsOneWidget);
      expect(find.text('Kota / Kabupaten wajib diisi.'), findsOneWidget);
    });

    testWidgets('validates negative price', (tester) async {
      PetFormData? submitted;

      await tester.pumpWidget(
        MaterialApp(
          home: PetFormScreen(
            onSubmit: (data) => submitted = data,
          ),
        ),
      );

      await tester.enterText(
        find.byKey(const Key('pet_form_price_field')),
        '-5000',
      );
      final scrollView = find.byKey(
  const Key('pet_form_scroll_view'),
);

    await tester.drag(
      scrollView,
      const Offset(0, -600),
    );
    await tester.pumpAndSettle();

    final submitButton = find.byKey(
      const Key('pet_form_submit_button'),
    );

      await tester.ensureVisible(submitButton);
      await tester.pumpAndSettle();

      await tester.tap(submitButton);
      await tester.pumpAndSettle();

      expect(submitted, isNull);
      expect(find.text('Harga tidak boleh negatif.'), findsOneWidget);
    });

    testWidgets('allows selecting province and city, and resets city on province change',
        (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: PetFormScreen(),
        ),
      );

      await tester.ensureVisible(
        find.byKey(const Key('pet_form_province_dropdown')),
      );
      await tester.pumpAndSettle();

      // Select Bali -> Denpasar
      await tester.tap(find.byKey(const Key('pet_form_province_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Bali').last);
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('pet_form_city_dropdown_Bali')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Kota Denpasar').last);
      await tester.pumpAndSettle();

      expect(find.text('Kota Denpasar'), findsOneWidget);

      // Change province to Jawa Barat -> Denpasar should be reset
      await tester.tap(find.byKey(const Key('pet_form_province_dropdown')));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Jawa Barat').last);
      await tester.pumpAndSettle();

      expect(find.text('Kota Denpasar'), findsNothing);
      expect(find.text('Pilih kota / kabupaten'), findsOneWidget);
    });
  });
}
