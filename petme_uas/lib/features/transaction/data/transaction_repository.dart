import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import 'models/pet_transaction.dart';

/// Kontrak abstrak transaksi jual beli & alur Rekber (T13–T16).
abstract class BaseTransactionRepository {
  String? get currentUserId;

  Future<List<PetTransaction>> fetchMyTransactions();

  Future<PetTransaction> fetchTransactionById(String transactionId);

  Future<PetTransaction> createEscrowTransaction({
    required String petId,
    required String paymentMethod,
    String? adoptionRequestId,
  });

  Future<PetTransaction> markDelivered(String transactionId);

  Future<PetTransaction> confirmReceived(String transactionId);

  Future<PetTransaction> submitComplaint({
    required String transactionId,
    required String reason,
  });

  Future<int> releaseExpiredTransactions();
}

/// Implementasi transaksi Rekber yang menegakkan seluruh perubahan status
/// dan pencairan saldo melalui PostgreSQL RPC (`003_rekber_rpc_and_realtime.sql`).
class TransactionRepository implements BaseTransactionRepository {
  TransactionRepository({SupabaseClient? supabaseClient})
      : _client = supabaseClient;

  final SupabaseClient? _client;

  SupabaseClient get _supabase => _client ?? SupabaseConfig.client;

  static const String _selectColumns =
      'id, pet_id, buyer_id, seller_id, adoption_request_id, amount, '
      'payment_method, status, delivered_at, auto_release_at, '
      'complaint_reason, created_at, updated_at, '
      'pets(id, name, category, listing_type, price, status, province, city, images)';

  @override
  String? get currentUserId => _supabase.auth.currentUser?.id;

  void _requireAuthenticated() {
    if (currentUserId == null || currentUserId!.isEmpty) {
      throw const AuthException(
        'Sesi login tidak ditemukan. Silakan masuk terlebih dahulu.',
      );
    }
  }

  @override
  Future<List<PetTransaction>> fetchMyTransactions() async {
    _requireAuthenticated();
    final rows = await _supabase
        .from('transactions')
        .select(_selectColumns)
        .order('created_at', ascending: false);

    return (rows as List<dynamic>)
        .map(
          (row) => PetTransaction.fromMap(Map<String, dynamic>.from(row as Map)),
        )
        .toList();
  }

  @override
  Future<PetTransaction> fetchTransactionById(String transactionId) async {
    _requireAuthenticated();
    final row = await _supabase
        .from('transactions')
        .select(_selectColumns)
        .eq('id', transactionId)
        .single();

    return PetTransaction.fromMap(Map<String, dynamic>.from(row));
  }

  @override
  Future<PetTransaction> createEscrowTransaction({
    required String petId,
    required String paymentMethod,
    String? adoptionRequestId,
  }) async {
    _requireAuthenticated();
    final rpcResult = await _supabase.rpc(
      'create_escrow_transaction',
      params: {
        'p_pet_id': petId,
        'p_payment_method': paymentMethod,
        'p_adoption_request_id': adoptionRequestId,
      },
    );

    final raw = Map<String, dynamic>.from(rpcResult as Map);
    final id = raw['id']?.toString() ?? '';
    return fetchTransactionById(id);
  }

  @override
  Future<PetTransaction> markDelivered(String transactionId) async {
    _requireAuthenticated();
    await _supabase.rpc(
      'mark_transaction_delivered',
      params: {'p_transaction_id': transactionId},
    );
    return fetchTransactionById(transactionId);
  }

  @override
  Future<PetTransaction> confirmReceived(String transactionId) async {
    _requireAuthenticated();
    await _supabase.rpc(
      'confirm_transaction_received',
      params: {'p_transaction_id': transactionId},
    );
    return fetchTransactionById(transactionId);
  }

  @override
  Future<PetTransaction> submitComplaint({
    required String transactionId,
    required String reason,
  }) async {
    _requireAuthenticated();
    await _supabase.rpc(
      'dispute_transaction',
      params: {
        'p_transaction_id': transactionId,
        'p_reason': reason.trim(),
      },
    );
    return fetchTransactionById(transactionId);
  }

  @override
  Future<int> releaseExpiredTransactions() async {
    _requireAuthenticated();
    final result = await _supabase.rpc('release_expired_escrow_transactions');
    if (result is int) return result;
    if (result is num) return result.toInt();
    return int.tryParse(result?.toString() ?? '') ?? 0;
  }
}
