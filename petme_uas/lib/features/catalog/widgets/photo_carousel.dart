import 'package:material_ui/material_ui.dart';

import '../preview/petme_preview_theme.dart';
import 'pet_photo.dart';

/// Galeri foto di halaman Detail (T04), pakai `PageView` bawaan Flutter.
///
/// Selain digeser, ada tombol panah kiri/kanan: aturan UI/UX Pro Max
/// "gerakan geser harus punya alternatif tombol".
class PhotoCarousel extends StatefulWidget {
  const PhotoCarousel({super.key, required this.imageUrls});

  final List<String> imageUrls;

  @override
  State<PhotoCarousel> createState() => _PhotoCarouselState();
}

class _PhotoCarouselState extends State<PhotoCarousel> {
  final _controller = PageController();
  int _index = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _goTo(int page) {
    _controller.animateToPage(
      page,
      duration: const Duration(milliseconds: 250),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final urls = widget.imageUrls;
    if (urls.isEmpty) {
      return const PetPhoto(iconSize: 56);
    }

    final buttonStyle = IconButton.styleFrom(
      backgroundColor: p.surface.withValues(alpha: 0.9),
      foregroundColor: p.ink,
    );

    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _controller,
          itemCount: urls.length,
          onPageChanged: (value) => setState(() => _index = value),
          itemBuilder: (context, index) =>
              PetPhoto(url: urls[index], iconSize: 56),
        ),
        if (urls.length > 1) ...[
          if (_index > 0)
            Positioned(
              left: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: IconButton(
                  tooltip: 'Foto sebelumnya',
                  style: buttonStyle,
                  icon: const Icon(Icons.chevron_left),
                  onPressed: () => _goTo(_index - 1),
                ),
              ),
            ),
          if (_index < urls.length - 1)
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: IconButton(
                  tooltip: 'Foto berikutnya',
                  style: buttonStyle,
                  icon: const Icon(Icons.chevron_right),
                  onPressed: () => _goTo(_index + 1),
                ),
              ),
            ),
          Positioned(
            bottom: 12,
            left: 0,
            right: 0,
            child: Semantics(
              label: 'Foto ${_index + 1} dari ${urls.length}',
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < urls.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _index ? 20 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _index ? p.ink : p.surface,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}
