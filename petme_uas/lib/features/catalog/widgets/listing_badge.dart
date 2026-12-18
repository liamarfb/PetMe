import 'package:material_ui/material_ui.dart';

import '../data/pet_model.dart';
import '../preview/petme_preview_theme.dart';

/// Badge `ADOPSI` (hijau) / `DIJUAL` (biru). Warna penuh dan kontras supaya
/// beda jelas dari tombol oranye (PRD: pemisahan alur ditandai warna kontras).
class ListingBadge extends StatelessWidget {
  const ListingBadge({super.key, required this.type});

  final ListingType type;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final isAdoption = type == ListingType.adoption;
    return Container(
      height: 22,
      padding: const EdgeInsets.symmetric(horizontal: 9),
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: isAdoption ? p.adoption : p.sale,
        borderRadius: BorderRadius.circular(11),
      ),
      child: Text(
        isAdoption ? 'ADOPSI' : 'DIJUAL',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.6,
        ),
      ),
    );
  }
}
