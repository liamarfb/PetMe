import 'package:material_ui/material_ui.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/config/supabase_config.dart';
import '../data/catalog_repository.dart';
import '../data/catalog_seeder.dart';
import '../data/supabase_catalog_repository.dart';
import '../data/supabase_wishlist_repository.dart';

import '../data/dummy_catalog_repository.dart';
import '../data/wishlist_repository.dart';
import '../providers/catalog_provider.dart';
import '../providers/wishlist_provider.dart';
import '../screens/favorites_screen.dart';
import '../screens/home_catalog_screen.dart';
import '../widgets/petme_fonts.dart';
import 'petme_preview_theme.dart';
import 'preview_login_screen.dart';
import 'wishlist_rls_check.dart';

/// PREVIEW modul katalog (Anggota 2), pakai data contoh tanpa Supabase.
///
/// Jalankan dengan:
///   flutter run -d chrome -t lib/features/catalog/preview/catalog_preview_main.dart
///
/// Tanpa --dart-define : pakai data contoh (dummy).
/// Dengan --dart-define SUPABASE_URL & SUPABASE_ANON_KEY : pakai Supabase sungguhan
/// (katalog dari tabel `pets`, favorit ke tabel `wishlists`, login akun asli).
///
/// File ini TIDAK menggantikan `lib/main.dart` milik Anggota 1. Menu bawah di
/// sini hanya tiruan supaya layar katalog bisa dicoba.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await loadPetMeFonts(); // Poppins, tanpa pubspec/package
  final useSupabase = SupabaseConfig.supabaseUrl.isNotEmpty;
  // Cek cepat di terminal: key yang benar-benar terbaca aplikasi (tanpa menampilkan semuanya).
  final key = SupabaseConfig.activePublishableKey;
  debugPrint('[PetMe] URL: "${SupabaseConfig.supabaseUrl}"');
  debugPrint('[PetMe] KEY: ${key.length} huruf, awal "${key.length > 18 ? key.substring(0, 18) : key}", '
      'akhir "${key.length > 4 ? key.substring(key.length - 4) : ''}"');
  if (useSupabase) {
    await SupabaseConfig.initialize();
  }
  runApp(CatalogPreviewApp(useSupabase: useSupabase));
}

class CatalogPreviewApp extends StatefulWidget {
  const CatalogPreviewApp({super.key, this.useSupabase = false});

  final bool useSupabase;

  @override
  State<CatalogPreviewApp> createState() => _CatalogPreviewAppState();
}

class _CatalogPreviewAppState extends State<CatalogPreviewApp> {
  final _dummy = DummyCatalogRepository();
  late final CatalogRepository _catalogRepository =
      widget.useSupabase ? SupabaseCatalogRepository() : _dummy;
  late final _catalog = CatalogProvider(_catalogRepository);
  late final _wishlist = WishlistProvider(
    widget.useSupabase ? SupabaseWishlistRepository() : DummyWishlistRepository(),
  );

  /// Masuk. Supabase: akun asli + nama dari tabel `profiles`. Dummy: nama dari email.
  Future<String?> _login(String email, String password) async {
    String name;
    if (widget.useSupabase) {
      try {
        final auth = Supabase.instance.client.auth;
        final result = await auth.signInWithPassword(email: email, password: password);
        final profile = await Supabase.instance.client
            .from('profiles')
            .select('full_name')
            .eq('id', result.user!.id)
            .maybeSingle();
        final full = (profile?['full_name'] as String? ?? '').trim();
        name = full.isEmpty ? _nameFromEmail(email) : full.split(' ').first;
      } on AuthException catch (error) {
        return error.message.toLowerCase().contains('invalid')
            ? 'Email atau kata sandi salah.'
            : error.message;
      } catch (_) {
        return 'Tidak bisa masuk. Cek koneksi internetmu.';
      }
    } else {
      name = _nameFromEmail(email);
    }
    _userName.value = name;
    _showLogin.value = false;
    _wishlist.loadFavorites();
    _autoSeedIfEmpty();
    return null;
  }

