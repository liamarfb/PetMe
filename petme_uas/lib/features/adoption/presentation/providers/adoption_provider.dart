import 'package:flutter/foundation.dart';

import '../../data/models/adoption_request_model.dart';
import '../../data/services/adoption_service.dart';

/// State management untuk fitur Adopsi (T10 & T11) mengikuti pola
/// Screen -> Provider -> Repository/Service -> Supabase.
class AdoptionProvider extends ChangeNotifier {
  AdoptionProvider(this._repository);

  final BaseAdoptionRepository _repository;

  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _busyRequestId;
  String? _errorMessage;
  List<AdoptionRequest> _incomingRequests = const [];
  List<AdoptionRequest> _outgoingRequests = const [];

  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get busyRequestId => _busyRequestId;
  String? get errorMessage => _errorMessage;
  String? get currentUserId => _repository.currentUserId;

  List<AdoptionRequest> get incomingRequests =>
      List.unmodifiable(_incomingRequests);
  List<AdoptionRequest> get outgoingRequests =>
      List.unmodifiable(_outgoingRequests);

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void clearAll() {
    _incomingRequests = const [];
    _outgoingRequests = const [];
    _isLoading = false;
    _isSubmitting = false;
    _busyRequestId = null;
    _errorMessage = null;
    notifyListeners();
  }

  Future<bool> hasExistingRequest(String petId) async {
    final userId = _repository.currentUserId;
    if (userId == null || userId.isEmpty) return false;
    return _repository.hasExistingRequest(petId: petId, adopterId: userId);
  }

  Future<bool> submitRequest({
    required String petId,
    required String ownerId,
    required String experience,
    required String housingCondition,
    required String costCommitment,
  }) async {
    final adopterId = _repository.currentUserId;
    if (adopterId == null || adopterId.isEmpty) {
      _errorMessage = 'Silakan login terlebih dahulu.';
      notifyListeners();
      return false;
    }

    _isSubmitting = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.submitRequest(
        petId: petId,
        adopterId: adopterId,
        ownerId: ownerId,
        experience: experience,
        housingCondition: housingCondition,
        costCommitment: costCommitment,
      );
      return true;
    } on StateError catch (e) {
      _errorMessage = e.message;
      return false;
    } catch (e) {
      _errorMessage = 'Gagal mengirim pengajuan: $e';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  Future<bool> loadIncomingRequests({String? petId}) async {
    final ownerId = _repository.currentUserId;
    if (ownerId == null || ownerId.isEmpty) {
      _errorMessage = 'Silakan login sebagai pemilik hewan.';
      _incomingRequests = const [];
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final all = await _repository.fetchIncomingRequests(ownerId);
      _incomingRequests = petId == null
          ? all
          : all.where((r) => r.petId == petId).toList(growable: false);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal memuat pengajuan masuk: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> loadOutgoingRequests() async {
    final adopterId = _repository.currentUserId;
    if (adopterId == null || adopterId.isEmpty) {
      _errorMessage = 'Silakan login terlebih dahulu untuk melihat pengajuan.';
      _outgoingRequests = const [];
      notifyListeners();
      return false;
    }

    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _outgoingRequests = await _repository.fetchOutgoingRequests(adopterId);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal memuat pengajuan keluar: $e';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Mengembalikan `true` jika adopsi berbiaya dan membutuhkan alur Rekber,
  /// `false` jika adopsi gratis atau gagal.
  Future<({bool success, bool needsEscrow})> approveRequest({
    required String requestId,
    required String petId,
    required num adoptionFee,
  }) async {
    _busyRequestId = requestId;
    _errorMessage = null;
    notifyListeners();

    try {
      final needsEscrow = await _repository.approveRequest(
        requestId: requestId,
        petId: petId,
        adoptionFee: adoptionFee,
      );
      _incomingRequests = _incomingRequests
          .map(
            (r) => r.id == requestId ? r.copyWith(status: 'approved') : r,
          )
          .toList(growable: false);
      return (success: true, needsEscrow: needsEscrow);
    } catch (e) {
      _errorMessage = 'Gagal menyetujui pengajuan: $e';
      return (success: false, needsEscrow: false);
    } finally {
      _busyRequestId = null;
      notifyListeners();
    }
  }

  Future<bool> rejectRequest(String requestId) async {
    _busyRequestId = requestId;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.rejectRequest(requestId);
      _incomingRequests = _incomingRequests
          .map(
            (r) => r.id == requestId ? r.copyWith(status: 'rejected') : r,
          )
          .toList(growable: false);
      return true;
    } catch (e) {
      _errorMessage = 'Gagal menolak pengajuan: $e';
      return false;
    } finally {
      _busyRequestId = null;
      notifyListeners();
    }
  }
}
