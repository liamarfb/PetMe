import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../../core/utils/currency_formatter.dart';
import '../../../transaction/data/models/pet_transaction.dart';
import '../../../transaction/presentation/providers/transaction_provider.dart';
import '../../../transaction/presentation/screens/checkout_screen.dart';
import '../../../transaction/presentation/screens/transaction_detail_screen.dart';
import '../../data/models/adoption_request_model.dart';
import '../providers/adoption_provider.dart';
import '../widgets/petme_adoption_theme.dart';

/// Halaman "Pengajuan Saya" (Pengajuan Keluar) untuk Adopter/Buyer (T10–T11).
class OutgoingRequestsScreen extends StatefulWidget {
  const OutgoingRequestsScreen({super.key});

  @override
  State<OutgoingRequestsScreen> createState() => _OutgoingRequestsScreenState();
}

class _OutgoingRequestsScreenState extends State<OutgoingRequestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _refreshAll();
    });
  }

  Future<void> _refreshAll() async {
    await context.read<AdoptionProvider>().loadOutgoingRequests();
    if (!mounted) return;
    await context.read<TransactionProvider>().loadTransactions();
  }

  PetTransaction? _findExistingTransaction(
    AdoptionRequest req,
    List<PetTransaction> transactions,
  ) {
    for (final tx in transactions) {
      if (tx.adoptionRequestId == req.id) {
        return tx;
      }
    }
    return null;
  }

  Future<void> _openCheckout(AdoptionRequest req) async {
    final petSummary = TransactionPetSummary(
      id: req.petId,
      name: req.petName ?? 'Hewan Adopsi',
      category: req.petCategory ?? 'Hewan',
      listingType: req.petListingType ?? 'adoption',
      price: req.petPrice ?? 0,
      status: req.petStatus ?? 'available',
      province: req.petProvince ?? '',
      city: req.petCity ?? '',
      images: req.petImages,
    );

    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CheckoutScreen(
          pet: petSummary,
          adoptionRequestId: req.id,
        ),
      ),
    );

    if (mounted) {
      await _refreshAll();
    }
  }

  void _openTransactionDetail(PetTransaction tx) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => TransactionDetailScreen(
          transactionId: tx.id,
          initialTransaction: tx,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final adoptionProvider = context.watch<AdoptionProvider>();
    final transactionProvider = context.watch<TransactionProvider>();

    return Scaffold(
      backgroundColor: PetMeAdoptionColors.bgCream,
      appBar: AppBar(
        title: const Text('Pengajuan Adopsi Saya'),
        backgroundColor: PetMeAdoptionColors.bgCream,
        foregroundColor: PetMeAdoptionColors.textDark,
        elevation: 0,
      ),
      body: RefreshIndicator(
        onRefresh: _refreshAll,
        child: Builder(
          builder: (context) {
            if (adoptionProvider.isLoading &&
                adoptionProvider.outgoingRequests.isEmpty) {
              return const Center(child: CircularProgressIndicator());
            }

            if (adoptionProvider.errorMessage != null &&
                adoptionProvider.outgoingRequests.isEmpty) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        adoptionProvider.errorMessage!,
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          color: PetMeAdoptionColors.textMuted,
                        ),
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton(
                        onPressed: _refreshAll,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: PetMeAdoptionColors.brandOrange,
                          foregroundColor: Colors.white,
                        ),
                        child: const Text('Coba Lagi'),
                      ),
                    ],
                  ),
                ),
              );
            }

            final requests = adoptionProvider.outgoingRequests;
            if (requests.isEmpty) {
              return ListView(
                children: const [
                  SizedBox(height: 120),
                  Center(
                    child: Text(
                      'Belum ada pengajuan adopsi yang dikirim.',
                      style: TextStyle(
                        color: PetMeAdoptionColors.textMuted,
                      ),
                    ),
                  ),
                ],
              );
            }

            return ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: requests.length,
              itemBuilder: (context, index) {
                final req = requests[index];
                final existingTx = _findExistingTransaction(
                  req,
                  transactionProvider.transactions,
                );
                return _OutgoingRequestCard(
                  request: req,
                  existingTransaction: existingTx,
                  onPayPressed: () => _openCheckout(req),
                  onViewTransactionPressed: existingTx == null
                      ? null
                      : () => _openTransactionDetail(existingTx),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _OutgoingRequestCard extends StatelessWidget {
  const _OutgoingRequestCard({
    required this.request,
    required this.existingTransaction,
    required this.onPayPressed,
    this.onViewTransactionPressed,
  });

  final AdoptionRequest request;
  final PetTransaction? existingTransaction;
  final VoidCallback onPayPressed;
  final VoidCallback? onViewTransactionPressed;

  Color _statusColor() {
    switch (request.status) {
      case 'approved':
        return Colors.green.shade700;
      case 'rejected':
        return Colors.red.shade700;
      default:
        return PetMeAdoptionColors.brandOrange;
    }
  }

  String _statusLabel() {
    switch (request.status) {
      case 'approved':
        return 'DISETUJUI';
      case 'rejected':
        return 'DITOLAK';
      default:
        return 'MENUNGGU';
    }
  }

  String _statusInfo() {
    if (request.isPending) {
      return 'Pengajuan Anda sedang ditinjau oleh pemilik hewan.';
    }
    if (request.isRejected) {
      return 'Pengajuan ini ditolak oleh pemilik hewan.';
    }
    if (request.isPaidAdoption) {
      if (existingTransaction != null) {
        return 'Transaksi Rekber sudah dibuat. Pantau status pada detail transaksi.';
      }
      return 'Pengajuan disetujui! Silakan lanjutkan pembayaran Rekber.';
    }
    return 'Pengajuan adopsi gratis telah disetujui.';
  }

  @override
  Widget build(BuildContext context) {
    final createdDate = request.createdAt.toLocal().toString().split(' ').first;
    final canPay = request.isApproved &&
        request.isPaidAdoption &&
        existingTransaction == null &&
        (request.petStatus == null || request.petStatus == 'available');

    return Card(
      color: PetMeAdoptionColors.surfaceWhite,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: const BorderSide(color: PetMeAdoptionColors.borderSoft),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    request.petName ?? 'Hewan Adopsi',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: PetMeAdoptionColors.textDark,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: _statusColor().withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _statusLabel(),
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: _statusColor(),
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Diajukan: $createdDate • Biaya: ${CurrencyFormatter.formatRupiah(request.petPrice ?? 0)}',
              style: const TextStyle(
                fontSize: 12,
                color: PetMeAdoptionColors.textMuted,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              _statusInfo(),
              style: const TextStyle(
                fontSize: 13,
                color: PetMeAdoptionColors.textDark,
              ),
            ),
            if (canPay) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: Key('outgoing_pay_button_${request.id}'),
                  onPressed: onPayPressed,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: PetMeAdoptionColors.brandOrange,
                    foregroundColor: Colors.white,
                  ),
                  child: const Text('Lanjutkan Pembayaran Rekber'),
                ),
              ),
            ] else if (existingTransaction != null &&
                onViewTransactionPressed != null) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: Key('outgoing_view_tx_button_${request.id}'),
                  onPressed: onViewTransactionPressed,
                  child: const Text('Lihat Detail Transaksi'),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
