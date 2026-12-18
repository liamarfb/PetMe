import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/models/adoption_request_model.dart';
import '../../data/services/adoption_service.dart';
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
  late final AdoptionService _service;
  List<AdoptionRequest> _requests = [];
  bool _loading = true;
  String? _busyId;
  String? _error;

  @override
  void initState() {
    super.initState();
    _service = AdoptionService(Supabase.instance.client);
    _loadRequests();
  }

  Future<void> _loadRequests() async {
    final ownerId = Supabase.instance.client.auth.currentUser?.id;
    if (ownerId == null) {
      setState(() {
        _loading = false;
        _error = 'Silakan login sebagai pemilik hewan.';
      });
      return;
    }

    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final all = await _service.fetchIncomingRequests(ownerId);
      final filtered = all.where((r) => r.petId == widget.petId).toList();
      if (!mounted) return;
      setState(() {
        _requests = filtered;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'Gagal memuat pengajuan: $e';
        _loading = false;
      });
    }
  }

  Future<void> _handleApprove(AdoptionRequest req) async {
    setState(() => _busyId = req.id);
    try {
      final needsEscrow = await _service.approveRequest(
        requestId: req.id,
        petId: widget.petId,
        adoptionFee: widget.adoptionFee,
      );
      if (!mounted) return;

      if (needsEscrow) {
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

      await _loadRequests();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menyetujui: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  Future<void> _handleReject(AdoptionRequest req) async {
    setState(() => _busyId = req.id);
    try {
      await _service.rejectRequest(req.id);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengajuan adopsi ditolak.')),
      );
      await _loadRequests();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal menolak: $e')),
      );
    } finally {
      if (mounted) setState(() => _busyId = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('Pengajuan Masuk • ${widget.petName}')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null
              ? Center(child: Text(_error!))
              : _requests.isEmpty
                  ? const Center(child: Text('Belum ada pengajuan masuk.'))
                  : RefreshIndicator(
                      onRefresh: _loadRequests,
                      child: ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _requests.length,
                        itemBuilder: (context, index) {
                          final req = _requests[index];
                          return AdoptionRequestCard(
                            request: req,
                            isBusy: _busyId == req.id,
                            onApprove: () => _handleApprove(req),
                            onReject: () => _handleReject(req),
                          );
                        },
                      ),
                    ),
    );
  }
}