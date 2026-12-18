import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../../../core/constants/indonesia_regions.dart';
import '../../data/models/my_pet.dart';
import '../../domain/protected_wildlife_validator.dart';
import '../widgets/pet_image_picker_section.dart';

/// Data hasil pengisian form tambah/edit hewan yang sesuai dengan kolom tabel `pets`.
class PetFormData {
  const PetFormData({
    required this.name,
    required this.category,
    this.breed,
    required this.listingType,
    required this.price,
    this.description,
    this.medicalInfo,
    required this.isVaccinated,
    required this.province,
    required this.city,
    this.status,
    this.retainedImageUrls = const [],
    this.newImageFiles = const [],
    this.isProtectedWildlifeDeclared = false,
  });

  final String name;
  final String category;
  final String? breed;
  final String listingType; // 'adoption' | 'sale'
  final double price;
  final String? description;
  final String? medicalInfo;
  final bool isVaccinated;
  final String province;
  final String city;
  final String? status; // 'available' | 'reserved' | 'adopted' | 'sold'
  final List<String> retainedImageUrls;
  final List<XFile> newImageFiles;
  final bool isProtectedWildlifeDeclared;
}

/// Form tambah dan edit hewan peliharaan (T08-A).
///
/// Jika [initialPet] bernilai `null`, form berjalan dalam mode tambah.
/// Jika [initialPet] disediakan, form berjalan dalam mode edit dengan data terisi otomatis.
class PetFormScreen extends StatefulWidget {
  const PetFormScreen({
    super.key,
    this.initialPet,
    this.onSubmit,
    this.onPickImages,
    this.isSubmitting = false,
  });

  final MyPet? initialPet;
  final FutureOr<void> Function(PetFormData)? onSubmit;
  final Future<List<XFile>> Function()? onPickImages;
  final bool isSubmitting;

  bool get isEditMode => initialPet != null;

  @override
  State<PetFormScreen> createState() => _PetFormScreenState();
}

class _PetFormScreenState extends State<PetFormScreen> {
  static const Color _bgWarmCream = Color(0xFFFFF7ED);
  static const Color _bgAltCream = Color(0xFFF8F2EB);
  static const Color _surfaceWhite = Color(0xFFFFFFFF);
  static const Color _primaryTerracotta = Color(0xFFC2410C);
  static const Color _primaryAlt = Color(0xFFE5692A);
  static const Color _accentOrange = Color(0xFFF97316);
  static const Color _textPrimary = Color(0xFF2B2420);
  static const Color _textSecondary = Color(0xFF6B6159);
  static const Color _borderCream = Color(0xFFE9DED2);

  static const List<String> _defaultCategories = [
    'Kucing',
    'Anjing',
    'Kelinci',
    'Burung',
    'Hamster',
    'Ikan',
    'Reptil',
    'Lainnya',
  ];

  static const Map<String, String> _statusLabels = {
    'available': 'Tersedia',
    'reserved': 'Dipesan',
    'adopted': 'Diadopsi',
    'sold': 'Terjual',
  };

  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _breedController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _medicalInfoController;

  String? _selectedCategory;
  late String _listingType;
  late bool _isVaccinated;
  String? _selectedProvince;
  String? _selectedCity;
  late String _selectedStatus;
  late List<String> _retainedImageUrls;
  final List<XFile> _newImageFiles = [];
  bool _isDeclarationAccepted = false;
  bool _showDeclarationError = false;

  @override
  void initState() {
    super.initState();
    final pet = widget.initialPet;

    _nameController = TextEditingController(text: pet?.name ?? '');
    _breedController = TextEditingController(text: pet?.breed ?? '');
    _priceController = TextEditingController(
      text: pet != null ? _formatInitialPrice(pet.price) : '0',
    );
    _descriptionController = TextEditingController(
      text: pet?.description ?? '',
    );
    _medicalInfoController = TextEditingController(
      text: pet?.medicalInfo ?? '',
    );

    final initialCategory = pet?.category.trim() ?? '';
    _selectedCategory = initialCategory.isNotEmpty ? initialCategory : null;

    _listingType = (pet?.listingType == 'sale') ? 'sale' : 'adoption';
    _isVaccinated = pet?.isVaccinated ?? false;

    final initialProvince = pet?.province.trim() ?? '';
    if (IndonesiaRegions.isValidProvince(initialProvince)) {
      _selectedProvince = initialProvince;
      final initialCity = pet?.city.trim() ?? '';
      if (IndonesiaRegions.isValidCity(initialProvince, initialCity)) {
        _selectedCity = initialCity;
      }
    }

    final initialStatus = pet?.status.trim() ?? 'available';
    _selectedStatus = _statusLabels.containsKey(initialStatus)
        ? initialStatus
        : 'available';

    _retainedImageUrls = List<String>.from(pet?.images ?? const []);
  }

