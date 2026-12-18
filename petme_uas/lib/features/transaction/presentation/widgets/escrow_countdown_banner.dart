import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../../../../core/theme/app_theme.dart';

/// Countdown timer real-time menuju batas auto-selesai Rekber 2 x 24 jam (T16).
class EscrowCountdownBanner extends StatefulWidget {
  const EscrowCountdownBanner({
    super.key,
    required this.autoReleaseAt,
    this.onExpired,
  });

  final DateTime autoReleaseAt;
  final VoidCallback? onExpired;

  @override
  State<EscrowCountdownBanner> createState() => _EscrowCountdownBannerState();
}

class _EscrowCountdownBannerState extends State<EscrowCountdownBanner> {
  Timer? _timer;
  late Duration _remaining;
  bool _expiredTriggered = false;

  @override
  void initState() {
    super.initState();
    _syncRemaining();
    if (_remaining == Duration.zero) {
      _triggerExpiredOnce();
    } else {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(_syncRemaining);
        if (_remaining == Duration.zero) {
          _timer?.cancel();
          _triggerExpiredOnce();
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant EscrowCountdownBanner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.autoReleaseAt != widget.autoReleaseAt) {
      _expiredTriggered = false;
      _syncRemaining();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _syncRemaining() {
    final diff = widget.autoReleaseAt.difference(DateTime.now());
    _remaining = diff.isNegative ? Duration.zero : diff;
  }

  void _triggerExpiredOnce() {
    if (_expiredTriggered) return;
    _expiredTriggered = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        widget.onExpired?.call();
      }
    });
  }

  String _formatDuration(Duration duration) {
    final totalSeconds = duration.inSeconds;
    final hours = totalSeconds ~/ 3600;
    final minutes = (totalSeconds % 3600) ~/ 60;
    final seconds = totalSeconds % 60;

    final hh = hours.toString().padLeft(2, '0');
    final mm = minutes.toString().padLeft(2, '0');
    final ss = seconds.toString().padLeft(2, '0');
    return '$hh jam : $mm menit : $ss detik';
  }

  @override
  Widget build(BuildContext context) {
    final petMeColors = context.petMeColors;
    final textTheme = Theme.of(context).textTheme;
    final isExpired = _remaining == Duration.zero;

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isExpired
            ? petMeColors.trustBadgeBg
            : petMeColors.saleBadgeBg,
        borderRadius: BorderRadius.circular(AppTheme.radiusMd),
        border: Border.all(
          color: (isExpired
                  ? petMeColors.trustBadgeFg
                  : petMeColors.saleBadgeFg)
              .withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ExcludeSemantics(
            child: Icon(
              isExpired
                  ? Icons.check_circle_outline_rounded
                  : Icons.timer_outlined,
              color: isExpired
                  ? petMeColors.trustBadgeFg
                  : petMeColors.saleBadgeFg,
              size: 24,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isExpired
                      ? 'Batas 2 x 24 Jam Telah Berakhir'
                      : 'Auto-Selesai Rekber Dalam',
                  style: textTheme.labelLarge?.copyWith(
                    color: isExpired
                        ? petMeColors.trustBadgeFg
                        : petMeColors.saleBadgeFg,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  isExpired
                      ? 'Memproses penyelesaian otomatis dan pencairan dana ke penjual...'
                      : _formatDuration(_remaining),
                  style: textTheme.titleMedium?.copyWith(
                    color: isExpired
                        ? petMeColors.trustBadgeFg
                        : petMeColors.saleBadgeFg,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Jika tidak ada komplain hingga batas waktu habis, pesanan selesai otomatis dan dana cair ke saldo penjual.',
                  style: textTheme.bodySmall?.copyWith(
                    color: (isExpired
                            ? petMeColors.trustBadgeFg
                            : petMeColors.saleBadgeFg)
                        .withValues(alpha: 0.9),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
