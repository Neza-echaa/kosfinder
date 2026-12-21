import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/kos.dart';
import '../providers/my_kos_provider.dart';
import '../repositories/kos_repository.dart';

/// Halaman form tambah dan edit kos milik pemilik (`US05`, `US06`).
class KosFormScreen extends StatefulWidget {
  const KosFormScreen({super.key, this.existingKos});

  /// Bila `null`, form berjalan dalam mode Tambah Kos; bila terisi, mode Edit.
  final Kos? existingKos;

  bool get isEditMode => existingKos != null;

  @override
  State<KosFormScreen> createState() => _KosFormScreenState();
}

class _KosFormScreenState extends State<KosFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _nameController;
  late final TextEditingController _areaController;
  late final TextEditingController _addressController;
  late final TextEditingController _priceController;
  late final TextEditingController _descriptionController;
  late final TextEditingController _phoneController;
  late final TextEditingController _roomsController;

  String? _selectedType;
  late final Set<String> _selectedFacilities;

  static final RegExp _digitsOnlyRegex = RegExp(r'^[0-9]+$');

  @override
  void initState() {
    super.initState();
    final kos = widget.existingKos;
    _nameController = TextEditingController(text: kos?.name ?? '');
    _areaController = TextEditingController(text: kos?.area ?? '');
    _addressController = TextEditingController(text: kos?.address ?? '');
    _priceController = TextEditingController(
      text: kos != null ? kos.monthlyPrice.toString() : '',
    );
    _descriptionController = TextEditingController(
      text: kos?.description ?? '',
    );
    _phoneController = TextEditingController(text: kos?.contactPhone ?? '');
    _roomsController = TextEditingController(
      text: kos != null ? kos.availableRooms.toString() : '',
    );
    _selectedType = kos?.type;
    _selectedFacilities = Set<String>.from(kos?.facilities ?? const []);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<MyKosProvider>().clearActionError();
    });
  }

  @override
  void dispose() {
    _nameController.dispose();
    _areaController.dispose();
    _addressController.dispose();
    _priceController.dispose();
    _descriptionController.dispose();
    _phoneController.dispose();
    _roomsController.dispose();
    super.dispose();
  }

  String? _validateRequired(String? value, String fieldLabel) {
    if ((value?.trim() ?? '').isEmpty) {
      return '$fieldLabel wajib diisi';
    }
    return null;
  }

  String? _validatePrice(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Harga bulanan wajib diisi';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Harga bulanan harus berupa angka bulat';
    }
    if (parsed <= 0) {
      return 'Harga bulanan harus lebih dari 0';
    }
    return null;
  }

  String? _validateType(String? value) {
    if (value == null || !kKosTypes.contains(value)) {
      return 'Tipe kos wajib dipilih';
    }
    return null;
  }

  String? _validatePhone(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Nomor kontak WA/telepon wajib diisi';
    }
    if (!_digitsOnlyRegex.hasMatch(trimmed)) {
      return 'Nomor kontak hanya boleh berisi angka';
    }
    if (trimmed.length < 9) {
      return 'Nomor kontak minimal 9 digit';
    }
    return null;
  }

  String? _validateRooms(String? value) {
    final trimmed = value?.trim() ?? '';
    if (trimmed.isEmpty) {
      return 'Sisa kamar wajib diisi';
    }
    final parsed = int.tryParse(trimmed);
    if (parsed == null) {
      return 'Sisa kamar harus berupa angka bulat';
    }
    if (parsed < 0) {
      return 'Sisa kamar tidak boleh kurang dari 0';
    }
    return null;
  }

  void _clearErrorOnChange(String _) {
    context.read<MyKosProvider>().clearActionError();
  }

  void _toggleFacility(String facility, bool selected) {
    context.read<MyKosProvider>().clearActionError();
    setState(() {
      if (selected) {
        _selectedFacilities.add(facility);
      } else {
        _selectedFacilities.remove(facility);
      }
    });
  }

  Future<void> _submit() async {
    final provider = context.read<MyKosProvider>();
    if (provider.isSubmitting) return;
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final input = KosInput(
      name: _nameController.text.trim(),
      area: _areaController.text.trim(),
      address: _addressController.text.trim(),
      monthlyPrice: int.parse(_priceController.text.trim()),
      type: _selectedType!,
      facilities: _selectedFacilities.toList(),
      description: _descriptionController.text.trim(),
      contactPhone: _phoneController.text.trim(),
      availableRooms: int.parse(_roomsController.text.trim()),
    );

    final Kos? saved;
    if (widget.isEditMode) {
      saved = await provider.updateKos(widget.existingKos!.id, input);
    } else {
      saved = await provider.createKos(input);
    }

    if (!mounted || saved == null) return;

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text(
            widget.isEditMode
                ? 'Perubahan kos berhasil disimpan.'
                : 'Kos baru berhasil ditambahkan.',
          ),
        ),
      );
    Navigator.of(context).pop(saved);
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MyKosProvider>();
    final theme = Theme.of(context);
    final colorScheme = theme.colorScheme;
    final isSubmitting = provider.isSubmitting;
    final actionError = provider.actionErrorMessage;

    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditMode ? 'Edit Kos' : 'Tambah Kos'),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                if (actionError != null) ...[
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: colorScheme.errorContainer,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Icon(
                              Icons.error_outline,
                              color: colorScheme.onErrorContainer,
                              size: 20,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                actionError,
                                style: theme.textTheme.bodySmall?.copyWith(
                                  color: colorScheme.onErrorContainer,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 8),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton.icon(
                            onPressed: isSubmitting ? null : _submit,
                            icon: const Icon(Icons.refresh, size: 18),
                            label: const Text('Coba Lagi'),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                ],
                TextFormField(
                  controller: _nameController,
                  enabled: !isSubmitting,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nama Kos',
                    hintText: 'Contoh: Kos Melati Indah',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _validateRequired(value, 'Nama kos'),
                  onChanged: _clearErrorOnChange,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _areaController,
                  enabled: !isSubmitting,
                  textCapitalization: TextCapitalization.words,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Area',
                    hintText: 'Contoh: Singaraja',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) => _validateRequired(value, 'Area'),
                  onChanged: _clearErrorOnChange,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _addressController,
                  enabled: !isSubmitting,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 2,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Alamat Lengkap',
                    hintText: 'Jalan, nomor, patokan sekitar',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      _validateRequired(value, 'Alamat lengkap'),
                  onChanged: _clearErrorOnChange,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _priceController,
                  enabled: !isSubmitting,
                  keyboardType: TextInputType.number,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Harga Bulanan',
                    prefixText: 'Rp ',
                    hintText: 'Contoh: 750000',
                    border: OutlineInputBorder(),
                  ),
                  validator: _validatePrice,
                  onChanged: _clearErrorOnChange,
                ),
                const SizedBox(height: 14),
                DropdownButtonFormField<String>(
                  initialValue: _selectedType,
                  decoration: const InputDecoration(
                    labelText: 'Tipe Kos',
                    border: OutlineInputBorder(),
                  ),
                  hint: const Text('Pilih tipe kos'),
                  items: kKosTypes
                      .map(
                        (type) => DropdownMenuItem<String>(
                          value: type,
                          child: Text(type),
                        ),
                      )
                      .toList(),
                  onChanged: isSubmitting
                      ? null
                      : (value) {
                          context.read<MyKosProvider>().clearActionError();
                          setState(() => _selectedType = value);
                        },
                  validator: _validateType,
                ),
                const SizedBox(height: 16),
                Text(
                  'Fasilitas (Opsional)',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: kKosFacilities.map((facility) {
                    final isSelected = _selectedFacilities.contains(facility);
                    return FilterChip(
                      label: Text(facility),
                      selected: isSelected,
                      onSelected: isSubmitting
                          ? null
                          : (selected) => _toggleFacility(facility, selected),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                TextFormField(
                  controller: _descriptionController,
                  enabled: !isSubmitting,
                  textCapitalization: TextCapitalization.sentences,
                  minLines: 2,
                  maxLines: 4,
                  decoration: const InputDecoration(
                    labelText: 'Deskripsi Singkat',
                    hintText: 'Jelaskan lingkungan, aturan, atau akses sekitar',
                    border: OutlineInputBorder(),
                  ),
                  validator: (value) =>
                      _validateRequired(value, 'Deskripsi singkat'),
                  onChanged: _clearErrorOnChange,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _phoneController,
                  enabled: !isSubmitting,
                  keyboardType: TextInputType.phone,
                  textInputAction: TextInputAction.next,
                  decoration: const InputDecoration(
                    labelText: 'Nomor Kontak WA/Telepon',
                    hintText: 'Contoh: 081234567890',
                    helperText: 'Wajib hanya angka, minimal 9 digit',
                    border: OutlineInputBorder(),
                  ),
                  validator: _validatePhone,
                  onChanged: _clearErrorOnChange,
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _roomsController,
                  enabled: !isSubmitting,
                  keyboardType: const TextInputType.numberWithOptions(
                    signed: true,
                  ),
                  textInputAction: TextInputAction.done,
                  decoration: const InputDecoration(
                    labelText: 'Sisa Kamar',
                    hintText: 'Isi 0 jika kamar penuh',
                    border: OutlineInputBorder(),
                  ),
                  validator: _validateRooms,
                  onChanged: _clearErrorOnChange,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: isSubmitting ? null : _submit,
                  icon: isSubmitting
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_outlined),
                  label: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      widget.isEditMode ? 'Simpan Perubahan' : 'Simpan Kos',
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
