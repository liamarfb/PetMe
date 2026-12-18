import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../data/models/pet_transaction.dart';
import '../../data/transaction_repository.dart';

/// State management untuk Checkout, Simulasi Payment Gateway, Alur Rekber,
/// Komplain, dan Auto-Release 2 x 24 jam (T13–T16).
class TransactionProvider extends ChangeNotifier {
  TransactionProvider(this._repository);

  static const int minComplaintLength = 10;

  final BaseTransactionRepository _repository;

  List<PetTransaction> _transactions = const [];
  bool _isLoading = false;
  bool _isProcessing = false;
  String? _errorMessage;
  int _lastAutoReleasedCount = 0;

  String? get currentUserId => _repository.currentUserId;
  List<PetTransaction> get transactions => List.unmodifiable(_transactions);
  bool get isLoading => _isLoading;
  bool get isProcessing => _isProcessing;
  String? get errorMessage => _errorMessage;
  int get lastAutoReleasedCount => _lastAutoReleasedCount;

  List<PetTransaction> get buyerTransactions => _transactions
      .where((tx) => tx.isBuyer(currentUserId))
      .toList(growable: false);

  List<PetTransaction> get sellerTransactions => _transactions
      .where((tx) => tx.isSeller(currentUserId))
      .toList(growable: false);

  PetTransaction? findById(String transactionId) {
    for (final tx in _transactions) {
      if (tx.id == transactionId) return tx;
    }
    return null;
  }

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void clearAll() {
    _transactions = const [];
    _isLoading = false;
    _isProcessing = false;
    _errorMessage = null;
    _lastAutoReleasedCount = 0;
    notifyListeners();
  }

  /// Memuat daftar pesanan sekaligus memicu mekanisme auto-release (T16)
  /// untuk transaksi `delivered` yang sudah melewati `auto_release_at`.
  Future<bool> loadTransactions({bool checkAutoRelease = true}) async {
    _isLoading = true;
    _errorMessage = null;
    _lastAutoReleasedCount = 0;
    notifyListeners();

    try {
      if (checkAutoRelease) {
        _lastAutoReleasedCount = await _repository.releaseExpiredTransactions();
      }
      _transactions = await _repository.fetchMyTransactions();
      _errorMessage = null;
      return true;
    } on AuthException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Silakan masuk untuk melihat daftar pesanan.';
      return false;
    } on PostgrestException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? 'Gagal memuat pesanan: ${e.message}'
          : 'Gagal memuat daftar pesanan dari server.';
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

