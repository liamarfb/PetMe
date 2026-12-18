import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../data/catalog_constants.dart';
import '../data/pet_model.dart';
import '../data/pet_query.dart';
import '../preview/petme_preview_theme.dart';
import '../providers/catalog_provider.dart';
import '../providers/wishlist_provider.dart';
import '../widgets/pet_card.dart';
import '../widgets/petme_logo.dart';
import '../widgets/state_views.dart';
import '../widgets/animated_text.dart';
import '../widgets/line_icons.dart';
import '../widgets/motion.dart';
import '../widgets/warm_background.dart';
import 'filter_sheet.dart';
import 'location_sheet.dart';
import 'pet_detail_screen.dart';

/// Beranda katalog (T04 + T05), desain 8C.
class HomeCatalogScreen extends StatefulWidget {
  const HomeCatalogScreen({
    super.key,
    required this.catalog,
    required this.wishlist,
    this.userName,
    this.onPrimaryAction,
    this.onChat,
  });

  final CatalogProvider catalog;
  final WishlistProvider wishlist;

  /// Nama depan pengguna yang login. `null` untuk Guest.
  final String? userName;

  /// Callback aksi utama di Detail Hewan (Ajukan Adopsi / Beli Sekarang).
  final void Function(Pet pet)? onPrimaryAction;

  /// Callback membuka ruang chat dengan pemilik hewan (T12).
  final void Function(Pet pet)? onChat;

  @override
  State<HomeCatalogScreen> createState() => _HomeCatalogScreenState();
}

class _HomeCatalogScreenState extends State<HomeCatalogScreen> {
  final _searchController = TextEditingController();
  final _resultsKey = GlobalKey();

  CatalogProvider get _catalog => widget.catalog;

