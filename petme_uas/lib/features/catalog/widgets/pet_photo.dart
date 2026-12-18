import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../preview/petme_preview_theme.dart';

/// Foto hewan dari Supabase Storage. Kalau belum ada foto atau gagal dimuat,
/// tampil kotak polos dengan ikon, bukan gambar rusak.
final Map<String, Uint8List> _dataCache = {};

class PetPhoto extends StatelessWidget {
  const PetPhoto({super.key, this.url, this.iconSize = 32});

  final String? url;
  final double iconSize;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final placeholder = ColoredBox(
      color: p.photo,
      child: Center(
        child: Icon(
          Icons.pets,
          size: iconSize,
          color: p.inkMuted,
          semanticLabel: 'Belum ada foto',
        ),
      ),
    );

    final imageUrl = url;
    if (imageUrl == null || imageUrl.isEmpty) {
      return placeholder;
    }

    // Foto contoh (data dummy) disimpan sebagai data URI di kode.
    // Dibaca sekali lalu disimpan, supaya tidak di-decode ulang tiap digambar.
    if (imageUrl.startsWith('data:')) {
      final bytes = _dataCache.putIfAbsent(
        imageUrl,
        () => UriData.parse(imageUrl).contentAsBytes(),
      );
      return Image.memory(
        bytes,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        semanticLabel: 'Foto hewan',
        errorBuilder: (context, error, stackTrace) => placeholder,
      );
    }

    return Image.network(
      imageUrl,
      fit: BoxFit.cover,
      semanticLabel: 'Foto hewan',
      loadingBuilder: (context, child, progress) =>
          progress == null ? child : ColoredBox(color: p.skeleton),
      errorBuilder: (context, error, stackTrace) => placeholder,
    );
  }
}