  /// T13: Simulasi Konfirmasi Bayar -> transaksi `escrow_held` & hewan `reserved`.
  Future<PetTransaction?> checkout({
    required String petId,
    required String paymentMethod,
    String? adoptionRequestId,
  }) async {
    if (petId.trim().isEmpty) {
      _setError('Data hewan tidak valid untuk checkout.');
      return null;
    }
    if (paymentMethod.trim().isEmpty) {
      _setError('Pilih metode pembayaran simulasi terlebih dahulu.');
      return null;
    }

    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.createEscrowTransaction(
        petId: petId.trim(),
        paymentMethod: paymentMethod.trim(),
        adoptionRequestId: adoptionRequestId,
      );
      _upsertTransaction(created);
      _errorMessage = null;
      return created;
    } on AuthException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Silakan masuk untuk melakukan transaksi.';
      return null;
    } on PostgrestException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Gagal memproses simulasi pembayaran.';
      return null;
    } on SocketException {
      _errorMessage =
          'Tidak ada koneksi internet. Pembayaran simulasi gagal diproses.';
      return null;
    } on TimeoutException {
      _errorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return null;
    } catch (e) {
      _errorMessage = _mapUnexpectedError(e);
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// T14: Penjual menandai hewan sudah dikirim (`delivered` + countdown 48 jam).
  Future<PetTransaction?> markDelivered(String transactionId) async {
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.markDelivered(transactionId);
      _upsertTransaction(updated);
      _errorMessage = null;
      return updated;
    } on AuthException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Sesi login tidak valid. Silakan masuk kembali.';
      return null;
    } on PostgrestException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Gagal memperbarui status pengiriman.';
      return null;
    } on SocketException {
      _errorMessage =
          'Tidak ada koneksi internet. Status pengiriman tidak dapat diperbarui.';
      return null;
    } on TimeoutException {
      _errorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return null;
    } catch (e) {
      _errorMessage = _mapUnexpectedError(e);
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// T14: Pembeli mengonfirmasi "Hewan Diterima" (`completed` + cairkan saldo Seller).
  Future<PetTransaction?> confirmReceived(String transactionId) async {
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.confirmReceived(transactionId);
      _upsertTransaction(updated);
      _errorMessage = null;
      return updated;
    } on AuthException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Sesi login tidak valid. Silakan masuk kembali.';
      return null;
    } on PostgrestException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Gagal mengonfirmasi penerimaan hewan.';
      return null;
    } on SocketException {
      _errorMessage =
          'Tidak ada koneksi internet. Konfirmasi penerimaan gagal dikirim.';
      return null;
    } on TimeoutException {
      _errorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return null;
    } catch (e) {
      _errorMessage = _mapUnexpectedError(e);
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// T15: Pembeli mengajukan komplain sebelum batas 2 x 24 jam (`disputed`, dana ditahan).
  Future<PetTransaction?> submitComplaint({
    required String transactionId,
    required String reason,
  }) async {
    final trimmed = reason.trim();
    if (trimmed.isEmpty) {
      _setError('Alasan komplain tidak boleh kosong.');
      return null;
    }
    if (trimmed.length < minComplaintLength) {
      _setError(
        'Alasan komplain minimal $minComplaintLength karakter agar mudah ditinjau.',
      );
      return null;
    }

    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.submitComplaint(
        transactionId: transactionId,
        reason: trimmed,
      );
      _upsertTransaction(updated);
      _errorMessage = null;
      return updated;
    } on AuthException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Sesi login tidak valid. Silakan masuk kembali.';
      return null;
    } on PostgrestException catch (e) {
      _errorMessage = e.message.isNotEmpty
          ? e.message
          : 'Gagal mengajukan komplain.';
      return null;
    } on SocketException {
      _errorMessage =
          'Tidak ada koneksi internet. Komplain gagal dikirim.';
      return null;
    } on TimeoutException {
      _errorMessage = 'Koneksi ke server habis waktu. Silakan coba lagi.';
      return null;
    } catch (e) {
      _errorMessage = _mapUnexpectedError(e);
      return null;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  /// T16: Dipicu ketika countdown timer habis di layar detail atau saat refresh.
  Future<int> processExpiredEscrowAndRefresh() async {
    if (_isProcessing) return 0;
    _isProcessing = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final released = await _repository.releaseExpiredTransactions();
      _lastAutoReleasedCount = released;
      _transactions = await _repository.fetchMyTransactions();
      return released;
    } on SocketException {
      _errorMessage =
          'Tidak ada koneksi internet. Pembaruan auto-selesai tertunda.';
      return 0;
    } catch (e) {
      _errorMessage = _mapUnexpectedError(e);
      return 0;
    } finally {
      _isProcessing = false;
      notifyListeners();
    }
  }

  void _upsertTransaction(PetTransaction transaction) {
    final index = _transactions.indexWhere((tx) => tx.id == transaction.id);
    if (index == -1) {
      _transactions = [transaction, ..._transactions];
    } else {
      final updated = List<PetTransaction>.from(_transactions);
      updated[index] = transaction;
      _transactions = updated;
    }
  }

  void _setError(String message) {
    _errorMessage = message;
    notifyListeners();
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
    return 'Terjadi kesalahan saat memproses transaksi. Silakan coba lagi.';
  }
}