  /// Daftar akun Supabase, sama seperti halaman Daftar Anggota 1:
  /// `full_name` dikirim ke metadata supaya profil dibuat otomatis oleh trigger.
  Future<String?> _register(String name, String email, String password) async {
    try {
      final result = await Supabase.instance.client.auth.signUp(
        email: email,
        password: password,
        data: {'full_name': name},
      );
      if (result.session == null) {
        return 'Akun dibuat. Buka email $email lalu klik tautan konfirmasi, '
            'setelah itu masuk di sini.';
      }
      _userName.value = name.split(' ').first;
      _showLogin.value = false;
      _wishlist.loadFavorites();
      _autoSeedIfEmpty();
      return null;
    } on AuthException catch (error) {
      return error.message;
    } catch (_) {
      return 'Tidak bisa mendaftar. Cek koneksi internetmu.';
    }
  }

  /// Kalau tabel `pets` masih kosong, langsung isi 16 hewan contoh setelah masuk.
  /// Kalau sudah ada isinya (misalnya akun kedua masuk), tidak dobel.
  Future<void> _autoSeedIfEmpty() async {
    if (!widget.useSupabase) return;
    try {
      final any = await Supabase.instance.client.from('pets').select('id').limit(1);
      if (any.isNotEmpty) return;
      final count = await CatalogSeeder().seedSamplePets();
      if (count > 0) _catalog.loadPets();
    } catch (_) {
      // Diam saja: tombol "Isi 16 hewan contoh" di tab Profil tetap bisa dipakai.
    }
  }

  Future<void> _logout() async {
    if (widget.useSupabase) {
      await Supabase.instance.client.auth.signOut();
    }
    _userName.value = null;
    _showLogin.value = true;
    _wishlist.loadFavorites();
  }

  static String _nameFromEmail(String email) {
    final raw = email.split('@').first.split(RegExp(r'[._]')).first;
    return raw.isEmpty ? 'Pengguna' : raw[0].toUpperCase() + raw.substring(1);
  }
  final _themeMode = ValueNotifier(ThemeMode.light);
  final _userName = ValueNotifier<String?>(null);

  /// `true` = tampilkan halaman Masuk. Aplikasi dibuka di halaman Masuk,
  /// tapi bisa "Lihat-lihat dulu" sebagai Guest.
  final _showLogin = ValueNotifier(true);

  @override
  void dispose() {
    _catalog.dispose();
    _wishlist.dispose();
    _themeMode.dispose();
    _userName.dispose();
    _showLogin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: _themeMode,
      builder: (context, mode, _) => MaterialApp(
        title: 'PetMe · Preview katalog',
        debugShowCheckedModeBanner: false,
        theme: buildPetMeTheme(Brightness.light),
        darkTheme: buildPetMeTheme(Brightness.dark),
        themeMode: mode,
        builder: (context, child) => _PhoneFrame(child: child!),
        home: ValueListenableBuilder(
          valueListenable: _showLogin,
          builder: (context, showLogin, _) => AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: showLogin
                ? PreviewLoginScreen(
                    key: const ValueKey('masuk'),
                    usesSupabase: widget.useSupabase,
                    onLogin: _login,
                    onRegister: widget.useSupabase ? _register : null,
                    onGuest: () {
                      _userName.value = null;
                      _showLogin.value = false;
                    },
                  )
                : _PreviewShell(
                    key: const ValueKey('aplikasi'),
                    catalog: _catalog,
                    wishlist: _wishlist,
                    repository: _dummy,
                    useSupabase: widget.useSupabase,
                    onLogout: _logout,
                    themeMode: _themeMode,
                    userName: _userName,
                    showLogin: _showLogin,
                  ),
          ),
        ),
      ),
    );
  }
}

/// Di layar lebar (Chrome di laptop), aplikasi ditampilkan selebar HP (412 px).
class _PhoneFrame extends StatelessWidget {
  const _PhoneFrame({required this.child});

  static const _phoneWidth = 412.0;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    if (media.size.width <= 600) {
      return child;
    }
    return ColoredBox(
      color: const Color(0xFF2B2622),
      child: Center(
        child: SizedBox(
          width: _phoneWidth,
          child: MediaQuery(
            data: media.copyWith(size: Size(_phoneWidth, media.size.height)),
            child: ClipRect(child: child),
          ),
        ),
      ),
    );
  }
}

class _PreviewShell extends StatefulWidget {
  const _PreviewShell({
    super.key,
    required this.showLogin,
    required this.useSupabase,
    required this.onLogout,
    required this.catalog,
    required this.wishlist,
    required this.repository,
    required this.themeMode,
    required this.userName,
  });

