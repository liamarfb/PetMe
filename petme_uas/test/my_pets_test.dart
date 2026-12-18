import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:petme_uas/features/my_pets/data/models/my_pet.dart';
import 'package:petme_uas/features/my_pets/data/my_pets_repository.dart';
import 'package:petme_uas/features/my_pets/presentation/providers/my_pets_provider.dart';
import 'package:petme_uas/features/my_pets/presentation/screens/my_pets_screen.dart';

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
}
