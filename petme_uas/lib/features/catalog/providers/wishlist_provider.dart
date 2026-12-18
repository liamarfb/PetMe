import 'package:flutter/foundation.dart';

import '../data/catalog_repository.dart';
import '../data/pet_model.dart';
import '../data/wishlist_repository.dart';

/// State favorit pengguna (T06). Dipakai bersama oleh kartu, detail, dan
/// halaman Favorit Saya, jadi ikon hati di semua tempat selalu sama.
class WishlistProvider extends ChangeNotifier {
  WishlistProvider(this._repository);

  final WishlistRepository _repository;

  /// `true` kalau belum login. Diatur oleh aplikasi (Anggota 1 / preview).
  bool isGuest = false;

  /// Dipanggil saat Guest menekan "Masuk" di panel ajakan login.
  VoidCallback? onRequireLogin;

  final List<Pet> _favorites = [];
  bool _isLoading = false;
  bool _hasLoaded = false;
  String? _errorMessage;

  List<Pet> get favorites => List.unmodifiable(_favorites);
  bool get isLoading => _isLoading;
  bool get hasLoaded => _hasLoaded;
  String? get errorMessage => _errorMessage;

  bool isFavorite(String petId) => _favorites.any((pet) => pet.id == petId);

  Future<void> loadFavorites() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final result = await _repository.fetchFavorites();
      _favorites
        ..clear()
        ..addAll(result);
      _hasLoaded = true;
    } on CatalogException catch (error) {
      _errorMessage = error.message;
    } catch (_) {
      _errorMessage = 'Gagal memuat favorit. Coba lagi.';
    }
    _isLoading = false;
    notifyListeners();
  }

  /// Tambah kalau belum favorit, hapus kalau sudah.
  ///
  /// Ikon langsung berubah (optimistis) supaya terasa cepat. Kalau penyimpanan
  /// gagal, perubahan dibatalkan lagi dan error dilempar ke layar.
  /// Mengembalikan `true` kalau hewan sekarang jadi favorit.
  Future<bool> toggle(Pet pet) async {
    final wasFavorite = isFavorite(pet.id);
    _setLocal(pet, favorite: !wasFavorite);

    try {
      if (wasFavorite) {
        await _repository.remove(pet.id);
      } else {
        await _repository.add(pet.id);
      }
    } catch (_) {
      _setLocal(pet, favorite: wasFavorite);
      rethrow;
    }
    return !wasFavorite;
  }

  void _setLocal(Pet pet, {required bool favorite}) {
    if (favorite) {
      if (!isFavorite(pet.id)) {
        _favorites.insert(0, pet);
      }
    } else {
      _favorites.removeWhere((item) => item.id == pet.id);
    }
    notifyListeners();
  }
}
