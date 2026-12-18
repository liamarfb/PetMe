import 'package:flutter/material.dart';

import '../../../../core/utils/currency_formatter.dart';
import '../../data/models/my_pet.dart';
import 'pet_status_badge.dart';

/// Kartu listing hewan milik pengguna pada halaman Hewan Saya.
class MyPetCard extends StatelessWidget {
  const MyPetCard({
    super.key,
    required this.pet,
    required this.isDeleting,
    required this.onEdit,
    required this.onDelete,
  });

  final MyPet pet;
  final bool isDeleting;
  final VoidCallback onEdit;
  final VoidCallback onDelete;

  static const Color _surfaceColor = Color(0xFFFFFFFF);
  static const Color _borderColor = Color(0xFFE9DED2);
  static const Color _primaryTerracotta = Color(0xFFC2410C);
  static const Color _accentOrange = Color(0xFFF97316);
  static const Color _textPrimary = Color(0xFF2B2420);
  static const Color _textSecondary = Color(0xFF6B6159);
  static const Color _softCream = Color(0xFFF8F2EB);

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
        boxShadow: const [
          BoxShadow(
            color: Color(0x0D2B2420),
            blurRadius: 10,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildThumbnail(),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          _buildListingTypeBadge(),
                          const SizedBox(width: 6),
                          PetStatusBadge(status: pet.status),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pet.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: _textPrimary,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        pet.breed != null && pet.breed!.trim().isNotEmpty
                            ? '${pet.category} • ${pet.breed}'
                            : pet.category,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 13,
                          color: _textSecondary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Row(
                        children: [
                          const Icon(
                            Icons.location_on_outlined,
                            size: 14,
                            color: _textSecondary,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              '${pet.city}, ${pet.province}',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                color: _textSecondary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 6),
                      Text(
                        pet.isSale
                            ? CurrencyFormatter.formatRupiah(pet.price)
                            : 'Adopsi Gratis',
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: _primaryTerracotta,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            const Divider(height: 1, color: _borderColor),
            const SizedBox(height: 8),
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                OutlinedButton.icon(
                  onPressed: isDeleting ? null : onEdit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: _primaryTerracotta,
                    side: const BorderSide(color: _primaryTerracotta),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  icon: const Icon(Icons.edit_outlined, size: 16),
                  label: const Text('Edit'),
                ),
                const SizedBox(width: 8),
                ElevatedButton.icon(
                  onPressed: isDeleting ? null : onDelete,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: _primaryTerracotta,
                    foregroundColor: Colors.white,
                    elevation: 0,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(10),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                  ),
                  icon: isDeleting
                      ? const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.delete_outline, size: 16),
                  label: Text(isDeleting ? 'Menghapus...' : 'Hapus'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnail() {
    final imageUrl = pet.primaryImageUrl;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: 88,
        height: 88,
        color: _softCream,
        child: imageUrl.isNotEmpty
            ? Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => const Icon(
                  Icons.pets,
                  size: 32,
                  color: _textSecondary,
                ),
              )
            : const Icon(
                Icons.pets,
                size: 32,
                color: _textSecondary,
              ),
      ),
    );
  }

  Widget _buildListingTypeBadge() {
    final isSale = pet.isSale;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: isSale ? const Color(0xFFFED7AA) : _softCream,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        isSale ? 'DIJUAL' : 'ADOPSI',
        style: TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w800,
          color: isSale ? _primaryTerracotta : _accentOrange,
        ),
      ),
    );
  }
}
