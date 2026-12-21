import 'package:flutter/foundation.dart';

import '../models/kos.dart';
import '../repositories/kos_repository.dart';

/// State management untuk halaman `"Kos Saya"` dan CRUD pemilik (`US05`–`US07`).
class MyKosProvider extends ChangeNotifier {
  MyKosProvider({KosRepository? repository})
      : _repository = repository ?? KosRepository();

  final KosRepository _repository;

  List<Kos> _items = const [];
  bool _isLoading = false;
  bool _isSubmitting = false;
  String? _errorMessage;
  String? _actionErrorMessage;
  bool _hasLoaded = false;

  List<Kos> get items => List.unmodifiable(_items);
  bool get isLoading => _isLoading;
  bool get isSubmitting => _isSubmitting;
  String? get errorMessage => _errorMessage;
  String? get actionErrorMessage => _actionErrorMessage;
  bool get hasLoaded => _hasLoaded;
  bool get hasError => _errorMessage != null;
  bool get isEmpty =>
      _hasLoaded && !_isLoading && _errorMessage == null && _items.isEmpty;

  /// Memuat daftar kos milik [ownerId].
  Future<void> loadMyKos(String ownerId) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _items = await _repository.fetchMyKos(ownerId);
      _hasLoaded = true;
    } on KosRepositoryException catch (e) {
      _errorMessage = e.message;
    } on Exception {
      _errorMessage =
          'Terjadi kesalahan saat memuat daftar kos Anda. Silakan coba lagi.';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menambahkan kos baru; mengembalikan data kos tersimpan atau `null` bila gagal.
  Future<Kos?> createKos(KosInput input) async {
    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();

    try {
      final created = await _repository.createKos(input);
      _items = [created, ..._items];
      _hasLoaded = true;
      return created;
    } on KosRepositoryException catch (e) {
      _actionErrorMessage = e.message;
      return null;
    } on Exception {
      _actionErrorMessage =
          'Terjadi kesalahan saat menyimpan kos baru. Silakan coba lagi.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Mengubah kos milik sendiri; mengembalikan data terbaru atau `null` bila gagal.
  Future<Kos?> updateKos(String id, KosInput input) async {
    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();

    try {
      final updated = await _repository.updateKos(id, input);
      _items = _items.map((item) => item.id == id ? updated : item).toList();
      return updated;
    } on KosRepositoryException catch (e) {
      _actionErrorMessage = e.message;
      return null;
    } on Exception {
      _actionErrorMessage =
          'Terjadi kesalahan saat memperbarui data kos. Silakan coba lagi.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Memperbarui sisa kamar kos milik sendiri secara cepat (`US06-AC1`, `US06-AC2`, `US06-AC3`).
  ///
  /// Mengembalikan data kos terbaru atau `null` bila validasi/jaringan/RLS gagal.
  Future<Kos?> updateAvailableRooms(String id, int availableRooms) async {
    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();

    try {
      final updated =
          await _repository.updateAvailableRooms(id, availableRooms);
      _items = _items.map((item) => item.id == id ? updated : item).toList();
      return updated;
    } on KosRepositoryException catch (e) {
      _actionErrorMessage = e.message;
      return null;
    } on Exception {
      _actionErrorMessage =
          'Terjadi kesalahan saat memperbarui sisa kamar. Silakan coba lagi.';
      return null;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Menghapus permanen kos milik sendiri; mengembalikan `true` bila berhasil.
  Future<bool> deleteKos(String id) async {
    _isSubmitting = true;
    _actionErrorMessage = null;
    notifyListeners();

    try {
      await _repository.deleteKos(id);
      _items = _items.where((item) => item.id != id).toList();
      return true;
    } on KosRepositoryException catch (e) {
      _actionErrorMessage = e.message;
      return false;
    } on Exception {
      _actionErrorMessage =
          'Terjadi kesalahan saat menghapus kos. Silakan coba lagi.';
      return false;
    } finally {
      _isSubmitting = false;
      notifyListeners();
    }
  }

  /// Menghapus pesan error aksi CRUD.
  void clearActionError() {
    if (_actionErrorMessage == null) return;
    _actionErrorMessage = null;
    notifyListeners();
  }

  /// Mengosongkan state `"Kos Saya"` saat pemilik keluar (*logout*).
  void clear() {
    _items = const [];
    _isLoading = false;
    _isSubmitting = false;
    _errorMessage = null;
    _actionErrorMessage = null;
    _hasLoaded = false;
    notifyListeners();
  }
}
