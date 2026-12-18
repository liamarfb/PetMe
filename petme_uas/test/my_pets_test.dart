import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'package:petme_uas/features/my_pets/data/models/my_pet.dart';
import 'package:petme_uas/features/my_pets/data/my_pets_repository.dart';
import 'package:petme_uas/features/my_pets/data/pet_image_service.dart';
import 'package:petme_uas/features/my_pets/domain/protected_wildlife_validator.dart';
import 'package:petme_uas/features/my_pets/presentation/providers/my_pets_provider.dart';
import 'package:petme_uas/features/my_pets/presentation/screens/my_pets_screen.dart';
import 'package:petme_uas/features/my_pets/presentation/screens/pet_form_screen.dart';

class FakeMyPetsRepository implements BaseMyPetsRepository {
  FakeMyPetsRepository({
    List<MyPet>? initialPets,
    this.fetchError,
    this.deleteError,
    this.saveError,
    this.uploadError,
    BasePetImageService? imageService,
  })  : _pets = List<MyPet>.from(initialPets ?? const []),
        _imageService = imageService;

  final List<MyPet> _pets;
  final BasePetImageService? _imageService;
  Object? fetchError;
  Object? deleteError;
  Object? saveError;
  Object? uploadError;
  PetSaveInput? lastSavedInput;
  String? lastUpdatedPetId;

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

  @override
  Future<List<String>> uploadPetImages(List<XFile> files) async {
    if (uploadError != null) {
      throw uploadError!;
    }
    if (_imageService != null) {
      return _imageService.uploadPetImages(ownerId: 'user-a', files: files);
    }
    return [
      for (var i = 0; i < files.length; i++)
        'https://example.supabase.co/storage/v1/object/public/pet-images/user-a/photo_$i.jpg',
    ];
  }

  @override
  Future<MyPet> createPet(PetSaveInput input) async {
    lastSavedInput = input;
    final uploadedUrls = await uploadPetImages(input.newImageFiles);
    if (saveError != null) {
      if (_imageService != null) {
        await _imageService.deleteUploadedImagesByUrls(
          ownerId: 'user-a',
          urls: uploadedUrls,
        );
      }
      throw saveError!;
    }
    final created = MyPet(
      id: 'pet-created-${_pets.length + 1}',
      ownerId: 'user-a',
      name: input.name,
      category: input.category,
      breed: input.breed,
      listingType: input.listingType,
      price: input.price,
      status: 'available',
      description: input.description,
      medicalInfo: input.medicalInfo,
      isVaccinated: input.isVaccinated,
      province: input.province,
      city: input.city,
      images: uploadedUrls,
    );
    _pets.insert(0, created);
    return created;
  }

  @override
  Future<MyPet> updatePet(String petId, PetSaveInput input) async {
    lastUpdatedPetId = petId;
    lastSavedInput = input;
    final uploadedUrls = await uploadPetImages(input.newImageFiles);
    if (saveError != null) {
      if (_imageService != null) {
        await _imageService.deleteUploadedImagesByUrls(
          ownerId: 'user-a',
          urls: uploadedUrls,
        );
      }
      throw saveError!;
    }
    final mergedImages = [...input.retainedImageUrls, ...uploadedUrls];
    final updated = MyPet(
      id: petId,
      ownerId: 'user-a',
      name: input.name,
      category: input.category,
      breed: input.breed,
      listingType: input.listingType,
      price: input.price,
      status: input.status ?? 'available',
      description: input.description,
      medicalInfo: input.medicalInfo,
      isVaccinated: input.isVaccinated,
      province: input.province,
      city: input.city,
      images: mergedImages,
    );
    final index = _pets.indexWhere((pet) => pet.id == petId);
    if (index != -1) {
      _pets[index] = updated;
    }
    return updated;
  }
}

class FakePetImageService implements BasePetImageService {
  FakePetImageService({
    this.uploadError,
    this.uploadedUrlsResult,
  });

  Object? uploadError;
  List<String>? uploadedUrlsResult;
  final List<String> cleanedUpUrls = [];

  @override
  Future<List<String>> uploadPetImages({
    required String ownerId,
    required List<XFile> files,
  }) async {
    if (uploadError != null) {
      throw uploadError!;
    }
    if (uploadedUrlsResult != null) {
      return uploadedUrlsResult!;
    }
    return [
      for (var i = 0; i < files.length; i++)
        'https://example.supabase.co/storage/v1/object/public/pet-images/$ownerId/new_$i.jpg',
    ];
  }

