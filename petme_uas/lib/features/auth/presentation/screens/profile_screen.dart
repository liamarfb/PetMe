import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/indonesia_regions.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/about_screen.dart';
import '../../data/models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key, this.showAppBar = true});

  final bool showAppBar;

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _bankNameController = TextEditingController();
  final _bankAccountNumberController = TextEditingController();
  final _bankAccountNameController = TextEditingController();

  String? _selectedProvince;
  String? _selectedCity;
  bool _hasPopulatedForm = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadInitialProfile();
    });
  }

  @override
  void dispose() {
    _fullNameController.dispose();
    _phoneController.dispose();
    _bankNameController.dispose();
    _bankAccountNumberController.dispose();
    _bankAccountNameController.dispose();
    super.dispose();
  }

  Future<void> _loadInitialProfile({bool forceReload = false}) async {
    final profileProvider = context.read<ProfileProvider>();
    if (!forceReload && profileProvider.profile != null) {
      _populateFields(profileProvider.profile!);
      return;
    }

    final success = await profileProvider.loadProfile();
    if (!mounted) return;
    if (success && profileProvider.profile != null) {
      _populateFields(profileProvider.profile!);
    }
  }

  void _populateFields(UserProfile profile) {
    _fullNameController.text = profile.fullName;
    _phoneController.text = profile.phone ?? '';
    _bankNameController.text = profile.bankName ?? '';
    _bankAccountNumberController.text = profile.bankAccountNumber ?? '';
    _bankAccountNameController.text = profile.bankAccountName ?? '';

    final validProvince = IndonesiaRegions.isValidProvince(profile.province)
        ? profile.province
        : null;
    final validCity = IndonesiaRegions.isValidCity(validProvince, profile.city)
        ? profile.city
        : null;

    setState(() {
      _selectedProvince = validProvince;
      _selectedCity = validCity;
      _hasPopulatedForm = true;
    });
  }

  Future<void> _handleSave() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final profileProvider = context.read<ProfileProvider>();
    final success = await profileProvider.updateProfile(
      fullName: _fullNameController.text,
      phone: _phoneController.text,
      province: _selectedProvince,
      city: _selectedCity,
      bankName: _bankNameController.text,
      bankAccountNumber: _bankAccountNumberController.text,
      bankAccountName: _bankAccountNameController.text,
    );

    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    if (success) {
      if (profileProvider.profile != null) {
        _populateFields(profileProvider.profile!);
      }
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Perubahan profil berhasil disimpan.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            profileProvider.errorMessage ?? 'Gagal menyimpan perubahan profil.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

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
      if (widget.showAppBar) {
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(authProvider.errorMessage ?? 'Gagal keluar dari akun.'),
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
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final authProvider = context.watch<AuthProvider>();

    final body = SafeArea(
      child: Consumer<ProfileProvider>(
        builder: (context, profileProvider, _) {
          final profile = profileProvider.profile;

          if (profileProvider.isLoading && profile == null) {
            return const Center(
              child: CircularProgressIndicator(),
            );
          }

          if (profile == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.wifi_off_rounded,
                        size: 56,
                        color: colorScheme.error,
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Gagal Memuat Profil',
                        style: textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        profileProvider.errorMessage ??
                            'Terjadi gangguan saat mengambil data profil.',
                        textAlign: TextAlign.center,
                        style: textTheme.bodyMedium?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: () =>
                            _loadInitialProfile(forceReload: true),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Coba Lagi'),
                      ),
                      const SizedBox(height: 12),
                      TextButton.icon(
                        onPressed: _openAboutScreen,
                        icon: const Icon(Icons.info_outline),
                        label: const Text('Tentang Aplikasi'),
                      ),
                      TextButton.icon(
                        onPressed:
                            authProvider.isLoading ? null : _handleLogout,
                        icon: Icon(
                          Icons.logout_rounded,
                          color: colorScheme.error,
                        ),
                        label: Text(
                          'Logout',
                          style: TextStyle(color: colorScheme.error),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }

          if (!_hasPopulatedForm) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              if (mounted && !_hasPopulatedForm) {
                _populateFields(profile);
              }
            });
          }

          final cities = IndonesiaRegions.citiesForProvince(_selectedProvince);
          final isBusy = profileProvider.isSaving || authProvider.isLoading;

          return RefreshIndicator(
            onRefresh: () => _loadInitialProfile(forceReload: true),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 520),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _WalletBalanceCard(
                          balance: profile.walletBalance,
                          email: authProvider.currentUser?.email,
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Informasi Pribadi',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _fullNameController,
                          enabled: !isBusy,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Nama Lengkap',
                            prefixIcon: Icon(Icons.person_outline),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            if (value == null || value.trim().isEmpty) {
                              return 'Nama lengkap tidak boleh kosong.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _phoneController,
                          enabled: !isBusy,
                          keyboardType: TextInputType.phone,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Nomor HP',
                            hintText: 'Contoh: 081234567890',
                            prefixIcon: Icon(Icons.phone_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.isEmpty) return null;
                            final regex = RegExp(r'^[0-9+\-\s]{8,20}$');
                            if (!regex.hasMatch(trimmed)) {
                              return 'Nomor HP tidak valid (8-20 digit angka).';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          key: ValueKey('province_$_selectedProvince'),
                          initialValue: _selectedProvince,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Provinsi',
                            prefixIcon: Icon(Icons.map_outlined),
                            border: OutlineInputBorder(),
                          ),
                          hint: const Text('Pilih Provinsi'),
                          items: IndonesiaRegions.provinces
                              .map(
                                (province) => DropdownMenuItem<String>(
                                  value: province,
                                  child: Text(province),
                                ),
                              )
                              .toList(),
                          onChanged: isBusy
                              ? null
                              : (value) {
                                  setState(() {
                                    _selectedProvince = value;
                                    _selectedCity = null;
                                  });
                                },
                        ),
                        const SizedBox(height: 16),
                        DropdownButtonFormField<String>(
                          key: ValueKey(
                            'city_${_selectedProvince}_$_selectedCity',
                          ),
                          initialValue: _selectedCity,
                          isExpanded: true,
                          decoration: const InputDecoration(
                            labelText: 'Kota / Kabupaten',
                            prefixIcon: Icon(Icons.location_city_outlined),
                            border: OutlineInputBorder(),
                          ),
                          hint: Text(
                            _selectedProvince == null
                                ? 'Pilih provinsi terlebih dahulu'
                                : 'Pilih Kota / Kabupaten',
                          ),
                          items: cities
                              .map(
                                (city) => DropdownMenuItem<String>(
                                  value: city,
                                  child: Text(city),
                                ),
                              )
                              .toList(),
                          onChanged: (isBusy || _selectedProvince == null)
                              ? null
                              : (value) {
                                  setState(() {
                                    _selectedCity = value;
                                  });
                                },
                        ),
                        const SizedBox(height: 24),
                        Text(
                          'Informasi Rekening Bank',
                          style: textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Digunakan sebagai referensi rekening penjual pada transaksi Rekber.',
                          style: textTheme.bodySmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _bankNameController,
                          enabled: !isBusy,
                          textCapitalization: TextCapitalization.characters,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Nama Bank',
                            hintText: 'Contoh: BCA, BRI, Mandiri, BNI',
                            prefixIcon: Icon(Icons.account_balance_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _bankAccountNumberController,
                          enabled: !isBusy,
                          keyboardType: TextInputType.number,
                          textInputAction: TextInputAction.next,
                          decoration: const InputDecoration(
                            labelText: 'Nomor Rekening',
                            hintText: 'Masukkan nomor rekening',
                            prefixIcon: Icon(Icons.credit_card_outlined),
                            border: OutlineInputBorder(),
                          ),
                          validator: (value) {
                            final trimmed = value?.trim() ?? '';
                            if (trimmed.isEmpty) return null;
                            final regex = RegExp(r'^[0-9\-\s]{5,30}$');
                            if (!regex.hasMatch(trimmed)) {
                              return 'Nomor rekening harus berupa angka (min. 5 digit).';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),
                        TextFormField(
                          controller: _bankAccountNameController,
                          enabled: !isBusy,
                          textCapitalization: TextCapitalization.words,
                          textInputAction: TextInputAction.done,
                          decoration: const InputDecoration(
                            labelText: 'Nama Pemilik Rekening',
                            hintText: 'Sesuai nama pada buku tabungan',
                            prefixIcon: Icon(Icons.badge_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 24),
                        FilledButton.icon(
                          onPressed: isBusy ? null : _handleSave,
                          style: FilledButton.styleFrom(
                            padding: const EdgeInsets.symmetric(vertical: 16),
                          ),
                          icon: profileProvider.isSaving
                              ? const SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            profileProvider.isSaving
                                ? 'Menyimpan...'
                                : 'Simpan Perubahan',
                          ),
                        ),
                        const SizedBox(height: 24),
                        const Divider(),
                        const SizedBox(height: 8),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: ListTile(
                            leading: const Icon(Icons.info_outline_rounded),
                            title: const Text('Tentang Aplikasi'),
                            subtitle: const Text(
                              'PetMe v0.1.0 • Identitas Tim Pengembang',
                            ),
                            trailing: const Icon(Icons.chevron_right_rounded),
                            onTap: _openAboutScreen,
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton.icon(
                          onPressed: isBusy ? null : _handleLogout,
                          style: OutlinedButton.styleFrom(
                            foregroundColor: colorScheme.error,
                            side: BorderSide(color: colorScheme.error),
                            padding: const EdgeInsets.symmetric(vertical: 14),
                          ),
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
                      ],
                    ),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );

    if (!widget.showAppBar) {
      return body;
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('Profil Saya'),
        actions: [
          IconButton(
            tooltip: 'Tentang Aplikasi',
            onPressed: _openAboutScreen,
            icon: const Icon(Icons.info_outline_rounded),
          ),
        ],
      ),
      body: body,
    );
  }
}

class _WalletBalanceCard extends StatelessWidget {
  const _WalletBalanceCard({
    required this.balance,
    this.email,
  });

  final double balance;
  final String? email;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Card(
      elevation: 0,
      color: colorScheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.account_balance_wallet_outlined,
                  color: colorScheme.onPrimaryContainer,
                ),
                const SizedBox(width: 8),
                Text(
                  'Saldo Dompet Rekber',
                  style: textTheme.titleSmall?.copyWith(
                    color: colorScheme.onPrimaryContainer,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 8,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: colorScheme.surface.withValues(alpha: 0.7),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Read-only',
                    style: textTheme.labelSmall?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              CurrencyFormatter.formatRupiah(balance),
              style: textTheme.headlineMedium?.copyWith(
                color: colorScheme.onPrimaryContainer,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Saldo bertambah otomatis dari dana Rekber transaksi yang selesai.',
              style: textTheme.bodySmall?.copyWith(
                color: colorScheme.onPrimaryContainer.withValues(alpha: 0.85),
              ),
            ),
            if (email != null && email!.isNotEmpty) ...[
              const SizedBox(height: 12),
              Divider(
                height: 1,
                color: colorScheme.onPrimaryContainer.withValues(alpha: 0.2),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Icon(
                    Icons.email_outlined,
                    size: 16,
                    color: colorScheme.onPrimaryContainer,
                  ),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      email!,
                      style: textTheme.bodySmall?.copyWith(
                        color: colorScheme.onPrimaryContainer,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}
