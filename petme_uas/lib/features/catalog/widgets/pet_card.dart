import 'package:material_ui/material_ui.dart';

import '../data/catalog_constants.dart';
import '../data/pet_model.dart';
import '../preview/petme_preview_theme.dart';
import '../providers/wishlist_provider.dart';
import 'favorite_button.dart';
import 'listing_badge.dart';
import 'motion.dart';
import 'pet_photo.dart';

/// Tag Hero supaya foto "terbang" dari kartu ke halaman Detail.
String petHeroTag(String petId) => 'pet-photo-$petId';

/// Kartu hewan di Beranda (US01-AC1): foto, nama, kategori, lokasi, badge.
/// Foto langsung di atas latar krim, teks di bawahnya.
class PetCard extends StatelessWidget {
  const PetCard({
    super.key,
    required this.pet,
    required this.wishlist,
    required this.onTap,
  });

  final Pet pet;
  final WishlistProvider wishlist;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final breed = pet.breed;
    return Semantics(
      button: true,
      label:
          '${pet.name}, ${pet.category}, ${pet.city}, ${priceLabel(pet)}, '
          '${pet.isAdoption ? 'adopsi' : 'dijual'}',
      child: PressScale(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AspectRatio(
              aspectRatio: 4 / 5,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: petHeroTag(pet.id),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(18),
                      child: PetPhoto(
                        url: pet.imageUrls.isEmpty ? null : pet.imageUrls.first,
                      ),
                    ),
                  ),
                  Positioned(
                    top: 8,
                    left: 8,
                    child: ListingBadge(type: pet.listingType),
                  ),
                  Positioned(
                    top: 0,
                    right: 0,
                    child: FavoriteButton(
                      pet: pet,
                      wishlist: wishlist,
                      onSurface: true,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.baseline,
                    textBaseline: TextBaseline.alphabetic,
                    children: [
                      Expanded(
                        child: Text(
                          pet.name,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: p.ink,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Text(
                        priceLabel(pet),
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: p.ink,
                        ),
                      ),
                    ],
                  ),
                  Text(
                    breed == null || breed.isEmpty
                        ? pet.category
                        : '${pet.category} · $breed',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: p.inkMuted),
                  ),
                  Row(
                    children: [
                      Icon(Icons.location_on_outlined, size: 13, color: p.inkMuted),
                      const SizedBox(width: 3),
                      Expanded(
                        child: Text(
                          pet.city,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: p.inkMuted),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
