import 'package:material_ui/material_ui.dart';

import '../data/catalog_constants.dart';
import '../data/pet_query.dart';
import '../preview/petme_preview_theme.dart';

/// Panel cepat "Pilih lokasi" dari tombol lokasi di pojok kanan atas Beranda.
/// Ini jalan pintas filter Provinsi -> Kota (US02-AC1): langkah 1 pilih
/// provinsi, langkah 2 pilih kota. Hasilnya langsung dipakai menyaring katalog.
Future<PetQuery?> showLocationSheet(BuildContext context, PetQuery current) {
  return showModalBottomSheet<PetQuery>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _LocationSheet(current: current),
  );
}

class _LocationSheet extends StatefulWidget {
  const _LocationSheet({required this.current});

  final PetQuery current;

  @override
  State<_LocationSheet> createState() => _LocationSheetState();
}

class _LocationSheetState extends State<_LocationSheet> {
  /// `null` = sedang memilih provinsi. Terisi = sedang memilih kota di provinsi itu.
  late String? _province = widget.current.province;

  void _pick({String? province, String? city}) {
    Navigator.of(context).pop(widget.current.copyWith(province: province, city: city));
  }

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final province = _province;
    final choosingCity = province != null;
    final options = choosingCity ? locationOptions[province] ?? const <String>[] : locationOptions.keys.toList();

    Widget tile(String label, {required bool selected, required VoidCallback onTap, bool hasNext = false}) {
      return ListTile(
        onTap: onTap,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        tileColor: selected ? p.accentTint : null,
        leading: Icon(
          selected ? Icons.check_circle_rounded : Icons.location_on_outlined,
          color: selected ? p.accentStrong : p.inkMuted,
        ),
        title: Text(
          label,
          style: TextStyle(
            fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
            color: selected ? p.accentDark : p.ink,
          ),
        ),
        trailing: hasNext ? Icon(Icons.chevron_right_rounded, color: p.inkMuted) : null,
      );
    }

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.7,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
            child: Row(
              children: [
                IconButton(
                  tooltip: choosingCity ? 'Kembali ke daftar provinsi' : 'Tutup',
                  onPressed: () => choosingCity
                      ? setState(() => _province = null)
                      : Navigator.of(context).pop(),
                  icon: Icon(choosingCity ? Icons.arrow_back_rounded : Icons.close_rounded),
                ),
                Expanded(
                  child: Text(
                    choosingCity ? 'Pilih kota di $province' : 'Pilih lokasi',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 20),
              children: [
                if (!choosingCity)
                  tile(
                    'Semua lokasi',
                    selected: widget.current.province == null,
                    onTap: () => _pick(),
                  )
                else
                  tile(
                    'Semua kota di $province',
                    selected: widget.current.province == province && widget.current.city == null,
                    onTap: () => _pick(province: province),
                  ),
                for (final option in options)
                  choosingCity
                      ? tile(
                          option,
                          selected: widget.current.city == option,
                          onTap: () => _pick(province: province, city: option),
                        )
                      : tile(
                          option,
                          selected: widget.current.province == option,
                          hasNext: true,
                          onTap: () => setState(() => _province = option),
                        ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
