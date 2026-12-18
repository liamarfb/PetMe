import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../../core/constants/indonesia_regions.dart';
import '../../data/models/user_profile.dart';
import '../../data/profile_repository.dart';

/// State management untuk halaman Profil & Saldo Dompet (read-only).
class ProfileProvider extends ChangeNotifier {
  ProfileProvider(this._repository);

  final BaseProfileRepository _repository;

  bool _isLoading = false;
  bool _isSaving = false;
  String? _errorMessage;
  UserProfile? _profile;

  bool get isLoading => _isLoading;
  bool get isSaving => _isSaving;
  String? get errorMessage => _errorMessage;
  UserProfile? get profile => _profile;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void clearProfile() {
    _profile = null;
    _errorMessage = null;
    _isLoading = false;
    _isSaving = false;
    notifyListeners();
  }

  Future<bool> loadProfile() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.fetchProfile();
      _errorMessage = null;
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Sesi tidak valid. Silakan masuk kembali.';
      return false;
    } on PostgrestException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? 'Gagal memuat profil: ${e.message}'
          : 'Gagal memuat data profil dari server.';
      return false;
    } on SocketException {
      _errorMessage =
          'Tidak ada koneksi internet. Periksa jaringan Anda lalu coba lagi.';
      return false;
    } on TimeoutException {
      _errorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return false;
    } catch (e) {
      _errorMessage = _mapUnexpectedError(e);
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateProfile({
    required String fullName,
    String? phone,
    String? province,
    String? city,
    String? bankName,
    String? bankAccountNumber,
    String? bankAccountName,
  }) async {
    final trimmedName = fullName.trim();
    if (trimmedName.isEmpty) {
      _setError('Nama lengkap tidak boleh kosong.');
      return false;
    }

    final trimmedPhone = phone?.trim() ?? '';
    if (trimmedPhone.isNotEmpty) {
      final phoneRegex = RegExp(r'^[0-9+\-\s]{8,20}$');
      if (!phoneRegex.hasMatch(trimmedPhone)) {
        _setError('Nomor HP tidak valid (gunakan 8-20 digit angka).');
        return false;
      }
    }

    final normalizedProvince = _normalize(province);
    final normalizedCity = _normalize(city);

    if (normalizedCity != null && normalizedProvince == null) {
      _setError('Pilih provinsi terlebih dahulu sebelum memilih kota/kabupaten.');
      return false;
    }

    if (normalizedProvince != null &&
        normalizedCity != null &&
        IndonesiaRegions.isValidProvince(normalizedProvince) &&
        !IndonesiaRegions.isValidCity(normalizedProvince, normalizedCity)) {
      _setError('Kota/kabupaten tidak sesuai dengan provinsi yang dipilih.');
      return false;
    }

    final trimmedBankNumber = bankAccountNumber?.trim() ?? '';
    if (trimmedBankNumber.isNotEmpty) {
      final accountRegex = RegExp(r'^[0-9\-\s]{5,30}$');
      if (!accountRegex.hasMatch(trimmedBankNumber)) {
        _setError('Nomor rekening harus berupa angka (minimal 5 digit).');
        return false;
      }
    }

    final current = _profile;
    if (current == null) {
      _setError('Data profil belum dimuat. Muat ulang halaman terlebih dahulu.');
      return false;
    }

    final updatedDraft = current.copyWith(
      fullName: trimmedName,
      phone: trimmedPhone.isEmpty ? null : trimmedPhone,
      clearPhone: trimmedPhone.isEmpty,
      province: normalizedProvince,
      clearProvince: normalizedProvince == null,
      city: normalizedCity,
      clearCity: normalizedCity == null,
      bankName: _normalize(bankName),
      clearBankName: _normalize(bankName) == null,
      bankAccountNumber: trimmedBankNumber.isEmpty ? null : trimmedBankNumber,
      clearBankAccountNumber: trimmedBankNumber.isEmpty,
      bankAccountName: _normalize(bankAccountName),
      clearBankAccountName: _normalize(bankAccountName) == null,
    );

    _isSaving = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _profile = await _repository.updateProfile(updatedDraft);
      _errorMessage = null;
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Sesi tidak valid. Silakan masuk kembali.';
      return false;
    } on PostgrestException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? 'Gagal menyimpan profil: ${e.message}'
          : 'Gagal menyimpan perubahan profil ke server.';
      return false;
    } on SocketException {
      _errorMessage =
          'Tidak ada koneksi internet. Perubahan tidak dapat disimpan saat offline.';
      return false;
    } on TimeoutException {
      _errorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return false;
    } catch (e) {
      _errorMessage = _mapUnexpectedError(e);
      return false;
    } finally {
      _isSaving = false;
      notifyListeners();
    }
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
  }

  String? _normalize(String? value) {
    if (value == null) return null;
    final trimmed = value.trim();
    return trimmed.isEmpty ? null : trimmed;
  }

  String _mapUnexpectedError(Object error) {
    final text = error.toString().toLowerCase();
    if (text.contains('socketexception') ||
        text.contains('failed host lookup') ||
        text.contains('failed to fetch') ||
        text.contains('clientexception') ||
        text.contains('network') ||
        text.contains('connection refused') ||
        text.contains('connection reset')) {
      return 'Tidak dapat terhubung ke server. Pastikan koneksi internet aktif.';
    }
    return 'Terjadi kesalahan yang tidak terduga. Silakan coba lagi.';
  }
}
