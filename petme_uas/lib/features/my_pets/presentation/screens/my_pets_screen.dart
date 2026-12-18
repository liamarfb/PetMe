import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../data/models/my_pet.dart';
import '../providers/my_pets_provider.dart';
import '../widgets/my_pet_card.dart';

/// Halaman "Hewan Saya" (T07) untuk menampilkan, mengedit, dan menghapus
/// listing hewan milik pengguna yang sedang login.
class MyPetsScreen extends StatefulWidget {
  const MyPetsScreen({
    super.key,
    this.onEditPet,
    this.onAddPet,
  });

  /// Callback integrasi menuju form Edit Hewan (bagian T08).
  final ValueChanged<MyPet>? onEditPet;

  /// Callback integrasi menuju form Tambah Hewan (bagian T08).
  final VoidCallback? onAddPet;

  @override
  State<MyPetsScreen> createState() => _MyPetsScreenState();
}

class _MyPetsScreenState extends State<MyPetsScreen> {
  static const Color _bgWarmCream = Color(0xFFFFF7ED);
  static const Color _surfaceWhite = Color(0xFFFFFFFF);
  static const Color _borderCream = Color(0xFFE9DED2);
  static const Color _primaryTerracotta = Color(0xFFC2410C);
  static const Color _textPrimary = Color(0xFF2B2420);
  static const Color _textSecondary = Color(0xFF6B6159);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<MyPetsProvider>().loadMyPets();
    });
  }

  void _handleEdit(MyPet pet) {
    if (widget.onEditPet != null) {
      widget.onEditPet!(pet);
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Form edit untuk "${pet.name}" tersedia pada fitur T08.'),
        backgroundColor: _textPrimary,
      ),
    );
  }

  void _handleAdd() {
    if (widget.onAddPet != null) {
      widget.onAddPet!();
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Form tambah hewan tersedia pada fitur T08.'),
        backgroundColor: _textPrimary,
      ),
    );
  }

  Future<void> _confirmAndDelete(MyPet pet) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          backgroundColor: _surfaceWhite,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          title: const Text(
            'Hapus Listing Hewan?',
            style: TextStyle(
              color: _textPrimary,
              fontWeight: FontWeight.w700,
            ),
          ),
          content: Text(
            'Apakah Anda yakin ingin menghapus "${pet.name}"? Tindakan ini tidak dapat dibatalkan.',
            style: const TextStyle(color: _textSecondary),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(dialogContext).pop(false),
              child: const Text(
                'Batal',
                style: TextStyle(color: _textSecondary),
              ),
            ),
            ElevatedButton(
              onPressed: () => Navigator.of(dialogContext).pop(true),
              style: ElevatedButton.styleFrom(
                backgroundColor: _primaryTerracotta,
                foregroundColor: Colors.white,
                elevation: 0,
              ),
              child: const Text('Hapus'),
            ),
          ],
        );
      },
    );

    if (confirmed != true || !mounted) return;

    final provider = context.read<MyPetsProvider>();
    final success = await provider.deletePet(pet.id);
    if (!mounted) return;

    if (success) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Listing "${pet.name}" berhasil dihapus.'),
          backgroundColor: _textPrimary,
        ),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            provider.errorMessage ?? 'Gagal menghapus listing hewan.',
          ),
          backgroundColor: _primaryTerracotta,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _bgWarmCream,
      appBar: AppBar(
        backgroundColor: _bgWarmCream,
        foregroundColor: _textPrimary,
        elevation: 0,
        title: const Text(
          'Hewan Saya',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: _textPrimary,
          ),
        ),
        actions: [
          IconButton(
            onPressed: _handleAdd,
            tooltip: 'Tambah Hewan',
            icon: const Icon(Icons.add_circle_outline, color: _primaryTerracotta),
          ),
        ],
      ),
      body: Consumer<MyPetsProvider>(
        builder: (context, provider, _) {
          if (provider.isLoading && provider.pets.isEmpty) {
            return const Center(
              child: CircularProgressIndicator(color: _primaryTerracotta),
            );
          }

          if (provider.errorMessage != null && provider.pets.isEmpty) {
            return _buildErrorState(provider);
          }

          if (provider.pets.isEmpty) {
            return _buildEmptyState();
          }

          return RefreshIndicator(
            color: _primaryTerracotta,
            onRefresh: provider.loadMyPets,
            child: ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              itemCount: provider.pets.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (context, index) {
                final pet = provider.pets[index];
                return MyPetCard(
                  pet: pet,
                  isDeleting: provider.deletingPetId == pet.id,
                  onEdit: () => _handleEdit(pet),
                  onDelete: () => _confirmAndDelete(pet),
                );
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _surfaceWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borderCream),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.pets_outlined,
                size: 56,
                color: _primaryTerracotta,
              ),
              const SizedBox(height: 12),
              const Text(
                'Belum Ada Hewan Terdaftar',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Anda belum memposting hewan untuk diadopsi atau dijual.',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 13,
                  color: _textSecondary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: _handleAdd,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryTerracotta,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add),
                label: const Text('Tambah Hewan'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorState(MyPetsProvider provider) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Container(
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: _surfaceWhite,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: _borderCream),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.wifi_off_rounded,
                size: 48,
                color: _primaryTerracotta,
              ),
              const SizedBox(height: 12),
              Text(
                provider.errorMessage ?? 'Gagal memuat daftar hewan.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 14,
                  color: _textPrimary,
                ),
              ),
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: provider.loadMyPets,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryTerracotta,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                child: const Text('Coba Lagi'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
