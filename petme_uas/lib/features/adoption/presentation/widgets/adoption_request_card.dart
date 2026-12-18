import 'package:flutter/material.dart';
import '../../data/models/adoption_request_model.dart';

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

  @override
  Widget build(BuildContext context) {
    final q = request.questionnaire;
    final experience = (q['experience'] ?? '-').toString();
    final housing = (q['housing_condition'] ?? '-').toString();
    final cost = (q['cost_commitment'] ?? '-').toString();
    final isPending = request.status == 'pending';

    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  'Adopter: ${request.adopterId.substring(0, 8)}...',
                  style: Theme.of(context).textTheme.titleSmall,
                ),
                Chip(label: Text(request.status.toUpperCase())),
              ],
            ),
            const SizedBox(height: 8),
            Text('Pengalaman: $experience'),
            const SizedBox(height: 4),
            Text('Tempat tinggal/kandang: $housing'),
            const SizedBox(height: 4),
            Text('Komitmen biaya: $cost'),
            if (isPending) ...[
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: isBusy ? null : onReject,
                      child: const Text('Tolak'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton(
                      onPressed: isBusy ? null : onApprove,
                      child: const Text('Terima'),
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}