  String _formatInitialPrice(double price) {
    if (price == price.truncateToDouble()) {
      return price.toInt().toString();
    }
    return price.toString();
  }

  @override
  void dispose() {
    _nameController.dispose();
    _breedController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _medicalInfoController.dispose();
    super.dispose();
  }

  List<String> get _categoryOptions {
    final selected = _selectedCategory;
    if (selected != null &&
        selected.isNotEmpty &&
        !_defaultCategories.contains(selected)) {
      return [..._defaultCategories, selected];
    }
    return _defaultCategories;
  }

  List<String> get _cityOptions {
    return IndonesiaRegions.citiesForProvince(_selectedProvince);
  }

  void _onProvinceChanged(String? newProvince) {
    setState(() {
      _selectedProvince = newProvince;
      _selectedCity = null;
    });
  }

  String? _validateRequiredText(String? value, String fieldLabel) {
    if (value == null || value.trim().isEmpty) {
      return '$fieldLabel wajib diisi.';
    }
    return null;
  }

  String? _validatePrice(String? value) {
    final raw = value?.trim() ?? '';
    if (raw.isEmpty) {
      return 'Harga wajib diisi.';
    }
    final normalized = raw.replaceAll(',', '.');
    final parsed = double.tryParse(normalized);
    if (parsed == null) {
      return 'Harga harus berupa angka yang valid.';
    }
    if (parsed < 0) {
      return 'Harga tidak boleh negatif.';
    }
    return null;
  }

  Future<void> _handlePickImages() async {
    try {
      final picked = widget.onPickImages != null
          ? await widget.onPickImages!()
          : await ImagePicker().pickMultiImage();
      if (!mounted || picked.isEmpty) return;
      setState(() {
        _newImageFiles.addAll(picked);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Gagal memilih foto. Silakan coba lagi.'),
          backgroundColor: _textPrimary,
        ),
      );
    }
  }

  void _handleRemoveRetainedImage(int index) {
    if (index < 0 || index >= _retainedImageUrls.length) return;
    setState(() {
      _retainedImageUrls.removeAt(index);
    });
  }

  void _handleRemoveNewImage(int index) {
    if (index < 0 || index >= _newImageFiles.length) return;
    setState(() {
      _newImageFiles.removeAt(index);
    });
  }

  String? _validateName(String? value) {
    final requiredError = _validateRequiredText(value, 'Nama hewan');
    if (requiredError != null) return requiredError;
    final violation = ProtectedWildlifeValidator.validateField(
      value: value,
      fieldLabel: 'Nama hewan',
    );
    return violation?.message;
  }

  String? _validateBreed(String? value) {
    final violation = ProtectedWildlifeValidator.validateField(
      value: value,
      fieldLabel: 'Ras / Breed',
    );
    return violation?.message;
  }

  Future<void> _handleSubmit() async {
    final form = _formKey.currentState;
    final isFormValid = form != null && form.validate();

    if (!_isDeclarationAccepted) {
      setState(() => _showDeclarationError = true);
    }

    if (!isFormValid || !_isDeclarationAccepted) {
      return;
    }

    final rawPrice = _priceController.text.trim().replaceAll(',', '.');
    final parsedPrice = double.tryParse(rawPrice) ?? 0;

    final breedText = _breedController.text.trim();
    final descriptionText = _descriptionController.text.trim();
    final medicalInfoText = _medicalInfoController.text.trim();

    final data = PetFormData(
      name: _nameController.text.trim(),
      category: _selectedCategory!,
      breed: breedText.isEmpty ? null : breedText,
      listingType: _listingType,
      price: parsedPrice,
      description: descriptionText.isEmpty ? null : descriptionText,
      medicalInfo: medicalInfoText.isEmpty ? null : medicalInfoText,
      isVaccinated: _isVaccinated,
      province: _selectedProvince!,
      city: _selectedCity!,
      status: widget.isEditMode ? _selectedStatus : null,
      retainedImageUrls: List<String>.unmodifiable(_retainedImageUrls),
      newImageFiles: List<XFile>.unmodifiable(_newImageFiles),
      isProtectedWildlifeDeclared: _isDeclarationAccepted,
    );

    await widget.onSubmit?.call(data);
  }

