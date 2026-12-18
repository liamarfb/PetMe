import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../data/models/pet_transaction.dart';

/// Badge warna kontras untuk menandai status alur Rekber (T13–T16).
class TransactionStatusBadge extends StatelessWidget {
  const TransactionStatusBadge({
    super.key,
    required this.status,
  });

  final TransactionStatus status;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final petMeColors = context.petMeColors;

    late final Color bg;
    late final Color fg;
    late final IconData icon;

    switch (status) {
      case TransactionStatus.pending:
        bg = colorScheme.surfaceContainerHigh;
        fg = colorScheme.onSurfaceVariant;
        icon = Icons.schedule_rounded;
      case TransactionStatus.escrowHeld:
        bg = petMeColors.adoptionBadgeBg;
        fg = petMeColors.adoptionBadgeFg;
        icon = Icons.lock_clock_outlined;
      case TransactionStatus.delivered:
        bg = petMeColors.saleBadgeBg;
        fg = petMeColors.saleBadgeFg;
        icon = Icons.local_shipping_outlined;
      case TransactionStatus.completed:
        bg = petMeColors.trustBadgeBg;
        fg = petMeColors.trustBadgeFg;
        icon = Icons.check_circle_outline_rounded;
      case TransactionStatus.disputed:
        bg = colorScheme.errorContainer;
        fg = colorScheme.error;
        icon = Icons.report_problem_outlined;
      case TransactionStatus.refunded:
        bg = colorScheme.secondaryContainer;
        fg = colorScheme.onSecondaryContainer;
        icon = Icons.replay_rounded;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          ExcludeSemantics(
            child: Icon(icon, size: 14, color: fg),
          ),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: Theme.of(context).textTheme.labelSmall?.copyWith(
                  color: fg,
                  fontWeight: FontWeight.w800,
                ),
          ),
        ],
      ),
    );
  }
}
