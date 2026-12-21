import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../models/kos.dart';

/// Hasil pilihan filter harga maksimal dan fasilitas dari [FilterSheet].
class FilterSelection {
  const FilterSelection({
    this.maxPrice,
    this.facilities = const {},
  });

  final int? maxPrice;
  final Set<String> facilities;
}

/// Bottom sheet untuk menyaring daftar kos berdasarkan harga maksimal
/// dan fasilitas tetap dengan logika `DAN` (`US02-AC2`).
class FilterSheet extends StatefulWidget {
  const FilterSheet({
    super.key,
    this.initialMaxPrice,
    this.initialFacilities = const {},
  });

  final int? initialMaxPrice;
  final Set<String> initialFacilities;

  /// Membuka [FilterSheet] dan mengembalikan [FilterSelection] bila diterapkan
  /// atau direset, atau `null` bila ditutup tanpa menyimpan.
  static Future<FilterSelection?> show(
    BuildContext context, {
    int? initialMaxPrice,
    Set<String> initialFacilities = const {},
  }) {
    return showModalBottomSheet<FilterSelection>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FilterSheet(
        initialMaxPrice: initialMaxPrice,
        initialFacilities: initialFacilities,
      ),
    );
  }

  @override
  State<FilterSheet> createState() => _FilterSheetState();
}

class _FilterSheetState extends State<FilterSheet> {
  late final TextEditingController _maxPriceController;
  late final Set<String> _selectedFacilities;
  String? _priceError;

  @override
  void initState() {
    super.initState();
    _maxPriceController = TextEditingController(
      text: widget.initialMaxPrice?.toString() ?? '',
    );
    _selectedFacilities = Set<String>.from(widget.initialFacilities);
  }

  @override
  void dispose() {
    _maxPriceController.dispose();
    super.dispose();
  }

  void _onToggleFacility(String facility, bool selected) {
    setState(() {
      if (selected) {
        _selectedFacilities.add(facility);
      } else {
        _selectedFacilities.remove(facility);
      }
    });
  }

  void _onReset() {
    Navigator.of(context).pop(const FilterSelection());
  }

  void _onApply() {
    final rawPrice = _maxPriceController.text.trim();
    int? parsedPrice;

    if (rawPrice.isNotEmpty) {
      parsedPrice = int.tryParse(rawPrice);
      if (parsedPrice == null || parsedPrice <= 0) {
        setState(() {
          _priceError = 'Harga maksimal harus berupa angka lebih dari 0';
        });
        return;
      }
    }

    Navigator.of(context).pop(
      FilterSelection(
        maxPrice: parsedPrice,
        facilities: Set<String>.unmodifiable(_selectedFacilities),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final bottomInset = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: bottomInset),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Filter Kos',
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Harga Maksimal per Bulan',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _maxPriceController,
                keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  prefixText: 'Rp ',
                  hintText: 'Contoh: 1000000',
                  border: const OutlineInputBorder(),
                  errorText: _priceError,
                ),
                onChanged: (_) {
                  if (_priceError != null) {
                    setState(() => _priceError = null);
                  }
                },
              ),
              const SizedBox(height: 20),
              Text(
                'Fasilitas',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Menampilkan kos yang memiliki semua fasilitas terpilih.',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: kKosFacilities.map((facility) {
                  final isSelected = _selectedFacilities.contains(facility);
                  return FilterChip(
                    label: Text(facility),
                    selected: isSelected,
                    onSelected: (selected) =>
                        _onToggleFacility(facility, selected),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _onReset,
                      child: const Text('Reset'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton(
                      onPressed: _onApply,
                      child: const Text('Terapkan'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
