import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/providers/auth_provider.dart';
import 'package:kosfinder/repositories/auth_repository.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/auth_screen.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
import 'package:kosfinder/screens/kos_list_screen.dart';
import 'package:kosfinder/screens/my_kos_screen.dart';
import 'package:provider/provider.dart';

class _InMemoryKosDataSource implements KosDataSource, OwnerKosDataSource {
  _InMemoryKosDataSource({List<Map<String, dynamic>>? initialRows})
      : rows = List<Map<String, dynamic>>.from(initialRows ?? const []);

  final List<Map<String, dynamic>> rows;
  Exception? updateError;
  Exception? deleteError;
  int _nextId = 1;

  @override
  Future<List<Map<String, dynamic>>> fetchPublicKosRows() async =>
      List<Map<String, dynamic>>.from(rows);

  @override
  Future<Map<String, dynamic>?> fetchKosRowById(String id) async {
    for (final row in rows) {
      if (row['id'] == id) return row;
    }
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMyKosRows(String ownerId) async =>
      rows.where((row) => row['owner_id'] == ownerId).toList();

  @override
  Future<Map<String, dynamic>> insertKosRow(
    Map<String, dynamic> payload,
  ) async {
    final created = {
      'id': 'kos-new-${_nextId++}',
      'owner_id': 'owner-1',
      ...payload,
      'profiles': {'name': 'Ibu Sari'},
    };
    rows.insert(0, created);
    return created;
  }

  @override
  Future<Map<String, dynamic>?> updateKosRow(
    String id,
    Map<String, dynamic> payload,
  ) async {
    if (updateError != null) throw updateError!;
    final index = rows.indexWhere((row) => row['id'] == id);
    if (index == -1) return null;
    final updated = {
      ...rows[index],
      ...payload,
    };
    rows[index] = updated;
    return updated;
  }

  @override
  Future<Map<String, dynamic>?> deleteKosRow(String id) async {
    if (deleteError != null) throw deleteError!;
    final index = rows.indexWhere((row) => row['id'] == id);
    if (index == -1) return null;
    rows.removeAt(index);
    return {'id': id};
  }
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

Map<String, dynamic> _sampleRow({
  String id = 'kos-1',
  String ownerId = 'owner-1',
  String name = 'Kos Melati',
  int availableRooms = 2,
}) {
  return {
    'id': id,
    'owner_id': ownerId,
    'name': name,
    'area': 'Singaraja',
    'address': 'Jl. Ahmad Yani No. 10',
    'monthly_price': 750000,
    'type': 'Putri',
    'facilities': ['WiFi'],
    'description': 'Nyaman dan dekat kampus.',
    'contact_phone': '081234567890',
    'available_rooms': availableRooms,
    'profiles': {'name': 'Ibu Sari'},
  };
}

Future<void> _enterVisible(
  WidgetTester tester,
  Finder finder,
  String text,
) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.enterText(finder, text);
  await tester.pumpAndSettle();
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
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
          kosRepository: KosRepository(dataSource: _InMemoryKosDataSource()),
          authRepository: AuthRepository(dataSource: fakeAuth),
        ),
      );
      await tester.pumpAndSettle();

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

      expect(find.byType(MyKosScreen), findsOneWidget);
      expect(find.text('Halo, Ibu Sari'), findsOneWidget);

      await tester.tap(find.byTooltip('Keluar'));
      await tester.pumpAndSettle();

      expect(find.byType(KosListScreen), findsOneWidget);
      expect(fakeAuth.currentOwner, isNull);
      expect(find.text('Berhasil keluar dari akun.'), findsOneWidget);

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
          kosRepository: KosRepository(dataSource: _InMemoryKosDataSource()),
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

  testWidgets(
    'US05-AC1, US06-AC1, US07-AC1, US07-AC2: tambah, edit, batal hapus, hapus permanen, dan sinkron ke daftar publik',
    (tester) async {
      final ds = _InMemoryKosDataSource(initialRows: []);
      final fakeAuth = _FakeAuthDataSource(
        currentOwner: const OwnerProfile(id: 'owner-1', name: 'Ibu Sari'),
      );

      await tester.pumpWidget(
        MyApp(
          kosRepository: KosRepository(dataSource: ds, ownerDataSource: ds),
          authRepository: AuthRepository(dataSource: fakeAuth),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Kos Saya'));
      await tester.pumpAndSettle();

      expect(
        find.text('Belum ada kos. Ketuk Tambah Kos untuk mulai.'),
        findsOneWidget,
      );

      // Tambah kos baru
      await tester.tap(find.text('Tambah Kos'));
      await tester.pumpAndSettle();
      expect(find.byType(KosFormScreen), findsOneWidget);

      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Nama Kos'),
        'Kos Mawar Baru',
      );
      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Area'),
        'Panji',
      );
      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Alamat Lengkap'),
        'Jl. Udayana No. 1',
      );
      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Harga Bulanan'),
        '800000',
      );
      await _tapVisible(tester, find.byType(DropdownButtonFormField<String>));
      await tester.tap(find.text('Putri').last);
      await tester.pumpAndSettle();
      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Deskripsi Singkat'),
        'Bersih dan tenang.',
      );
      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Nomor Kontak WA/Telepon'),
        '081234567890',
      );
      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Sisa Kamar'),
        '2',
      );
      await _tapVisible(tester, find.text('Simpan Kos'));

      expect(find.byType(MyKosScreen), findsOneWidget);
      expect(find.text('Kos Mawar Baru'), findsOneWidget);
      expect(find.text('1 kos dikelola'), findsOneWidget);

      // Tunggu SnackBar tambah selesai agar tidak menutupi tombol di layar Edit
      await tester.pump(const Duration(seconds: 5));
      await tester.pumpAndSettle();

      // Edit sisa kamar -> 0 (Penuh)
      await _tapVisible(tester, find.text('Edit'));
      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Sisa Kamar'),
        '0',
      );
      await _tapVisible(tester, find.text('Simpan Perubahan'));

      expect(find.text('Penuh'), findsOneWidget);

      // Batal hapus (US07-AC2)
      await _tapVisible(tester, find.text('Hapus'));
      expect(find.text('Hapus Kos?'), findsOneWidget);
      await tester.tap(find.text('Batal'));
      await tester.pumpAndSettle();
      expect(find.text('Kos Mawar Baru'), findsOneWidget);

      // Kembali ke daftar publik -> pastikan perubahan sudah tampil
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Kos Mawar Baru'), findsOneWidget);
      expect(find.text('Penuh'), findsOneWidget);

      // Masuk kembali ke Kos Saya dan hapus permanen (US07-AC1)
      await tester.tap(find.byTooltip('Kos Saya'));
      await tester.pumpAndSettle();
      await _tapVisible(tester, find.text('Hapus'));
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Kos Mawar Baru'), findsNothing);
      expect(find.text('0 kos dikelola'), findsOneWidget);
      expect(ds.rows, isEmpty);

      // Kembali ke daftar publik -> kos sudah hilang
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Belum ada kos ditemukan'), findsOneWidget);
    },
  );

  testWidgets(
    'US07-AC3 gagal hapus saat offline menampilkan SnackBar error ramah dengan Coba Lagi',
    (tester) async {
      final ds = _InMemoryKosDataSource(initialRows: [_sampleRow()])
        ..deleteError = const SocketException('Offline');
      final fakeAuth = _FakeAuthDataSource(
        currentOwner: const OwnerProfile(id: 'owner-1', name: 'Ibu Sari'),
      );

      await tester.pumpWidget(
        MyApp(
          kosRepository: KosRepository(dataSource: ds, ownerDataSource: ds),
          authRepository: AuthRepository(dataSource: fakeAuth),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Kos Saya'));
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.text('Hapus'));
      await tester.tap(find.widgetWithText(FilledButton, 'Hapus'));
      await tester.pumpAndSettle();

      expect(find.text('Kos Melati'), findsOneWidget);
      expect(
        find.text(
          'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
        ),
        findsOneWidget,
      );
      expect(find.text('Coba Lagi'), findsOneWidget);
    },
  );

  testWidgets(
    'T18 kontrol cepat - / + sisa kamar menyinkronkan badge Penuh di Kos Saya, KosListScreen, dan KosDetailScreen',
    (tester) async {
      final ds = _InMemoryKosDataSource(
        initialRows: [_sampleRow(id: 'kos-1', name: 'Kos Melati', availableRooms: 1)],
      );
      final fakeAuth = _FakeAuthDataSource(
        currentOwner: const OwnerProfile(id: 'owner-1', name: 'Ibu Sari'),
      );

      await tester.pumpWidget(
        MyApp(
          kosRepository: KosRepository(dataSource: ds, ownerDataSource: ds),
          authRepository: AuthRepository(dataSource: fakeAuth),
        ),
      );
      await tester.pumpAndSettle();

      // Buka Kos Saya & turunkan sisa kamar 1 -> 0
      await tester.tap(find.byTooltip('Kos Saya'));
      await tester.pumpAndSettle();
      expect(find.text('Sisa 1 kamar'), findsOneWidget);
      expect(find.text('Penuh'), findsNothing);

      await _tapVisible(tester, find.byTooltip('Kurangi sisa kamar'));
      expect(find.text('Penuh'), findsOneWidget);
      expect(find.text('Kos "Kos Melati" ditandai Penuh.'), findsOneWidget);

      // Tombol - harus nonaktif saat sisa kamar sudah 0
      final minusButton = tester.widget<IconButton>(
        find.widgetWithIcon(IconButton, Icons.remove_circle_outline),
      );
      expect(minusButton.onPressed, isNull);

      // Kembali ke daftar publik -> pastikan badge Penuh tampil
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Penuh'), findsOneWidget);

      // Buka detail -> pastikan badge Penuh tampil
      await tester.tap(find.text('Kos Melati'));
      await tester.pumpAndSettle();
      expect(find.text('Penuh'), findsOneWidget);
      expect(find.text('0 kamar tersedia'), findsOneWidget);

      // Kembali ke daftar -> Kos Saya -> naikkan 0 -> 1
      await tester.pageBack();
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('Kos Saya'));
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.byTooltip('Tambah sisa kamar'));
      expect(find.text('Penuh'), findsNothing);
      expect(find.text('Sisa 1 kamar'), findsOneWidget);
      expect(
        find.text('Sisa kamar "Kos Melati" diperbarui menjadi 1.'),
        findsOneWidget,
      );

      // Kembali ke daftar & buka detail -> badge Penuh hilang
      await tester.pageBack();
      await tester.pumpAndSettle();
      expect(find.text('Penuh'), findsNothing);
      expect(find.text('Sisa 1 kamar'), findsOneWidget);

      await tester.tap(find.text('Kos Melati'));
      await tester.pumpAndSettle();
      expect(find.text('Penuh'), findsNothing);
      expect(find.text('1 kamar tersedia'), findsOneWidget);
    },
  );

  testWidgets(
    'T18 gagal update cepat sisa kamar saat offline menampilkan SnackBar error dan Coba Lagi',
    (tester) async {
      final ds = _InMemoryKosDataSource(
        initialRows: [_sampleRow(id: 'kos-1', name: 'Kos Melati', availableRooms: 2)],
      )..updateError = const SocketException('Offline');
      final fakeAuth = _FakeAuthDataSource(
        currentOwner: const OwnerProfile(id: 'owner-1', name: 'Ibu Sari'),
      );

      await tester.pumpWidget(
        MyApp(
          kosRepository: KosRepository(dataSource: ds, ownerDataSource: ds),
          authRepository: AuthRepository(dataSource: fakeAuth),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Kos Saya'));
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.byTooltip('Kurangi sisa kamar'));
      expect(find.text('Sisa 2 kamar'), findsOneWidget);
      expect(
        find.text(
          'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
        ),
        findsOneWidget,
      );
      expect(find.text('Coba Lagi'), findsOneWidget);

      // Pulihkan koneksi lalu ketuk Coba Lagi
      ds.updateError = null;
      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(find.text('Sisa 1 kamar'), findsOneWidget);
    },
  );
}
