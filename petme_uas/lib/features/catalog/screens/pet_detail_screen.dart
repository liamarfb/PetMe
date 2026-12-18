import 'package:material_ui/material_ui.dart';

import '../data/catalog_constants.dart';
import '../data/pet_model.dart';
import '../preview/petme_preview_theme.dart';
import '../providers/wishlist_provider.dart';
import '../widgets/clay_card.dart';
import '../widgets/favorite_button.dart';
import '../widgets/listing_badge.dart';
import '../widgets/motion.dart';
import '../widgets/photo_carousel.dart';
import '../widgets/warm_background.dart';

const _detailPaws = <PawMark>[
  PawMark(6, 470, 18, -20, 0.14),
  PawMark(360, 620, 20, 25, 0.14),
  PawMark(4, 780, 18, 15, 0.12),
];

/// Halaman Detail hewan (T04): carousel foto, info medis, profil pemilik.
class PetDetailScreen extends StatelessWidget {
  const PetDetailScreen({
    super.key,
    required this.pet,
    required this.wishlist,
    this.heroTag,
    this.onPrimaryAction,
    this.onChat,
  });

  final Pet pet;
  final WishlistProvider wishlist;

  /// Diisi kalau dibuka dari kartu Beranda, supaya foto "terbang" ke sini.
  final String? heroTag;

  /// "Ajukan adopsi" (Anggota 4) atau "Beli Sekarang" (Anggota 5).
  /// Kalau belum disambungkan, tombol menampilkan pesan sementara.
  final void Function(Pet pet)? onPrimaryAction;

  /// Buka ruang chat dengan pemilik (US07).
  final void Function(Pet pet)? onChat;

