import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../domain/protected_wildlife_validator.dart';
import 'models/my_pet.dart';
import 'pet_image_service.dart';

/// Input data untuk menyimpan (tambah/edit) listing hewan ke tabel `public.pets`.
class PetSaveInput {
  const PetSaveInput({
    required this.name,
    required this.category,
    this.breed,
    required this.listingType,
    required this.price,
    this.description,
    this.medicalInfo,
    required this.isVaccinated,
    required this.province,
    required this.city,
    this.status,
    this.retainedImageUrls = const [],
    this.newImageFiles = const [],
    this.isProtectedWildlifeDeclared = false,
  });

  final String name;
  final String category;
  final String? breed;
  final String listingType; // 'adoption' | 'sale'
  final double price;
  final String? description;
  final String? medicalInfo;
  final bool isVaccinated;
  final String province;
  final String city;
  final String? status; // 'available' | 'reserved' | 'adopted' | 'sold'
  final List<String> retainedImageUrls;
  final List<XFile> newImageFiles;
  final bool isProtectedWildlifeDeclared;
}

/// Kontrak abstrak untuk mengakses dan mengelola listing hewan milik pengguna.
abstract class BaseMyPetsRepository {
  Future<List<MyPet>> fetchMyPets();

  Future<void> deletePet(String petId);

  Future<List<String>> uploadPetImages(List<XFile> files);

  Future<MyPet> createPet(PetSaveInput input);

  Future<MyPet> updatePet(String petId, PetSaveInput input);
}

/// Implementasi repository Hewan Saya menggunakan Supabase PostgREST dan Storage.
/// Seluruh query difilter berdasarkan `owner_id` milik `auth.uid()` saat ini
/// dan dilindungi kebijakan RLS pada tabel `public.pets`.
class MyPetsRepository implements BaseMyPetsRepository {
  MyPetsRepository({
    SupabaseClient? supabaseClient,
    BasePetImageService? imageService,
  })  : _client = supabaseClient,
        _imageService =
            imageService ?? PetImageService(supabaseClient: supabaseClient);

  final SupabaseClient? _client;
  final BasePetImageService _imageService;

  SupabaseClient get _supabase => _client ?? SupabaseConfig.client;

  String _requireUserId() {
    final user = _supabase.auth.currentUser;
    if (user == null) {
      throw const AuthException(
        'Sesi login tidak ditemukan. Silakan masuk kembali.',
      );
    }
    return user.id;
  }

  @override
  Future<List<MyPet>> fetchMyPets() async {
    final userId = _requireUserId();
    final response = await _supabase
        .from('pets')
        .select()
        .eq('owner_id', userId)
        .order('created_at', ascending: false);

    return (response as List<dynamic>)
        .map((row) => MyPet.fromMap(Map<String, dynamic>.from(row as Map)))
        .toList();
  }

  @override
  Future<void> deletePet(String petId) async {
    final userId = _requireUserId();
    await _supabase
        .from('pets')
        .delete()
        .eq('id', petId)
        .eq('owner_id', userId);
  }

  @override
  Future<List<String>> uploadPetImages(List<XFile> files) async {
    final userId = _requireUserId();
    return _imageService.uploadPetImages(ownerId: userId, files: files);
  }

  @override
  Future<MyPet> createPet(PetSaveInput input) async {
    ProtectedWildlifeValidator.validateOrThrow(
      name: input.name,
      breed: input.breed,
      isDeclarationAccepted: input.isProtectedWildlifeDeclared,
    );
    final userId = _requireUserId();
    final uploadedUrls = await _imageService.uploadPetImages(
      ownerId: userId,
      files: input.newImageFiles,
    );

    final payload = <String, dynamic>{
      'owner_id': userId,
      'name': input.name,
      'category': input.category,
      'breed': input.breed,
      'listing_type': input.listingType,
      'price': input.price,
      'description': input.description,
      'medical_info': input.medicalInfo,
      'is_vaccinated': input.isVaccinated,
      'province': input.province,
      'city': input.city,
      'images': uploadedUrls,
    };

    try {
      final response = await _supabase
          .from('pets')
          .insert(payload)
          .select()
          .single();

      return MyPet.fromMap(Map<String, dynamic>.from(response));
    } catch (_) {
      await _imageService.deleteUploadedImagesByUrls(
        ownerId: userId,
        urls: uploadedUrls,
      );
      rethrow;
    }
  }

  @override
  Future<MyPet> updatePet(String petId, PetSaveInput input) async {
    ProtectedWildlifeValidator.validateOrThrow(
      name: input.name,
      breed: input.breed,
      isDeclarationAccepted: input.isProtectedWildlifeDeclared,
    );
    final userId = _requireUserId();
    final uploadedUrls = await _imageService.uploadPetImages(
      ownerId: userId,
      files: input.newImageFiles,
    );

    final mergedImages = <String>[
      ...input.retainedImageUrls,
      ...uploadedUrls,
    ];

    final payload = <String, dynamic>{
      'name': input.name,
      'category': input.category,
      'breed': input.breed,
      'listing_type': input.listingType,
      'price': input.price,
      'description': input.description,
      'medical_info': input.medicalInfo,
      'is_vaccinated': input.isVaccinated,
      'province': input.province,
      'city': input.city,
      'images': mergedImages,
      if (input.status != null) 'status': input.status,
    };

    try {
      final response = await _supabase
          .from('pets')
          .update(payload)
          .eq('id', petId)
          .eq('owner_id', userId)
          .select()
          .single();

      return MyPet.fromMap(Map<String, dynamic>.from(response));
    } catch (_) {
      // Best-effort cleanup hanya untuk file baru yang baru saja diunggah.
      // Foto lama tidak dihapus jika update DB gagal.
      await _imageService.deleteUploadedImagesByUrls(
        ownerId: userId,
        urls: uploadedUrls,
      );
      rethrow;
    }
  }
}
