import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/adoption_request_model.dart';
import '../providers/adoption_provider.dart';
import '../widgets/adoption_request_card.dart';

class IncomingRequestsScreen extends StatefulWidget {
  final String petId;
  final String petName;
  final num adoptionFee;
  final void Function(AdoptionRequest request)? onRequireEscrow;

  const IncomingRequestsScreen({
    super.key,
    required this.petId,
    required this.petName,
    required this.adoptionFee,
    this.onRequireEscrow,
  });

  @override
  State<IncomingRequestsScreen> createState() => _IncomingRequestsScreenState();
}

class _IncomingRequestsScreenState extends State<IncomingRequestsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _loadRequests();
    });
  }

  Future<void> _loadRequests() async {
    await context.read<AdoptionProvider>().loadIncomingRequests(
          petId: widget.petId,
        );
  }

  Future<void> _handleApprove(AdoptionRequest req) async {
    final provider = context.read<AdoptionProvider>();
    final result = await provider.approveRequest(
      requestId: req.id,
      petId: widget.petId,
      adoptionFee: widget.adoptionFee,
    );
    if (!mounted) return;

    if (!result.success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Gagal menyetujui pengajuan.'),
        ),
      );
      return;
    }

    if (result.needsEscrow) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Disetujui. Lanjutkan ke alur pembayaran Rekber.'),
        ),
      );
      widget.onRequireEscrow?.call(req);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Adopsi gratis disetujui, status hewan jadi adopted.'),
        ),
      );
    }
  }

  Future<void> _handleReject(AdoptionRequest req) async {
    final provider = context.read<AdoptionProvider>();
    final ok = await provider.rejectRequest(req.id);
    if (!mounted) return;

    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengajuan adopsi ditolak.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(provider.errorMessage ?? 'Gagal menolak pengajuan.'),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AdoptionProvider>();
    final requests = provider.incomingRequests;

    return Scaffold(
      appBar: AppBar(title: Text('Pengajuan Masuk • ${widget.petName}')),
      body: provider.isLoading && requests.isEmpty
          ? const Center(child: CircularProgressIndicator())
          : provider.errorMessage != null && requests.isEmpty
              ? Center(child: Text(provider.errorMessage!))
              : requests.isEmpty
                  ? const Center(child: Text('Belum ada pengajuan masuk.'))
                  : RefreshIndicator(
                      onRefresh: _loadRequests,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: requests.length,
                        itemBuilder: (context, index) {
                          final req = requests[index];
                          return AdoptionRequestCard(
                            request: req,
                            isBusy: provider.busyRequestId == req.id,
                            onApprove: () => _handleApprove(req),
                            onReject: () => _handleReject(req),
                          );
                        },
                      ),
                    ),
    );
  }
}