  final CatalogProvider catalog;
  final WishlistProvider wishlist;
  final DummyCatalogRepository repository;
  final ValueNotifier<ThemeMode> themeMode;
  final ValueNotifier<String?> userName;
  final ValueNotifier<bool> showLogin;
  final bool useSupabase;
  final Future<void> Function() onLogout;

  @override
  State<_PreviewShell> createState() => _PreviewShellState();
}

class _PreviewShellState extends State<_PreviewShell> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    widget.userName.addListener(_syncGuest);
    _syncGuest();
    // Guest menekan "Masuk": di aplikasi asli ini membuka LoginScreen milik Anggota 1.
    // Di preview cukup disimulasikan masuk sebagai Very.
    widget.wishlist.onRequireLogin = () => widget.showLogin.value = true;
  }

  @override
  void dispose() {
    widget.userName.removeListener(_syncGuest);
    super.dispose();
  }

  void _syncGuest() => widget.wishlist.isGuest = widget.userName.value == null;

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder(
      valueListenable: widget.userName,
      builder: (context, name, _) => Scaffold(
        body: IndexedStack(
          index: _tab,
          children: [
            HomeCatalogScreen(
              catalog: widget.catalog,
              wishlist: widget.wishlist,
              userName: name,
            ),
            FavoritesScreen(
              wishlist: widget.wishlist,
              onBrowse: () => setState(() => _tab = 0),
            ),
            const _OtherMemberPage(title: 'Chat'),
            _DemoPanel(
              catalog: widget.catalog,
              repository: widget.repository,
              themeMode: widget.themeMode,
              userName: widget.userName,
              showLogin: widget.showLogin,
              useSupabase: widget.useSupabase,
              onLogout: widget.onLogout,
            ),
          ],
        ),
        bottomNavigationBar: _PillNav(
          index: _tab,
          onSelect: (index) => setState(() => _tab = index),
        ),
      ),
    );
  }
}

/// Menu bawah: yang aktif jadi pil oranye (desain 8C).
class _PillNav extends StatelessWidget {
  const _PillNav({required this.index, required this.onSelect});

  final int index;
  final ValueChanged<int> onSelect;

