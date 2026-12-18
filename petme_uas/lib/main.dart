// Bridge sementara untuk modul Anggota 2 & 3 yang masih memakai
// package:flutter/material.dart (legacy MaterialLocalizations & Theme).
// ignore: deprecated_member_use
import 'package:flutter/material.dart' as legacy_material;
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/config/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/profile_repository.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/providers/profile_provider.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/profile_screen.dart';
import 'features/catalog/data/catalog_repository.dart';
import 'features/catalog/data/pet_model.dart';
import 'features/catalog/data/supabase_catalog_repository.dart';
import 'features/catalog/data/supabase_wishlist_repository.dart';
import 'features/catalog/data/wishlist_repository.dart';
import 'features/catalog/providers/catalog_provider.dart';
import 'features/catalog/providers/wishlist_provider.dart';
import 'features/catalog/screens/favorites_screen.dart';
import 'features/catalog/screens/home_catalog_screen.dart';
import 'features/catalog/widgets/petme_fonts.dart';
import 'features/chat/data/chat_repository.dart';
import 'features/chat/data/models/chat_room.dart';
import 'features/chat/presentation/providers/chat_provider.dart';
import 'features/chat/presentation/screens/chat_list_screen.dart';
import 'features/chat/presentation/screens/chat_room_screen.dart';
import 'features/my_pets/data/models/my_pet.dart';
import 'features/my_pets/data/my_pets_repository.dart';
import 'features/my_pets/presentation/providers/my_pets_provider.dart';
import 'features/my_pets/presentation/screens/my_pets_screen.dart';
import 'features/my_pets/presentation/screens/pet_form_screen.dart';
import 'features/transaction/data/models/pet_transaction.dart';
import 'features/transaction/data/transaction_repository.dart';
import 'features/transaction/presentation/providers/transaction_provider.dart';
import 'features/transaction/presentation/screens/checkout_screen.dart';
import 'features/transaction/presentation/screens/transaction_list_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await loadPetMeFonts();
  } catch (_) {
    // Tetap gunakan font bawaan jika pemuatan font gagal.
  }
  await SupabaseConfig.initialize();
  runApp(const PetMeApp());
}

class PetMeApp extends StatelessWidget {
  const PetMeApp({
    super.key,
    this.authRepository,
    this.profileRepository,
    this.catalogRepository,
    this.wishlistRepository,
    this.myPetsRepository,
    this.chatRepository,
    this.transactionRepository,
  });

  final BaseAuthRepository? authRepository;
  final BaseProfileRepository? profileRepository;
  final CatalogRepository? catalogRepository;
  final WishlistRepository? wishlistRepository;
  final BaseMyPetsRepository? myPetsRepository;
  final BaseChatRepository? chatRepository;
  final BaseTransactionRepository? transactionRepository;

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider<AuthProvider>(
          create: (_) => AuthProvider(authRepository ?? AuthRepository()),
        ),
        ChangeNotifierProvider<ProfileProvider>(
          create: (_) =>
              ProfileProvider(profileRepository ?? ProfileRepository()),
        ),
        ChangeNotifierProvider<CatalogProvider>(
          create: (_) =>
              CatalogProvider(catalogRepository ?? SupabaseCatalogRepository())
                ..loadPets(),
        ),
        ChangeNotifierProvider<WishlistProvider>(
          create: (_) => WishlistProvider(
            wishlistRepository ?? SupabaseWishlistRepository(),
          ),
        ),
        ChangeNotifierProvider<MyPetsProvider>(
          create: (_) => MyPetsProvider(myPetsRepository ?? MyPetsRepository()),
        ),
        ChangeNotifierProvider<ChatProvider>(
          create: (_) => ChatProvider(chatRepository ?? ChatRepository()),
        ),
        ChangeNotifierProvider<TransactionProvider>(
          create: (_) => TransactionProvider(
            transactionRepository ?? TransactionRepository(),
          ),
        ),
      ],
      child: MaterialApp(
        title: 'PetMe',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        darkTheme: AppTheme.darkTheme,
        themeMode: ThemeMode.system,
        localizationsDelegates: const [
          DefaultMaterialLocalizations.delegate,
          DefaultWidgetsLocalizations.delegate,
          legacy_material.DefaultMaterialLocalizations.delegate,
        ],
        builder: (context, child) {
          final brightness = Theme.of(context).brightness;
          return legacy_material.Theme(
            data: legacy_material.ThemeData(
              useMaterial3: true,
              brightness: brightness,
              colorScheme: legacy_material.ColorScheme.fromSeed(
                seedColor: const Color(0xFFC2410C),
                brightness: brightness,
              ),
            ),
            child: legacy_material.ScaffoldMessenger(
              child: legacy_material.Material(
                type: legacy_material.MaterialType.transparency,
                child: child ?? const SizedBox.shrink(),
              ),
            ),
          );
        },
        home: const _PetMeMainShell(),
      ),
    );
  }
}