  @override
  Future<void> deleteUploadedImagesByUrls({
    required String ownerId,
    required List<String> urls,
  }) async {
    cleanedUpUrls.addAll(urls);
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

  group('PetImageService & T08-B (Compression, Upload, Cleanup)', () {
    test('compressToMax2Mb compresses progressively until <= 2 MB', () async {
      var callCount = 0;
      final service = PetImageService(
        compressFn: (path, {required quality, required minWidth, required minHeight}) async {
          callCount++;
          if (callCount == 1) {
            return Uint8List(3 * 1024 * 1024); // 3 MB -> too large
          }
          return Uint8List(1024 * 1024); // 1 MB -> valid
        },
      );

      final result = await service.compressToMax2Mb(XFile('/tmp/sample.jpg'));
      expect(callCount, 2);
      expect(result.lengthInBytes, lessThanOrEqualTo(PetImageService.maxFileSizeBytes));
    });

    test('compressToMax2Mb rejects file still exceeding 2 MB', () async {
      final service = PetImageService(
        compressFn: (path, {required quality, required minWidth, required minHeight}) async {
          return Uint8List(3 * 1024 * 1024); // Always > 2 MB
        },
      );

      expect(
        () => service.compressToMax2Mb(XFile('/tmp/huge.jpg', name: 'huge.jpg')),
        throwsA(isA<PetImageException>()),
      );
    });

    test('createPet uploads images and returns pet with public URLs', () async {
      final repo = FakeMyPetsRepository(imageService: FakePetImageService());
      final provider = MyPetsProvider(repo);

      final ok = await provider.savePet(
        input: PetSaveInput(
          name: 'Mochi',
          category: 'Kucing',
          listingType: 'adoption',
          price: 0,
          isVaccinated: true,
          province: 'Bali',
          city: 'Denpasar',
          newImageFiles: [XFile('/tmp/a.jpg'), XFile('/tmp/b.jpg')],
          isProtectedWildlifeDeclared: true,
        ),
      );

      expect(ok, isTrue);
      expect(provider.isSaving, isFalse);
      expect(provider.pets.first.images.length, 2);
      expect(
        provider.pets.first.images.first,
        contains('/pet-images/user-a/'),
      );
    });

    test('upload failure is handled cleanly in MyPetsProvider', () async {
      final repo = FakeMyPetsRepository(
        imageService: FakePetImageService(
          uploadError: const PetImageException('Gagal mengunggah foto.'),
        ),
      );
      final provider = MyPetsProvider(repo);

      final ok = await provider.savePet(
        input: PetSaveInput(
          name: 'Mochi',
          category: 'Kucing',
          listingType: 'adoption',
          price: 0,
          isVaccinated: false,
          province: 'Bali',
          city: 'Denpasar',
          newImageFiles: [XFile('/tmp/a.jpg')],
          isProtectedWildlifeDeclared: true,
        ),
      );

      expect(ok, isFalse);
      expect(provider.isSaving, isFalse);
      expect(provider.errorMessage, 'Gagal mengunggah foto.');
    });

    test('database failure after upload triggers best-effort cleanup', () async {
      final fakeImageService = FakePetImageService();
      final repo = FakeMyPetsRepository(
        imageService: fakeImageService,
        saveError: const PostgrestException(message: 'DB insert failed'),
      );
      final provider = MyPetsProvider(repo);

      final ok = await provider.savePet(
        input: PetSaveInput(
          name: 'Mochi',
          category: 'Kucing',
          listingType: 'adoption',
          price: 0,
          isVaccinated: false,
          province: 'Bali',
          city: 'Denpasar',
          newImageFiles: [XFile('/tmp/a.jpg')],
          isProtectedWildlifeDeclared: true,
        ),
      );

      expect(ok, isFalse);
      expect(fakeImageService.cleanedUpUrls.length, 1);
      expect(provider.errorMessage, contains('DB insert failed'));
    });

    test('updatePet retains existing images and appends new uploaded URLs',
        () async {
      final initial = _samplePet(id: 'pet-1', name: 'Mochi').copyWith(
        images: const ['https://example.com/old-1.jpg'],
      );
      final repo = FakeMyPetsRepository(
        initialPets: [initial],
        imageService: FakePetImageService(),
      );
      final provider = MyPetsProvider(repo);
      await provider.loadMyPets();

      final ok = await provider.savePet(
        petId: 'pet-1',
        input: PetSaveInput(
          name: 'Mochi Updated',
          category: 'Kucing',
          listingType: 'adoption',
          price: 0,
          status: 'available',
          isVaccinated: true,
          province: 'Bali',
          city: 'Denpasar',
          retainedImageUrls: const ['https://example.com/old-1.jpg'],
          newImageFiles: [XFile('/tmp/new.jpg')],
          isProtectedWildlifeDeclared: true,
        ),
      );

      expect(ok, isTrue);
      expect(provider.pets.first.images, [
        'https://example.com/old-1.jpg',
        'https://example.supabase.co/storage/v1/object/public/pet-images/user-a/new_0.jpg',
      ]);
    });
  });

  group('PetFormScreen Multi-Image (T08-B)', () {
    testWidgets('picks multiple images, previews them, and removes new image',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PetFormScreen(
            onPickImages: () async => [
              XFile('/tmp/pic1.jpg', name: 'pic1.jpg'),
              XFile('/tmp/pic2.jpg', name: 'pic2.jpg'),
            ],
          ),
        ),
      );

      await tester.ensureVisible(
        find.byKey(const Key('pet_form_pick_images_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pet_form_pick_images_button')));
      await tester.pumpAndSettle();

      expect(find.text('2 foto'), findsOneWidget);
      expect(find.byKey(const ValueKey('new_photo_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('new_photo_1')), findsOneWidget);

      await tester.tap(find.byKey(const Key('remove_new_photo_0')));
      await tester.pumpAndSettle();

      expect(find.text('1 foto'), findsOneWidget);
    });

    testWidgets(
        'edit mode displays initial images, allows removing old image and adding new image',
        (tester) async {
      PetFormData? submitted;
      final pet = MyPet(
        id: 'pet-edit-img',
        ownerId: 'user-a',
        name: 'Bobo',
        category: 'Anjing',
        listingType: 'sale',
        price: 1500000,
        status: 'available',
        isVaccinated: true,
        province: 'Jawa Barat',
        city: 'Kota Bandung',
        images: const [
          'https://example.com/old1.jpg',
          'https://example.com/old2.jpg',
        ],
      );

      await tester.pumpWidget(
        MaterialApp(
          home: PetFormScreen(
            initialPet: pet,
            onPickImages: () async => [
              XFile('/tmp/new1.jpg', name: 'new1.jpg'),
            ],
            onSubmit: (data) => submitted = data,
          ),
        ),
      );

      expect(find.text('2 foto'), findsOneWidget);
      expect(find.byKey(const ValueKey('retained_photo_0')), findsOneWidget);
      expect(find.byKey(const ValueKey('retained_photo_1')), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('remove_retained_photo_0')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('remove_retained_photo_0')));
      await tester.pumpAndSettle();

      expect(find.text('1 foto'), findsOneWidget);

      await tester.tap(find.byKey(const Key('pet_form_pick_images_button')));
      await tester.pumpAndSettle();

      expect(find.text('2 foto'), findsOneWidget);

      await tester.ensureVisible(
        find.byKey(const Key('pet_form_wildlife_declaration_checkbox')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('pet_form_wildlife_declaration_checkbox')),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('pet_form_submit_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pet_form_submit_button')));
      await tester.pumpAndSettle();

      expect(submitted, isNotNull);
      expect(submitted!.retainedImageUrls, ['https://example.com/old2.jpg']);
      expect(submitted!.newImageFiles.length, 1);
      expect(submitted!.isProtectedWildlifeDeclared, isTrue);
    });
  });

  group('ProtectedWildlifeValidator & T09', () {
    test('rejects Kukang in name and Elang in breed', () {
      final kukang = ProtectedWildlifeValidator.validateField(
        value: 'Kukang Jawa',
        fieldLabel: 'Nama hewan',
      );
      expect(kukang, isNotNull);
      expect(kukang!.matchedTerm, 'Kukang');

      final elang = ProtectedWildlifeValidator.validateField(
        value: 'Elang Bondol',
        fieldLabel: 'Ras / Breed',
      );
      expect(elang, isNotNull);
      expect(elang!.matchedTerm, 'Elang');
    });

    test('rejects Orangutan, Orang Utan, Cenderawasih, and Cendrawasih', () {
      expect(
        ProtectedWildlifeValidator.validateField(
          value: 'Orangutan Sumatera',
          fieldLabel: 'Nama hewan',
        ),
        isNotNull,
      );
      expect(
        ProtectedWildlifeValidator.validateField(
          value: 'Orang Utan Kalimantan',
          fieldLabel: 'Nama hewan',
        ),
        isNotNull,
      );
      expect(
        ProtectedWildlifeValidator.validateField(
          value: 'Burung Cenderawasih',
          fieldLabel: 'Nama hewan',
        ),
        isNotNull,
      );
      expect(
        ProtectedWildlifeValidator.validateField(
          value: 'Cendrawasih Kuning',
          fieldLabel: 'Nama hewan',
        ),
        isNotNull,
      );
    });

    test('is case-insensitive and allows normal words without false positives',
        () {
      expect(
        ProtectedWildlifeValidator.validateField(
          value: 'kOmOdO',
          fieldLabel: 'Nama hewan',
        ),
        isNotNull,
      );
      expect(
        ProtectedWildlifeValidator.validateField(
          value: 'Mochi Pelangi',
          fieldLabel: 'Nama hewan',
        ),
        isNull,
      );
      expect(
        ProtectedWildlifeValidator.validateField(
          value: 'Domestik',
          fieldLabel: 'Ras / Breed',
        ),
        isNull,
      );
    });

    testWidgets('rejects submit when declaration checkbox is unchecked',
        (tester) async {
      PetFormData? submitted;
      await tester.pumpWidget(
        MaterialApp(
          home: PetFormScreen(
            initialPet: _samplePet(id: 'pet-valid', name: 'Mochi'),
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
      expect(
        find.text(ProtectedWildlifeValidator.declarationRequiredMessage),
        findsOneWidget,
      );
    });

    testWidgets(
        'rejects submit when checkbox is checked but name contains blacklist',
        (tester) async {
      PetFormData? submitted;
      await tester.pumpWidget(
        MaterialApp(
          home: PetFormScreen(
            initialPet: _samplePet(id: 'pet-invalid', name: 'Kukang Mini'),
            onSubmit: (data) => submitted = data,
          ),
        ),
      );

      await tester.ensureVisible(
        find.byKey(const Key('pet_form_wildlife_declaration_checkbox')),
      );
      await tester.pumpAndSettle();
      await tester.tap(
        find.byKey(const Key('pet_form_wildlife_declaration_checkbox')),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(
        find.byKey(const Key('pet_form_submit_button')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('pet_form_submit_button')));
      await tester.pumpAndSettle();

      expect(submitted, isNull);
      expect(find.textContaining('Kukang'), findsWidgets);
    });

    test('provider rejects blacklisted input without calling repository',
        () async {
      final repo = FakeMyPetsRepository(imageService: FakePetImageService());
      final provider = MyPetsProvider(repo);

      final ok = await provider.savePet(
        input: const PetSaveInput(
          name: 'Tarsius',
          category: 'Lainnya',
          listingType: 'sale',
          price: 100000,
          isVaccinated: false,
          province: 'Bali',
          city: 'Kota Denpasar',
          isProtectedWildlifeDeclared: true,
        ),
      );

      expect(ok, isFalse);
      expect(provider.isSaving, isFalse);
      expect(provider.errorMessage, contains('Tarsius'));
      expect(repo.lastSavedInput, isNull);
    });

    test('provider rejects when declaration is not accepted', () async {
      final repo = FakeMyPetsRepository(imageService: FakePetImageService());
      final provider = MyPetsProvider(repo);

      final ok = await provider.savePet(
        input: const PetSaveInput(
          name: 'Mochi',
          category: 'Kucing',
          listingType: 'adoption',
          price: 0,
          isVaccinated: true,
          province: 'Bali',
          city: 'Kota Denpasar',
          isProtectedWildlifeDeclared: false,
        ),
      );

      expect(ok, isFalse);
      expect(provider.isSaving, isFalse);
      expect(
        provider.errorMessage,
        ProtectedWildlifeValidator.declarationRequiredMessage,
      );
      expect(repo.lastSavedInput, isNull);
    });

    test('repository rejects blacklisted input before uploading images',
        () async {
      final fakeImageService = FakePetImageService(
        uploadError: Exception('Should not be called'),
      );
      final repo = MyPetsRepository(imageService: fakeImageService);

      await expectLater(
        () => repo.createPet(
          PetSaveInput(
            name: 'Penyu Hijau',
            category: 'Lainnya',
            listingType: 'sale',
            price: 500000,
            isVaccinated: false,
            province: 'Bali',
            city: 'Kota Denpasar',
            newImageFiles: [XFile('/tmp/penyu.jpg')],
            isProtectedWildlifeDeclared: true,
          ),
        ),
        throwsA(isA<ProtectedWildlifeException>()),
      );
    });
  });
}