  static const _items = [
    (Icons.home_outlined, Icons.home_rounded, 'Beranda'),
    (Icons.favorite_border_rounded, Icons.favorite_rounded, 'Favorit'),
    (Icons.chat_bubble_outline_rounded, Icons.chat_bubble_rounded, 'Chat'),
    (Icons.person_outline_rounded, Icons.person_rounded, 'Profil'),
  ];

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    return Container(
      decoration: BoxDecoration(
        color: p.card,
        border: Border(top: BorderSide(color: p.line)),
      ),
      padding: const EdgeInsets.fromLTRB(8, 6, 8, 10),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            for (var i = 0; i < _items.length; i++)
              Expanded(
                flex: i == index ? 14 : 10,
                child: Semantics(
                  selected: i == index,
                  button: true,
                  label: _items[i].$3,
                  excludeSemantics: true,
                  child: GestureDetector(
                    onTap: () => onSelect(i),
                    behavior: HitTestBehavior.opaque,
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      height: 50,
                      margin: const EdgeInsets.symmetric(horizontal: 2),
                      decoration: BoxDecoration(
                        color: i == index ? p.accentStrong : Colors.transparent,
                        borderRadius: BorderRadius.circular(25),
                      ),
                      child: i == index
                          ? Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(_items[i].$2, size: 20, color: Colors.white),
                                const SizedBox(width: 6),
                                Text(
                                  _items[i].$3,
                                  style: const TextStyle(
                                    fontSize: 12,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ],
                            )
                          : Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(_items[i].$1, size: 24, color: p.inkMuted),
                                Text(
                                  _items[i].$3,
                                  style: TextStyle(fontSize: 11, color: p.inkMuted),
                                ),
                              ],
                            ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _OtherMemberPage extends StatelessWidget {
  const _OtherMemberPage({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        '$title dikerjakan anggota lain',
        style: TextStyle(color: context.petme.inkMuted),
      ),
    );
  }
}

/// Tab Profil di preview dipakai sebagai panel uji.
class _DemoPanel extends StatefulWidget {
  const _DemoPanel({
    required this.catalog,
    required this.repository,
    required this.themeMode,
    required this.userName,
    required this.showLogin,
    required this.useSupabase,
    required this.onLogout,
  });

  final ValueNotifier<bool> showLogin;
  final bool useSupabase;
  final Future<void> Function() onLogout;
  final CatalogProvider catalog;
  final DummyCatalogRepository repository;
  final ValueNotifier<ThemeMode> themeMode;
  final ValueNotifier<String?> userName;

  @override
  State<_DemoPanel> createState() => _DemoPanelState();
}

class _DemoPanelState extends State<_DemoPanel> {
  bool _seeding = false;

  Future<void> _seed() async {
    setState(() => _seeding = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final count = await CatalogSeeder().seedSamplePets();
      messenger.showSnackBar(SnackBar(
        content: Text(count == 0
            ? 'Data contoh sudah ada di Supabase.'
            : '$count hewan contoh dimasukkan ke Supabase.'),
      ));
      widget.catalog.loadPets();
    } catch (error) {
      messenger.showSnackBar(SnackBar(content: Text('Gagal mengisi data: $error')));
    }
    if (mounted) setState(() => _seeding = false);
  }
  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text('Panel uji (preview)', style: textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text(
            'Halaman Profil asli dikerjakan Anggota 1. Di preview ini, tab Profil '
            'dipakai untuk mencoba kondisi khusus Beranda.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 20),
          Text('Sumber data', style: textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            widget.useSupabase
                ? 'Supabase (tabel pets & wishlists sungguhan).'
                : 'Data contoh (dummy). Jalankan dengan --dart-define untuk memakai Supabase.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          if (widget.useSupabase)
            ValueListenableBuilder(
              valueListenable: widget.userName,
              builder: (context, name, _) => FilledButton.tonalIcon(
                onPressed: name == null || _seeding ? null : _seed,
                icon: const Icon(Icons.cloud_upload_outlined),
                label: Text(name == null
                    ? 'Masuk dulu untuk mengisi data contoh'
                    : (_seeding ? 'Mengisi...' : 'Isi 16 hewan contoh ke Supabase')),
              ),
            )
          else SegmentedButton<DemoMode>(
            segments: const [
              ButtonSegment(value: DemoMode.normal, label: Text('Normal')),
              ButtonSegment(value: DemoMode.empty, label: Text('Kosong')),
              ButtonSegment(value: DemoMode.offline, label: Text('Offline')),
            ],
            selected: {widget.repository.mode},
            onSelectionChanged: (selection) {
              setState(() => widget.repository.mode = selection.first);
              widget.catalog.loadPets();
            },
          ),
          const SizedBox(height: 20),
          Text('Akun', style: textTheme.titleSmall),
          const SizedBox(height: 4),
          Text(
            'Di aplikasi asli, Keluar dan ganti akun ada di halaman Profil (Anggota 1): '
            'tekan Keluar lalu masuk lagi dengan akun lain. Di sini disimulasikan.',
            style: textTheme.bodySmall,
          ),
          const SizedBox(height: 8),
          ValueListenableBuilder(
            valueListenable: widget.userName,
            builder: (context, name, _) => name == null
                ? FilledButton.icon(
                    onPressed: () => widget.showLogin.value = true,
                    icon: const Icon(Icons.login_rounded),
                    label: const Text('Masuk'),
                  )
                : OutlinedButton.icon(
                    // Keluar -> kembali ke halaman Masuk (bisa masuk dengan akun lain).
                    onPressed: widget.onLogout,
                    icon: const Icon(Icons.logout_rounded),
                    label: Text('Keluar dari akun $name'),
                  ),
          ),
          if (widget.useSupabase) ...[
            const SizedBox(height: 8),
            OutlinedButton.icon(
              onPressed: () async {
                final ran = await showWishlistRlsCheck(context);
                if (ran) await widget.onLogout();
              },
              icon: const Icon(Icons.verified_user_outlined),
              label: const Text('Tes favorit 2 akun (RLS)'),
            ),
          ],
          const SizedBox(height: 20),
          Text('Tema', style: textTheme.titleSmall),
          const SizedBox(height: 8),
          SegmentedButton<ThemeMode>(
            segments: const [
              ButtonSegment(value: ThemeMode.light, label: Text('Terang')),
              ButtonSegment(value: ThemeMode.dark, label: Text('Gelap')),
            ],
            selected: {widget.themeMode.value},
            onSelectionChanged: (selection) =>
                setState(() => widget.themeMode.value = selection.first),
          ),
        ],
      ),
    );
  }
}
