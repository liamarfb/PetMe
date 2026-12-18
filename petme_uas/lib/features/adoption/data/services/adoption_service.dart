import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/adoption_request_model.dart';

class AdoptionService {
  final SupabaseClient _client;

  AdoptionService(this._client);

  Future<bool> hasExistingRequest({
    required String petId,
    required String adopterId,
  }) async {
    final existing = await _client
        .from('adoption_requests')
        .select('id, status')
        .eq('pet_id', petId)
        .eq('adopter_id', adopterId)
        .inFilter('status', ['pending', 'approved'])
        .maybeSingle();

    return existing != null;
  }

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

    await _client.from('adoption_requests').insert({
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

  Future<List<AdoptionRequest>> fetchIncomingRequests(String ownerId) async {
    final rows = await _client
        .from('adoption_requests')
        .select()
        .eq('owner_id', ownerId)
        .order('created_at', ascending: false);

    return (rows as List)
        .map((e) => AdoptionRequest.fromMap(Map<String, dynamic>.from(e as Map)))
        .toList();
  }

  Future<void> rejectRequest(String requestId) async {
    await _client
        .from('adoption_requests')
        .update({
          'status': 'rejected',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', requestId);
  }

  Future<bool> approveRequest({
    required String requestId,
    required String petId,
    required num adoptionFee,
  }) async {
    await _client
        .from('adoption_requests')
        .update({
          'status': 'approved',
          'updated_at': DateTime.now().toUtc().toIso8601String(),
        })
        .eq('id', requestId);

    if (adoptionFee <= 0) {
      await _client.from('pets').update({'status': 'adopted'}).eq('id', petId);
      return false;
    }

    return true;
  }
}
