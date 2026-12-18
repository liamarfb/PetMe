import 'package:material_ui/material_ui.dart';

import '../preview/petme_preview_theme.dart';

/// Kartu putih bersudut bulat dengan bayangan hangat tipis.
/// (Nama file lama dipertahankan supaya import lain tidak rusak.)
class SoftCard extends StatelessWidget {
  const SoftCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(16),
    this.radius = 18,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double radius;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: p.card,
        borderRadius: BorderRadius.circular(radius),
        boxShadow: dark ? null : p.softShadow,
        border: dark ? Border.all(color: p.line) : null,
      ),
      child: child,
    );
  }
}
