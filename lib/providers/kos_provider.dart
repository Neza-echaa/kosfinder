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

  Kos? _selectedKos;
  bool _isLoadingDetail = false;
  String? _detailErrorMessage;
  bool _isDetailNotFound = false;

  List<Kos> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasLoaded => _hasLoaded;
  bool get hasError => _errorMessage != null;
  bool get isEmpty =>
      _hasLoaded && !_isLoading && _errorMessage == null && _items.isEmpty;

  Kos? get selectedKos => _selectedKos;
  bool get isLoadingDetail => _isLoadingDetail;
  String? get detailErrorMessage => _detailErrorMessage;
  bool get isDetailNotFound => _isDetailNotFound;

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
