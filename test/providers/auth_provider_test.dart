import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeAuthDataSource implements AuthDataSource {
  _FakeAuthDataSource({
    this.currentOwner,
    this.error,
  });

  OwnerProfile? currentOwner;
  Exception? error;
  String? lastSignUpName;
  String? lastSignUpEmail;
  bool signOutCalled = false;

  @override
  OwnerProfile? getCurrentOwner() => currentOwner;

  @override
  Future<OwnerProfile> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    if (error != null) throw error!;
    lastSignUpName = name;
    lastSignUpEmail = email;
    currentOwner = OwnerProfile(id: 'owner-new', name: name);
    return currentOwner!;
  }

  @override
  Future<OwnerProfile> signIn({
    required String email,
    required String password,
  }) async {
    if (error != null) throw error!;
    currentOwner = const OwnerProfile(id: 'owner-1', name: 'Ibu Sari');
    return currentOwner!;
  }

  @override
  Future<void> signOut() async {
    if (error != null) throw error!;
    signOutCalled = true;
    currentOwner = null;
  }
}

void main() {
  group('AuthProvider sesi awal', () {
    test('memuat profil pemilik aktif bila sesi tersedia', () {
      final provider = AuthProvider(
        repository: AuthRepository(
          dataSource: _FakeAuthDataSource(
            currentOwner: const OwnerProfile(id: 'owner-1', name: 'Ibu Sari'),
          ),
        ),
      );

      expect(provider.isAuthenticated, isTrue);
      expect(provider.currentOwner?.name, 'Ibu Sari');
    });

    test('loadSession menyinkronkan perubahan sesi aktif', () {
      final fake = _FakeAuthDataSource();
      final provider = AuthProvider(
        repository: AuthRepository(dataSource: fake),
      );

      expect(provider.isAuthenticated, isFalse);

      fake.currentOwner = const OwnerProfile(id: 'owner-2', name: 'Pak Budi');
      provider.loadSession();

      expect(provider.isAuthenticated, isTrue);
      expect(provider.currentOwner?.id, 'owner-2');
    });
  });

  group('AuthProvider.signUp (US04-AC1, US04-AC3)', () {
    test('berhasil mendaftar dan menyimpan profil pemilik', () async {
      final fake = _FakeAuthDataSource();
      final provider = AuthProvider(
        repository: AuthRepository(dataSource: fake),
      );

      final loadingStates = <bool>[];
      provider.addListener(() => loadingStates.add(provider.isLoading));

      final ok = await provider.signUp(
        name: '  Bu Dewi  ',
        email: '  dewi@example.com  ',
        password: 'password123',
      );

      expect(ok, isTrue);
      expect(loadingStates, [true, false]);
      expect(fake.lastSignUpName, 'Bu Dewi');
      expect(fake.lastSignUpEmail, 'dewi@example.com');
      expect(provider.isAuthenticated, isTrue);
      expect(provider.currentOwner?.name, 'Bu Dewi');
      expect(provider.hasError, isFalse);
    });

    test('menolak input tidak valid sebelum memanggil backend', () async {
      final provider = AuthProvider(
        repository: AuthRepository(dataSource: _FakeAuthDataSource()),
      );

      expect(
        await provider.signUp(
          name: '   ',
          email: 'dewi@example.com',
          password: 'password123',
        ),
        isFalse,
      );
      expect(provider.errorMessage, 'Nama pemilik wajib diisi.');

      expect(
        await provider.signUp(
          name: 'Bu Dewi',
          email: 'dewi@example.com',
          password: '123',
        ),
        isFalse,
      );
      expect(provider.errorMessage, contains('6 karakter'));
      expect(provider.isAuthenticated, isFalse);
    });

    test('memetakan email sudah terdaftar dan error jaringan ke pesan ramah', () async {
      final fake = _FakeAuthDataSource(
        error: const AuthException('User already registered'),
      );
      final provider = AuthProvider(
        repository: AuthRepository(dataSource: fake),
      );

      expect(
        await provider.signUp(
          name: 'Bu Dewi',
          email: 'dewi@example.com',
          password: 'password123',
        ),
        isFalse,
      );
      expect(provider.errorMessage, contains('Email sudah terdaftar'));
      expect(provider.isAuthenticated, isFalse);

      fake.error = const SocketException('No internet');
      expect(
        await provider.signUp(
          name: 'Bu Dewi',
          email: 'dewi@example.com',
          password: 'password123',
        ),
        isFalse,
      );
      expect(provider.errorMessage, contains('internet'));
    });
  });

  group('AuthProvider.signIn & signOut (US04-AC2, US04-AC3)', () {
    test('berhasil masuk lalu logout mengosongkan sesi', () async {
      final fake = _FakeAuthDataSource();
      final provider = AuthProvider(
        repository: AuthRepository(dataSource: fake),
      );

      final loggedIn = await provider.signIn(
        email: 'sari@example.com',
        password: 'password123',
      );
      expect(loggedIn, isTrue);
      expect(provider.isAuthenticated, isTrue);
      expect(provider.currentOwner?.name, 'Ibu Sari');

      final loggedOut = await provider.signOut();
      expect(loggedOut, isTrue);
      expect(fake.signOutCalled, isTrue);
      expect(provider.isAuthenticated, isFalse);
      expect(provider.currentOwner, isNull);
    });

    test('memetakan kredensial salah dan timeout saat masuk', () async {
      final fake = _FakeAuthDataSource(
        error: const AuthException('Invalid login credentials'),
      );
      final provider = AuthProvider(
        repository: AuthRepository(dataSource: fake),
      );

      expect(
        await provider.signIn(
          email: 'sari@example.com',
          password: 'salah',
        ),
        isFalse,
      );
      expect(provider.errorMessage, 'Email atau password salah.');
      expect(provider.isAuthenticated, isFalse);

      provider.clearError();
      expect(provider.errorMessage, isNull);

      fake.error = TimeoutException('timeout');
      expect(
        await provider.signIn(
          email: 'sari@example.com',
          password: 'password123',
        ),
        isFalse,
      );
      expect(provider.errorMessage, contains('terlalu lama'));
    });

    test('signOut gagal offline menampilkan pesan ramah tanpa crash', () async {
      final fake = _FakeAuthDataSource(
        currentOwner: const OwnerProfile(id: 'owner-1', name: 'Ibu Sari'),
        error: const SocketException('Offline'),
      );
      final provider = AuthProvider(
        repository: AuthRepository(dataSource: fake),
      );

      final ok = await provider.signOut();
      expect(ok, isFalse);
      expect(provider.errorMessage, contains('internet'));
      expect(provider.isAuthenticated, isTrue);
    });
  });
}
