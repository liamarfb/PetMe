import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../preview/petme_preview_theme.dart';
import 'motion.dart';

/// Logo PetMe: ikon jejak kaki + tulisan dua warna (coklat & oranye)
/// yang dibelah garis meliuk.
///
/// Hidup: jejak kaki "dicap" saat muncul lalu sesekali bergoyang, dan garis
/// pembelah warna bergelombang pelan seperti air. Cuma satu AnimationController.
class PetMeLogo extends StatefulWidget {
  const PetMeLogo({super.key});

  @override
  State<PetMeLogo> createState() => _PetMeLogoState();
}

class _PetMeLogoState extends State<PetMeLogo> with SingleTickerProviderStateMixin {
  late final _loop = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 4200),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _loop.stop();
    } else if (!_loop.isAnimating) {
      _loop.repeat();
    }
  }

  @override
  void dispose() {
    _loop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    const style = TextStyle(
      fontSize: 22,
      fontWeight: FontWeight.w700,
      letterSpacing: -0.6,
      height: 1.15,
    );
    return Semantics(
      label: 'PetMe',
      excludeSemantics: true,
      child: RepaintBoundary(
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Cap jejak kaki saat pertama muncul (membesar lalu memantul).
            TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: 1),
              duration: const Duration(milliseconds: 700),
              curve: Curves.elasticOut,
              builder: (context, scale, child) => Transform.scale(scale: scale, child: child),
              child: AnimatedBuilder(
                animation: _loop,
                builder: (context, child) {
                  // Goyang kecil di 15% awal tiap putaran, sisanya diam.
                  final t = _loop.value;
                  final wiggle = t < 0.15 ? math.sin(t / 0.15 * 2 * math.pi) * 0.22 : 0.0;
                  return Transform.rotate(angle: wiggle, child: child);
                },
                child: Icon(Icons.pets, size: 26, color: p.accentStrong),
              ),
            ),
            const SizedBox(width: 6),
            Stack(
              children: [
                Text('PetMe', style: style.copyWith(color: p.ink)),
                ClipPath(
                  clipper: _WaveSplit(_loop),
                  child: Text('PetMe', style: style.copyWith(color: p.accentStrong)),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Bagian kanan tulisan, dibatasi garis berbentuk S yang bergelombang.
class _WaveSplit extends CustomClipper<Path> {
  _WaveSplit(this.wave) : super(reclip: wave);

  final Animation<double> wave;

  @override
  Path getClip(Size size) {
    final w = size.width;
    final h = size.height;
    final phase = wave.value * 2 * math.pi;
    // Lekukan bergeser pelan kiri-kanan.
    final a = w * (0.11 + 0.04 * math.sin(phase));
    final b = w * (0.10 + 0.04 * math.cos(phase));
    final x = w * (0.49 + 0.02 * math.sin(phase * 2));
    return Path()
      ..moveTo(x, 0)
      ..cubicTo(x - a, h * 0.25, x + a, h * 0.4, x - w * 0.02, h * 0.58)
      ..cubicTo(x - b, h * 0.76, x + b * 0.7, h * 0.88, x, h)
      ..lineTo(w, h)
      ..lineTo(w, 0)
      ..close();
  }

  @override
  bool shouldReclip(covariant _WaveSplit oldClipper) => oldClipper.wave != wave;
}
