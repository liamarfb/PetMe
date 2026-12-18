import 'package:material_ui/material_ui.dart';

/// Ikon garis hewan (gaya Lucide, sama seperti desain kanvas), digambar langsung
/// oleh Flutter tanpa package dan tanpa file gambar.
///
/// Ringan: bentuk tiap ikon disusun SEKALI lalu disimpan ([_cache]); setelah itu
/// tiap gambar ulang cuma memakai bentuk yang sama.
enum PetIcon { cat, dog, rabbit, bird, hamster, fish, reptile, paw }

/// Ikon untuk setiap kategori di katalog.
PetIcon iconForCategory(String? category) {
  switch (category) {
    case 'Kucing':
      return PetIcon.cat;
    case 'Anjing':
      return PetIcon.dog;
    case 'Kelinci':
      return PetIcon.rabbit;
    case 'Burung':
      return PetIcon.bird;
    case 'Hamster':
      return PetIcon.hamster;
    case 'Ikan':
      return PetIcon.fish;
    case 'Reptil':
      return PetIcon.reptile;
    default:
      return PetIcon.paw;
  }
}

class LineIcon extends StatelessWidget {
  const LineIcon(
    this.icon, {
    super.key,
    this.size = 24,
    this.color,
    this.strokeWidth = 1.75,
  });

  final PetIcon icon;
  final double size;
  final Color? color;
  final double strokeWidth;

  @override
  Widget build(BuildContext context) {
    final resolved = color ?? IconTheme.of(context).color ?? Colors.black;
    return SizedBox.square(
      dimension: size,
      child: CustomPaint(painter: _LineIconPainter(icon, resolved, strokeWidth)),
    );
  }
}

class _LineIconPainter extends CustomPainter {
  _LineIconPainter(this.icon, this.color, this.strokeWidth);

  final PetIcon icon;
  final Color color;
  final double strokeWidth;

  static final Map<PetIcon, Path> _cache = {};