/// Shell navigasi utama PetMe yang mengintegrasikan:
/// - Beranda Katalog & Favorit (Anggota 2 — mendukung mode Guest)
/// - Hewan Saya + Form Tambah/Edit (Anggota 3)
/// - Obrolan Real-Time & Pesanan Rekber 2 x 24 Jam (Anggota 5)
/// - Autentikasi, Profil, Saldo Dompet & About (Anggota 1)
class _PetMeMainShell extends StatefulWidget {
  const _PetMeMainShell();

  @override
  State<_PetMeMainShell> createState() => _PetMeMainShellState();
}

class _PetMeMainShellState extends State<_PetMeMainShell> {
  static const int _loginTabIndex = 4;

  int _selectedIndex = 0;
  bool? _lastLoggedInState;
  AuthProvider? _authProvider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final auth = context.read<AuthProvider>();
    if (_authProvider != auth) {
      _authProvider?.removeListener(_handleAuthChanged);
      _authProvider = auth;
      _authProvider!.addListener(_handleAuthChanged);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        _syncAuthDependentProviders(isInitial: true);
      });
    }
  }

  @override
  void dispose() {
    _authProvider?.removeListener(_handleAuthChanged);
    super.dispose();
  }

  void _handleAuthChanged() {
    if (!mounted) return;
    _syncAuthDependentProviders(isInitial: false);
  }

  void _syncAuthDependentProviders({required bool isInitial}) {
    final auth = context.read<AuthProvider>();
    final wishlist = context.read<WishlistProvider>();
    final profile = context.read<ProfileProvider>();
    final myPets = context.read<MyPetsProvider>();
    final chat = context.read<ChatProvider>();
    final transaction = context.read<TransactionProvider>();

    final isLoggedIn = auth.isLoggedIn;
    wishlist.isGuest = !isLoggedIn;
    wishlist.onRequireLogin = _goToLoginTab;

    if (!isInitial && _lastLoggedInState == isLoggedIn) return;
    _lastLoggedInState = isLoggedIn;

    if (isLoggedIn) {
      wishlist.loadFavorites();
      profile.loadProfile();
      myPets.loadMyPets();
      chat.loadRooms();
      transaction.loadTransactions(checkAutoRelease: true);
    } else {
      if (!isInitial) {
        profile.clearProfile();
        myPets.clearPets();
        chat.clearAll();
        transaction.clearAll();
        wishlist.loadFavorites();
        if (_selectedIndex != 0) {
          setState(() => _selectedIndex = 0);
        }
      }
    }
  }

  void _goToLoginTab() {
    if (!mounted) return;
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() => _selectedIndex = _loginTabIndex);
  }

  String? _extractFirstName(AuthProvider authProvider) {
    if (!authProvider.isLoggedIn) return null;
    final display = authProvider.userDisplayName.trim();
    if (display.isEmpty) return null;
    return display.split(RegExp(r'\s+')).first;
  }

  TransactionPetSummary _toTransactionPetSummary(Pet pet) {
    return TransactionPetSummary(
      id: pet.id,
      name: pet.name,
      category: pet.category,
      listingType: pet.isAdoption ? 'adoption' : 'sale',
      price: pet.price,
      status: pet.status,
      province: pet.province,
      city: pet.city,
      images: pet.imageUrls,
    );
  }

  TransactionPetSummary _fromChatPetSummary(ChatPetSummary pet) {
    return TransactionPetSummary(
      id: pet.id,
      name: pet.name,
      category: pet.category,
      listingType: pet.listingType,
      price: pet.price,
      status: pet.status,
      province: pet.province,
      city: pet.city,
      images: pet.images,
    );
  }

  Future<void> _handleOpenChatFromPet(Pet pet) async {
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);

    if (!auth.isLoggedIn) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Masuk terlebih dahulu untuk memulai obrolan.'),
          ),
        );
      _goToLoginTab();
      return;
    }

    final chatProvider = context.read<ChatProvider>();
    final room = await chatProvider.openOrCreateRoomForPet(pet.id);
    if (!mounted) return;

    if (room == null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              chatProvider.roomsErrorMessage ??
                  'Tidak dapat membuka ruang obrolan.',
            ),
            backgroundColor: Theme.of(context).colorScheme.error,
          ),
        );
      return;
    }

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => ChatRoomScreen(
          room: room,
          onCheckoutPet: (chatPet) =>
              _openCheckout(_fromChatPetSummary(chatPet)),
        ),
      ),
    );
  }

  void _handlePrimaryPetAction(Pet pet) {
    final auth = context.read<AuthProvider>();
    final messenger = ScaffoldMessenger.of(context);

    if (!auth.isLoggedIn) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text('Masuk terlebih dahulu untuk melanjutkan transaksi.'),
          ),
        );
      _goToLoginTab();
      return;
    }

    if (pet.isAdoption) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(
          const SnackBar(
            content: Text(
              'Kuesioner pengajuan adopsi (T10–T11) sedang disiapkan Anggota 4.',
            ),
          ),
        );
      return;
    }

    _openCheckout(_toTransactionPetSummary(pet));
  }

  Future<void> _openCheckout(TransactionPetSummary petSummary) async {
    final catalogProvider = context.read<CatalogProvider>();
    final myPetsProvider = context.read<MyPetsProvider>();

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CheckoutScreen(
          pet: petSummary,
          onTransactionCreated: (_) {
            catalogProvider.loadPets();
            myPetsProvider.loadMyPets();
          },
        ),
      ),
    );
  }

  Future<void> _openPetForm({MyPet? initialPet}) async {
    final myPetsProvider = context.read<MyPetsProvider>();
    final catalogProvider = context.read<CatalogProvider>();
    final messenger = ScaffoldMessenger.of(context);

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (routeContext) => Consumer<MyPetsProvider>(
          builder: (context, provider, _) => PetFormScreen(
            initialPet: initialPet,
            isSubmitting: provider.isSaving,
            onSubmit: (formData) async {
              final input = PetSaveInput(
                name: formData.name,
                category: formData.category,
                breed: formData.breed,
                listingType: formData.listingType,
                price: formData.price,
                description: formData.description,
                medicalInfo: formData.medicalInfo,
                isVaccinated: formData.isVaccinated,
                province: formData.province,
                city: formData.city,
                status: formData.status,
                retainedImageUrls: formData.retainedImageUrls,
                newImageFiles: formData.newImageFiles,
                isProtectedWildlifeDeclared:
                    formData.isProtectedWildlifeDeclared,
              );

              final success = await myPetsProvider.savePet(
                petId: initialPet?.id,
                input: input,
              );

              if (!routeContext.mounted) return;
              messenger.hideCurrentSnackBar();
              if (success) {
                catalogProvider.loadPets();
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      initialPet == null
                          ? 'Hewan berhasil ditambahkan ke katalog!'
                          : 'Perubahan listing hewan berhasil disimpan.',
                    ),
                  ),
                );
                Navigator.of(routeContext).pop();
              } else {
                messenger.showSnackBar(
                  SnackBar(
                    content: Text(
                      myPetsProvider.errorMessage ??
                          'Gagal menyimpan data hewan.',
                    ),
                    backgroundColor: Theme.of(routeContext).colorScheme.error,
                  ),
                );
              }
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final catalogProvider = context.read<CatalogProvider>();
    final wishlistProvider = context.read<WishlistProvider>();
    final petMeColors = context.petMeColors;

    final isLoggedIn = authProvider.isLoggedIn;
    final firstName = _extractFirstName(authProvider);

    return Scaffold(
      body: IndexedStack(
        index: _selectedIndex,
        children: [
          HomeCatalogScreen(
            catalog: catalogProvider,
            wishlist: wishlistProvider,
            userName: firstName,
            onPrimaryAction: _handlePrimaryPetAction,
            onChat: _handleOpenChatFromPet,
          ),
          isLoggedIn
              ? FavoritesScreen(
                  wishlist: wishlistProvider,
                  onBrowse: () => setState(() => _selectedIndex = 0),
                  onPrimaryAction: _handlePrimaryPetAction,
                  onChat: _handleOpenChatFromPet,
                )
              : _GuestLoginPrompt(
                  icon: Icons.favorite_outline_rounded,
                  title: 'Simpan Hewan Favoritmu',
                  description:
                      'Masuk atau daftar akun PetMe untuk menyimpan hewan pilihan ke daftar favorit.',
                  onLoginPressed: _goToLoginTab,
                ),
          isLoggedIn
              ? MyPetsScreen(
                  onAddPet: () => _openPetForm(),
                  onEditPet: (pet) => _openPetForm(initialPet: pet),
                )
              : _GuestLoginPrompt(
                  icon: Icons.pets_rounded,
                  title: 'Kelola Listing Hewan Saya',
                  description:
                      'Masuk dengan akun PetMe untuk memposting hewan adopsi atau jual dan mengelola listing milikmu.',
                  onLoginPressed: _goToLoginTab,
                ),
          isLoggedIn
              ? _ActivityHubScreen(
                  onCheckoutPet: (chatPet) =>
                      _openCheckout(_fromChatPetSummary(chatPet)),
                )
              : _GuestLoginPrompt(
                  icon: Icons.forum_outlined,
                  title: 'Obrolan & Pesanan Rekber',
                  description:
                      'Masuk dengan akun PetMe untuk mengobrol real-time dengan pemilik hewan dan memantau transaksi Rekber.',
                  onLoginPressed: _goToLoginTab,
                ),
          isLoggedIn ? const ProfileScreen() : const LoginScreen(),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(
          border: Border(
            top: BorderSide(color: petMeColors.cardBorder, width: 1),
          ),
        ),
        child: NavigationBar(
          selectedIndex: _selectedIndex,
          onDestinationSelected: (index) {
            setState(() => _selectedIndex = index);
            if (index == 0) {
              catalogProvider.loadPets();
            } else if (index == 1 && isLoggedIn) {
              wishlistProvider.loadFavorites();
            } else if (index == 2 && isLoggedIn) {
              context.read<MyPetsProvider>().loadMyPets();
            } else if (index == 3 && isLoggedIn) {
              context.read<ChatProvider>().loadRooms();
              context
                  .read<TransactionProvider>()
                  .loadTransactions(checkAutoRelease: true);
            }
          },
          destinations: [
            const NavigationDestination(
              icon: Icon(Icons.home_outlined),
              selectedIcon: Icon(Icons.home_rounded),
              label: 'Beranda',
            ),
            const NavigationDestination(
              icon: Icon(Icons.favorite_outline_rounded),
              selectedIcon: Icon(Icons.favorite_rounded),
              label: 'Favorit',
            ),
            const NavigationDestination(
              icon: Icon(Icons.pets_outlined),
              selectedIcon: Icon(Icons.pets_rounded),
              label: 'Hewan Saya',
            ),
            const NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long_rounded),
              label: 'Transaksi',
            ),
            NavigationDestination(
              icon: const Icon(Icons.person_outline_rounded),
              selectedIcon: const Icon(Icons.person_rounded),
              label: isLoggedIn ? 'Profil' : 'Masuk',
            ),
          ],
        ),
      ),
    );
  }
}

