import 'package:material_ui/material_ui.dart';

import '../data/pet_model.dart';
import '../preview/petme_preview_theme.dart';
import '../providers/wishlist_provider.dart';

/// Tombol hati (T06). Area sentuh 48x48 dp sesuai aturan Android.
/// Setelah ditekan muncul snackbar dengan tombol "Urungkan".
class FavoriteButton extends StatelessWidget {
  const FavoriteButton({
    super.key,
    required this.pet,
    required this.wishlist,
    this.onSurface = false,
  });

  final Pet pet;
  final WishlistProvider wishlist;

  /// `true` kalau tombol ditaruh di atas foto (pakai lingkaran berlatar).
  final bool onSurface;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    return ListenableBuilder(
      listenable: wishlist,
      builder: (context, _) {
        final isFavorite = wishlist.isFavorite(pet.id);
        return Semantics(
          toggled: isFavorite,
          child: IconButton(
            tooltip: isFavorite ? 'Hapus dari favorit' : 'Simpan ke favorit',
            style: onSurface
                ? IconButton.styleFrom(
                    backgroundColor: p.surface.withValues(alpha: 0.95),
                  )
                : null,
            icon: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) =>
                  ScaleTransition(scale: animation, child: child),
              child: Icon(
                isFavorite ? Icons.favorite : Icons.favorite_border,
                key: ValueKey(isFavorite),
                color: isFavorite ? p.heart : p.ink,
              ),
            ),
            onPressed: () => toggleFavorite(context, wishlist, pet),
          ),
        );
      },
    );
  }
}

/// Panel ajakan masuk untuk Guest (artboard "Kondisi" di desain).
Future<void> showLoginPrompt(BuildContext context, WishlistProvider wishlist) {
  final p = context.petme;
  return showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(color: p.accentTint, shape: BoxShape.circle),
            child: Icon(Icons.favorite_rounded, color: p.accentStrong, size: 30),
          ),
          const SizedBox(height: 14),
          Text(
            'Masuk dulu untuk menyimpan favorit',
            textAlign: TextAlign.center,
            style: Theme.of(sheetContext).textTheme.titleMedium,
          ),
          const SizedBox(height: 6),
          Text(
            'Melihat dan mencari hewan tetap bisa tanpa akun.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 13, color: p.inkMuted),
          ),
          const SizedBox(height: 18),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                Navigator.of(sheetContext).pop();
                wishlist.onRequireLogin?.call();
              },
              child: const Text('Masuk'),
            ),
          ),
          TextButton(
            onPressed: () => Navigator.of(sheetContext).pop(),
            child: const Text('Nanti saja'),
          ),
        ],
      ),
    ),
  );
}

/// Dipakai juga oleh halaman Favorit Saya.
Future<void> toggleFavorite(
  BuildContext context,
  WishlistProvider wishlist,
  Pet pet,
) async {
  if (wishlist.isGuest) {
    await showLoginPrompt(context, wishlist);
    return;
  }
  final messenger = ScaffoldMessenger.of(context);
  messenger.hideCurrentSnackBar();
  try {
    final nowFavorite = await wishlist.toggle(pet);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          nowFavorite
              ? '${pet.name} disimpan ke favorit'
              : '${pet.name} dihapus dari favorit',
        ),
        action: SnackBarAction(
          label: 'Urungkan',
          onPressed: () => wishlist.toggle(pet).ignore(),
        ),
      ),
    );
  } catch (_) {
    messenger.showSnackBar(
      const SnackBar(content: Text('Favorit gagal disimpan. Coba lagi.')),
    );
  }
}
