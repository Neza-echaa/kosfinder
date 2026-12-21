import 'package:flutter/foundation.dart';

import '../models/kos.dart';
import '../repositories/kos_repository.dart';

/// State management untuk daftar kos publik dan detail kos (`US01`, `US03`).
class KosProvider extends ChangeNotifier {
  KosProvider({KosRepository? repository})
      : _repository = repository ?? KosRepository();

  final KosRepository _repository;

  List<Kos> _items = const [];
  bool _isLoading = false;
  String? _errorMessage;
  bool _hasLoaded = false;

  String _searchQuery = '';
  int? _maxPrice;
  Set<String> _selectedFacilities = const {};

  Kos? _selectedKos;
  bool _isLoadingDetail = false;
  String? _detailErrorMessage;
  bool _isDetailNotFound = false;

  /// Seluruh daftar kos dari server tanpa filter lokal.
  List<Kos> get allItems => List.unmodifiable(_items);

  /// Daftar kos yang sudah melewati pencarian teks dan filter aktif (`US02`).
  List<Kos> get items => List.unmodifiable(_filteredItems);

  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasLoaded => _hasLoaded;
  bool get hasError => _errorMessage != null;
  bool get isEmpty =>
      _hasLoaded && !_isLoading && _errorMessage == null && _filteredItems.isEmpty;

  String get searchQuery => _searchQuery;
  int? get maxPrice => _maxPrice;
  Set<String> get selectedFacilities => Set.unmodifiable(_selectedFacilities);
  bool get hasActiveFilters =>
      _searchQuery.trim().isNotEmpty ||
      _maxPrice != null ||
      _selectedFacilities.isNotEmpty;
  int get activeFilterCount =>
      (_maxPrice != null ? 1 : 0) + _selectedFacilities.length;

  Kos? get selectedKos => _selectedKos;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get detailErrorMessage => _detailErrorMessage;
  bool get isDetailNotFound => _isDetailNotFound;

  List<Kos> get _filteredItems {
    final normalizedQuery = _searchQuery.trim().toLowerCase();

    return _items.where((kos) {
      if (normalizedQuery.isNotEmpty) {
        final matchesName = kos.name.toLowerCase().contains(normalizedQuery);
        final matchesArea = kos.area.toLowerCase().contains(normalizedQuery);
        final matchesAddress =
            kos.address.toLowerCase().contains(normalizedQuery);
        if (!matchesName && !matchesArea && !matchesAddress) {
          return false;
        }
      }

      if (_maxPrice != null && kos.monthlyPrice > _maxPrice!) {
        return false;
      }

      if (_selectedFacilities.isNotEmpty &&
          !_selectedFacilities.every(kos.facilities.contains)) {
        return false;
      }

      return true;
    }).toList();
  }

  /// Memperbarui kata kunci pencarian bebas (nama/area/alamat, case-insensitive).
  void setSearchQuery(String query) {
    if (_searchQuery == query) return;
    _searchQuery = query;
    notifyListeners();
  }

  /// Menerapkan filter harga maksimal dan fasilitas (logika DAN).
  void applyFilters({int? maxPrice, Set<String> facilities = const {}}) {
    _maxPrice = (maxPrice != null && maxPrice > 0) ? maxPrice : null;
    _selectedFacilities = Set<String>.unmodifiable(facilities);
    notifyListeners();
  }

  /// Mereset filter harga dan fasilitas, serta pencarian bila [clearSearch] `true`.
  void resetFilters({bool clearSearch = true}) {
    if (clearSearch) {
      _searchQuery = '';
    }
    _maxPrice = null;
    _selectedFacilities = const {};
    notifyListeners();
  }

  /// Memuat seluruh daftar kos publik dari repository.
  Future<void> loadPublicKos() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _items = await _repository.fetchPublicKos();
      _hasLoaded = true;
    } on KosRepositoryException catch (e) {
      _errorMessage = e.message;
    } on Exception {
      _errorMessage =
          'Terjadi kesalahan saat memuat daftar kos. Silakan coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Memuat detail satu kos berdasarkan [id].
  Future<void> loadKosDetail(String id) async {
    _isLoadingDetail = true;
    _selectedKos = null;
    _detailErrorMessage = null;
    _isDetailNotFound = false;
    notifyListeners();

    try {
      final kos = await _repository.fetchKosById(id);
      if (kos == null) {
        _isDetailNotFound = true;
      } else {
        _selectedKos = kos;
      }
    } on KosRepositoryException catch (e) {
      _detailErrorMessage = e.message;
    } on Exception {
      _detailErrorMessage =
          'Terjadi kesalahan saat memuat detail kos. Silakan coba lagi.';
    } finally {
      _isLoadingDetail = false;
      notifyListeners();
    }
  }

  /// Membersihkan state detail kos saat pengguna meninggalkan halaman detail.
  void clearDetail() {
    _selectedKos = null;
    _detailErrorMessage = null;
    _isDetailNotFound = false;
    _isLoadingDetail = false;
    notifyListeners();
  }
}
