import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/owner_profile.dart';

/// Exception ramah pengguna yang dilempar [AuthRepository] saat autentikasi gagal.
class AuthRepositoryException implements Exception {
  const AuthRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Kontrak sumber data autentikasi agar mudah diuji tanpa jaringan/Supabase.
abstract class AuthDataSource {
  OwnerProfile? getCurrentOwner();

  Future<OwnerProfile> signUp({
    required String name,
    required String email,
    required String password,
  });

  Future<OwnerProfile> signIn({
    required String email,
    required String password,
  });

  Future<void> signOut();
}

/// Implementasi [AuthDataSource] menggunakan Supabase Auth (`US04`).
class SupabaseAuthDataSource implements AuthDataSource {
  SupabaseAuthDataSource([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  OwnerProfile _ownerFromUser(User user, {String? fallbackName}) {
    final metadataName = (user.userMetadata?['name'] as String?)?.trim();
    final trimmedFallback = fallbackName?.trim();
    final emailPrefix = user.email?.split('@').first.trim();

    final resolvedName = (metadataName?.isNotEmpty ?? false)
        ? metadataName!
        : (trimmedFallback?.isNotEmpty ?? false)
            ? trimmedFallback!
            : (emailPrefix?.isNotEmpty ?? false)
                ? emailPrefix!
                : 'Pemilik Kos';

    return OwnerProfile(id: user.id, name: resolvedName);
  }

  Future<String?> _fetchProfileName(String userId) async {
    try {
      final row = await _client
          .from('profiles')
          .select('name')
          .eq('id', userId)
          .maybeSingle();
      final name = row?['name'] as String?;
      return (name?.trim().isNotEmpty ?? false) ? name!.trim() : null;
    } on Exception {
      return null;
    }
  }

  @override
  OwnerProfile? getCurrentOwner() {
    final user = _client.auth.currentUser;
    if (user == null) return null;
    return _ownerFromUser(user);
  }

  @override
  Future<OwnerProfile> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signUp(
      email: email,
      password: password,
      data: {'name': name},
    );

    final user = response.user;
    if (user == null) {
      throw const AuthRepositoryException(
        'Pendaftaran gagal. Silakan coba lagi.',
      );
    }

    if (response.session == null) {
      throw const AuthRepositoryException(
        'Akun berhasil dibuat, namun sesi belum aktif. '
        'Silakan masuk atau nonaktifkan konfirmasi email di Supabase.',
      );
    }

    return _ownerFromUser(user, fallbackName: name);
  }

  @override
  Future<OwnerProfile> signIn({
    required String email,
    required String password,
  }) async {
    final response = await _client.auth.signInWithPassword(
      email: email,
      password: password,
    );

    final user = response.user;
    if (user == null) {
      throw const AuthRepositoryException(
        'Gagal masuk. Silakan periksa email dan password Anda.',
      );
    }

    final profileName = await _fetchProfileName(user.id);
    return _ownerFromUser(user, fallbackName: profileName);
  }

  @override
  Future<void> signOut() async {
    await _client.auth.signOut();
  }
}

/// Repository autentikasi pemilik kos (daftar, masuk, logout, sesi aktif).
class AuthRepository {
  AuthRepository({AuthDataSource? dataSource}) : _customDataSource = dataSource;

  final AuthDataSource? _customDataSource;

  AuthDataSource get _dataSource =>
      _customDataSource ?? SupabaseAuthDataSource();

  /// Mengembalikan profil pemilik yang sedang login, atau `null` bila belum login.
  OwnerProfile? getCurrentOwner() {
    try {
      return _dataSource.getCurrentOwner();
    } on Exception {
      return null;
    }
  }

  /// Mendaftarkan pemilik kos baru dengan metadata `name` (`US04-AC1`).
  Future<OwnerProfile> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    final trimmedName = name.trim();
    final trimmedEmail = email.trim();

    if (trimmedName.isEmpty) {
      throw const AuthRepositoryException('Nama pemilik wajib diisi.');
    }
    if (trimmedEmail.isEmpty) {
      throw const AuthRepositoryException('Email wajib diisi.');
    }
    if (password.length < 6) {
      throw const AuthRepositoryException(
        'Password minimal terdiri dari 6 karakter.',
      );
    }

    try {
      return await _dataSource.signUp(
        name: trimmedName,
        email: trimmedEmail,
        password: password,
      );
    } on AuthRepositoryException {
      rethrow;
    } on AuthRetryableFetchException {
      throw const AuthRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on AuthException catch (e) {
      throw AuthRepositoryException(_mapAuthException(e));
    } on SocketException {
      throw const AuthRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on TimeoutException {
      throw const AuthRepositoryException(
        'Koneksi ke server terlalu lama. Silakan coba lagi.',
      );
    } on Exception {
      throw const AuthRepositoryException(
        'Terjadi kesalahan saat mendaftar. Silakan coba lagi.',
      );
    }
  }

  /// Masuk ke akun pemilik kos terdaftar (`US04-AC2`).
  Future<OwnerProfile> signIn({
    required String email,
    required String password,
  }) async {
    final trimmedEmail = email.trim();

    if (trimmedEmail.isEmpty) {
      throw const AuthRepositoryException('Email wajib diisi.');
    }
    if (password.isEmpty) {
      throw const AuthRepositoryException('Password wajib diisi.');
    }

    try {
      return await _dataSource.signIn(
        email: trimmedEmail,
        password: password,
      );
    } on AuthRepositoryException {
      rethrow;
    } on AuthRetryableFetchException {
      throw const AuthRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on AuthException catch (e) {
      throw AuthRepositoryException(_mapAuthException(e));
    } on SocketException {
      throw const AuthRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on TimeoutException {
      throw const AuthRepositoryException(
        'Koneksi ke server terlalu lama. Silakan coba lagi.',
      );
    } on Exception {
      throw const AuthRepositoryException(
        'Terjadi kesalahan saat masuk. Silakan coba lagi.',
      );
    }
  }

  /// Keluar dari sesi pemilik kos aktif (`US04-AC2`).
  Future<void> signOut() async {
    try {
      await _dataSource.signOut();
    } on AuthRetryableFetchException {
      throw const AuthRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on AuthException {
      throw const AuthRepositoryException(
        'Gagal keluar dari akun. Silakan coba lagi.',
      );
    } on SocketException {
      throw const AuthRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on TimeoutException {
      throw const AuthRepositoryException(
        'Koneksi ke server terlalu lama. Silakan coba lagi.',
      );
    } on Exception {
      throw const AuthRepositoryException(
        'Terjadi kesalahan saat keluar. Silakan coba lagi.',
      );
    }
  }

  String _mapAuthException(AuthException error) {
    final msg = error.message.toLowerCase();
    if (msg.contains('invalid login credentials')) {
      return 'Email atau password salah.';
    }
    if (msg.contains('user already registered') ||
        msg.contains('already exists') ||
        msg.contains('email already')) {
      return 'Email sudah terdaftar. Silakan gunakan email lain atau masuk.';
    }
    if (msg.contains('invalid email') ||
        msg.contains('unable to validate email')) {
      return 'Format email tidak valid.';
    }
    if (msg.contains('password') &&
        (msg.contains('short') ||
            msg.contains('least') ||
            msg.contains('weak'))) {
      return 'Password terlalu pendek. Minimal 6 karakter.';
    }
    if (msg.contains('network') ||
        msg.contains('socket') ||
        msg.contains('connection') ||
        msg.contains('failed host lookup')) {
      return 'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.';
    }
    return 'Autentikasi gagal. Silakan periksa data lalu coba lagi.';
  }
}
