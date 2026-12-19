import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';

/// Exception khusus untuk kegagalan kompresi atau upload foto hewan.
class PetImageException implements Exception {
  const PetImageException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Fungsi kompresi gambar yang mengembalikan bytes hasil kompresi.
typedef ImageCompressFn = Future<Uint8List?> Function(
  String path, {
  required int quality,
  required int minWidth,
  required int minHeight,
});

/// Kontrak abstrak layanan kompresi dan upload foto ke Supabase Storage.
abstract class BasePetImageService {
  Future<List<String>> uploadPetImages({
    required String ownerId,
    required List<XFile> files,
  });

  Future<void> deleteUploadedImagesByUrls({
    required String ownerId,
    required List<String> urls,
  });
}

/// Layanan kompresi (maksimal 2 MB) dan upload foto hewan ke bucket `pet-images`.
class PetImageService implements BasePetImageService {
  PetImageService({
    SupabaseClient? supabaseClient,
    ImageCompressFn? compressFn,
  })  : _client = supabaseClient,
        _customCompressFn = compressFn;

  static const String bucketName = 'pet-images';
  static const int maxFileSizeBytes = 2 * 1024 * 1024; // 2 MB

  final SupabaseClient? _client;
  final ImageCompressFn? _customCompressFn;
  final Random _random = Random();

  SupabaseClient get _supabase => _client ?? SupabaseConfig.client;

  static Future<Uint8List?> _defaultCompressFn(
    String path, {
    required int quality,
    required int minWidth,
    required int minHeight,
  }) {
    return FlutterImageCompress.compressWithFile(
      path,
      quality: quality,
      minWidth: minWidth,
      minHeight: minHeight,
      format: CompressFormat.jpeg,
    );
  }

  /// Mengompresi satu file foto secara bertahap hingga ukurannya <= 2 MB
  /// tanpa mengubah file asli. Mendukung Mobile/Desktop dan Flutter Web.
  Future<Uint8List> compressToMax2Mb(XFile file) async {
    const steps = <({int quality, int minDimension})>[
      (quality: 85, minDimension: 1600),
      (quality: 70, minDimension: 1280),
      (quality: 55, minDimension: 1024),
      (quality: 40, minDimension: 800),
      (quality: 30, minDimension: 640),
    ];

    // Khusus Flutter Web (tanpa custom compressFn): baca bytes dari XFile
    // karena compressWithFile tidak mendukung blob URL di Web.
    if (_customCompressFn == null && kIsWeb) {
      final rawBytes = await file.readAsBytes();
      Uint8List? lastBytes;
      for (final step in steps) {
        try {
          final compressed = await FlutterImageCompress.compressWithList(
            rawBytes,
            quality: step.quality,
            minWidth: step.minDimension,
            minHeight: step.minDimension,
            format: CompressFormat.jpeg,
          );
          if (compressed.isNotEmpty) {
            lastBytes = compressed;
            if (compressed.lengthInBytes <= maxFileSizeBytes) {
              return compressed;
            }
          }
        } catch (_) {
          // Jika kompresi Web tidak tersedia, izinkan rawBytes bila sudah <= 2 MB.
          if (rawBytes.isNotEmpty &&
              rawBytes.lengthInBytes <= maxFileSizeBytes) {
            return rawBytes;
          }
          throw PetImageException(
            'Gagal mengompresi foto "${file.name}". Gunakan foto berukuran <= 2 MB.',
          );
        }
      }

      if (rawBytes.isNotEmpty && rawBytes.lengthInBytes <= maxFileSizeBytes) {
        return rawBytes;
      }

      final sizeMb =
          ((lastBytes?.lengthInBytes ?? rawBytes.lengthInBytes) / (1024 * 1024))
              .toStringAsFixed(2);
      throw PetImageException(
        'Ukuran foto "${file.name}" masih $sizeMb MB setelah kompresi (maksimal 2 MB).',
      );
    }

    final compressFn = _customCompressFn ?? _defaultCompressFn;
    Uint8List? lastBytes;
    for (final step in steps) {
      Uint8List? compressed;
      try {
        compressed = await compressFn(
          file.path,
          quality: step.quality,
          minWidth: step.minDimension,
          minHeight: step.minDimension,
        );
      } catch (_) {
        throw PetImageException(
          'Gagal mengompresi foto "${file.name}". Pastikan file gambar valid.',
        );
      }

      if (compressed == null || compressed.isEmpty) {
        throw PetImageException(
          'Gagal mengompresi foto "${file.name}". Hasil kompresi kosong.',
        );
      }

      lastBytes = compressed;
      if (compressed.lengthInBytes <= maxFileSizeBytes) {
        return compressed;
      }
    }

    final sizeMb =
        ((lastBytes?.lengthInBytes ?? 0) / (1024 * 1024)).toStringAsFixed(2);
    throw PetImageException(
      'Ukuran foto "${file.name}" masih $sizeMb MB setelah kompresi (maksimal 2 MB).',
    );
  }

  String _buildObjectPath(String ownerId, int index) {
    final timestamp = DateTime.now().microsecondsSinceEpoch;
    final suffix = _random.nextInt(999999).toString().padLeft(6, '0');
    return '$ownerId/pet_${timestamp}_${index}_$suffix.jpg';
  }

  @override
  Future<List<String>> uploadPetImages({
    required String ownerId,
    required List<XFile> files,
  }) async {
    if (files.isEmpty) return const [];

    final uploadedPaths = <String>[];
    final uploadedUrls = <String>[];

    try {
      for (var i = 0; i < files.length; i++) {
        final compressedBytes = await compressToMax2Mb(files[i]);
        if (compressedBytes.lengthInBytes > maxFileSizeBytes) {
          throw PetImageException(
            'Foto "${files[i].name}" melebihi batas maksimal 2 MB.',
          );
        }

        final objectPath = _buildObjectPath(ownerId, i);
        await _supabase.storage.from(bucketName).uploadBinary(
              objectPath,
              compressedBytes,
              fileOptions: const FileOptions(
                contentType: 'image/jpeg',
                upsert: false,
              ),
            );
        uploadedPaths.add(objectPath);

        final publicUrl =
            _supabase.storage.from(bucketName).getPublicUrl(objectPath);
        uploadedUrls.add(publicUrl);
      }

      return uploadedUrls;
    } catch (e) {
      if (uploadedPaths.isNotEmpty) {
        try {
          await _supabase.storage.from(bucketName).remove(uploadedPaths);
        } catch (_) {
          // Best-effort cleanup saat upload sebagian gagal.
        }
      }
      rethrow;
    }
  }

  @override
  Future<void> deleteUploadedImagesByUrls({
    required String ownerId,
    required List<String> urls,
  }) async {
    if (urls.isEmpty) return;

    final pathsToRemove = <String>[];
    const marker = '/$bucketName/';

    for (final url in urls) {
      final index = url.indexOf(marker);
      if (index == -1) continue;
      final objectPath = url.substring(index + marker.length);
      // Pastikan hanya menghapus file milik owner saat ini.
      if (objectPath.startsWith('$ownerId/')) {
        pathsToRemove.add(objectPath);
      }
    }

    if (pathsToRemove.isEmpty) return;

    try {
      await _supabase.storage.from(bucketName).remove(pathsToRemove);
    } catch (_) {
      // Best-effort cleanup agar tidak menutupi error utama.
    }
  }
}
