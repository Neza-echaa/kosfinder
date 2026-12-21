import 'package:flutter/foundation.dart';

import '../models/owner_profile.dart';
import '../repositories/auth_repository.dart';

/// State management autentikasi pemilik kos (`US04`).
class AuthProvider extends ChangeNotifier {
  AuthProvider({AuthRepository? repository})
      : _repository = repository ?? AuthRepository() {
    if (repository != null) {
      _currentOwner = repository.getCurrentOwner();
    }
  }

  final AuthRepository _repository;

  OwnerProfile? _currentOwner;
  bool _isLoading = false;
  String? _errorMessage;

  OwnerProfile? get currentOwner => _currentOwner;
  bool get isAuthenticated => _currentOwner != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get hasError => _errorMessage != null;

  /// Menyinkronkan sesi pemilik aktif dari repository.
  void loadSession() {
    _currentOwner = _repository.getCurrentOwner();
    notifyListeners();
  }

  /// Mendaftarkan pemilik kos baru; mengembalikan `true` bila berhasil.
  Future<bool> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentOwner = await _repository.signUp(
        name: name,
        email: email,
        password: password,
      );
      return true;
    } on AuthRepositoryException catch (e) {
      _errorMessage = e.message;
      return false;
    } on Exception {
      _errorMessage = 'Terjadi kesalahan saat mendaftar. Silakan coba lagi.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Masuk ke akun pemilik kos; mengembalikan `true` bila berhasil.
  Future<bool> signIn({
    required String email,
    required String password,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      _currentOwner = await _repository.signIn(
        email: email,
        password: password,
      );
      return true;
    } on AuthRepositoryException catch (e) {
      _errorMessage = e.message;
      return false;
    } on Exception {
      _errorMessage = 'Terjadi kesalahan saat masuk. Silakan coba lagi.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Keluar dari sesi pemilik kos; mengembalikan `true` bila berhasil.
  Future<bool> signOut() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      await _repository.signOut();
      _currentOwner = null;
      return true;
    } on AuthRepositoryException catch (e) {
      _errorMessage = e.message;
      return false;
    } on Exception {
      _errorMessage = 'Terjadi kesalahan saat keluar. Silakan coba lagi.';
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Menghapus pesan error autentikasi saat pengguna mulai mengubah form.
  void clearError() {
    if (_errorMessage == null) return;
    _errorMessage = null;
    notifyListeners();
  }
}