  @override
  void paint(Canvas canvas, Size size) {
    final path = _cache.putIfAbsent(icon, () => _build(icon));
    final scale = size.width / 24;
    canvas.scale(scale);
    canvas.drawPath(
      path,
      Paint()
        ..color = color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
  }

  @override
  bool shouldRepaint(covariant _LineIconPainter old) =>
      old.icon != icon || old.color != color || old.strokeWidth != strokeWidth;

  static Path _build(PetIcon icon) {
    switch (icon) {
      case PetIcon.cat:
        return Path()
          ..moveTo(12, 5)
          ..cubicTo(12.67, 5, 13.35, 5.09, 14, 5.26)
          ..cubicTo(15.78, 3.26, 19.03, 2.42, 20.42, 3)
          ..cubicTo(21.82, 3.58, 20, 10, 20, 10)
          ..cubicTo(20.57, 11.07, 21, 12.24, 21, 13.44)
          ..cubicTo(21, 17.9, 16.97, 21, 12, 21)
          ..cubicTo(7.03, 21, 3, 18, 3, 13.44)
          ..cubicTo(3, 12.19, 3.5, 11.04, 4, 10)
          ..cubicTo(4, 10, 2.11, 3.58, 3.5, 3)
          ..cubicTo(4.89, 2.42, 8.22, 3.23, 10, 5.23)
          ..cubicTo(10.66, 5.08, 11.33, 5, 12, 5)
          ..moveTo(8, 14)
          ..lineTo(8, 14.5)
          ..moveTo(16, 14)
          ..lineTo(16, 14.5)
          ..moveTo(11.25, 16.25)
          ..lineTo(12.75, 16.25)
          ..lineTo(12, 17)
          ..close();
      case PetIcon.dog:
        return Path()
          ..moveTo(11.25, 16.25)
          ..lineTo(12.75, 16.25)
          ..lineTo(12, 17)
          ..close()
          ..moveTo(16, 14)
          ..lineTo(16, 14.5)
          ..moveTo(4.42, 11.25)
          ..cubicTo(4.14, 12.33, 4, 13.44, 4, 14.56)
          ..cubicTo(4, 18.73, 7.58, 21, 12, 21)
          ..cubicTo(16.42, 21, 20, 18.73, 20, 14.56)
          ..cubicTo(20, 13.44, 19.83, 12.32, 19.51, 11.25)
          ..moveTo(8, 14)
          ..lineTo(8, 14.5)
          ..moveTo(8.5, 8.5)
          ..cubicTo(8.12, 9.55, 7.42, 10.53, 6.16, 11)
          ..cubicTo(4.23, 11.72, 2.58, 10.7, 2.5, 10)
          ..cubicTo(2.39, 9.01, 3.68, 3.47, 6.5, 3)
          ..cubicTo(8.42, 2.68, 10.15, 3.84, 10.15, 5.23)
          ..cubicTo(11.42, 4.91, 12.74, 4.93, 14, 5.28)
          ..cubicTo(14, 3.89, 15.84, 2.68, 17.77, 3)
          ..cubicTo(20.59, 3.47, 21.88, 9.01, 21.77, 10)
          ..cubicTo(21.69, 10.7, 20.04, 11.72, 18.11, 11)
          ..cubicTo(16.85, 10.53, 16.26, 9.55, 15.87, 8.5);
      case PetIcon.rabbit:
        return Path()
          ..moveTo(13, 16)
          ..cubicTo(13.58, 16, 14.15, 16.17, 14.63, 16.48)
          ..cubicTo(15.12, 16.8, 15.5, 17.24, 15.74, 17.77)
          ..cubicTo(15.98, 18.3, 16.06, 18.89, 15.97, 19.46)
          ..cubicTo(15.88, 20.03, 15.63, 20.57, 15.24, 21)
          ..moveTo(18, 12)
          ..lineTo(18.01, 12)
          ..moveTo(18, 21)
          ..lineTo(10, 21)
          ..cubicTo(9.3, 21, 8.61, 20.82, 8, 20.46)
          ..cubicTo(7.39, 20.11, 6.89, 19.61, 6.54, 19)
          ..cubicTo(6.18, 18.39, 6, 17.7, 6, 17)
          ..cubicTo(6, 15.77, 6.32, 14.56, 6.94, 13.5)
          ..cubicTo(7.55, 12.44, 8.44, 11.55, 9.5, 10.94)
          ..cubicTo(10.56, 10.32, 11.77, 10, 13, 10)
          ..lineTo(13.2, 10)
          ..lineTo(9.6, 6.4)
          ..cubicTo(9.35, 6.15, 9.18, 5.85, 9.09, 5.51)
          ..cubicTo(9, 5.18, 9, 4.82, 9.09, 4.49)
          ..cubicTo(9.18, 4.15, 9.35, 3.85, 9.6, 3.6)
          ..cubicTo(9.85, 3.35, 10.15, 3.18, 10.49, 3.09)
          ..cubicTo(10.82, 3, 11.18, 3, 11.51, 3.09)
          ..cubicTo(11.85, 3.18, 12.15, 3.35, 12.4, 3.6)
          ..lineTo(15.8, 7)
          ..lineTo(16, 7)
          ..cubicTo(19.3, 7, 22, 9.7, 22, 13)
          ..lineTo(22, 14)
          ..cubicTo(22, 14.35, 21.91, 14.7, 21.73, 15)
          ..cubicTo(21.56, 15.3, 21.3, 15.56, 21, 15.73)
          ..cubicTo(20.7, 15.91, 20.35, 16, 20, 16)
          ..lineTo(19, 16)
          ..cubicTo(18.47, 16, 17.96, 16.14, 17.5, 16.4)
          ..cubicTo(17.04, 16.67, 16.67, 17.04, 16.4, 17.5)
          ..cubicTo(16.14, 17.96, 16, 18.47, 16, 19)
          ..moveTo(20, 8.54)
          ..lineTo(20, 4)
          ..cubicTo(20, 3.58, 19.87, 3.17, 19.62, 2.82)
          ..cubicTo(19.37, 2.48, 19.02, 2.23, 18.62, 2.1)
          ..cubicTo(18.22, 1.97, 17.78, 1.97, 17.38, 2.1)
          ..cubicTo(16.98, 2.23, 16.63, 2.48, 16.38, 2.82)
          ..cubicTo(16.13, 3.17, 16, 3.58, 16, 4)
          ..lineTo(16, 7)
          ..moveTo(7.61, 12.52)
          ..cubicTo(7.33, 12.03, 6.91, 11.62, 6.41, 11.35)
          ..cubicTo(5.9, 11.08, 5.33, 10.96, 4.76, 11.01)
          ..cubicTo(4.19, 11.05, 3.65, 11.26, 3.19, 11.61)
          ..cubicTo(2.74, 11.95, 2.39, 12.42, 2.19, 12.95)
          ..cubicTo(1.99, 13.49, 1.95, 14.07, 2.07, 14.63)
          ..cubicTo(2.19, 15.19, 2.46, 15.7, 2.87, 16.11)
          ..cubicTo(3.27, 16.51, 3.78, 16.8, 4.33, 16.93)
          ..cubicTo(4.89, 17.05, 5.47, 17.02, 6.01, 16.82);
      case PetIcon.bird:
        return Path()
          ..moveTo(16, 7)
          ..lineTo(16.01, 7)
          ..moveTo(3.4, 18)
          ..lineTo(12, 18)
          ..cubicTo(13.4, 18, 14.78, 17.63, 16, 16.93)
          ..cubicTo(17.22, 16.23, 18.23, 15.22, 18.93, 14)
          ..cubicTo(19.63, 12.78, 20, 11.4, 20, 10)
          ..lineTo(20, 7)
          ..cubicTo(20, 6.32, 19.83, 5.65, 19.5, 5.06)
          ..cubicTo(19.17, 4.46, 18.7, 3.96, 18.12, 3.6)
          ..cubicTo(17.55, 3.24, 16.89, 3.03, 16.21, 2.99)
          ..cubicTo(15.53, 2.96, 14.85, 3.1, 14.24, 3.4)
          ..cubicTo(13.63, 3.69, 13.11, 4.14, 12.72, 4.7)
          ..lineTo(2, 20)
          ..moveTo(20, 7)
          ..lineTo(22, 7.5)
          ..lineTo(20, 8)
          ..moveTo(10, 18)
          ..lineTo(10, 21)
          ..moveTo(14, 17.75)
          ..lineTo(14, 21)
          ..moveTo(7, 18)
          ..cubicTo(8.23, 18, 9.44, 17.62, 10.45, 16.91)
          ..cubicTo(11.46, 16.2, 12.22, 15.2, 12.64, 14.04)
          ..cubicTo(13.06, 12.88, 13.11, 11.62, 12.79, 10.43)
          ..cubicTo(12.47, 9.24, 11.79, 8.18, 10.84, 7.39);
      case PetIcon.hamster:
        return Path()
          ..moveTo(13, 22)
          ..lineTo(4, 22)
          ..cubicTo(3.58, 22, 3.17, 21.87, 2.82, 21.62)
          ..cubicTo(2.48, 21.37, 2.23, 21.02, 2.1, 20.62)
          ..cubicTo(1.97, 20.22, 1.97, 19.78, 2.1, 19.38)
          ..cubicTo(2.23, 18.98, 2.48, 18.63, 2.82, 18.38)
          ..cubicTo(3.17, 18.13, 3.58, 18, 4, 18)
          ..lineTo(16, 18)
          ..moveTo(13.24, 18)
          ..cubicTo(13.62, 17.57, 13.87, 17.04, 13.96, 16.47)
          ..cubicTo(14.05, 15.9, 13.98, 15.32, 13.75, 14.79)
          ..cubicTo(13.51, 14.26, 13.14, 13.81, 12.65, 13.5)
          ..cubicTo(12.17, 13.18, 11.61, 13.01, 11.04, 13)
          ..moveTo(16, 9)
          ..lineTo(16.01, 9)
          ..moveTo(16.82, 3.94)
          ..cubicTo(17.23, 3.5, 17.77, 3.2, 18.36, 3.07)
          ..cubicTo(18.95, 2.94, 19.57, 2.99, 20.13, 3.22)
          ..cubicTo(20.69, 3.45, 21.16, 3.84, 21.5, 4.34)
          ..cubicTo(21.83, 4.84, 22.01, 5.43, 22, 6.04)
          ..cubicTo(21.99, 6.64, 21.8, 7.23, 21.46, 7.72)
          ..cubicTo(21.11, 8.22, 20.62, 8.6, 20.06, 8.81)
          ..lineTo(21.87, 11.39)
          ..cubicTo(21.98, 11.63, 22.02, 11.89, 21.99, 12.15)
          ..cubicTo(21.97, 12.41, 21.87, 12.66, 21.72, 12.87)
          ..cubicTo(21.57, 13.08, 21.36, 13.25, 21.13, 13.36)
          ..cubicTo(20.89, 13.47, 20.63, 13.52, 20.37, 13.49)
          ..lineTo(17.5, 13.04)
          ..cubicTo(16.92, 12.94, 16.32, 13.02, 15.79, 13.26)
          ..cubicTo(15.25, 13.49, 14.79, 13.89, 14.47, 14.38)
          ..cubicTo(14.16, 14.88, 13.99, 15.45, 14, 16.04)
          ..moveTo(17, 4.99)
          ..cubicTo(17, 4.43, 16.84, 3.88, 16.54, 3.41)
          ..cubicTo(16.25, 2.94, 15.82, 2.55, 15.32, 2.31)
          ..cubicTo(14.82, 2.06, 14.26, 1.96, 13.71, 2.01)
          ..cubicTo(13.15, 2.07, 12.62, 2.28, 12.18, 2.62)
          ..cubicTo(11.73, 2.96, 11.39, 3.41, 11.19, 3.94)
          ..cubicTo(11, 4.46, 10.95, 5.03, 11.06, 5.57)
          ..cubicTo(11.16, 6.12, 11.42, 6.63, 11.8, 7.04)
          ..cubicTo(10.49, 6.89, 9.16, 7.11, 7.97, 7.69)
          ..cubicTo(6.78, 8.26, 5.77, 9.16, 5.07, 10.28)
          ..cubicTo(4.37, 11.4, 4, 12.69, 4, 14.02)
          ..cubicTo(4, 14.72, 4.19, 15.4, 4.54, 16.01)
          ..cubicTo(4.89, 16.61, 5.4, 17.12, 6, 17.47)
          ..cubicTo(6.61, 17.82, 7.3, 18, 8, 18);
      case PetIcon.fish:
        return Path()
          ..moveTo(6.5, 12)
          ..cubicTo(7.44, 8.54, 11.44, 6, 15, 6)
          ..cubicTo(18.56, 6, 21.06, 8.54, 22, 12)
          ..cubicTo(21.06, 15.47, 18.56, 18, 15, 18)
          ..cubicTo(11.44, 18, 7.44, 15.47, 6.5, 12)
          ..moveTo(18, 12)
          ..lineTo(18, 12.5)
          ..moveTo(16, 17.93)
          ..cubicTo(15.14, 16.8, 14.53, 15.5, 14.22, 14.11)
          ..cubicTo(13.92, 12.72, 13.92, 11.28, 14.22, 9.89)
          ..cubicTo(14.53, 8.5, 15.14, 7.2, 16, 6.07)
          ..moveTo(7, 10.67)
          ..cubicTo(7, 8, 5.58, 5.97, 2.73, 5.5)
          ..cubicTo(1.73, 7, 1.73, 10.5, 2.96, 12)
          ..cubicTo(1.72, 13.5, 1.72, 17, 2.73, 18.5)
          ..cubicTo(5.58, 18.03, 7, 16, 7, 13.33)
          ..moveTo(10.46, 7.26)
          ..cubicTo(10.2, 5.88, 9.17, 4.24, 8, 3)
          ..lineTo(13.8, 3)
          ..cubicTo(14.11, 3, 14.42, 3.07, 14.71, 3.21)
          ..cubicTo(14.99, 3.35, 15.23, 3.56, 15.42, 3.81)
          ..cubicTo(15.6, 4.07, 15.73, 4.36, 15.78, 4.67)
          ..lineTo(16.01, 6.07)
          ..moveTo(16.01, 17.93)
          ..lineTo(15.78, 19.33)
          ..cubicTo(15.73, 19.64, 15.6, 19.93, 15.42, 20.19)
          ..cubicTo(15.23, 20.44, 14.99, 20.65, 14.71, 20.79)
          ..cubicTo(14.42, 20.93, 14.11, 21, 13.8, 21)
          ..lineTo(9.5, 21)
          ..cubicTo(9.98, 20.46, 10.36, 19.83, 10.61, 19.15)
          ..cubicTo(10.87, 18.47, 10.99, 17.75, 10.99, 17.02);
      case PetIcon.reptile:
        return Path()
          ..moveTo(12, 10)
          ..lineTo(14, 14)
          ..lineTo(14, 17)
          ..cubicTo(14, 17.18, 14.05, 17.35, 14.13, 17.5)
          ..cubicTo(14.22, 17.65, 14.35, 17.78, 14.5, 17.87)
          ..cubicTo(14.65, 17.95, 14.82, 18, 15, 18)
          ..lineTo(17, 18)
          ..cubicTo(17.18, 18, 17.35, 17.95, 17.5, 17.87)
          ..cubicTo(17.65, 17.78, 17.78, 17.65, 17.87, 17.5)
          ..cubicTo(17.95, 17.35, 18, 17.18, 18, 17)
          ..lineTo(18, 14)
          ..cubicTo(18, 12.31, 17.47, 10.66, 16.47, 9.3)
          ..cubicTo(15.48, 7.93, 14.08, 6.91, 12.47, 6.39)
          ..cubicTo(10.87, 5.87, 9.13, 5.87, 7.53, 6.39)
          ..cubicTo(5.92, 6.91, 4.52, 7.93, 3.53, 9.3)
          ..cubicTo(2.53, 10.66, 2, 12.31, 2, 14)
          ..lineTo(2, 17)
          ..cubicTo(2, 17.18, 2.05, 17.35, 2.13, 17.5)
          ..cubicTo(2.22, 17.65, 2.35, 17.78, 2.5, 17.87)
          ..cubicTo(2.65, 17.95, 2.82, 18, 3, 18)
          ..lineTo(5, 18)
          ..cubicTo(5.18, 18, 5.35, 17.95, 5.5, 17.87)
          ..cubicTo(5.65, 17.78, 5.78, 17.65, 5.87, 17.5)
          ..cubicTo(5.95, 17.35, 6, 17.18, 6, 17)
          ..lineTo(6, 14)
          ..lineTo(8, 10)
          ..close()
          ..moveTo(4.82, 7.9)
          ..lineTo(8, 10)
          ..moveTo(15.18, 7.9)
          ..lineTo(12, 10)
          ..moveTo(16.93, 10)
          ..lineTo(20, 10)
          ..cubicTo(20.42, 10, 20.83, 10.13, 21.18, 10.38)
          ..cubicTo(21.52, 10.63, 21.77, 10.98, 21.9, 11.38)
          ..cubicTo(22.03, 11.78, 22.03, 12.22, 21.9, 12.62)
          ..cubicTo(21.77, 13.02, 21.52, 13.37, 21.18, 13.62)
          ..cubicTo(20.83, 13.87, 20.42, 14, 20, 14)
          ..lineTo(2, 14);
      case PetIcon.paw:
        return Path()
          ..moveTo(13, 4)
          ..cubicTo(13, 4.35, 12.91, 4.7, 12.73, 5)
          ..cubicTo(12.56, 5.3, 12.3, 5.56, 12, 5.73)
          ..cubicTo(11.7, 5.91, 11.35, 6, 11, 6)
          ..cubicTo(10.65, 6, 10.3, 5.91, 10, 5.73)
          ..cubicTo(9.7, 5.56, 9.44, 5.3, 9.27, 5)
          ..cubicTo(9.09, 4.7, 9, 4.35, 9, 4)
          ..cubicTo(9, 3.65, 9.09, 3.3, 9.27, 3)
          ..cubicTo(9.44, 2.7, 9.7, 2.44, 10, 2.27)
          ..cubicTo(10.3, 2.09, 10.65, 2, 11, 2)
          ..cubicTo(11.35, 2, 11.7, 2.09, 12, 2.27)
          ..cubicTo(12.3, 2.44, 12.56, 2.7, 12.73, 3)
          ..cubicTo(12.91, 3.3, 13, 3.65, 13, 4)
          ..close()
          ..moveTo(20, 8)
          ..cubicTo(20, 8.35, 19.91, 8.7, 19.73, 9)
          ..cubicTo(19.56, 9.3, 19.3, 9.56, 19, 9.73)
          ..cubicTo(18.7, 9.91, 18.35, 10, 18, 10)
          ..cubicTo(17.65, 10, 17.3, 9.91, 17, 9.73)
          ..cubicTo(16.7, 9.56, 16.44, 9.3, 16.27, 9)
          ..cubicTo(16.09, 8.7, 16, 8.35, 16, 8)
          ..cubicTo(16, 7.65, 16.09, 7.3, 16.27, 7)
          ..cubicTo(16.44, 6.7, 16.7, 6.44, 17, 6.27)
          ..cubicTo(17.3, 6.09, 17.65, 6, 18, 6)
          ..cubicTo(18.35, 6, 18.7, 6.09, 19, 6.27)
          ..cubicTo(19.3, 6.44, 19.56, 6.7, 19.73, 7)
          ..cubicTo(19.91, 7.3, 20, 7.65, 20, 8)
          ..close()
          ..moveTo(22, 16)
          ..cubicTo(22, 16.35, 21.91, 16.7, 21.73, 17)
          ..cubicTo(21.56, 17.3, 21.3, 17.56, 21, 17.73)
          ..cubicTo(20.7, 17.91, 20.35, 18, 20, 18)
          ..cubicTo(19.65, 18, 19.3, 17.91, 19, 17.73)
          ..cubicTo(18.7, 17.56, 18.44, 17.3, 18.27, 17)
          ..cubicTo(18.09, 16.7, 18, 16.35, 18, 16)
          ..cubicTo(18, 15.65, 18.09, 15.3, 18.27, 15)
          ..cubicTo(18.44, 14.7, 18.7, 14.44, 19, 14.27)
          ..cubicTo(19.3, 14.09, 19.65, 14, 20, 14)
          ..cubicTo(20.35, 14, 20.7, 14.09, 21, 14.27)
          ..cubicTo(21.3, 14.44, 21.56, 14.7, 21.73, 15)
          ..cubicTo(21.91, 15.3, 22, 15.65, 22, 16)
          ..close()
          ..moveTo(9, 10)
          ..cubicTo(9.88, 10, 10.74, 10.23, 11.5, 10.67)
          ..cubicTo(12.26, 11.11, 12.89, 11.74, 13.33, 12.5)
          ..cubicTo(13.77, 13.26, 14, 14.12, 14, 15)
          ..lineTo(14, 18.5)
          ..cubicTo(14, 19.17, 13.81, 19.82, 13.45, 20.38)
          ..cubicTo(13.09, 20.94, 12.58, 21.39, 11.98, 21.67)
          ..cubicTo(11.37, 21.95, 10.7, 22.06, 10.04, 21.97)
          ..cubicTo(9.38, 21.88, 8.76, 21.61, 8.25, 21.18)
          ..cubicTo(7.74, 20.75, 7.36, 20.18, 7.16, 19.55)
          ..quadraticBezierTo(6.52, 17.48, 4.46, 16.84)
          ..cubicTo(3.82, 16.64, 3.26, 16.26, 2.83, 15.75)
          ..cubicTo(2.4, 15.25, 2.13, 14.62, 2.04, 13.96)
          ..cubicTo(1.95, 13.3, 2.05, 12.63, 2.33, 12.03)
          ..cubicTo(2.61, 11.42, 3.06, 10.91, 3.62, 10.55)
          ..cubicTo(4.18, 10.19, 4.83, 10, 5.5, 10)
          ..close();
    }
  }
}
