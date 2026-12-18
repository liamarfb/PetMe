class AdoptionRequest {
  final String id;
  final String petId;
  final String adopterId;
  final String ownerId;
  final Map<String, dynamic> questionnaire;
  final String status;
  final DateTime createdAt;

  const AdoptionRequest({
    required this.id,
    required this.petId,
    required this.adopterId,
    required this.ownerId,
    required this.questionnaire,
    required this.status,
    required this.createdAt,
  });

  factory AdoptionRequest.fromMap(Map<String, dynamic> map) {
    final rawQ = map['questionnaire_answers'] ?? map['questionnaire'];
    return AdoptionRequest(
      id: map['id'] as String,
      petId: map['pet_id'] as String,
      adopterId: map['adopter_id'] as String,
      ownerId: map['owner_id'] as String,
      questionnaire: rawQ is Map<String, dynamic>
          ? rawQ
          : Map<String, dynamic>.from(rawQ as Map? ?? {}),
      status: (map['status'] as String?) ?? 'pending',
      createdAt: DateTime.parse(map['created_at'] as String),
    );
  }
}
