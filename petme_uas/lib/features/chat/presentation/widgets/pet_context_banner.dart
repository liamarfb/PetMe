import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/models/chat_room.dart';

/// Kartu konteks hewan yang tampil tetap di bagian atas ruang obrolan (T12).
class PetContextBanner extends StatelessWidget {
  const PetContextBanner({
    super.key,
    required this.pet,
    this.actionLabel,
    this.onActionTap,
  });

  final ChatPetSummary pet;
  final String? actionLabel;
  final VoidCallback? onActionTap;

  String _statusLabel(String status) {
    switch (status) {
      case 'available':
        return 'Tersedia';
      case 'reserved':
        return 'Dipesan (Rekber)';
      case 'adopted':
        return 'Diadopsi';
      case 'sold':
        return 'Terjual';
      default:
        return status;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final petMeColors = context.petMeColors;

    final badgeBg = pet.isAdoption
        ? petMeColors.adoptionBadgeBg
        : petMeColors.saleBadgeBg;
    final badgeFg = pet.isAdoption
        ? petMeColors.adoptionBadgeFg
        : petMeColors.saleBadgeFg;
    final priceText = pet.isAdoption && pet.price <= 0
        ? 'Adopsi Gratis'
        : CurrencyFormatter.formatRupiah(pet.price);

    return Container(
      decoration: BoxDecoration(
        color: colorScheme.surface,
        border: Border(
          bottom: BorderSide(color: petMeColors.cardBorder, width: 1.2),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(AppTheme.radiusSm),
            child: SizedBox(
              width: 56,
              height: 56,
              child: pet.primaryImageUrl.isNotEmpty
                  ? Image.network(
                      pet.primaryImageUrl,
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => _PetFallbackThumbnail(
                        backgroundColor: colorScheme.primaryContainer,
                        iconColor: colorScheme.primary,
                      ),
                    )
                  : _PetFallbackThumbnail(
                      backgroundColor: colorScheme.primaryContainer,
                      iconColor: colorScheme.primary,
                    ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: badgeBg,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        pet.isAdoption ? 'ADOPSI' : 'DIJUAL',
                        style: textTheme.labelSmall?.copyWith(
                          color: badgeFg,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        pet.name,
                        style: textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 4),
                Text(
                  '$priceText • ${_statusLabel(pet.status)}',
                  style: textTheme.bodySmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w700,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                if (pet.locationLabel.isNotEmpty) ...[
                  const SizedBox(height: 2),
                  Row(
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.location_on_outlined,
                          size: 13,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          pet.locationLabel,
                          style: textTheme.bodySmall,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (actionLabel != null && onActionTap != null) ...[
            const SizedBox(width: 8),
            FilledButton.tonal(
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 44),
                padding: const EdgeInsets.symmetric(horizontal: 12),
              ),
              onPressed: onActionTap,
              child: Text(actionLabel!),
            ),
          ],
        ],
      ),
    );
  }
}

class _PetFallbackThumbnail extends StatelessWidget {
  const _PetFallbackThumbnail({
    required this.backgroundColor,
    required this.iconColor,
  });

  final Color backgroundColor;
  final Color iconColor;

  @override
  Widget build(BuildContext context) {
    return ColoredBox(
      color: backgroundColor,
      child: Center(
        child: ExcludeSemantics(
          child: Icon(Icons.pets_rounded, color: iconColor, size: 28),
        ),
      ),
    );
  }
}
