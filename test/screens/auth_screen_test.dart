import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/providers/my_kos_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/auth_screen.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _EmptyKosDataSource implements KosDataSource, OwnerKosDataSource {
  @override
  Future<List<Map<String, dynamic>>> fetchPublicKosRows() async => const [];

  @override
  Future<Map<String, dynamic>?> fetchKosRowById(String id) async => null;

  @override
  Future<List<Map<String, dynamic>>> fetchMyKosRows(String ownerId) async =>
      const [];

  @override
  Future<Map<String, dynamic>> insertKosRow(
    Map<String, dynamic> payload,
  ) async =>
      payload;

  @override
  Future<Map<String, dynamic>?> updateKosRow(
    String id,
    Map<String, dynamic> payload,
  ) async =>
      null;

  @override
  Future<Map<String, dynamic>?> deleteKosRow(String id) async => null;
}

class _FakeAuthDataSource implements AuthDataSource {
  _FakeAuthDataSource({this.error});

  Exception? error;
  OwnerProfile? currentOwner;

  @override
  OwnerProfile? getCurrentOwner() => currentOwner;

  @override
  Future<OwnerProfile> signUp({
    required String name,
    required String email,
    required String password,
  }) async {
    if (error != null) throw error!;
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
    currentOwner = null;
  }
}

Widget _wrapWithHost(AuthDataSource authDataSource) {
  final emptyKos = _EmptyKosDataSource();
  final kosRepo = KosRepository(dataSource: emptyKos, ownerDataSource: emptyKos);
  return MultiProvider(
    providers: [
      ChangeNotifierProvider(
        create: (_) => AuthProvider(
          repository: AuthRepository(dataSource: authDataSource),
        ),
      ),
      ChangeNotifierProvider(
        create: (_) => KosProvider(repository: kosRepo),
      ),
      ChangeNotifierProvider(
        create: (_) => MyKosProvider(repository: kosRepo),
      ),
    ],
    child: MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const AuthScreen()),
                );
              },
              child: const Text('Buka Auth'),
            ),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('Ikon Pemilik di KosListScreen membuka AuthScreen', (
    tester,
  ) async {
    await tester.pumpWidget(
      MyApp(
        kosRepository: KosRepository(dataSource: _EmptyKosDataSource()),
        authRepository: AuthRepository(dataSource: _FakeAuthDataSource()),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Pemilik'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsOneWidget);
    expect(find.text('Masuk Pemilik'), findsOneWidget);
  });

  testWidgets('Validasi form mode Masuk dan Daftar menolak input kosong/tidak valid', (
    tester,
  ) async {
    await tester.pumpWidget(_wrapWithHost(_FakeAuthDataSource()));
    await tester.tap(find.text('Buka Auth'));
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email wajib diisi'), findsOneWidget);
    expect(find.text('Password wajib diisi'), findsOneWidget);

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Daftar Pemilik'), findsOneWidget);
    expect(find.text('Nama Pemilik'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'bukan-email',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      '123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();

    expect(find.text('Nama pemilik wajib diisi'), findsOneWidget);
    expect(find.text('Format email tidak valid'), findsOneWidget);
    expect(find.text('Password minimal 6 karakter'), findsOneWidget);
  });

  testWidgets('US04-AC1 daftar akun baru berhasil lalu menutup AuthScreen', (
    tester,
  ) async {
    final fakeAuth = _FakeAuthDataSource();
    await tester.pumpWidget(_wrapWithHost(fakeAuth));
    await tester.tap(find.text('Buka Auth'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Daftar'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Nama Pemilik'),
      'Bu Dewi',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'dewi@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'password123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Daftar'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsNothing);
    expect(fakeAuth.currentOwner?.name, 'Bu Dewi');
    expect(
      find.text('Akun berhasil dibuat. Selamat datang, Bu Dewi!'),
      findsOneWidget,
    );
  });

  testWidgets('US04-AC2 & US04-AC3 masuk berhasil, kredensial salah, dan offline', (
    tester,
  ) async {
    final fakeAuth = _FakeAuthDataSource(
      error: const AuthException('Invalid login credentials'),
    );
    await tester.pumpWidget(_wrapWithHost(fakeAuth));
    await tester.tap(find.text('Buka Auth'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Email'),
      'sari@example.com',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'Password'),
      'salah123',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.text('Email atau password salah.'), findsOneWidget);
    expect(find.byType(AuthScreen), findsOneWidget);

    fakeAuth.error = const SocketException('No internet');
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(
      find.text(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      ),
      findsOneWidget,
    );
    expect(find.byType(AuthScreen), findsOneWidget);

    fakeAuth.error = null;
    await tester.tap(find.widgetWithText(FilledButton, 'Masuk'));
    await tester.pumpAndSettle();

    expect(find.byType(AuthScreen), findsNothing);
    expect(fakeAuth.currentOwner?.name, 'Ibu Sari');
  });
}
