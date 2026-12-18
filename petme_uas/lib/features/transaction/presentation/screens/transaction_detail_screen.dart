import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/models/pet_transaction.dart';
import '../providers/transaction_provider.dart';
import '../widgets/escrow_countdown_banner.dart';
import '../widgets/transaction_status_badge.dart';

/// Halaman Detail Pesanan Rekber (T14, T15, T16):
/// - Seller menandai `delivered`
/// - Buyer mengonfirmasi "Hewan Diterima" (`completed` + cairkan saldo Seller)
/// - Buyer mengajukan "Ajukan Komplain" (`disputed`, membekukan pencairan dana)
/// - Countdown timer auto-selesai 2 x 24 jam (`auto_release_at`)
class TransactionDetailScreen extends StatefulWidget {
  const TransactionDetailScreen({
    super.key,
    required this.transactionId,
    this.initialTransaction,
  });

  final String transactionId;
  final PetTransaction? initialTransaction;

  @override
  State<TransactionDetailScreen> createState() =>
      _TransactionDetailScreenState();
}

class _TransactionDetailScreenState extends State<TransactionDetailScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<TransactionProvider>().loadTransactions(
            checkAutoRelease: true,
          );
    });
  }

  Future<void> _handleMarkDelivered(PetTransaction tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Tandai Hewan Sudah Dikirim?'),
        content: const Text(
          'Setelah ditandai dikirim, timer otomatis 2 x 24 jam akan dimulai untuk konfirmasi pembeli.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ya, Sudah Dikirim'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final provider = context.read<TransactionProvider>();
    final updated = await provider.markDelivered(tx.id);
    if (!mounted) return;

    _showFeedback(
      success: updated != null,
      successMessage:
          'Status diperbarui ke Hewan Dikirim. Timer auto-selesai 2 x 24 jam aktif.',
      errorMessage:
          provider.errorMessage ?? 'Gagal memperbarui status pengiriman.',
    );
  }

  Future<void> _handleConfirmReceived(PetTransaction tx) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Konfirmasi Hewan Diterima?'),
        content: Text(
          'Dana Rekber sebesar ${CurrencyFormatter.formatRupiah(tx.amount)} akan langsung dicairkan ke saldo dompet penjual.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Batal'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            child: const Text('Ya, Hewan Diterima'),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    final provider = context.read<TransactionProvider>();
    final updated = await provider.confirmReceived(tx.id);
    if (!mounted) return;

    _showFeedback(
      success: updated != null,
      successMessage:
          'Transaksi selesai! Dana Rekber telah dicairkan ke saldo dompet penjual.',
      errorMessage:
          provider.errorMessage ?? 'Gagal mengonfirmasi penerimaan hewan.',
    );
  }

  Future<void> _handleOpenComplaintDialog(PetTransaction tx) async {
    final formKey = GlobalKey<FormState>();
    final reasonController = TextEditingController();

    final submittedReason = await showDialog<String>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Ajukan Komplain'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Pencairan dana Rekber ke penjual akan dibekukan selama komplain ditinjau.',
              ),
              const SizedBox(height: 14),
              TextFormField(
                controller: reasonController,
                maxLines: 3,
                decoration: const InputDecoration(
                  labelText: 'Alasan Komplain',
                  hintText:
                      'Jelaskan kondisi hewan atau kendala serah terima (min. 10 karakter)',
                ),
                validator: (value) {
                  final trimmed = value?.trim() ?? '';
                  if (trimmed.isEmpty) {
                    return 'Alasan komplain wajib diisi.';
                  }
                  if (trimmed.length < TransactionProvider.minComplaintLength) {
                    return 'Minimal ${TransactionProvider.minComplaintLength} karakter.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(),
            child: const Text('Batal'),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(dialogContext).colorScheme.error,
              foregroundColor: Theme.of(dialogContext).colorScheme.onError,
            ),
            onPressed: () {
              if (formKey.currentState!.validate()) {
                Navigator.of(dialogContext).pop(reasonController.text.trim());
              }
            },
            child: const Text('Kirim Komplain'),
          ),
        ],
      ),
    );

    reasonController.dispose();
    if (submittedReason == null || !mounted) return;

    final provider = context.read<TransactionProvider>();
    final updated = await provider.submitComplaint(
      transactionId: tx.id,
      reason: submittedReason,
    );
    if (!mounted) return;

    _showFeedback(
      success: updated != null,
      successMessage:
          'Komplain berhasil diajukan. Pencairan dana ke penjual ditahan.',
      errorMessage: provider.errorMessage ?? 'Gagal mengajukan komplain.',
    );
  }

  void _showFeedback({
    required bool success,
    required String successMessage,
    required String errorMessage,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(success ? successMessage : errorMessage),
        backgroundColor:
            success ? null : Theme.of(context).colorScheme.error,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final petMeColors = context.petMeColors;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Detail Pesanan Rekber'),
      ),
      body: SafeArea(
        child: Consumer<TransactionProvider>(
          builder: (context, provider, _) {
            final tx =
                provider.findById(widget.transactionId) ??
                widget.initialTransaction;

            if (tx == null) {
              if (provider.isLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        provider.errorMessage ?? 'Transaksi tidak ditemukan.',
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: () => provider.loadTransactions(
                          checkAutoRelease: true,
                        ),
                        icon: const Icon(Icons.refresh_rounded),
                        label: const Text('Muat Ulang'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final currentUserId = provider.currentUserId;
            final pet = tx.pet;
            final roleLabel = tx.isBuyer(currentUserId)
                ? 'Pembeli'
                : (tx.isSeller(currentUserId) ? 'Penjual' : 'Peserta');

            return RefreshIndicator(
              onRefresh: () => provider.loadTransactions(
                checkAutoRelease: true,
              ),
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 32),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 540),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  alignment: WrapAlignment.spaceBetween,
                                  crossAxisAlignment: WrapCrossAlignment.center,
                                  children: [
                                    TransactionStatusBadge(status: tx.status),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 10,
                                        vertical: 4,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colorScheme.surfaceContainer,
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                      child: Text(
                                        'Peran: $roleLabel',
                                        style: textTheme.labelSmall?.copyWith(
                                          fontWeight: FontWeight.w700,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 16),
                                _EscrowStepper(status: tx.status),
                              ],
                            ),
                          ),
                        ),
                        if (tx.status == TransactionStatus.delivered &&
                            tx.autoReleaseAt != null) ...[
                          const SizedBox(height: 16),
                          EscrowCountdownBanner(
                            autoReleaseAt: tx.autoReleaseAt!,
                            onExpired: () {
                              provider.processExpiredEscrowAndRefresh();
                            },
                          ),
                        ],
                        if (tx.status == TransactionStatus.disputed) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: colorScheme.errorContainer,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusMd,
                              ),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Row(
                                  children: [
                                    Icon(
                                      Icons.gavel_rounded,
                                      color: colorScheme.error,
                                      size: 20,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      'Dalam Peninjauan — Dana Ditahan',
                                      style: textTheme.titleSmall?.copyWith(
                                        color: colorScheme.error,
                                        fontWeight: FontWeight.w800,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  'Alasan komplain: ${tx.complaintReason ?? "-"}',
                                  style: textTheme.bodyMedium?.copyWith(
                                    color: colorScheme.onErrorContainer,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        if (tx.status == TransactionStatus.completed) ...[
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: petMeColors.trustBadgeBg,
                              borderRadius: BorderRadius.circular(
                                AppTheme.radiusMd,
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.verified_rounded,
                                  color: petMeColors.trustBadgeFg,
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    'Transaksi selesai. Dana sebesar ${CurrencyFormatter.formatRupiah(tx.amount)} telah dicairkan ke saldo dompet penjual.',
                                    style: textTheme.bodyMedium?.copyWith(
                                      color: petMeColors.trustBadgeFg,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        Card(
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Ringkasan Transaksi',
                                  style: textTheme.titleMedium,
                                ),
                                const SizedBox(height: 14),
                                _DetailRow(
                                  label: 'Hewan',
                                  value: pet?.name ?? tx.petId,
                                ),
                                const SizedBox(height: 8),
                                _DetailRow(
                                  label: 'Metode Bayar',
                                  value: tx.paymentMethod,
                                ),
                                const SizedBox(height: 8),
                                _DetailRow(
                                  label: 'Nominal Rekber',
                                  value: CurrencyFormatter.formatRupiah(
                                    tx.amount,
                                  ),
                                  highlight: true,
                                ),
                                if (pet != null &&
                                    pet.locationLabel.isNotEmpty) ...[
                                  const SizedBox(height: 8),
                                  _DetailRow(
                                    label: 'Lokasi',
                                    value: pet.locationLabel,
                                  ),
                                ],
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 20),
                        if (tx.canSellerMarkDelivered(currentUserId))
                          FilledButton.icon(
                            onPressed: provider.isProcessing
                                ? null
                                : () => _handleMarkDelivered(tx),
                            icon: provider.isProcessing
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: colorScheme.onPrimary,
                                    ),
                                  )
                                : const Icon(Icons.local_shipping_outlined),
                            label: const Text('Tandai Hewan Dikirim'),
                          ),
                        if (tx.canBuyerConfirmReceived(currentUserId)) ...[
                          FilledButton.icon(
                            onPressed: provider.isProcessing
                                ? null
                                : () => _handleConfirmReceived(tx),
                            icon: provider.isProcessing
                                ? SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.5,
                                      color: colorScheme.onPrimary,
                                    ),
                                  )
                                : const Icon(
                                    Icons.check_circle_outline_rounded,
                                  ),
                            label: const Text('Hewan Diterima'),
                          ),
                          if (tx.canBuyerDispute(currentUserId)) ...[
                            const SizedBox(height: 12),
                            OutlinedButton.icon(
                              onPressed: provider.isProcessing
                                  ? null
                                  : () => _handleOpenComplaintDialog(tx),
                              style: OutlinedButton.styleFrom(
                                foregroundColor: colorScheme.error,
                                side: BorderSide(color: colorScheme.error),
                              ),
                              icon: const Icon(Icons.report_problem_outlined),
                              label: const Text('Ajukan Komplain'),
                            ),
                          ],
                        ],
                      ],
                    ),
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

class _EscrowStepper extends StatelessWidget {
  const _EscrowStepper({required this.status});

  final TransactionStatus status;

  int get _activeStep {
    switch (status) {
      case TransactionStatus.pending:
        return 0;
      case TransactionStatus.escrowHeld:
        return 1;
      case TransactionStatus.delivered:
      case TransactionStatus.disputed:
        return 2;
      case TransactionStatus.completed:
      case TransactionStatus.refunded:
        return 3;
    }
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final isDisputed = status == TransactionStatus.disputed;
    final steps = [
      ('Dana Rekber', _activeStep >= 1),
      ('Dikirim', _activeStep >= 2),
      (isDisputed ? 'Komplain' : 'Selesai', _activeStep >= 3 || isDisputed),
    ];

    return Row(
      children: [
        for (var i = 0; i < steps.length; i++) ...[
          Expanded(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 14,
                  backgroundColor: (i == 2 && isDisputed)
                      ? colorScheme.error
                      : (steps[i].$2
                          ? colorScheme.primary
                          : colorScheme.surfaceContainerHigh),
                  foregroundColor: (i == 2 && isDisputed)
                      ? colorScheme.onError
                      : (steps[i].$2
                          ? colorScheme.onPrimary
                          : colorScheme.onSurfaceVariant),
                  child: Icon(
                    (i == 2 && isDisputed)
                        ? Icons.priority_high_rounded
                        : (steps[i].$2
                            ? Icons.check_rounded
                            : Icons.circle_outlined),
                    size: 15,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  steps[i].$1,
                  textAlign: TextAlign.center,
                  style: textTheme.labelSmall?.copyWith(
                    fontWeight: steps[i].$2 ? FontWeight.w700 : FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          if (i < steps.length - 1)
            Expanded(
              child: Divider(
                thickness: 2,
                color: steps[i + 1].$2
                    ? colorScheme.primary
                    : colorScheme.surfaceContainerHigh,
              ),
            ),
        ],
      ],
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: textTheme.bodyMedium?.copyWith(
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: highlight
                ? textTheme.titleSmall?.copyWith(
                    color: colorScheme.primary,
                    fontWeight: FontWeight.w800,
                  )
                : textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
          ),
        ),
      ],
    );
  }
}
