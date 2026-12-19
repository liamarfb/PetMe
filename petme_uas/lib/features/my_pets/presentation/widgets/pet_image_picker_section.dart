import 'dart:io';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

/// Komponen pemilihan dan preview multi-foto hewan pada form tambah/edit (T08-B).
class PetImagePickerSection extends StatelessWidget {
  const PetImagePickerSection({
    super.key,
    required this.retainedImageUrls,
    required this.newImages,
    required this.onPickImages,
    required this.onRemoveRetainedImage,
    required this.onRemoveNewImage,
    this.isEnabled = true,
  });

  final List<String> retainedImageUrls;
  final List<XFile> newImages;
  final VoidCallback onPickImages;
  final ValueChanged<int> onRemoveRetainedImage;
  final ValueChanged<int> onRemoveNewImage;
  final bool isEnabled;

  static const Color _bgAltCream = Color(0xFFF8F2EB);
  static const Color _surfaceWhite = Color(0xFFFFFFFF);
  static const Color _primaryTerracotta = Color(0xFFC2410C);
  static const Color _textPrimary = Color(0xFF2B2420);
  static const Color _textSecondary = Color(0xFF6B6159);
  static const Color _borderCream = Color(0xFFE9DED2);

  @override
  Widget build(BuildContext context) {
    final totalCount = retainedImageUrls.length + newImages.length;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderCream),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Foto Hewan',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: _textPrimary,
                  ),
                ),
              ),
              Text(
                '$totalCount foto',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: _textSecondary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          const Text(
            'Pilih satu atau beberapa foto. Setiap foto akan dikompresi otomatis maksimal 2 MB.',
            style: TextStyle(
              fontSize: 12,
              color: _textSecondary,
            ),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              key: const Key('pet_form_pick_images_button'),
              onPressed: isEnabled ? onPickImages : null,
              icon: const Icon(Icons.add_photo_alternate_outlined),
              label: const Text('Pilih Foto'),
              style: OutlinedButton.styleFrom(
                foregroundColor: _primaryTerracotta,
                backgroundColor: _bgAltCream,
                side: const BorderSide(color: _primaryTerracotta),
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
          if (totalCount > 0) ...[
            const SizedBox(height: 14),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: [
                for (var i = 0; i < retainedImageUrls.length; i++)
                  _PhotoPreviewTile(
                    key: ValueKey('retained_photo_$i'),
                    removeButtonKey: Key('remove_retained_photo_$i'),
                    onRemove:
                        isEnabled ? () => onRemoveRetainedImage(i) : null,
                    child: Image.network(
                      retainedImageUrls[i],
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => const _PhotoFallback(
                        icon: Icons.broken_image_outlined,
                      ),
                    ),
                  ),
                for (var i = 0; i < newImages.length; i++)
                  _PhotoPreviewTile(
                    key: ValueKey('new_photo_$i'),
                    removeButtonKey: Key('remove_new_photo_$i'),
                    onRemove: isEnabled ? () => onRemoveNewImage(i) : null,
                    child: kIsWeb
                        ? Image.network(
                            newImages[i].path,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const _PhotoFallback(
                              icon: Icons.image_outlined,
                            ),
                          )
                        : Image.file(
                            File(newImages[i].path),
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const _PhotoFallback(
                              icon: Icons.image_outlined,
                            ),
                          ),
                  ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _PhotoPreviewTile extends StatelessWidget {
  const _PhotoPreviewTile({
    super.key,
    required this.removeButtonKey,
    required this.onRemove,
    required this.child,
  });

  final Key removeButtonKey;
  final VoidCallback? onRemove;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 88,
      height: 88,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(12),
              child: Container(
                color: PetImagePickerSection._bgAltCream,
                child: child,
              ),
            ),
          ),
          if (onRemove != null)
            Positioned(
              top: -6,
              right: -6,
              child: Material(
                color: PetImagePickerSection._textPrimary,
                shape: const CircleBorder(),
                child: InkWell(
                  key: removeButtonKey,
                  onTap: onRemove,
                  customBorder: const CircleBorder(),
                  child: const Padding(
                    padding: EdgeInsets.all(4),
                    child: Icon(
                      Icons.close,
                      size: 14,
                      color: PetImagePickerSection._surfaceWhite,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _PhotoFallback extends StatelessWidget {
  const _PhotoFallback({required this.icon});

  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Icon(
        icon,
        color: PetImagePickerSection._textSecondary,
        size: 28,
      ),
    );
  }
}
