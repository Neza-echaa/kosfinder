import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/auth_screen.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:kosfinder/screens/my_kos_screen.dart';
import 'package:provider/provider.dart';

class _EmptyKosDataSource implements KosDataSource {
  @override
  Future<List<Map<String, dynamic>>> fetchPublicKosRows() async => const [];

  @override
  Future<Map<String, dynamic>?> fetchKosRowById(String id) async => null;
}

class _FakeAuthDataSource implements AuthDataSource {
  _FakeAuthDataSource({this.currentOwner, this.signOutError});

  OwnerProfile? currentOwner;
  Exception? signOutError;

  @override
  OwnerProfile? getCurrentOwner() => currentOwner;

  @override
  Future<OwnerProfile> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    currentOwner = OwnerProfile(id: 'owner-new', name: name);
    return currentOwner!;
  }

  @override
  Future<OwnerProfile> signIn({
    required String email,
    required String password,
  }) async {
    currentOwner = const OwnerProfile(id: 'owner-1', name: 'Ibu Sari');
    return currentOwner!;
  }

  @override
  Future<void> signOut() async {
    if (signOutError != null) throw signOutError!;
    currentOwner = null;
  }
}

void main() {
  testWidgets('MyKosScreen memproteksi akses bila pemilik belum login', (
    tester,
  ) async {
    final authProvider = AuthProvider(
      repository: AuthRepository(dataSource: _FakeAuthDataSource()),
    );

    await tester.pumpWidget(
      ChangeNotifierProvider.value(
        value: authProvider,
        child: const MaterialApp(
          home: MyKosScreen(),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(
      find.text('Silakan masuk terlebih dahulu untuk mengakses Kos Saya.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Masuk Pemilik'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
  });

  testWidgets(
    'US04-AC2 alur lengkap: login ke Kos Saya, Logout kembali ke KosListScreen, lalu ikon Pemilik membuka AuthScreen lagi',
    (tester) async {
      final fakeAuth = _FakeAuthDataSource();
      await tester.pumpWidget(
        MyApp(
          kosRepository: KosRepository(dataSource: _EmptyKosDataSource()),
          authRepository: AuthRepository(dataSource: fakeAuth),
        ),
      );
      await tester.pumpAndSettle();

      // Belum login -> ikon Pemilik membuka AuthScreen
      await tester.tap(find.byTooltip('Pemilik'));
      await tester.pumpAndSettle();
      expect(find.byType(AuthScreen), findsOneWidget);

      await tester.enterText(
        find.widgetWithText(TextFormField, 'Email'),
        'sari@example.com',
      );
      await tester.enterText(
        find.widgetWithText(TextFormField, 'Password'),
        'password123',
      );
      await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
      await tester.pumpAndSettle();

      // Masuk sukses -> diarahkan ke MyKosScreen
      expect(find.byType(MyKosScreen), findsOneWidget);
      expect(find.text('Halo, Ibu Sari'), findsOneWidget);

      // Logout -> kembali ke KosListScreen & sesi berakhir
      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();

      expect(find.byType(KosListScreen), findsOneWidget);
      expect(fakeAuth.currentOwner, isNull);
      expect(find.text('Berhasil keluar dari akun.'), findsOneWidget);

      // Ikon Pemilik kembali membuka AuthScreen
      await tester.tap(find.byTooltip('Pemilik'));
      await tester.pumpAndSettle();
      expect(find.byType(AuthScreen), findsOneWidget);
    },
  );

  testWidgets(
    'Saat sudah login ikon di KosListScreen membuka Kos Saya dan gagal logout offline tidak crash',
    (tester) async {
      final fakeAuth = _FakeAuthDataSource(
        currentOwner: const OwnerProfile(id: 'owner-1', name: 'Ibu Sari'),
        signOutError: const SocketException('Offline'),
      );

      await tester.pumpWidget(
        MyApp(
          kosRepository: KosRepository(dataSource: _EmptyKosDataSource()),
          authRepository: AuthRepository(dataSource: fakeAuth),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Kos Saya'));
      await tester.pumpAndSettle();

      expect(find.byType(MyKosScreen), findsOneWidget);
      expect(find.text('Halo, Ibu Sari'), findsOneWidget);

      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();

      expect(find.byType(MyKosScreen), findsOneWidget);
      expect(
        find.text(
          'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
        ),
        findsOneWidget,
      );
    },
  );
}
