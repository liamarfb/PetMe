import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/models/pet_transaction.dart';
import '../providers/transaction_provider.dart';
import 'transaction_detail_screen.dart';

/// Halaman Checkout & Simulasi Payment Gateway (T13).
/// Setelah "Simulasi Konfirmasi Bayar" ditekan, transaksi berubah menjadi
/// `escrow_held` dan status hewan dikunci menjadi `reserved` di backend.
class CheckoutScreen extends StatefulWidget {
  const CheckoutScreen({
    super.key,
    required this.pet,
    this.adoptionRequestId,
    this.onTransactionCreated,
  });

  final TransactionPetSummary pet;
  final String? adoptionRequestId;
  final ValueChanged<PetTransaction>? onTransactionCreated;

  @override
  State<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends State<CheckoutScreen> {
  String _selectedMethod = PaymentMethodOption.defaults.first.code;

  Future<void> _handleConfirmPayment() async {
    final provider = context.read<TransactionProvider>();
    final created = await provider.checkout(
      petId: widget.pet.id,
      paymentMethod: _selectedMethod,
      adoptionRequestId: widget.adoptionRequestId,
    );

    if (!mounted) return;

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();

    if (created != null) {
      widget.onTransactionCreated?.call(created);
      messenger.showSnackBar(
        const SnackBar(
          content: Text(
            'Pembayaran simulasi berhasil! Dana ditahan di Rekber dan hewan terkunci.',
          ),
        ),
      );
      Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => TransactionDetailScreen(
            transactionId: created.id,
            initialTransaction: created,
          ),
        ),
      );
    } else {
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Gagal memproses simulasi pembayaran.',
          ),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  IconData _methodIcon(String code) {
    switch (code) {
      case 'VA':
        return Icons.account_balance_outlined;
      case 'QRIS':
        return Icons.qr_code_2_rounded;
      case 'E-Wallet':
        return Icons.account_balance_wallet_outlined;
      default:
        return Icons.payments_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final petMeColors = context.petMeColors;
    final pet = widget.pet;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Checkout Rekber'),
      ),
      body: SafeArea(
        child: Consumer<TransactionProvider>(
          builder: (context, provider, _) {
            return SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 540),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16),
                          child: Row(
                            children: [
                              ClipRRect(
                                borderRadius: BorderRadius.circular(
                                  AppTheme.radiusSm,
                                ),
                                child: SizedBox(
                                  width: 72,
                                  height: 72,
                                  child: pet.primaryImageUrl.isNotEmpty
                                      ? Image.network(
                                          pet.primaryImageUrl,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, _, _) => ColoredBox(
                                            color: colorScheme.primaryContainer,
                                            child: Icon(
                                              Icons.pets_rounded,
                                              color: colorScheme.primary,
                                              size: 32,
                                            ),
                                          ),
                                        )
                                      : ColoredBox(
                                          color: colorScheme.primaryContainer,
                                          child: Icon(
                                            Icons.pets_rounded,
                                            color: colorScheme.primary,
                                            size: 32,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(width: 14),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2,
                                      ),
                                      decoration: BoxDecoration(
                                        color: pet.isAdoption
                                            ? petMeColors.adoptionBadgeBg
                                            : petMeColors.saleBadgeBg,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: Text(
                                        pet.isAdoption ? 'ADOPSI' : 'DIJUAL',
                                        style: textTheme.labelSmall?.copyWith(
                                          color: pet.isAdoption
                                              ? petMeColors.adoptionBadgeFg
                                              : petMeColors.saleBadgeFg,
                                          fontWeight: FontWeight.w800,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 6),
                                    Text(
                                      pet.name,
                                      style: textTheme.titleMedium,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                    if (pet.locationLabel.isNotEmpty) ...[
                                      const SizedBox(height: 2),
                                      Text(
                                        pet.locationLabel,
                                        style: textTheme.bodySmall,
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                    ],
                                    const SizedBox(height: 6),
                                    Text(
                                      CurrencyFormatter.formatRupiah(pet.price),
                                      style: textTheme.titleMedium?.copyWith(
                                        color: colorScheme.primary,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: petMeColors.adoptionBadgeBg,
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusMd),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            ExcludeSemantics(
                              child: Icon(
                                Icons.verified_user_outlined,
                                color: petMeColors.adoptionBadgeFg,
                                size: 22,
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'Dilindungi Rekber PetMe (2 x 24 Jam)',
                                    style: textTheme.labelLarge?.copyWith(
                                      color: petMeColors.adoptionBadgeFg,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    'Dana ditahan sementara di Rekber hingga Anda mengonfirmasi "Hewan Diterima" atau melewati 2 x 24 jam tanpa komplain.',
                                    style: textTheme.bodySmall?.copyWith(
                                      color: petMeColors.adoptionBadgeFg,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 20),
                      Text(
                        'Pilih Metode Pembayaran (Simulasi)',
                        style: textTheme.titleMedium,
                      ),
                      const SizedBox(height: 10),
                      for (final option in PaymentMethodOption.defaults) ...[
                        _PaymentMethodTile(
                          option: option,
                          icon: _methodIcon(option.code),
                          selected: _selectedMethod == option.code,
                          enabled: !provider.isProcessing,
                          onTap: () {
                            setState(() => _selectedMethod = option.code);
                          },
                        ),
                        const SizedBox(height: 10),
                      ],
                      const SizedBox(height: 10),
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(18),
                          child: Column(
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Total Pembayaran',
                                      style: textTheme.bodyMedium?.copyWith(
                                        color: colorScheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    CurrencyFormatter.formatRupiah(pet.price),
                                    style: textTheme.titleLarge?.copyWith(
                                      color: colorScheme.primary,
                                      fontWeight: FontWeight.w800,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'Biaya Layanan Rekber',
                                      style: textTheme.bodySmall,
                                    ),
                                  ),
                                  const SizedBox(width: 8),
                                  Text(
                                    'Gratis (Simulasi v0.1.0)',
                                    style: textTheme.labelMedium?.copyWith(
                                      color: petMeColors.trustBadgeFg,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        onPressed: provider.isProcessing
                            ? null
                            : _handleConfirmPayment,
                        icon: provider.isProcessing
                            ? SizedBox(
                                width: 18,
                                height: 18,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.5,
                                  color: colorScheme.onPrimary,
                                ),
                              )
                            : const Icon(Icons.lock_outline_rounded),
                        label: Text(
                          provider.isProcessing
                              ? 'Memproses Pembayaran...'
                              : 'Simulasi Konfirmasi Bayar',
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _PaymentMethodTile extends StatelessWidget {
  const _PaymentMethodTile({
    required this.option,
    required this.icon,
    required this.selected,
    required this.enabled,
    required this.onTap,
  });

  final PaymentMethodOption option;
  final IconData icon;
  final bool selected;
  final bool enabled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final petMeColors = context.petMeColors;

    return Card(
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        side: BorderSide(
          color: selected ? colorScheme.primary : petMeColors.cardBorder,
          width: selected ? 2 : 1.2,
        ),
      ),
      child: InkWell(
        onTap: enabled ? onTap : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: selected
                      ? colorScheme.primaryContainer
                      : colorScheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: selected
                      ? colorScheme.primary
                      : colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      option.title,
                      style: textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(option.subtitle, style: textTheme.bodySmall),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected
                    ? colorScheme.primary
                    : colorScheme.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