  @override
  void initState() {
    super.initState();
    _searchController.text = _catalog.query.keyword;
    if (_catalog.status == LoadStatus.initial) {
      _catalog.loadPets();
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _openFilter() async {
    final result = await showFilterSheet(context, _catalog.query);
    if (result != null) {
      _catalog.applyFilters(result);
    }
  }

  Future<void> _openLocation() async {
    final result = await showLocationSheet(context, _catalog.query);
    if (result != null) {
      _catalog.applyFilters(result);
    }
  }

  /// Tombol Enter / "Cari" di keyboard: cari sekarang, tutup keyboard,
  /// lalu gulir ke hasil supaya tidak perlu scroll sendiri.
  void _submitSearch(String keyword) {
    FocusScope.of(context).unfocus();
    _catalog.searchNow(keyword);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final target = _resultsKey.currentContext;
      if (target != null) {
        Scrollable.ensureVisible(
          target,
          duration: const Duration(milliseconds: 350),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _clearSearch() {
    _searchController.clear();
    _catalog.searchNow('');
  }

  /// "Semua" mengosongkan pilihan. Kategori lain: ketuk untuk menambah,
  /// ketuk lagi untuk menghapus (bisa pilih lebih dari satu).
  void _selectCategory(String? category) {
    final query = _catalog.query;
    if (category == null) {
      _catalog.applyFilters(query.copyWith(category: null));
      return;
    }
    final next = {...query.selectedCategories};
    if (!next.remove(category)) next.add(category);
    _catalog.applyFilters(query.copyWith(category: null, categories: next));
  }

  void _resetAll() {
    _searchController.clear();
    _catalog.resetAll();
  }

  /// Saran saat hasil kosong: langsung coba satu kategori.
  void _tryCategory(String category) {
    _searchController.clear();
    _catalog.setKeyword('');
    _catalog.applyFilters(PetQuery(category: category));
  }

  void _openDetail(Pet pet) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (context) => PetDetailScreen(
          pet: pet,
          wishlist: widget.wishlist,
          heroTag: petHeroTag(pet.id),
          onPrimaryAction: widget.onPrimaryAction,
          onChat: widget.onChat,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return WarmBackground(
      child: SafeArea(
        bottom: false,
        child: ListenableBuilder(
          listenable: _catalog,
          builder: (context, _) => RefreshIndicator(
            onRefresh: _catalog.loadPets,
            child: CustomScrollView(
              // Geser layar = keyboard tertutup.
              keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
              slivers: [
                SliverToBoxAdapter(child: _buildTop(context)),
                ..._buildResults(context),
                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTop(BuildContext context) {
    final p = context.petme;
    final query = _catalog.query;
    final name = widget.userName;
    // Saat mencari, bagian promosi & kategori disembunyikan supaya hasil langsung terlihat.
    final searching = query.keyword.trim().isNotEmpty;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FadeSlideIn(
            delay: const Duration(milliseconds: 0),
            child: Row(
              children: [
                const PetMeLogo(),
                const Spacer(),
                _LocationButton(query: query, onTap: _openLocation),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FadeSlideIn(
            delay: const Duration(milliseconds: 70),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Sapaan terus diketik-hapus-ketik, nama berwarna oranye.
                TypewriterText(
                  prefix: 'Halo, ',
                  highlight: name ?? 'selamat datang',
                  style: TextStyle(fontSize: 15, color: p.inkMuted, fontWeight: FontWeight.w500),
                  highlightColor: p.accentStrong,
                ),
                const SizedBox(height: 4),
                // Huruf judul muncul satu per satu, diam, hilang, lalu muncul lagi.
                LetterReveal(
                  text: 'Temukan teman baru\nuntuk di rumah',
                  highlight: 'teman baru',
                  highlightColor: p.accentStrong,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.6,
                  ),
                  delay: const Duration(milliseconds: 350),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          FadeSlideIn(
            delay: const Duration(milliseconds: 140),
            child: _SearchRow(
              controller: _searchController,
              filterCount: query.activeFilterCount,
              onChanged: _catalog.setKeyword,
              onSubmitted: _submitSearch,
              onClear: _clearSearch,
              onFilter: _openFilter,
            ),
          ),
          _ActiveFilters(
            query: query,
            onRemove: _catalog.applyFilters,
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            alignment: Alignment.topCenter,
            child: searching
                ? const SizedBox(width: double.infinity)
                : Column(
                    children: [
                      const SizedBox(height: 16),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 210),
                        child: const _TrustCard(),
                      ),
                      const SizedBox(height: 16),
                      FadeSlideIn(
                        delay: const Duration(milliseconds: 280),
                        child: _CategoryRow(selected: query.selectedCategories, onSelect: _selectCategory),
                      ),
                    ],
                  ),
          ),
          const SizedBox(height: 14),
          FadeSlideIn(
            delay: const Duration(milliseconds: 340),
            child: _TypeChips(
              selected: query.listingType,
              onSelect: _catalog.setListingType,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            key: _resultsKey,
            crossAxisAlignment: CrossAxisAlignment.baseline,
            textBaseline: TextBaseline.alphabetic,
            children: [
              Expanded(
                child: Text(
                  searching ? 'Hasil untuk "${query.keyword.trim()}"' : 'Hewan tersedia',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(fontSize: 16),
                ),
              ),
              if (_catalog.status == LoadStatus.loaded && _catalog.pets.isNotEmpty)
                Text(
                  '${_catalog.pets.length} hewan',
                  style: TextStyle(fontSize: 12, color: p.inkMuted),
                ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }

  List<Widget> _buildResults(BuildContext context) {
    final catalog = _catalog;
    if (catalog.isLoading || catalog.status == LoadStatus.initial) {
      return const [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: 20),
          sliver: CatalogLoadingGrid(),
        ),
      ];
    }
    if (catalog.hasError) {
      return [
        SliverToBoxAdapter(
          child: FadeSlideIn(child: MessageView(
            icon: Icons.wifi_off_rounded,
            title: catalog.isNetworkError
                ? 'Gagal memuat. Periksa koneksi internetmu'
                : 'Gagal memuat data',
            message: catalog.errorMessage,
            actionLabel: 'Coba Lagi',
            onAction: catalog.loadPets,
          )),
        ),
      ];
    }
    if (catalog.isEmptyBecauseOfSearch) {
      return [
        SliverToBoxAdapter(
          child: FadeSlideIn(child: MessageView(
            icon: Icons.search_off_rounded,
            title: 'Hewan yang kamu cari tidak ditemukan',
            message: 'Coba kategori lain:',
            extra: Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                for (final category in petCategories.take(3))
                  ActionChip(
                    avatar: LineIcon(iconForCategory(category), size: 18, color: context.petme.ink),
                    label: Text(category),
                    onPressed: () => _tryCategory(category),
                  ),
              ],
            ),
            actionLabel: 'Hapus pencarian',
            onAction: _resetAll,
          )),
        ),
      ];
    }
    if (catalog.isEmpty) {
      return const [
        SliverToBoxAdapter(
          child: FadeSlideIn(child: MessageView(
            icon: Icons.pets,
            title: 'Belum ada hewan tersedia saat ini',
            message: 'Hewan baru biasanya muncul tiap hari. Coba cek lagi nanti.',
          )),
        ),
      ];
    }
    return [
      SliverPadding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        sliver: SliverGrid(
          gridDelegate: catalogGridDelegate,
          delegate: SliverChildBuilderDelegate(
            (context, index) {
              final pet = catalog.pets[index];
              return FadeSlideIn(
                key: ValueKey('kartu-${pet.id}-${catalog.query.hashCode}'),
                delay: Duration(milliseconds: 60 * (index < 6 ? index : 6)),
                offsetY: 24,
                child: PetCard(
                  pet: pet,
                  wishlist: widget.wishlist,
                  onTap: () => _openDetail(pet),
                ),
              );
            },
            childCount: catalog.pets.length,
          ),
        ),
      ),
    ];
  }
}

class _LocationButton extends StatelessWidget {
  const _LocationButton({required this.query, required this.onTap});

  final PetQuery query;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final label = query.city != null
        ? '${query.city}, ${query.province}'
        : query.province ?? 'Semua lokasi';
    return Material(
      color: p.card,
      shape: StadiumBorder(side: BorderSide(color: p.line)),
      child: InkWell(
        customBorder: const StadiumBorder(),
        onTap: onTap,
        child: Container(
          height: 40,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.location_on_outlined, size: 16, color: p.accentStrong),
              const SizedBox(width: 4),
              Text(
                label,
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: p.ink),
              ),
              Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: p.ink),
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchRow extends StatelessWidget {
  const _SearchRow({
    required this.controller,
    required this.filterCount,
    required this.onChanged,
    required this.onSubmitted,
    required this.onClear,
    required this.onFilter,
  });

  final TextEditingController controller;
  final int filterCount;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;
  final VoidCallback onClear;
  final VoidCallback onFilter;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final pill = OutlineInputBorder(
      borderRadius: BorderRadius.circular(26),
      borderSide: BorderSide(color: p.line),
    );
    return Row(
      children: [
        Expanded(
          child: TextField(
            controller: controller,
            onChanged: onChanged,
            // Di HP, tombol Enter di keyboard berubah jadi tombol "Cari" (ikon kaca pembesar).
            textInputAction: TextInputAction.search,
            onSubmitted: onSubmitted,
            decoration: InputDecoration(
              hintText: 'Cari nama atau ras',
              hintStyle: TextStyle(color: p.inkMuted, fontSize: 14),
              prefixIcon: Icon(Icons.search_rounded, color: p.inkMuted),
              suffixIcon: ValueListenableBuilder<TextEditingValue>(
                valueListenable: controller,
                builder: (context, value, _) => value.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        tooltip: 'Hapus pencarian',
                        onPressed: onClear,
                        icon: Icon(Icons.close_rounded, color: p.inkMuted),
                      ),
              ),
              contentPadding: const EdgeInsets.symmetric(vertical: 15),
              border: pill,
              enabledBorder: pill,
              focusedBorder: pill.copyWith(
                borderSide: BorderSide(color: p.accent, width: 1.5),
              ),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Badge(
          isLabelVisible: filterCount > 0,
          label: Text('$filterCount'),
          backgroundColor: p.ink,
          child: Material(
            color: p.accentStrong,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: onFilter,
              child: const SizedBox(
                width: 52,
                height: 52,
                child: Icon(
                  Icons.tune_rounded,
                  color: Colors.white,
                  semanticLabel: 'Filter',
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Kartu oranye "Adopsi atau beli, semuanya aman" (ide alur utama dari Anggota 1).
class _TrustCard extends StatelessWidget {
  const _TrustCard();

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    // Ikon garis putih transparan (tanpa ColorFiltered/Opacity yang berat).
    Widget whiteIcon(PetIcon icon, double size, double angle) => Transform.rotate(
      angle: angle,
      child: LineIcon(icon, size: size, color: const Color(0x66FFFFFF), strokeWidth: 2),
    );
    Widget pill(IconData icon, String label, VoidCallback onTap) => PressScale(
      onTap: onTap,
      child: Container(
      height: 28,
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: Colors.white),
          const SizedBox(width: 5),
          Text(
            label,
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w500,
              color: Colors.white,
            ),
          ),
          const SizedBox(width: 2),
          const Icon(Icons.chevron_right_rounded, size: 14, color: Colors.white),
        ],
      ),
    ),
    );

    return Container(
      width: double.infinity,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        color: p.accentStrong,
        borderRadius: BorderRadius.circular(22),
      ),
      child: Stack(
        children: [
          Positioned(
            right: -10,
            bottom: -14,
            child: Bobbing(
              distance: 3,
              period: const Duration(milliseconds: 3200),
              child: Icon(
                Icons.pets,
                size: 96,
                color: Colors.white.withValues(alpha: 0.22),
              ),
            ),
          ),
          // Ikon kecil di kiri jejak kaki besar.
          Positioned.fill(
            child: ExcludeSemantics(
              child: Stack(
                  children: [
                    Positioned(right: 104, top: 12, child: Bobbing(phase: 0.0, child: whiteIcon(PetIcon.cat, 20, -0.24))),
                    Positioned(right: 146, top: 30, child: Bobbing(phase: 0.35, distance: 5, child: whiteIcon(PetIcon.bird, 16, 0.2))),
                    Positioned(right: 112, top: 44, child: Bobbing(phase: 0.7, child: whiteIcon(PetIcon.dog, 16, 0.18))),
                    Positioned(
                      right: 158,
                      top: 8,
                      child: Transform.rotate(
                        angle: 0.5,
                        child: const Icon(Icons.pets, size: 12, color: Color(0x52FFFFFF)),
                      ),
                    ),
                  ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Adopsi atau beli,\nsemuanya aman',
                  style: TextStyle(
                    fontSize: 16,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 8,
                  runSpacing: 6,
                  children: [
                    pill(Icons.favorite_border_rounded, 'Kuesioner adopsi', () => _showFlowInfo(context, adoption: true)),
                    pill(Icons.verified_user_outlined, 'Rekber 2×24 jam', () => _showFlowInfo(context, adoption: false)),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoryRow extends StatelessWidget {
  const _CategoryRow({required this.selected, required this.onSelect});

  final Set<String> selected;
  final ValueChanged<String?> onSelect;

  @override
  Widget build(BuildContext context) {
    final items = <String?>[null, ...petCategories];
    // Baris dibuat selebar layar (keluar dari jarak tepi 20 px) supaya tidak
    // terlihat terpotong, dan bisa digeser pakai mouse/trackpad di Chrome.
    return SizedBox(
      height: 92,
      child: OverflowBox(
        maxWidth: MediaQuery.sizeOf(context).width,
        child: ScrollConfiguration(
          behavior: ScrollConfiguration.of(context).copyWith(
            dragDevices: PointerDeviceKind.values.toSet(),
          ),
          child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        itemCount: items.length,
        separatorBuilder: (context, index) => const SizedBox(width: 10),
        itemBuilder: (context, index) {
          final category = items[index];
          return _CategoryTile(
            label: category ?? 'Semua',
            icon: iconForCategory(category),
            active: category == null ? selected.isEmpty : selected.contains(category),
            onTap: () => onSelect(category),
          );
        },
      ),
        ),
      ),
    );
  }
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    required this.label,
    required this.icon,
    required this.active,
    required this.onTap,
  });

  final String label;
  final PetIcon icon;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    return Semantics(
      selected: active,
      button: true,
      child: PressScale(
        onTap: onTap,
        scale: 0.92,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          width: 72,
          padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 4),
          decoration: BoxDecoration(
            color: active ? null : p.card,
            gradient: active ? p.accentGradient : null,
            boxShadow: active ? p.accentShadow : null,
            // Mode gelap: garis tepi tipis supaya kotak tidak menyatu dengan latar.
            border: !active && Theme.of(context).brightness == Brightness.dark
                ? Border.all(color: p.line)
                : null,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: active ? Colors.white.withValues(alpha: 0.22) : p.soft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: LineIcon(icon, size: 24, color: active ? Colors.white : p.ink),
              ),
              const SizedBox(height: 6),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: active ? FontWeight.w600 : FontWeight.w500,
                  color: active ? Colors.white : p.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TypeChips extends StatelessWidget {
  const _TypeChips({required this.selected, required this.onSelect});

  final ListingType? selected;
  final ValueChanged<ListingType?> onSelect;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    Widget chip(String label, ListingType? type) {
      final on = selected == type;
      return Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Semantics(
          selected: on,
          button: true,
          child: PressScale(
            onTap: () => onSelect(type),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              height: 40,
              padding: const EdgeInsets.symmetric(horizontal: 18),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: on ? p.accentTint : p.card,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(
                  color: on ? p.accent : p.line,
                  width: on ? 1.5 : 1,
                ),
              ),
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: on ? FontWeight.w600 : FontWeight.w500,
                  color: on ? p.accentDark : p.ink,
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Row(
      children: [
        chip('Semua', null),
        chip('Adopsi', ListingType.adoption),
        chip('Dijual', ListingType.sale),
      ],
    );
  }
}


/// Chip filter yang sedang aktif di bawah kotak cari, masing-masing bisa dihapus (×).
class _ActiveFilters extends StatelessWidget {
  const _ActiveFilters({required this.query, required this.onRemove});

  final PetQuery query;
  final ValueChanged<PetQuery> onRemove;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final chips = <(String, PetQuery)>[
      for (final c in query.selectedCategories)
        (c, query.copyWith(category: null, categories: {...query.selectedCategories}..remove(c))),
      if (query.minPrice != null || query.maxPrice != null)
        (_priceText(query), query.copyWith(minPrice: null, maxPrice: null)),
      if (query.province != null)
        (query.city ?? query.province!, query.copyWith(province: null, city: null)),
    ];
    return AnimatedSize(
      duration: const Duration(milliseconds: 200),
      alignment: Alignment.topCenter,
      child: chips.isEmpty
          ? const SizedBox(width: double.infinity)
          : Padding(
              padding: const EdgeInsets.only(top: 10),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (label, without) in chips)
                    InputChip(
                      label: Text(label),
                      labelStyle: TextStyle(fontSize: 12, color: p.accentDark, fontWeight: FontWeight.w600),
                      backgroundColor: p.accentTint,
                      side: BorderSide.none,
                      shape: const StadiumBorder(),
                      deleteIconColor: p.accentDark,
                      onDeleted: () => onRemove(without),
                      deleteButtonTooltipMessage: 'Hapus filter $label',
                    ),
                ],
              ),
            ),
    );
  }

  static String _priceText(PetQuery q) {
    final min = q.minPrice;
    final max = q.maxPrice;
    if (min != null && max != null) return '${formatRupiah(min)} – ${formatRupiah(max)}';
    if (min != null) return '≥ ${formatRupiah(min)}';
    return '≤ ${formatRupiah(max!)}';
  }
}


/// Penjelasan singkat alur Adopsi / Rekber dari pil di kartu oranye.
///
/// Katalog (Anggota 2) hanya MENJELASKAN alurnya. Fiturnya sendiri dibuat anggota lain:
/// - Kuesioner adopsi & persetujuan pemilik: Anggota 4 (T10–T11, `lib/features/adoption/`)
/// - Checkout, Rekber 2×24 jam & komplain: Anggota 5 (T13–T16, `lib/features/transaction/`)
void _showFlowInfo(BuildContext context, {required bool adoption}) {
  final p = context.petme;
  final steps = adoption
      ? const [
          ('Pilih hewan berlabel ADOPSI', 'Buka detail, lalu tekan "Ajukan adopsi".'),
          ('Isi kuesioner singkat', 'Pengalaman merawat, kondisi rumah, dan komitmen.'),
          ('Tunggu keputusan pemilik', 'Pemilik meninjau lalu menerima atau menolak.'),
        ]
      : const [
          ('Tekan "Beli Sekarang"', 'Pilih metode bayar di halaman checkout.'),
          ('Dana ditahan PetMe (Rekber)', 'Penjual baru menerima uang setelah hewan sampai.'),
          ('Konfirmasi "Hewan Diterima"', 'Atau otomatis selesai 2×24 jam setelah dikirim, jika tidak ada komplain.'),
        ];
  showModalBottomSheet<void>(
    context: context,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            adoption ? 'Cara adopsi di PetMe' : 'Beli aman dengan Rekber',
            style: Theme.of(sheetContext).textTheme.titleLarge,
          ),
          const SizedBox(height: 16),
          for (var i = 0; i < steps.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(color: p.accentTint, shape: BoxShape.circle),
                    child: Text(
                      '${i + 1}',
                      style: TextStyle(fontWeight: FontWeight.w700, color: p.accentDark),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(steps[i].$1, style: const TextStyle(fontWeight: FontWeight.w600)),
                        const SizedBox(height: 2),
                        Text(steps[i].$2, style: TextStyle(fontSize: 13, color: p.inkMuted)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () => Navigator.of(sheetContext).pop(),
              child: const Text('Mengerti'),
            ),
          ),
        ],
      ),
    ),
  );
}
