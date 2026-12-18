import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/my_pet.dart';
import '../../data/my_pets_repository.dart';

/// State management untuk halaman Hewan Saya (T07) mengikuti pola
/// Screen -> Provider -> Repository -> Supabase.
class MyPetsProvider extends ChangeNotifier {
  MyPetsProvider(this._repository);

  final BaseMyPetsRepository _repository;

  bool _isLoading = false;
  String? _deletingPetId;
  String? _errorMessage;
  List<MyPet> _pets = const [];

  bool get isLoading => _isLoading;
  String? get deletingPetId => _deletingPetId;
  bool get isDeleting => _deletingPetId != null;
  String? get errorMessage => _errorMessage;
  List<MyPet> get pets => List.unmodifiable(_pets);

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void clearPets() {
    _pets = const [];
    _errorMessage = null;
    _isLoading = false;
    _deletingPetId = null;
    notifyListeners();
  }

  Future<bool> loadMyPets() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _pets = await _repository.fetchMyPets();
      _errorMessage = null;
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Sesi login tidak valid. Silakan masuk kembali.';
      return false;
    } on PostgrestException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? 'Gagal memuat daftar hewan: ${e.message}'
          : 'Gagal memuat daftar hewan dari server.';
      return false;
    } on SocketException {
      _errorMessage =
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
      return false;
    } on TimeoutException {
      _errorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat memuat daftar hewan Anda.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> deletePet(String petId) async {
    _deletingPetId = petId;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.deletePet(petId);
      _pets = _pets.where((pet) => pet.id != petId).toList();
      _errorMessage = null;
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Sesi login tidak valid. Silakan masuk kembali.';
      return false;
    } on PostgrestException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? 'Gagal menghapus listing: ${e.message}'
          : 'Akses ditolak atau gagal menghapus listing.';
      return false;
    } on SocketException {
      _errorMessage =
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
      return false;
    } on TimeoutException {
      _errorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return false;
    } catch (_) {
      _errorMessage = 'Terjadi kesalahan saat menghapus listing hewan.';
      return false;
    } finally {
      _deletingPetId = null;
      notifyListeners();
    }
  }
}