  void _notYet(BuildContext context, String feature) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('$feature sedang disiapkan anggota lain.')));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final photos = AspectRatio(
      aspectRatio: 1,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PhotoCarousel(imageUrls: pet.imageUrls),
            // Gradasi gelap tipis di bawah foto supaya titik carousel kebaca.
            const IgnorePointer(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(0, 0.4),
                    end: Alignment.bottomCenter,
                    colors: [Color(0x002B2420), Color(0x472B2420)],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return Scaffold(
      body: WarmBackground(
        paws: _detailPaws,
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    _RoundButton(
                      icon: Icons.chevron_left_rounded,
                      tooltip: 'Kembali',
                      onTap: () => Navigator.of(context).maybePop(),
                    ),
                    Expanded(
                      child: Text(
                        'Detail hewan',
                        textAlign: TextAlign.center,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    ),
                    Container(
                      decoration: BoxDecoration(
                        color: p.card,
                        shape: BoxShape.circle,
                        border: Border.all(color: p.line),
                      ),
                      child: FavoriteButton(pet: pet, wishlist: wishlist),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
                  children: [
                    heroTag == null ? photos : Hero(tag: heroTag!, child: photos),
                    FadeSlideIn(
                      delay: const Duration(milliseconds: 120),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          const SizedBox(height: 18),
                          Align(
                            alignment: Alignment.centerLeft,
                            child: ListingBadge(type: pet.listingType),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            pet.name,
                            style: TextStyle(
                              fontSize: 24,
                              fontWeight: FontWeight.w600,
                              letterSpacing: -0.4,
                              color: p.ink,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Icon(Icons.location_on_outlined, size: 15, color: p.inkMuted),
                              const SizedBox(width: 4),
                              Expanded(
                                child: Text(
                                  [
                                    '${pet.city}, ${pet.province}',
                                    if (pet.createdAt != null) uploadedLabel(pet.createdAt!),
                                  ].join(' · '),
                                  style: TextStyle(fontSize: 13, color: p.inkMuted),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Expanded(child: _InfoTile(value: pet.category, label: 'Kategori')),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _InfoTile(
                                  value: (pet.breed == null || pet.breed!.isEmpty) ? '-' : pet.breed!,
                                  label: 'Ras',
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: _InfoTile(
                                  value: pet.isVaccinated ? 'Sudah' : 'Belum',
                                  label: 'Vaksin',
                                  color: pet.isVaccinated ? p.adoption : p.inkMuted,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 16),
                          _OwnerCard(
                            name: pet.ownerName ?? 'Pemilik hewan',
                            onChat: () => onChat == null ? _notYet(context, 'Chat') : onChat!(pet),
                          ),
                          if ((pet.description ?? '').isNotEmpty) ...[
                            const SizedBox(height: 16),
                            Text('Tentang ${pet.name}', style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 6),
                            Text(
                              pet.description!,
                              style: TextStyle(fontSize: 14, height: 1.6, color: p.inkMuted),
                            ),
                          ],
                          const SizedBox(height: 16),
                          _MedicalCard(info: pet.medicalInfo),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              _BottomBar(
                pet: pet,
                onPressed: () => onPrimaryAction == null
                    ? _notYet(context, pet.isAdoption ? 'Form adopsi' : 'Checkout')
                    : onPrimaryAction!(pet),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// "diunggah 2 hari lalu".
String uploadedLabel(DateTime createdAt, {DateTime? now}) {
  final diff = (now ?? DateTime.now()).difference(createdAt);
  if (diff.inDays >= 1) return 'diunggah ${diff.inDays} hari lalu';
  if (diff.inHours >= 1) return 'diunggah ${diff.inHours} jam lalu';
  return 'baru diunggah';
}

class _RoundButton extends StatelessWidget {
  const _RoundButton({required this.icon, required this.tooltip, required this.onTap});

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    return IconButton(
      tooltip: tooltip,
      onPressed: onTap,
      style: IconButton.styleFrom(
        backgroundColor: p.card,
        side: BorderSide(color: p.line),
        fixedSize: const Size(44, 44),
      ),
      icon: Icon(icon, color: p.ink),
    );
  }
}

class _InfoTile extends StatelessWidget {
  const _InfoTile({required this.value, required this.label, this.color});

  final String value;
  final String label;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    return SoftCard(
      radius: 16,
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      child: Column(
        children: [
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: color ?? p.ink),
          ),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: p.inkMuted)),
        ],
      ),
    );
  }
}

class _OwnerCard extends StatelessWidget {
  const _OwnerCard({required this.name, required this.onChat});

  final String name;
  final VoidCallback onChat;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    return SoftCard(
      padding: const EdgeInsets.all(12),
      child: Row(
        children: [
          CircleAvatar(
            radius: 22,
            backgroundColor: p.accentTint,
            foregroundColor: p.accentDark,
            child: Text(name.isEmpty ? '?' : name[0].toUpperCase()),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pemilik', style: TextStyle(fontSize: 12, color: p.inkMuted)),
                Text(
                  name,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.ink),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: 'Chat pemilik',
            onPressed: onChat,
            style: IconButton.styleFrom(backgroundColor: p.accentTint),
            icon: Icon(Icons.chat_bubble_outline_rounded, color: p.accentDark),
          ),
        ],
      ),
    );
  }
}

class _MedicalCard extends StatelessWidget {
  const _MedicalCard({required this.info});

  final String? info;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final items = (info ?? '')
        .split(RegExp(r'[\n;]'))
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();
    return SoftCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.assignment_turned_in_outlined, size: 20, color: p.adoption),
              const SizedBox(width: 8),
              Text('Info medis', style: Theme.of(context).textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: 10),
          if (items.isEmpty)
            Text('Pemilik belum menulis info medis.', style: TextStyle(fontSize: 13, color: p.inkMuted))
          else
            for (final item in items)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(top: 7, right: 8),
                      decoration: BoxDecoration(color: p.adoption, shape: BoxShape.circle),
                    ),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(fontSize: 13, height: 1.5, color: p.inkMuted),
                      ),
                    ),
                  ],
                ),
              ),
        ],
      ),
    );
  }
}

class _BottomBar extends StatelessWidget {
  const _BottomBar({required this.pet, required this.onPressed});

  final Pet pet;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 18),
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.line)),
      ),
      child: Row(
        children: [
          Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                pet.isAdoption ? 'Biaya adopsi' : 'Harga',
                style: TextStyle(fontSize: 12, color: p.inkMuted),
              ),
              Text(
                priceLabel(pet),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: p.ink),
              ),
            ],
          ),
          const SizedBox(width: 16),
          Expanded(
            child: FilledButton(
              onPressed: onPressed,
              // Teks persis US06-AC1 untuk hewan dijual.
              child: Text(pet.isAdoption ? 'Ajukan adopsi' : 'Beli Sekarang'),
            ),
          ),
        ],
      ),
    );
  }
}
