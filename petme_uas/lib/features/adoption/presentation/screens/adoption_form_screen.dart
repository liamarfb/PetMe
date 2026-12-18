import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../data/services/adoption_service.dart';
import '../widgets/petme_adoption_theme.dart';

class AdoptionFormScreen extends StatefulWidget {
  final String petId;
  final String ownerId;
  final String petName;

  const AdoptionFormScreen({
    super.key,
    required this.petId,
    required this.ownerId,
    required this.petName,
  });

  @override
  State<AdoptionFormScreen> createState() => _AdoptionFormScreenState();
}

class _AdoptionFormScreenState extends State<AdoptionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _experienceCtrl = TextEditingController();
  final _housingCtrl = TextEditingController();
  final _costCtrl = TextEditingController();

  late final AdoptionService _service;
  bool _checking = true;
  bool _alreadyApplied = false;
  bool _submitting = false;

  @override
  void initState() {
    super.initState();
    _service = AdoptionService(Supabase.instance.client);
    _checkDuplicate();
  }

  Future<void> _checkDuplicate() async {
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      if (mounted) setState(() => _checking = false);
      return;
    }
    try {
      final exists = await _service.hasExistingRequest(
        petId: widget.petId,
        adopterId: userId,
      );
      if (!mounted) return;
      setState(() {
        _alreadyApplied = exists;
        _checking = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => _checking = false);
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    final userId = Supabase.instance.client.auth.currentUser?.id;
    if (userId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Silakan login terlebih dahulu.')),
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      await _service.submitRequest(
        petId: widget.petId,
        adopterId: userId,
        ownerId: widget.ownerId,
        experience: _experienceCtrl.text,
        housingCondition: _housingCtrl.text,
        costCommitment: _costCtrl.text,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Pengajuan adopsi berhasil dikirim.')),
      );
      Navigator.pop(context, true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Gagal mengirim: $e')),
      );
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  InputDecoration _decoration(String label, String hint) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      labelStyle: const TextStyle(color: PetMeAdoptionColors.textMuted),
      hintStyle: const TextStyle(color: PetMeAdoptionColors.textMuted),
      filled: true,
      fillColor: PetMeAdoptionColors.surfaceWhite,
      contentPadding: const EdgeInsets.all(14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: PetMeAdoptionColors.borderSoft),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: PetMeAdoptionColors.borderSoft),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: const BorderSide(color: PetMeAdoptionColors.brandOrange, width: 1.6),
      ),
    );
  }

  @override
  void dispose() {
    _experienceCtrl.dispose();
    _housingCtrl.dispose();
    _costCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: PetMeAdoptionColors.bgCream,
      appBar: AppBar(
        backgroundColor: PetMeAdoptionColors.bgCream,
        surfaceTintColor: Colors.transparent,
        title: Text(
          'Form Adopsi • ${widget.petName}',
          style: const TextStyle(
            color: PetMeAdoptionColors.textDark,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
      body: _checking
          ? const Center(
              child: CircularProgressIndicator(color: PetMeAdoptionColors.brandOrange),
            )
          : Padding(
              padding: const EdgeInsets.all(16),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: PetMeAdoptionColors.brandOrange,
                        borderRadius: BorderRadius.circular(18),
                      ),
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Kuesioner Screening Adopsi',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            'Isi jujur agar pemilik hewan yakin teman barunya aman.',
                            style: TextStyle(color: Colors.white70, fontSize: 13),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    if (_alreadyApplied) ...[
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: PetMeAdoptionColors.softPeach,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: PetMeAdoptionColors.brandOrange),
                        ),
                        child: const Text(
                          'Kamu sudah memiliki pengajuan aktif untuk hewan ini.',
                          style: TextStyle(
                            color: PetMeAdoptionColors.brandOrange,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 14),
                    ],
                    TextFormField(
                      controller: _experienceCtrl,
                      decoration: _decoration(
                        'Pengalaman merawat hewan',
                        'Contoh: pernah memelihara kucing 3 tahun',
                      ),
                      maxLines: 2,
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _housingCtrl,
                      decoration: _decoration(
                        'Kondisi tempat tinggal / kandang',
                        'Contoh: rumah berpagar, ada area indoor',
                      ),
                      maxLines: 2,
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: _costCtrl,
                      decoration: _decoration(
                        'Komitmen biaya medis & pakan',
                        'Contoh: siap vaksin rutin & pakan harian',
                      ),
                      maxLines: 2,
                      validator: (v) =>
                          (v == null || v.trim().isEmpty) ? 'Wajib diisi' : null,
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        backgroundColor: PetMeAdoptionColors.brandOrange,
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: (_alreadyApplied || _submitting) ? null : _submit,
                      child: Text(
                        _submitting ? 'Mengirim...' : 'Kirim Pengajuan',
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
