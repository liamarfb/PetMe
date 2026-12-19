import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/config/supabase_config.dart';
import '../models/adoption_request_model.dart';

abstract class BaseAdoptionRepository {
  String? get currentUserId;

  Future<bool> hasExistingRequest({
    required String petId,
    required String adopterId,
  });

  Future<void> submitRequest({
    required String petId,
    required String adopterId,
    required String ownerId,
    required String experience,
    required String housingCondition,
    required String costCommitment,
  });

  Future<List<AdoptionRequest>> fetchIncomingRequests(String ownerId);

  Future<List<AdoptionRequest>> fetchOutgoingRequests(String adopterId);

  Future<void> rejectRequest(String requestId);

  Future<bool> approveRequest({
    required String requestId,
    required String petId,
    required num adoptionFee,
  });
}

class AdoptionService implements BaseAdoptionRepository {
  final SupabaseClient? _client;

  AdoptionService([this._client]);

  SupabaseClient get _db => _client ?? SupabaseConfig.client;

  @override
  String? get currentUserId => _db.auth.currentUser?.id;

  @override
  Future<bool> hasExistingRequest({
    required String petId,
    required String adopterId,
  }) async {
    final existing = await _db
        .from('adoption_requests')
        .select('id, status')
        .eq('pet_id', petId)
        .eq('adopter_id', adopterId)
        .inFilter('status', ['pending', 'approved'])
        .maybeSingle();

    return existing != null;
  }

  @override
  Future<void> submitRequest({
    required String petId,
    required String adopterId,
    required String ownerId,
    required String experience,
    required String housingCondition,
    required String costCommitment,
  }) async {
    final duplicated = await hasExistingRequest(
      petId: petId,
      adopterId: adopterId,
    );
    if (duplicated) {
      throw StateError('Kamu sudah memiliki pengajuan aktif untuk hewan ini.');
    }

    await _db.from('adoption_requests').insert({
      'pet_id': petId,
      'adopter_id': adopterId,
      'owner_id': ownerId,
      'questionnaire_answers': {
        'experience': experience.trim(),
        'housing_condition': housingCondition.trim(),
        'cost_commitment': costCommitment.trim(),
      },
      'status': 'pending',
    });
  }

  @override
  Future<List<AdoptionRequest>> fetchIncomingRequests(String ownerId) async {
    final rows = await _db
        .from('adoption_requests')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) => AdoptionRequest.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<List<AdoptionRequest>> fetchOutgoingRequests(String adopterId) async {
    final rows = await _db
        .from('adoption_requests')
        .select(
          '*, pets(id, name, category, listing_type, price, status, province, city, images)',
        )
        .eq('adopter_id', adopterId)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) => AdoptionRequest.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  @override
  Future<void> rejectRequest(String requestId) async {
    await _db
        .from('adoption_requests')
        .update({
          'status': 'rejected',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', requestId);
  }

  @override
  Future<bool> approveRequest({
    required String requestId,
    required String petId,
    required num adoptionFee,
  }) async {
    await _db
        .from('adoption_requests')
        .update({
          'status': 'approved',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', requestId);

    if (adoptionFee <= 0) {
      await _db.from('pets').update({'status': 'adopted'}).eq('id', petId);
      return false;
    }

    return true;
  }
}
