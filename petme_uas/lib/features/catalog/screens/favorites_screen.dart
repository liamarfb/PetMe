import 'package:material_ui/material_ui.dart';

import '../data/catalog_constants.dart';
import '../data/pet_model.dart';
import '../preview/petme_preview_theme.dart';
import '../providers/wishlist_provider.dart';
import '../widgets/favorite_button.dart';
import '../widgets/listing_badge.dart';
import '../widgets/pet_photo.dart';
import '../widgets/state_views.dart';
import '../widgets/warm_background.dart';
import 'pet_detail_screen.dart';

/// Halaman "Favorit Saya" (T06).
class FavoritesScreen extends StatefulWidget {
  const FavoritesScreen({
    super.key,
    required this.wishlist,
    this.onBrowse,
    this.onPrimaryAction,
    this.onChat,
  });

  final WishlistProvider wishlist;

  /// Pindah ke Beranda (dipakai tombol di halaman kosong).
  final VoidCallback? onBrowse;

  /// Callback aksi utama di Detail Hewan (Ajukan Adopsi / Beli Sekarang).
  final void Function(Pet pet)? onPrimaryAction;

  /// Callback membuka ruang chat dengan pemilik hewan (T12).
  final void Function(Pet pet)? onChat;

  @override
  State<FavoritesScreen> createState() => _FavoritesScreenState();
}

class _FavoritesScreenState extends State<FavoritesScreen> {
  @override
  void initState() {
    super.initState();
    if (!widget.wishlist.hasLoaded) {
      widget.wishlist.loadFavorites();
    }
  }

  void _openDetail(Pet pet) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PetDetailScreen(
          pet: pet,
          wishlist: widget.wishlist,
          onPrimaryAction: widget.onPrimaryAction,
          onChat: widget.onChat,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    return WarmBackground(
      paws: listPaws,
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: widget.wishlist,
          builder: (context, _) {
            final wishlist = widget.wishlist;
            final favorites = wishlist.favorites;
            Widget body;
            if (wishlist.isLoading && !wishlist.hasLoaded) {
              body = const Center(child: CircularProgressIndicator());
            } else if (wishlist.errorMessage != null && favorites.isEmpty) {
              body = MessageView(
                icon: Icons.wifi_off_rounded,
                title: 'Favorit gagal dimuat',
                message: wishlist.errorMessage,
                actionLabel: 'Coba Lagi',
                onAction: wishlist.loadFavorites,
              );
            } else if (favorites.isEmpty) {
              body = MessageView(
                icon: Icons.favorite_border_rounded,
                title: 'Belum ada hewan favorit',
                message: 'Tekan ikon ♡ di kartu hewan untuk menyimpannya di sini.',
                actionLabel: widget.onBrowse == null ? null : 'Cari hewan',
                onAction: widget.onBrowse,
              );
            } else {
              body = ListView.separated(
                padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                itemCount: favorites.length,
                separatorBuilder: (context, index) => const SizedBox(height: 12),
                itemBuilder: (context, index) => _FavoriteTile(
                  pet: favorites[index],
                  wishlist: wishlist,
                  onTap: () => _openDetail(favorites[index]),
                ),
              );
            }

            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 24, 20, 16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Favorit saya',
                        style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontSize: 23),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${favorites.length} hewan disimpan',
                        style: TextStyle(fontSize: 13, color: p.inkMuted),
                      ),
                    ],
                  ),
                ),
                Expanded(child: body),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _FavoriteTile extends StatelessWidget {
  const _FavoriteTile({required this.pet, required this.wishlist, required this.onTap});

  final Pet pet;
  final WishlistProvider wishlist;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final breed = pet.breed;
    return Container(
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(20),
        boxShadow: Theme.of(context).brightness == Brightness.dark ? null : p.softShadow,
        border: Theme.of(context).brightness == Brightness.dark ? Border.all(color: p.line) : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(14),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 88,
                      height: 88,
                      child: PetPhoto(
                        url: pet.imageUrls.isEmpty ? null : pet.imageUrls.first,
                        iconSize: 24,
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        ListingBadge(type: pet.listingType),
                        const SizedBox(height: 4),
                        Text(
                          pet.name,
                          style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: p.ink),
                        ),
                        Text(
                          breed == null || breed.isEmpty ? pet.category : '${pet.category} · $breed',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(fontSize: 12, color: p.inkMuted),
                        ),
                        Row(
                          children: [
                            Icon(Icons.location_on_outlined, size: 13, color: p.inkMuted),
                            const SizedBox(width: 3),
                            Flexible(
                              child: Text(
                                pet.city,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(fontSize: 12, color: p.inkMuted),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              priceLabel(pet),
                              style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: p.ink),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: 'Hapus ${pet.name} dari favorit',
            onPressed: () => toggleFavorite(context, wishlist, pet),
            style: IconButton.styleFrom(backgroundColor: p.accentTint),
            icon: Icon(Icons.favorite_rounded, color: p.accent),
          ),
        ],
      ),
    );
  }
}