  InputDecoration _inputDecoration({
    required String label,
    String? hint,
    String? prefixText,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hint,
      prefixText: prefixText,
      labelStyle: const TextStyle(color: _textSecondary),
      hintStyle: TextStyle(color: _textSecondary.withValues(alpha: 0.7)),
      filled: true,
      fillColor: _bgAltCream,
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderCream),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _borderCream),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: _primaryTerracotta, width: 1.5),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: const BorderSide(color: Colors.redAccent, width: 1.5),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final title = widget.isEditMode ? 'Edit Hewan' : 'Tambah Hewan';
    final submitLabel =
        widget.isEditMode ? 'Simpan Perubahan' : 'Simpan Hewan';

    return Scaffold(
      backgroundColor: _bgWarmCream,
      appBar: AppBar(
        backgroundColor: _surfaceWhite,
        foregroundColor: _textPrimary,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        title: Text(
          title,
          style: const TextStyle(
            color: _textPrimary,
            fontWeight: FontWeight.w700,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(1),
          child: Container(height: 1, color: _borderCream),
        ),
      ),
      body: Form(
        key: _formKey,
        child: SingleChildScrollView(
          key: const Key('pet_form_scroll_view'),
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
            _SectionCard(
              title: 'Informasi Dasar',
              children: [
                TextFormField(
                  key: const Key('pet_form_name_field'),
                  controller: _nameController,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    label: 'Nama Hewan *',
                    hint: 'Contoh: Mochi',
                  ),
                  validator: _validateName,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: const Key('pet_form_category_dropdown'),
                  initialValue: _selectedCategory,
                  decoration: _inputDecoration(label: 'Kategori *'),
                  hint: const Text('Pilih kategori hewan'),
                  items: _categoryOptions
                      .map(
                        (category) => DropdownMenuItem<String>(
                          value: category,
                          child: Text(category),
                        ),
                      )
                      .toList(),
                  onChanged: (value) {
                    setState(() => _selectedCategory = value);
                  },
                  validator: (value) =>
                      _validateRequiredText(value, 'Kategori'),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('pet_form_breed_field'),
                  controller: _breedController,
                  textInputAction: TextInputAction.next,
                  decoration: _inputDecoration(
                    label: 'Ras / Breed (Opsional)',
                    hint: 'Contoh: Persia, Domestik, Poodle',
                  ),
                  validator: _validateBreed,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Tipe Listing & Harga',
              children: [
                const Text(
                  'Tipe Listing *',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w600,
                    color: _textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: _ListingTypeOption(
                        key: const Key('pet_form_type_adoption'),
                        label: 'Adopsi',
                        selected: _listingType == 'adoption',
                        onTap: () {
                          setState(() => _listingType = 'adoption');
                        },
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: _ListingTypeOption(
                        key: const Key('pet_form_type_sale'),
                        label: 'Dijual',
                        selected: _listingType == 'sale',
                        onTap: () {
                          setState(() => _listingType = 'sale');
                        },
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('pet_form_price_field'),
                  controller: _priceController,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                    signed: true,
                  ),
                  inputFormatters: [
                    FilteringTextInputFormatter.allow(RegExp(r'[-0-9.,]')),
                  ],
                  decoration: _inputDecoration(
                    label: 'Harga (Rp) *',
                    hint: '0 untuk adopsi gratis',
                    prefixText: 'Rp ',
                  ),
                  validator: _validatePrice,
                ),
                if (widget.isEditMode) ...[
                  const SizedBox(height: 14),
                  DropdownButtonFormField<String>(
                    key: const Key('pet_form_status_dropdown'),
                    initialValue: _selectedStatus,
                    decoration: _inputDecoration(label: 'Status Listing *'),
                    items: _statusLabels.entries
                        .map(
                          (entry) => DropdownMenuItem<String>(
                            value: entry.key,
                            child: Text(entry.value),
                          ),
                        )
                        .toList(),
                    onChanged: (value) {
                      if (value != null) {
                        setState(() => _selectedStatus = value);
                      }
                    },
                  ),
                ],
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Lokasi',
              children: [
                DropdownButtonFormField<String>(
                  key: const Key('pet_form_province_dropdown'),
                  initialValue: _selectedProvince,
                  isExpanded: true,
                  decoration: _inputDecoration(label: 'Provinsi *'),
                  hint: const Text('Pilih provinsi'),
                  items: IndonesiaRegions.provinces
                      .map(
                        (province) => DropdownMenuItem<String>(
                          value: province,
                          child: Text(
                            province,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _onProvinceChanged,
                  validator: (value) =>
                      _validateRequiredText(value, 'Provinsi'),
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  key: ValueKey('pet_form_city_dropdown_${_selectedProvince ?? 'none'}'),
                  initialValue: _selectedCity,
                  isExpanded: true,
                  decoration: _inputDecoration(label: 'Kota / Kabupaten *'),
                  hint: Text(
                    _selectedProvince == null
                        ? 'Pilih provinsi terlebih dahulu'
                        : 'Pilih kota / kabupaten',
                  ),
                  items: _cityOptions
                      .map(
                        (city) => DropdownMenuItem<String>(
                          value: city,
                          child: Text(
                            city,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                      )
                      .toList(),
                  onChanged: _selectedProvince == null
                      ? null
                      : (value) {
                          setState(() => _selectedCity = value);
                        },
                  validator: (value) =>
                      _validateRequiredText(value, 'Kota / Kabupaten'),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _SectionCard(
              title: 'Kesehatan & Deskripsi',
              children: [
                Material(
                  color: _bgAltCream,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: const BorderSide(color: _borderCream),
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: SwitchListTile.adaptive(
                    key: const Key('pet_form_vaccinated_switch'),
                    value: _isVaccinated,
                    activeThumbColor: _primaryTerracotta,
                    activeTrackColor: _accentOrange.withValues(alpha: 0.4),
                    title: const Text(
                      'Sudah Divaksin',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: _textPrimary,
                      ),
                    ),
                    subtitle: const Text(
                      'Tandai jika hewan sudah menerima vaksinasi.',
                      style: TextStyle(fontSize: 12, color: _textSecondary),
                    ),
                    onChanged: (value) {
                      setState(() => _isVaccinated = value);
                    },
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('pet_form_medical_info_field'),
                  controller: _medicalInfoController,
                  maxLines: 2,
                  decoration: _inputDecoration(
                    label: 'Informasi Medis (Opsional)',
                    hint: 'Contoh: Sudah obat cacing, sehat',
                  ),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  key: const Key('pet_form_description_field'),
                  controller: _descriptionController,
                  maxLines: 3,
                  decoration: _inputDecoration(
                    label: 'Deskripsi (Opsional)',
                    hint: 'Ceritakan karakter, kebiasaan, atau syarat khusus',
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            PetImagePickerSection(
              retainedImageUrls: _retainedImageUrls,
              newImages: _newImageFiles,
              onPickImages: _handlePickImages,
              onRemoveRetainedImage: _handleRemoveRetainedImage,
              onRemoveNewImage: _handleRemoveNewImage,
              isEnabled: !widget.isSubmitting,
            ),
            const SizedBox(height: 16),
            Container(
              decoration: BoxDecoration(
                color: _surfaceWhite,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: _showDeclarationError
                      ? Colors.redAccent
                      : _borderCream,
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Material(
                    color: Colors.transparent,
                    borderRadius: BorderRadius.circular(16),
                    clipBehavior: Clip.antiAlias,
                    child: CheckboxListTile(
                      key: const Key('pet_form_wildlife_declaration_checkbox'),
                      value: _isDeclarationAccepted,
                      activeColor: _primaryTerracotta,
                      controlAffinity: ListTileControlAffinity.leading,
                      title: const Text(
                        ProtectedWildlifeValidator.declarationText,
                        style: TextStyle(
                          fontSize: 13,
                          color: _textPrimary,
                          height: 1.4,
                        ),
                      ),
                      onChanged: widget.isSubmitting
                          ? null
                          : (value) {
                              setState(() {
                                _isDeclarationAccepted = value ?? false;
                                if (_isDeclarationAccepted) {
                                  _showDeclarationError = false;
                                }
                              });
                            },
                    ),
                  ),
                  if (_showDeclarationError)
                    const Padding(
                      padding: EdgeInsets.fromLTRB(16, 0, 16, 12),
                      child: Text(
                        ProtectedWildlifeValidator.declarationRequiredMessage,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.redAccent,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 50,
              child: ElevatedButton(
                key: const Key('pet_form_submit_button'),
                onPressed: widget.isSubmitting ? null : _handleSubmit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: _primaryTerracotta,
                  foregroundColor: _surfaceWhite,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  submitLabel,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.children,
  });

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _PetFormScreenState._surfaceWhite,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _PetFormScreenState._borderCream),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: _PetFormScreenState._textPrimary,
            ),
          ),
          const SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }
}

class _ListingTypeOption extends StatelessWidget {
  const _ListingTypeOption({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected
              ? _PetFormScreenState._primaryAlt.withValues(alpha: 0.14)
              : _PetFormScreenState._bgAltCream,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected
                ? _PetFormScreenState._primaryTerracotta
                : _PetFormScreenState._borderCream,
            width: selected ? 1.5 : 1,
          ),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: selected
                ? _PetFormScreenState._primaryTerracotta
                : _PetFormScreenState._textSecondary,
          ),
        ),
      ),
    );
  }
}
