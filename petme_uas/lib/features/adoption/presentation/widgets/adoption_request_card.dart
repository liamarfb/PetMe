import 'package:flutter/material.dart';
import '../../data/models/adoption_request_model.dart';
import 'petme_adoption_theme.dart';

class AdoptionRequestCard extends StatelessWidget {
  final AdoptionRequest request;
  final bool isBusy;
  final VoidCallback? onApprove;
  final VoidCallback? onReject;

  const AdoptionRequestCard({
    super.key,
    required this.request,
    required this.isBusy,
    this.onApprove,
    this.onReject,
  });

  (Color bg, Color fg, String label) _statusStyle(String status) {
    switch (status) {
      case 'approved':
        return (
          PetMeAdoptionColors.successSoftBg,
          PetMeAdoptionColors.successText,
          'DISETUJUI',
        );
      case 'rejected':
        return (
          PetMeAdoptionColors.dangerSoftBg,
          PetMeAdoptionColors.dangerText,
          'DITOLAK',
        );
      default:
        return (
          PetMeAdoptionColors.softPeach,
          PetMeAdoptionColors.brandOrange,
          'MENUNGGU',
        );
    }
  }

  @override
  Widget build(BuildContext context) {
    final q = request.questionnaire;
    final experience = (q['experience'] ?? '-').toString();
    final housing = (q['housing_condition'] ?? '-').toString();
    final cost = (q['cost_commitment'] ?? '-').toString();
    final isPending = request.status == 'pending';
    final (badgeBg, badgeFg, badgeLabel) = _statusStyle(request.status);

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: PetMeAdoptionColors.surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: PetMeAdoptionColors.borderSoft),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Adopter • ${request.adopterId.substring(0, 8)}',
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  color: PetMeAdoptionColors.textDark,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  badgeLabel,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeFg,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          const Text(
            'Pengalaman merawat',
            style: TextStyle(fontSize: 12, color: PetMeAdoptionColors.textMuted),
          ),
          Text(experience, style: const TextStyle(color: PetMeAdoptionColors.textDark)),
          const SizedBox(height: 8),
          const Text(
            'Tempat tinggal / kandang',
            style: TextStyle(fontSize: 12, color: PetMeAdoptionColors.textMuted),
          ),
          Text(housing, style: const TextStyle(color: PetMeAdoptionColors.textDark)),
          const SizedBox(height: 8),
          const Text(
            'Komitmen biaya medis & pakan',
            style: TextStyle(fontSize: 12, color: PetMeAdoptionColors.textMuted),
          ),
          Text(cost, style: const TextStyle(color: PetMeAdoptionColors.textDark)),
          if (isPending) ...[
            const SizedBox(height: 14),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: PetMeAdoptionColors.textDark,
                      side: const BorderSide(color: PetMeAdoptionColors.borderSoft),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: isBusy ? null : onReject,
                    child: const Text('Tolak'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: PetMeAdoptionColors.brandOrange,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(vertical: 12),
                    ),
                    onPressed: isBusy ? null : onApprove,
                    child: const Text('Terima'),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
