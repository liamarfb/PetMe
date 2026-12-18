import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../preview/petme_preview_theme.dart';
import 'motion.dart';

/// Satu jejak kaki dekorasi. Posisi dalam ukuran desain 390 x 844.
class PawMark {
  const PawMark(this.x, this.y, this.size, this.angle, this.opacity);

  final double x;
  final double y;
  final double size;
  final double angle;
  final double opacity;
}

const homePaws = <PawMark>[
  PawMark(300, 104, 30, 18, 0.16),
  PawMark(338, 146, 20, -12, 0.12),
  PawMark(268, 150, 16, 34, 0.10),
  PawMark(360, 250, 14, -30, 0.12),
  PawMark(354, 452, 22, 25, 0.16),
  PawMark(6, 498, 20, -20, 0.14),
  PawMark(358, 668, 18, 10, 0.14),
  PawMark(8, 704, 16, 30, 0.12),
];

const listPaws = <PawMark>[
  PawMark(310, 34, 30, 18, 0.16),
  PawMark(346, 78, 20, -14, 0.12),
  PawMark(270, 70, 14, 30, 0.10),
  PawMark(6, 500, 20, -20, 0.14),
  PawMark(356, 560, 22, 25, 0.16),
  PawMark(10, 640, 16, 15, 0.12),
];

const _peach = Color(0xFFF5B47A);

/// Latar krim dengan cahaya oranye samar, bentuk abstrak di pinggir,
/// dan jejak kaki tipis yang bergerak pelan. Semuanya di belakang konten.
///
/// Supaya ringan:
/// - Cahaya gradasi (paling berat) digambar sekali di lapisan diam.
/// - Bentuk & jejak kaki di lapisan sendiri; bentuknya disimpan, tiap frame
///   cuma digeser/diputar.
/// - Kedua lapisan dibungkus RepaintBoundary, jadi konten di atasnya
///   tidak ikut digambar ulang.
class WarmBackground extends StatefulWidget {
  const WarmBackground({super.key, required this.child, this.paws = homePaws});

  final Widget child;
  final List<PawMark> paws;

  @override
  State<WarmBackground> createState() => _WarmBackgroundState();
}

class _WarmBackgroundState extends State<WarmBackground> with SingleTickerProviderStateMixin {
  late final _drift = AnimationController(vsync: this, duration: const Duration(seconds: 14))
    ..addListener(_throttle);

  /// Gerak latar sangat pelan, jadi cukup digambar ulang ~20x per detik
  /// (bukan 60x). Mata tidak melihat bedanya, tapi kerja layar jauh lebih ringan.
  final _slow = ValueNotifier<double>(0);
  Duration _lastPaint = Duration.zero;

