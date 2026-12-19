import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/constants/indonesia_regions.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/about_screen.dart';
import '../../data/models/user_profile.dart';
import '../providers/auth_provider.dart';
import '../providers/profile_provider.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({
    super.key,
    this.showAppBar = true,
    this.onOpenOutgoingRequests,
  });

  final bool showAppBar;
  final VoidCallback? onOpenOutgoingRequests;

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

  double _calculateCompletion(UserProfile profile) {
    final fields = [
      profile.fullName.trim().isNotEmpty,
      (profile.phone?.trim().isNotEmpty ?? false),
      (profile.province?.trim().isNotEmpty ?? false),
      (profile.city?.trim().isNotEmpty ?? false),
      (profile.bankName?.trim().isNotEmpty ?? false),
      (profile.bankAccountNumber?.trim().isNotEmpty ?? false),
      (profile.bankAccountName?.trim().isNotEmpty ?? false),
    ];
    final filled = fields.where((filled) => filled).length;
    return filled / fields.length;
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
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            profileProvider.errorMessage ?? 'Gagal menyimpan perubahan profil.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _confirmAndLogout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Keluar dari Akun?'),
        content: const Text(
          'Sesi Anda akan diakhiri dan Anda akan kembali ke layar masuk.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ya, Logout'),
          ),
        ],
      ),
    );

    if (confirmed != true || !mounted) return;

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
    final petMeColors = context.petMeColors;
    final authProvider = context.watch<AuthProvider>();

    final body = SafeArea(
      child: Consumer<ProfileProvider>(
        builder: (context, profileProvider, _) {
          final profile = profileProvider.profile;

          if (profileProvider.isLoading && profile == null) {
            return Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const CircularProgressIndicator(),
                  const SizedBox(height: 16),
                  Text(
                    'Memuat profil Anda...',
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            );
          }

          if (profile == null) {
            return Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 64,
                            height: 64,
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.wifi_off_rounded,
                              size: 32,
                              color: colorScheme.error,
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Gagal Memuat Profil',
                            style: textTheme.titleLarge,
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
                          SizedBox(
                            width: double.infinity,
                            child: FilledButton.icon(
                              onPressed: () =>
                                  _loadInitialProfile(forceReload: true),
                              icon: const Icon(Icons.refresh_rounded),
                              label: const Text('Coba Lagi'),
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              TextButton.icon(
                                onPressed: _openAboutScreen,
                                icon: const Icon(Icons.info_outline),
                                label: const Text('Tentang'),
                              ),
                              const SizedBox(width: 8),
                              TextButton.icon(
                                onPressed: authProvider.isLoading
                                    ? null
                                    : _confirmAndLogout,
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
                        ],
                      ),
                    ),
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
          final completion = _calculateCompletion(profile);
          final completionPercent = (completion * 100).round();

          return RefreshIndicator(
            onRefresh: () => _loadInitialProfile(forceReload: true),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        _WalletBalanceCard(
                          balance: profile.walletBalance,
                          displayName: profile.fullName.isNotEmpty
                              ? profile.fullName
                              : authProvider.userDisplayName,
                          email: authProvider.currentUser?.email,
                        ),
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Text(
                                      'Kelengkapan Profil',
                                      style: textTheme.labelLarge?.copyWith(
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                    const Spacer(),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: completion == 1
                                            ? petMeColors.trustBadgeBg
                                            : colorScheme.primaryContainer,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        '$completionPercent%',
                                        style: textTheme.labelSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                          color: completion == 1
                                              ? petMeColors.trustBadgeFg
                                              : colorScheme.onPrimaryContainer,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 10),
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: LinearProgressIndicator(
                                    value: completion,
                                    minHeight: 8,
                                    backgroundColor:
                                        colorScheme.surfaceContainerHigh,
                                    valueColor: AlwaysStoppedAnimation<Color>(
                                      completion == 1
                                          ? colorScheme.tertiary
                                          : colorScheme.primary,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _SectionHeader(
                                  icon: Icons.badge_outlined,
                                  title: 'Informasi Pribadi',
                                  subtitle:
                                      'Data kontak dan domisili untuk adopsi & transaksi.',
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _fullNameController,
                                  enabled: !isBusy,
                                  textCapitalization: TextCapitalization.words,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Nama Lengkap',
                                    prefixIcon: Icon(Icons.person_outline),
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
                                    helperText:
                                        'Dilindungi privasi, hanya tampil untuk pihak terkait.',
                                    prefixIcon: Icon(Icons.phone_outlined),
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
                                    prefixIcon:
                                        Icon(Icons.location_city_outlined),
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
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                _SectionHeader(
                                  icon: Icons.account_balance_outlined,
                                  title: 'Informasi Rekening Bank',
                                  subtitle:
                                      'Referensi rekening penjual untuk dana transaksi Rekber.',
                                ),
                                const SizedBox(height: 16),
                                TextFormField(
                                  controller: _bankNameController,
                                  enabled: !isBusy,
                                  textCapitalization:
                                      TextCapitalization.characters,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(
                                    labelText: 'Nama Bank',
                                    hintText: 'Contoh: BCA, BRI, Mandiri, BNI',
                                    prefixIcon:
                                        Icon(Icons.account_balance_outlined),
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
                                    prefixIcon:
                                        Icon(Icons.credit_card_outlined),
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
                                    prefixIcon: Icon(Icons.person_pin_outlined),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        FilledButton.icon(
                          onPressed: isBusy ? null : _handleSave,
                          icon: profileProvider.isSaving
                              ? SizedBox(
                                  height: 18,
                                  width: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2.5,
                                    color: colorScheme.onPrimary,
                                  ),
                                )
                              : const Icon(Icons.save_outlined),
                          label: Text(
                            profileProvider.isSaving
                                ? 'Menyimpan...'
                                : 'Simpan Perubahan',
                          ),
                        ),
                        const SizedBox(height: 20),
                        Card(
                          clipBehavior: Clip.antiAlias,
                          child: Column(
                            children: [
                              if (widget.onOpenOutgoingRequests != null) ...[
                                ListTile(
                                  key: const Key(
                                    'profile_outgoing_requests_tile',
                                  ),
                                  contentPadding: const EdgeInsets.symmetric(
                                    horizontal: 18,
                                    vertical: 4,
                                  ),
                                  leading: Container(
                                    width: 40,
                                    height: 40,
                                    decoration: BoxDecoration(
                                      color: petMeColors.adoptionBadgeBg,
                                      borderRadius: BorderRadius.circular(12),
                                    ),
                                    child: Icon(
                                      Icons.volunteer_activism_outlined,
                                      color: petMeColors.adoptionBadgeFg,
                                    ),
                                  ),
                                  title: const Text(
                                    'Pengajuan Adopsi Saya',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  subtitle: const Text(
                                    'Pantau status pengajuan & lanjutkan pembayaran Rekber',
                                  ),
                                  trailing: const Icon(
                                    Icons.chevron_right_rounded,
                                  ),
                                  onTap: widget.onOpenOutgoingRequests,
                                ),
                                const Divider(indent: 18, endIndent: 18),
                              ],
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 4,
                                ),
                                leading: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: petMeColors.adoptionBadgeBg,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.info_outline_rounded,
                                    color: petMeColors.adoptionBadgeFg,
                                  ),
                                ),
                                title: const Text(
                                  'Tentang Aplikasi',
                                  style: TextStyle(fontWeight: FontWeight.w600),
                                ),
                                subtitle: const Text(
                                  'PetMe v0.1.0 • Identitas Tim Pengembang',
                                ),
                                trailing:
                                    const Icon(Icons.chevron_right_rounded),
                                onTap: _openAboutScreen,
                              ),
                              const Divider(indent: 18, endIndent: 18),
                              ListTile(
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 4,
                                ),
                                enabled: !isBusy,
                                leading: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: colorScheme.errorContainer,
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: Icon(
                                    Icons.logout_rounded,
                                    color: colorScheme.error,
                                  ),
                                ),
                                title: Text(
                                  'Logout',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    color: colorScheme.error,
                                  ),
                                ),
                                subtitle: const Text(
                                  'Keluar dari akun dan kembali ke mode belum login',
                                ),
                                trailing: authProvider.isLoading
                                    ? const SizedBox(
                                        width: 20,
                                        height: 20,
                                        child: CircularProgressIndicator(
                                          strokeWidth: 2,
                                        ),
                                      )
                                    : Icon(
                                        Icons.chevron_right_rounded,
                                        color: colorScheme.error,
                                      ),
                                onTap: isBusy ? null : _confirmAndLogout,
                              ),
                            ],
                          ),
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

class _SectionHeader extends StatelessWidget {
  const _SectionHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ExcludeSemantics(
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, size: 20, color: colorScheme.primary),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: textTheme.titleMedium),
              const SizedBox(height: 2),
              Text(subtitle, style: textTheme.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

class _WalletBalanceCard extends StatelessWidget {
  const _WalletBalanceCard({
    required this.balance,
    required this.displayName,
    this.email,
  });

  final double balance;
  final String displayName;
  final String? email;

  @override
  Widget build(BuildContext context) {
    final petMeColors = context.petMeColors;
    final textTheme = Theme.of(context).textTheme;
    final fg = petMeColors.walletForeground;

    return Semantics(
      label:
          'Saldo Dompet Rekber ${CurrencyFormatter.formatRupiah(balance)}, hanya baca',
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [
              petMeColors.walletGradientStart,
              petMeColors.walletGradientEnd,
            ],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(AppTheme.radiusLg),
          boxShadow: [
            BoxShadow(
              color: petMeColors.walletGradientEnd.withValues(alpha: 0.28),
              blurRadius: 18,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        padding: const EdgeInsets.all(22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                ExcludeSemantics(
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: fg.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.account_balance_wallet_outlined,
                      color: fg,
                      size: 20,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Saldo Dompet Rekber',
                    style: textTheme.titleSmall?.copyWith(
                      color: fg.withValues(alpha: 0.92),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: fg.withValues(alpha: 0.16),
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: fg.withValues(alpha: 0.25),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ExcludeSemantics(
                        child: Icon(
                          Icons.lock_outline_rounded,
                          size: 13,
                          color: fg,
                        ),
                      ),
                      const SizedBox(width: 4),
                      Text(
                        'Read-only',
                        style: textTheme.labelSmall?.copyWith(
                          color: fg,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              CurrencyFormatter.formatRupiah(balance),
              style: textTheme.headlineMedium?.copyWith(
                color: fg,
                fontSize: 30,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              'Otomatis bertambah saat dana Rekber transaksi selesai.',
              style: textTheme.bodySmall?.copyWith(
                color: fg.withValues(alpha: 0.85),
              ),
            ),
            const SizedBox(height: 16),
            Divider(height: 1, color: fg.withValues(alpha: 0.2)),
            const SizedBox(height: 12),
            Row(
              children: [
                ExcludeSemantics(
                  child: Icon(
                    Icons.verified_user_outlined,
                    size: 16,
                    color: fg.withValues(alpha: 0.9),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    email != null && email!.isNotEmpty
                        ? '$displayName • $email'
                        : displayName,
                    style: textTheme.bodySmall?.copyWith(
                      color: fg.withValues(alpha: 0.92),
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