/// Hub gabungan Anggota 5 (T12 Obrolan Real-Time & T13–T16 Pesanan Rekber).
class _ActivityHubScreen extends StatelessWidget {
  const _ActivityHubScreen({this.onCheckoutPet});

  final void Function(ChatPetSummary pet)? onCheckoutPet;

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Obrolan & Rekber'),
          bottom: const TabBar(
            tabs: [
              Tab(
                icon: Icon(Icons.chat_bubble_outline_rounded, size: 18),
                text: 'Obrolan',
              ),
              Tab(
                icon: Icon(Icons.verified_user_outlined, size: 18),
                text: 'Pesanan Rekber',
              ),
            ],
          ),
        ),
        body: TabBarView(
          children: [
            ChatListScreen(
              showAppBar: false,
              onCheckoutPet: onCheckoutPet,
            ),
            const TransactionListScreen(showAppBar: false),
          ],
        ),
      ),
    );
  }
}

class _GuestLoginPrompt extends StatelessWidget {
  const _GuestLoginPrompt({
    required this.icon,
    required this.title,
    required this.description,
    required this.onLoginPressed,
  });

  final IconData icon;
  final String title;
  final String description;
  final VoidCallback onLoginPressed;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return SafeArea(
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ExcludeSemantics(
                      child: Container(
                        width: 64,
                        height: 64,
                        decoration: BoxDecoration(
                          color: colorScheme.primaryContainer,
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          icon,
                          size: 32,
                          color: colorScheme.primary,
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      description,
                      textAlign: TextAlign.center,
                      style: textTheme.bodyMedium?.copyWith(
                        color: colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 20),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.icon(
                        onPressed: onLoginPressed,
                        icon: const Icon(Icons.login_rounded),
                        label: const Text('Masuk / Daftar'),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