  void _throttle() {
    final now = _drift.lastElapsedDuration ?? Duration.zero;
    if ((now - _lastPaint).abs() >= const Duration(milliseconds: 50)) {
      _lastPaint = now;
      _slow.value = _drift.value;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (reduceMotion(context)) {
      _drift.stop();
    } else if (!_drift.isAnimating) {
      _drift.repeat();
    }
  }

  @override
  void dispose() {
    _drift.dispose();
    _slow.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    // Di mode gelap, dekorasi dibuat jauh lebih tipis supaya tidak terlihat kotor.
    final strength = dark ? 0.45 : 1.0;
    // Peach di atas latar gelap tampak coklat keruh, jadi diganti oranye aksen.
    final soft = dark ? p.accent : _peach;
    return ColoredBox(
      color: p.bg,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: ExcludeSemantics(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    RepaintBoundary(
                      child: CustomPaint(painter: _GlowPainter(p.accent, soft, strength)),
                    ),
                    RepaintBoundary(
                      child: CustomPaint(
                        painter: _DriftPainter(p.accent, soft, widget.paws, dark ? 0.3 : 1.0, _slow),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          widget.child,
        ],
      ),
    );
  }
}

/// Lapisan diam: cahaya gradasi samar. Hanya digambar ulang kalau ukuran/tema berubah.
class _GlowPainter extends CustomPainter {
  _GlowPainter(this.accent, this.soft, this.strength);

  final Color accent;
  final Color soft;
  final double strength;

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 390;
    final sy = size.height / 844;
    final glows = <(double, double, double, Color, double)>[
      (350, 50, 160, accent, 0.20),
      (-10, 340, 130, soft, 0.22),
      (390, 480, 150, soft, 0.24),
      (0, 760, 160, accent, 0.14),
      (390, 850, 130, accent, 0.16),
      (0, 150, 110, soft, 0.18),
    ];
    for (final (x, y, r, color, o) in glows) {
      final center = Offset(x * sx, y * sy);
      final paint = Paint()
        ..shader = RadialGradient(
          colors: [color.withValues(alpha: o * strength), color.withValues(alpha: 0)],
        ).createShader(Rect.fromCircle(center: center, radius: r));
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(covariant _GlowPainter old) =>
      old.accent != accent || old.soft != soft || old.strength != strength;
}

/// Lapisan bergerak: bentuk abstrak melayang dan jejak kaki bergoyang.
class _DriftPainter extends CustomPainter {
  _DriftPainter(this.accent, this.soft, this.paws, this.strength, this.drift)
      : super(repaint: drift);

  final Color accent;
  final Color soft;
  final List<PawMark> paws;
  final double strength;
  final ValueListenable<double> drift;

  // (x, y, ukuran, putar, warna, opacity, diisi?)
  late final _blobs = <(double, double, double, double, Color, double, bool)>[
    (318, 360, 150, 20, soft, 0.26, true),
    (-78, 560, 170, -30, accent, 0.12, true),
    (-46, 330, 110, 10, accent, 0.30, false),
    (300, 700, 140, 60, soft, 0.22, true),
    (330, 610, 70, -15, accent, 0.28, false),
  ];

  // Disiapkan sekali, dipakai di setiap frame.
  late final _blobPaths = [for (var i = 0; i < _blobs.length; i++) _blob(_blobs[i].$3 / 2, i)];
  late final _blobPaints = [
    for (final b in _blobs)
      Paint()
        ..color = b.$5.withValues(alpha: b.$6 * strength)
        ..style = b.$7 ? PaintingStyle.fill : PaintingStyle.stroke
        ..strokeWidth = 2.5,
  ];
  late final _pawPainters = [
    for (final paw in paws)
      TextPainter(
        textDirection: TextDirection.ltr,
        text: TextSpan(
          text: String.fromCharCode(Icons.pets.codePoint),
          style: TextStyle(
            fontFamily: Icons.pets.fontFamily,
            package: Icons.pets.fontPackage,
            fontSize: paw.size,
            color: accent.withValues(alpha: paw.opacity * strength),
          ),
        ),
      )..layout(),
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final sx = size.width / 390;
    final sy = size.height / 844;
    final turn = drift.value * 2 * math.pi;

    for (var i = 0; i < _blobs.length; i++) {
      final (x, y, s, angle, _, _, _) = _blobs[i];
      canvas.save();
      canvas.translate(
        (x + s / 2) * sx + 8 * math.sin(turn + i * 1.7),
        (y + s / 2) * sy + 10 * math.cos(turn + i * 1.3),
      );
      canvas.rotate((angle + 6 * math.sin(turn + i)) * math.pi / 180);
      canvas.drawPath(_blobPaths[i], _blobPaints[i]);
      canvas.restore();
    }

    for (var i = 0; i < paws.length; i++) {
      final paw = paws[i];
      final painter = _pawPainters[i];
      final wave = math.sin(turn * 2 + i * 0.9);
      canvas.save();
      canvas.translate(paw.x * sx + paw.size / 2, paw.y * sy + paw.size / 2 + wave * 5);
      canvas.rotate((paw.angle + wave * 8) * math.pi / 180);
      painter.paint(canvas, Offset(-painter.width / 2, -painter.height / 2));
      canvas.restore();
    }
  }

  /// Gumpalan organik: lingkaran dengan jari-jari yang naik turun, disambung halus.
  static Path _blob(double radius, int seed) {
    const shapes = [
      [1.0, 0.82, 0.96, 0.78, 1.0, 0.86],
      [0.9, 1.0, 0.8, 0.95, 0.84, 1.0],
    ];
    final factors = shapes[seed % shapes.length];
    final points = <Offset>[
      for (var i = 0; i < factors.length; i++)
        Offset.fromDirection(i * 2 * math.pi / factors.length, radius * factors[i]),
    ];
    final last = points.last;
    final path = Path()..moveTo((last.dx + points[0].dx) / 2, (last.dy + points[0].dy) / 2);
    for (var i = 0; i < points.length; i++) {
      final current = points[i];
      final next = points[(i + 1) % points.length];
      path.quadraticBezierTo(
        current.dx,
        current.dy,
        (current.dx + next.dx) / 2,
        (current.dy + next.dy) / 2,
      );
    }
    return path..close();
  }

  @override
  bool shouldRepaint(covariant _DriftPainter old) =>
      old.accent != accent || old.strength != strength || old.paws != paws;
}
