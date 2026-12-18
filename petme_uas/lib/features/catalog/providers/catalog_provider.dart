import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/catalog_repository.dart';
import '../data/pet_model.dart';
import '../data/pet_query.dart';

enum LoadStatus { initial, loading, loaded, error }

/// State halaman Beranda: daftar hewan, kata kunci, filter, dan status muat.
///
/// Alur: Screen memanggil method di sini -> provider memanggil repository ->
/// hasilnya disimpan lalu `notifyListeners()` menyuruh layar menggambar ulang.
class CatalogProvider extends ChangeNotifier {
  CatalogProvider(this._repository);

  final CatalogRepository _repository;

  LoadStatus _status = LoadStatus.initial;
  List<Pet> _pets = const [];
  String? _errorMessage;
  bool _isNetworkError = false;
  PetQuery _query = PetQuery.empty;

  Timer? _debounce;
  int _requestId = 0;

  LoadStatus get status => _status;
  List<Pet> get pets => _pets;
  String? get errorMessage => _errorMessage;
  bool get isNetworkError => _isNetworkError;
  PetQuery get query => _query;

  bool get isLoading => _status == LoadStatus.loading;
  bool get hasError => _status == LoadStatus.error;
  bool get isEmpty => _status == LoadStatus.loaded && _pets.isEmpty;

  /// Kosong karena pencarian/filter (US02-AC2), bukan karena database kosong (US01-AC2).
  bool get isEmptyBecauseOfSearch => isEmpty && _query.hasAnyCriteria;

  Future<void> loadPets() async {
    final requestId = ++_requestId;
    _status = LoadStatus.loading;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _repository.fetchPets(_query);
      if (requestId != _requestId) {
        return; // Sudah ada permintaan yang lebih baru, hasil ini dibuang.
      }
      _pets = result;
      _status = LoadStatus.loaded;
    } on CatalogException catch (error) {
      if (requestId != _requestId) {
        return;
      }
      _errorMessage = error.message;
      _isNetworkError = error.isNetwork;
      _status = LoadStatus.error;
    } catch (_) {
      if (requestId != _requestId) {
        return;
      }
      _errorMessage = 'Gagal memuat data. Coba lagi sebentar lagi.';
      _isNetworkError = false;
      _status = LoadStatus.error;
    }
    notifyListeners();
  }

  /// Dipanggil tiap huruf diketik. Menunggu 350 ms supaya tidak query per huruf.
  void setKeyword(String keyword) {
    _query = _query.copyWith(keyword: keyword);
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 350), loadPets);
  }

  /// Dipanggil saat tombol Enter / "Cari" di keyboard ditekan: langsung cari
  /// tanpa menunggu jeda ketik.
  void searchNow(String keyword) {
    _debounce?.cancel();
    _query = _query.copyWith(keyword: keyword);
    loadPets();
  }

  /// Tab Semua / Adopsi / Dijual. `null` = Semua.
  void setListingType(ListingType? type) {
    if (_query.listingType == type) {
      return;
    }
    _query = _query.copyWith(listingType: type);
    loadPets();
  }

  /// Simpan hasil panel Filter. Kata kunci pencarian tetap dipertahankan.
  void applyFilters(PetQuery filters) {
    _query = filters.copyWith(keyword: _query.keyword);
    loadPets();
  }

  /// Hapus semua pencarian & filter.
  void resetAll() {
    _debounce?.cancel();
    _query = PetQuery.empty;
    loadPets();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }
}
