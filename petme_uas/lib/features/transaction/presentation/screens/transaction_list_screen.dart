import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../data/models/pet_transaction.dart';
import '../providers/transaction_provider.dart';
import '../widgets/transaction_status_badge.dart';
import 'transaction_detail_screen.dart';

/// Halaman Daftar Pesanan Rekber (tab Pembelian Saya & Penjualan Saya).
/// Saat dibuka atau di-refresh, otomatis menjalankan `releaseExpiredTransactions`
/// untuk menyelesaikan pesanan yang melewati batas 2 x 24 jam (T16).
class TransactionListScreen extends StatefulWidget {
  const TransactionListScreen({
    super.key,
    this.showAppBar = true,
  });

  final bool showAppBar;

  @override
  State<TransactionListScreen> createState() => _TransactionListScreenState();
}

class _TransactionListScreenState extends State<TransactionListScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshTransactions();
    });
  }

  Future<void> _refreshTransactions() async {
    final provider = context.read<TransactionProvider>();
    final success = await provider.loadTransactions(checkAutoRelease: true);
    if (!mounted) return;
    if (success && provider.lastAutoReleasedCount > 0) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              '${provider.lastAutoReleasedCount} pesanan selesai otomatis (2 x 24 jam) dan dana Rekber telah cair ke saldo penjual.',
            ),
          ),
        );
    }
  }

  void _openDetail(PetTransaction transaction) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TransactionDetailScreen(
          transactionId: transaction.id,
          initialTransaction: transaction,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: widget.showAppBar
            ? AppBar(
                title: const Text('Pesanan & Rekber'),
                bottom: const TabBar(
                  tabs: [
                    Tab(text: 'Pembelian Saya'),
                    Tab(text: 'Penjualan Saya'),
                  ],
                ),
              )
            : null,
        body: SafeArea(
          child: Column(
            children: [
              if (!widget.showAppBar)
                const TabBar(
                  tabs: [
                    Tab(text: 'Pembelian Saya'),
                    Tab(text: 'Penjualan Saya'),
                  ],
                ),
              Expanded(
                child: Consumer<TransactionProvider>(
                  builder: (context, provider, _) {
                    if (provider.isLoading && provider.transactions.isEmpty) {
                      return const Center(child: CircularProgressIndicator());
                    }

                    if (provider.errorMessage != null &&
                        provider.transactions.isEmpty) {
                      return _ErrorStateView(
                        message: provider.errorMessage!,
                        onRetry: _refreshTransactions,
                      );
                    }

                    return TabBarView(
                      children: [
                        _TransactionListView(
                          transactions: provider.buyerTransactions,
                          emptyTitle: 'Belum Ada Pembelian',
                          emptySubtitle:
                              'Pesanan hewan yang kamu bayar melalui Rekber akan tampil di sini.',
                          onRefresh: _refreshTransactions,
                          onTap: _openDetail,
                        ),
                        _TransactionListView(
                          transactions: provider.sellerTransactions,
                          emptyTitle: 'Belum Ada Penjualan',
                          emptySubtitle:
                              'Pesanan masuk dari pembeli untuk hewan milikmu akan tampil di sini.',
                          onRefresh: _refreshTransactions,
                          onTap: _openDetail,
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TransactionListView extends StatelessWidget {
  const _TransactionListView({
    required this.transactions,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.onRefresh,
    required this.onTap,
  });

  final List<PetTransaction> transactions;
  final String emptyTitle;
  final String emptySubtitle;
  final Future<void> Function() onRefresh;
  final ValueChanged<PetTransaction> onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    if (transactions.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(24),
          children: [
            const SizedBox(height: 40),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Card(
                  child: Padding(
                    padding: const EdgeInsets.all(28),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 60,
                          height: 60,
                          decoration: BoxDecoration(
                            color: colorScheme.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(
                            Icons.receipt_long_outlined,
                            color: colorScheme.primary,
                            size: 28,
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(emptyTitle, style: textTheme.titleLarge),
                        const SizedBox(height: 8),
                        Text(
                          emptySubtitle,
                          textAlign: TextAlign.center,
                          style: textTheme.bodyMedium?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: ListView.separated(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
        itemCount: transactions.length,
        separatorBuilder: (_, _) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final tx = transactions[index];
          final pet = tx.pet;

          return Card(
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: () => onTap(tx),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        TransactionStatusBadge(status: tx.status),
                        const Spacer(),
                        Text(
                          tx.paymentMethod,
                          style: textTheme.labelSmall?.copyWith(
                            color: colorScheme.onSurfaceVariant,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        ClipRRect(
                          borderRadius:
                              BorderRadius.circular(AppTheme.radiusSm),
                          child: SizedBox(
                            width: 56,
                            height: 56,
                            child: (pet != null &&
                                    pet.primaryImageUrl.isNotEmpty)
                                ? Image.network(
                                    pet.primaryImageUrl,
                                    fit: BoxFit.cover,
                                    errorBuilder: (_, _, _) => ColoredBox(
                                      color: colorScheme.primaryContainer,
                                      child: Icon(
                                        Icons.pets_rounded,
                                        color: colorScheme.primary,
                                      ),
                                    ),
                                  )
                                : ColoredBox(
                                    color: colorScheme.primaryContainer,
                                    child: Icon(
                                      Icons.pets_rounded,
                                      color: colorScheme.primary,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                pet?.name ?? 'Transaksi Hewan',
                                style: textTheme.titleSmall?.copyWith(
                                  fontWeight: FontWeight.w700,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              const SizedBox(height: 4),
                              Text(
                                CurrencyFormatter.formatRupiah(tx.amount),
                                style: textTheme.titleSmall?.copyWith(
                                  color: colorScheme.primary,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          color: colorScheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _ErrorStateView extends StatelessWidget {
  const _ErrorStateView({
    required this.message,
    required this.onRetry,
  });

  final String message;
  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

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
                    width: 60,
                    height: 60,
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      Icons.wifi_off_rounded,
                      color: colorScheme.error,
                      size: 30,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text('Gagal Memuat Pesanan', style: textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    message,
                    textAlign: TextAlign.center,
                    style: textTheme.bodyMedium?.copyWith(
                      color: colorScheme.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.icon(
                      onPressed: onRetry,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Coba Lagi'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
