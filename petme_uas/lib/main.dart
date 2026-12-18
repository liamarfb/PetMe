import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'core/config/supabase_config.dart';
import 'core/widgets/about_screen.dart';
import 'features/auth/data/auth_repository.dart';
import 'features/auth/data/profile_repository.dart';
import 'features/auth/presentation/providers/auth_provider.dart';
import 'features/auth/presentation/providers/profile_provider.dart';
import 'features/auth/presentation/screens/login_screen.dart';
import 'features/auth/presentation/screens/profile_screen.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseConfig.initialize();
  runApp(const PetMeApp());
}

class PetMeApp extends StatelessWidget {
  const PetMeApp({
    super.key,
    this.authRepository,
    this.profileRepository,
  });

  final BaseAuthRepository? authRepository;
  final BaseProfileRepository? profileRepository;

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
      ],
      child: MaterialApp(
        title: 'PetMe',
        debugShowCheckedModeBanner: false,
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.teal),
          useMaterial3: true,
        ),
        home: const _AuthGate(),
      ),
    );
  }
}

class _AuthGate extends StatelessWidget {
  const _AuthGate();

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        if (authProvider.isLoggedIn) {
          return const _TemporaryHomeScreen();
        }
        return const LoginScreen();
      },
    );
  }
}

class _TemporaryHomeScreen extends StatefulWidget {
  const _TemporaryHomeScreen();

  @override
  State<_TemporaryHomeScreen> createState() => _TemporaryHomeScreenState();
}

class _TemporaryHomeScreenState extends State<_TemporaryHomeScreen> {
  int _selectedIndex = 0;

  Future<void> _handleLogout() async {
    final authProvider = context.read<AuthProvider>();
    final profileProvider = context.read<ProfileProvider>();
    final success = await authProvider.logout();

    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (success) {
      profileProvider.clearProfile();
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Berhasil keluar dari akun.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage ?? 'Gagal keluar.'),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  void _openAboutScreen() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const AboutScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final authProvider = context.watch<AuthProvider>();
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_selectedIndex == 0 ? 'PetMe' : 'Profil Saya'),
        actions: [
          IconButton(
            tooltip: 'Tentang PetMe',
            onPressed: _openAboutScreen,
            icon: const Icon(Icons.info_outline_rounded),
          ),
          IconButton(
            tooltip: 'Logout',
            onPressed: authProvider.isLoading ? null : _handleLogout,
            icon: const Icon(Icons.logout_rounded),
          ),
        ],
      ),
      body: _selectedIndex == 0
          ? SafeArea(
              child: Center(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 420),
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.pets_rounded,
                              size: 56,
                              color: colorScheme.primary,
                            ),
                            const SizedBox(height: 16),
                            Text(
                              'Selamat datang, ${authProvider.userDisplayName}!',
                              textAlign: TextAlign.center,
                              style: textTheme.titleLarge?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (authProvider.currentUser?.email != null)
                              Text(
                                authProvider.currentUser!.email!,
                                textAlign: TextAlign.center,
                                style: textTheme.bodyMedium?.copyWith(
                                  color: colorScheme.onSurfaceVariant,
                                ),
                              ),
                            const SizedBox(height: 24),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.icon(
                                onPressed: () {
                                  setState(() {
                                    _selectedIndex = 1;
                                  });
                                },
                                icon: const Icon(Icons.person_outline),
                                label: const Text('Buka Profil & Saldo'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: OutlinedButton.icon(
                                onPressed: _openAboutScreen,
                                icon: const Icon(Icons.info_outline_rounded),
                                label: const Text('Tentang PetMe'),
                              ),
                            ),
                            const SizedBox(height: 12),
                            SizedBox(
                              width: double.infinity,
                              child: FilledButton.tonalIcon(
                                onPressed: authProvider.isLoading
                                    ? null
                                    : _handleLogout,
                                icon: authProvider.isLoading
                                    ? const SizedBox(
                                        height: 18,
                                        width: 18,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : const Icon(Icons.logout_rounded),
                                label: const Text('Logout'),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            )
          : const ProfileScreen(showAppBar: false),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (index) {
          setState(() {
            _selectedIndex = index;
          });
        },
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded),
            label: 'Beranda',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline_rounded),
            selectedIcon: Icon(Icons.person_rounded),
            label: 'Profil',
          ),
        ],
      ),
    );
  }
}
