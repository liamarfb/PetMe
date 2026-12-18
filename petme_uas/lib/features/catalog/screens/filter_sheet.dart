import 'package:material_ui/material_ui.dart';

import '../data/catalog_constants.dart';
import '../data/pet_model.dart';
import '../data/pet_query.dart';
import '../preview/petme_preview_theme.dart';
import '../widgets/line_icons.dart';

/// Panel filter (T05): kategori, tipe, rentang harga, Provinsi -> Kota.
Future<PetQuery?> showFilterSheet(BuildContext context, PetQuery current) {
  return showModalBottomSheet<PetQuery>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => FilterSheet(initial: current),
  );
}

class FilterSheet extends StatefulWidget {
  const FilterSheet({super.key, required this.initial});

  final PetQuery initial;

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late final Set<String> _categories = {...widget.initial.selectedCategories};
  late ListingType? _listingType = widget.initial.listingType;
  late String? _province = widget.initial.province;
  late String? _city = widget.initial.city;
  late final TextEditingController _minController = TextEditingController(
    text: _priceText(widget.initial.minPrice),
  );
  late final TextEditingController _maxController = TextEditingController(
    text: _priceText(widget.initial.maxPrice),
  );
  String? _priceError;

  static String _priceText(double? value) =>
      value == null ? '' : value.round().toString();

  @override
  void dispose() {
    _minController.dispose();
    _maxController.dispose();
    super.dispose();
  }

  void _reset() {
    setState(() {
      _categories.clear();
      _listingType = null;
      _province = null;
      _city = null;
      _minController.clear();
      _maxController.clear();
      _priceError = null;
    });
  }

  void _apply() {
    final min = parsePriceInput(_minController.text);
    final max = parsePriceInput(_maxController.text);
    final error = validatePriceRange(min, max);
    if (error != null) {
      setState(() => _priceError = error);
      return;
    }
    Navigator.of(context).pop(
      widget.initial.copyWith(
        category: null,
        categories: {..._categories},
        listingType: _listingType,
        minPrice: min,
        maxPrice: max,
        province: _province,
        city: _city,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    final cities = _province == null ? const <String>[] : locationOptions[_province]!;

    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                IconButton(
                  tooltip: 'Tutup tanpa menyimpan',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: Text('Filter', style: Theme.of(context).textTheme.titleLarge),
                ),
                TextButton(onPressed: _reset, child: const Text('Reset')),
              ],
            ),
            const _Label('Kategori hewan (boleh pilih lebih dari satu)'),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final category in petCategories)
                  _CategoryChip(
                    label: category,
                    icon: iconForCategory(category),
                    selected: _categories.contains(category),
                    onTap: () => setState(
                      () => _categories.contains(category)
                          ? _categories.remove(category)
                          : _categories.add(category),
                    ),
                  ),
              ],
            ),
            const _Label('Tipe'),
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: p.soft,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  for (final (label, type) in const [
                    ('Semua', null),
                    ('Adopsi', ListingType.adoption),
                    ('Dijual', ListingType.sale),
                  ])
                    Expanded(
                      child: _Segment(
                        label: label,
                        selected: _listingType == type,
                        onTap: () => setState(() => _listingType = type),
                      ),
                    ),
                ],
              ),
            ),
            const _Label('Rentang harga'),
            Row(
              children: [
                Expanded(child: _priceField('Minimum', _minController, 'Rp0')),
                const SizedBox(width: 10),
                Expanded(child: _priceField('Maksimum', _maxController, 'Tanpa batas')),
              ],
            ),
            if (_priceError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  _priceError!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12),
                ),
              ),
            const _Label('Lokasi'),
            DropdownButtonFormField<String?>(
              key: ValueKey('provinsi-$_province'),
              initialValue: _province,
              decoration: const InputDecoration(labelText: 'Provinsi'),
              items: [
                const DropdownMenuItem(value: null, child: Text('Semua provinsi')),
                for (final province in locationOptions.keys)
                  DropdownMenuItem(value: province, child: Text(province)),
              ],
              onChanged: (value) => setState(() {
                _province = value;
                _city = null;
              }),
            ),
            const SizedBox(height: 10),
            DropdownButtonFormField<String?>(
              key: ValueKey('kota-$_province-$_city'),
              initialValue: _city,
              decoration: InputDecoration(
                labelText: 'Kota/Kabupaten',
                helperText: _province == null ? 'Pilih provinsi dulu' : null,
              ),
              items: [
                const DropdownMenuItem(value: null, child: Text('Semua kota')),
                for (final city in cities) DropdownMenuItem(value: city, child: Text(city)),
              ],
              onChanged: _province == null ? null : (value) => setState(() => _city = value),
            ),
            const SizedBox(height: 20),
            SizedBox(
              width: double.infinity,
              child: FilledButton(onPressed: _apply, child: const Text('Tampilkan hasil')),
            ),
          ],
        ),
      ),
    );
  }

  Widget _priceField(String label, TextEditingController controller, String hint) {
    return TextField(
      controller: controller,
      keyboardType: TextInputType.number,
      decoration: InputDecoration(labelText: label, hintText: hint, prefixText: 'Rp '),
      onChanged: (_) {
        if (_priceError != null) setState(() => _priceError = null);
      },
    );
  }
}

class _Label extends StatelessWidget {
  const _Label(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 8),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: context.petme.ink,
        ),
      ),
    );
  }
}

class _CategoryChip extends StatelessWidget {
  const _CategoryChip({
    required this.label,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final PetIcon icon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 44,
          padding: const EdgeInsets.only(left: 10, right: 14),
          decoration: BoxDecoration(
            color: selected ? p.accentStrong : p.card,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: selected ? p.accentStrong : p.line),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              LineIcon(icon, size: 20, color: selected ? Colors.white : p.ink),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                  color: selected ? Colors.white : p.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Segment extends StatelessWidget {
  const _Segment({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.petme;
    return Semantics(
      selected: selected,
      button: true,
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 40,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected ? p.card : Colors.transparent,
            borderRadius: BorderRadius.circular(12),
            boxShadow: selected ? p.softShadow : null,
          ),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? p.ink : p.inkMuted,
            ),
          ),
        ),
      ),
    );
  }
}
