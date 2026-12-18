import 'package:material_ui/material_ui.dart';

import '../preview/petme_preview_theme.dart';

/// Grid kartu katalog: 2 kolom di HP, lebih banyak di layar lebar.
const catalogGridDelegate = SliverGridDelegateWithMaxCrossAxisExtent(
  maxCrossAxisExtent: 220,
  mainAxisSpacing: 18,
  crossAxisSpacing: 14,
  childAspectRatio: 0.6,
);

/// Pesan kondisi khusus: data kosong (US01-AC2), gagal koneksi (US01-AC3),
/// dan hasil pencarian kosong (US02-AC2).
class MessageView extends StatelessWidget {
  const MessageView({
    super.key,
    required this.icon,
    required this.title,
    this.message,
    this.actionLabel,
    this.onAction,
    this.extra,
  });

  final IconData icon;
  final String title;
  final String? message;
  final String? actionLabel;
  final VoidCallback? onAction;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(color: p.accentTint, shape: BoxShape.circle),
              child: Icon(icon, size: 34, color: p.accentDark),
            ),
            const SizedBox(height: 16),
            Text(
              title,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            if (message != null) ...[
              const SizedBox(height: 6),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, height: 1.5, color: p.inkMuted),
              ),
            ],
            if (extra != null) ...[const SizedBox(height: 12), extra!],
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size(140, 48)),
                onPressed: onAction,
                child: Text(actionLabel!),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Kerangka loading seukuran kartu asli, berdenyut pelan.
class CatalogLoadingGrid extends StatefulWidget {
  const CatalogLoadingGrid({super.key});

  @override
  State<CatalogLoadingGrid> createState() => _CatalogLoadingGridState();
}

class _CatalogLoadingGridState extends State<CatalogLoadingGrid>
    with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    lowerBound: 0.55,
  )..repeat(reverse: true);

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SliverGrid(
      gridDelegate: catalogGridDelegate,
      delegate: SliverChildBuilderDelegate(
        (context, index) => FadeTransition(
          opacity: _pulse,
          child: const _SkeletonCard(),
        ),
        childCount: 4,
      ),
    );
  }
}

class _SkeletonCard extends StatelessWidget {
  const _SkeletonCard();

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    Widget bar(double widthFactor) => FractionallySizedBox(
      widthFactor: widthFactor,
      child: Container(
        height: 10,
        decoration: BoxDecoration(
          color: p.skeleton,
          borderRadius: BorderRadius.circular(5),
        ),
      ),
    );
    return Semantics(
      label: 'Memuat',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 4 / 5,
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: p.skeleton,
                borderRadius: BorderRadius.circular(18),
              ),
            ),
          ),
          const SizedBox(height: 10),
          bar(0.7),
          const SizedBox(height: 6),
          bar(0.45),
        ],
      ),
    );
  }
}
