import 'package:flutter/material.dart';

/// Badge indikator status listing hewan pada halaman Hewan Saya.
/// Mendukung status: `available`, `reserved`, `adopted`, dan `sold`.
class PetStatusBadge extends StatelessWidget {
  const PetStatusBadge({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final style = _resolveStyle(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: style.backgroundColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: style.borderColor),
      ),
      child: Text(
        style.label,
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.w700,
          color: style.textColor,
        ),
      ),
    );
  }

  _StatusBadgeStyle _resolveStyle(String rawStatus) {
    switch (rawStatus.toLowerCase()) {
      case 'available':
        return const _StatusBadgeStyle(
          label: 'Tersedia',
          backgroundColor: Color(0xFFD1FAE5),
          textColor: Color(0xFF0F172A),
          borderColor: Color(0xFFA7F3D0),
        );
      case 'reserved':
        return const _StatusBadgeStyle(
          label: 'Dipesan',
          backgroundColor: Color(0xFFFCD9BE),
          textColor: Color(0xFFC2410C),
          borderColor: Color(0xFFFED7AA),
        );
      case 'adopted':
        return const _StatusBadgeStyle(
          label: 'Diadopsi',
          backgroundColor: Color(0xFFE9DED2),
          textColor: Color(0xFF2B2420),
          borderColor: Color(0xFFD6C7B8),
        );
      case 'sold':
        return const _StatusBadgeStyle(
          label: 'Terjual',
          backgroundColor: Color(0xFFF8F2EB),
          textColor: Color(0xFF475569),
          borderColor: Color(0xFFE9DED2),
        );
      default:
        return _StatusBadgeStyle(
          label: rawStatus,
          backgroundColor: const Color(0xFFF8F2EB),
          textColor: const Color(0xFF6B6159),
          borderColor: const Color(0xFFE9DED2),
        );
    }
  }
}

class _StatusBadgeStyle {
  const _StatusBadgeStyle({
    required this.label,
    required this.backgroundColor,
    required this.textColor,
    required this.borderColor,
  });

  final String label;
  final Color backgroundColor;
  final Color textColor;
  final Color borderColor;
}
