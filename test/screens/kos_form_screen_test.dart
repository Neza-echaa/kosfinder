import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/my_kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_form_screen.dart';
import 'package:provider/provider.dart';

class _FakeOwnerKosDataSource implements OwnerKosDataSource {
  _FakeOwnerKosDataSource({this.error});

  Exception? error;
  Map<String, dynamic>? lastInsertedPayload;
  Map<String, dynamic>? lastUpdatedPayload;
  String? lastUpdatedId;

  @override
  Future<List<Map<String, dynamic>>> fetchMyKosRows(String ownerId) async =>
      const [];

  @override
  Future<Map<String, dynamic>> insertKosRow(
    Map<String, dynamic> payload,
  ) async {
    if (error != null) throw error!;
    lastInsertedPayload = payload;
    return {
      'id': 'kos-new',
      'owner_id': 'owner-1',
      ...payload,
      'profiles': {'name': 'Ibu Sari'},
    };
  }

  @override
  Future<Map<String, dynamic>?> updateKosRow(
    String id,
    Map<String, dynamic> payload,
  ) async {
    if (error != null) throw error!;
    lastUpdatedId = id;
    lastUpdatedPayload = payload;
    return {
      'id': id,
      'owner_id': 'owner-1',
      ...payload,
      'profiles': {'name': 'Ibu Sari'},
    };
  }

  @override
  Future<Map<String, dynamic>?> deleteKosRow(String id) async => {'id': id};
}

Widget _wrapWithHost(
  _FakeOwnerKosDataSource fake, {
  Kos? existingKos,
  ValueChanged<Kos?>? onResult,
}) {
  final provider = MyKosProvider(
    repository: KosRepository(ownerDataSource: fake),
  );
  return ChangeNotifierProvider.value(
    value: provider,
    child: MaterialApp(
      home: Builder(
        builder: (context) => Scaffold(
          body: Center(
            child: ElevatedButton(
              onPressed: () async {
                final result = await Navigator.of(context).push<Kos?>(
                  MaterialPageRoute(
                    builder: (_) => KosFormScreen(existingKos: existingKos),
                  ),
                );
                onResult?.call(result);
              },
              child: const Text('Buka Form'),
            ),
          ),
        ),
      ),
    ),
  );
}

Kos _sampleKos() {
  return const Kos(
    id: 'kos-1',
    ownerId: 'owner-1',
    name: 'Kos Melati',
    area: 'Singaraja',
    address: 'Jl. Ahmad Yani No. 10',
    monthlyPrice: 750000,
    type: 'Putri',
    facilities: ['WiFi', 'AC'],
    description: 'Kos bersih dan tenang.',
    contactPhone: '081234567890',
    availableRooms: 2,
    ownerName: 'Ibu Sari',
  );
}

Future<void> _tapVisible(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle();
  await tester.tap(finder);
  await tester.pumpAndSettle();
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

Future<void> _fillValidAddForm(WidgetTester tester) async {
  await _enterVisible(
    tester,
    find.widgetWithText(TextFormField, 'Nama Kos'),
    'Kos Anggrek',
  );
  await _enterVisible(
    tester,
    find.widgetWithText(TextFormField, 'Area'),
    'Banyuasri',
  );
  await _enterVisible(
    tester,
    find.widgetWithText(TextFormField, 'Alamat Lengkap'),
    'Jl. Gajah Mada No. 5',
  );
  await _enterVisible(
    tester,
    find.widgetWithText(TextFormField, 'Harga Bulanan'),
    '850000',
  );

  await _tapVisible(tester, find.byType(DropdownButtonFormField<String>));
  await tester.tap(find.text('Campur').last);
  await tester.pumpAndSettle();

  await _enterVisible(
    tester,
    find.widgetWithText(TextFormField, 'Deskripsi Singkat'),
    'Dekat kampus dan minimarket.',
  );
  await _enterVisible(
    tester,
    find.widgetWithText(TextFormField, 'Nomor Kontak WA/Telepon'),
    '081234567899',
  );
  await _enterVisible(
    tester,
    find.widgetWithText(TextFormField, 'Sisa Kamar'),
    '3',
  );
}

void main() {
  testWidgets(
    'US05-AC2 menolak field wajib kosong dan menampilkan semua pesan validasi',
    (tester) async {
      final fake = _FakeOwnerKosDataSource();
      await tester.pumpWidget(_wrapWithHost(fake));
      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      await _tapVisible(tester, find.text('Simpan Kos'));

      expect(fake.lastInsertedPayload, isNull);
      expect(find.text('Nama kos wajib diisi'), findsOneWidget);
      expect(find.text('Area wajib diisi'), findsOneWidget);
      expect(find.text('Alamat lengkap wajib diisi'), findsOneWidget);
      expect(find.text('Harga bulanan wajib diisi'), findsOneWidget);
      expect(find.text('Tipe kos wajib dipilih'), findsOneWidget);
      expect(find.text('Deskripsi singkat wajib diisi'), findsOneWidget);
      expect(find.text('Nomor kontak WA/telepon wajib diisi'), findsOneWidget);
      expect(find.text('Sisa kamar wajib diisi'), findsOneWidget);
    },
  );

  testWidgets(
    'US05-AC2 validasi harga <= 0/non-integer, kontak non-angka/< 9 digit, dan sisa kamar < 0',
    (tester) async {
      final fake = _FakeOwnerKosDataSource();
      await tester.pumpWidget(_wrapWithHost(fake));
      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Harga Bulanan'),
        '0',
      );
      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Nomor Kontak WA/Telepon'),
        '0812abc',
      );
      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Sisa Kamar'),
        '-1',
      );

      await _tapVisible(tester, find.text('Simpan Kos'));

      expect(find.text('Harga bulanan harus lebih dari 0'), findsOneWidget);
      expect(find.text('Nomor kontak hanya boleh berisi angka'), findsOneWidget);
      expect(find.text('Sisa kamar tidak boleh kurang dari 0'), findsOneWidget);
      expect(fake.lastInsertedPayload, isNull);

      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Harga Bulanan'),
        '500.5',
      );
      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Nomor Kontak WA/Telepon'),
        '081234',
      );
      await _tapVisible(tester, find.text('Simpan Kos'));

      expect(find.text('Harga bulanan harus berupa angka bulat'), findsOneWidget);
      expect(find.text('Nomor kontak minimal 9 digit'), findsOneWidget);
      expect(fake.lastInsertedPayload, isNull);
    },
  );

  testWidgets(
    'US05-AC1 berhasil menyimpan kos baru dengan 0 fasilitas (opsional)',
    (tester) async {
      final fake = _FakeOwnerKosDataSource();
      Kos? savedResult;
      await tester.pumpWidget(
        _wrapWithHost(fake, onResult: (kos) => savedResult = kos),
      );
      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      await _fillValidAddForm(tester);
      await _tapVisible(tester, find.text('Simpan Kos'));

      expect(find.byType(KosFormScreen), findsNothing);
      expect(savedResult?.id, 'kos-new');
      expect(savedResult?.facilities, isEmpty);
      expect(fake.lastInsertedPayload?['name'], 'Kos Anggrek');
      expect(fake.lastInsertedPayload?['monthly_price'], 850000);
      expect(fake.lastInsertedPayload?['available_rooms'], 3);
      expect(find.text('Kos baru berhasil ditambahkan.'), findsOneWidget);
    },
  );

  testWidgets(
    'US05-AC3 gagal koneksi saat simpan menampilkan error ramah dan tombol Coba Lagi',
    (tester) async {
      final fake = _FakeOwnerKosDataSource(
        error: const SocketException('Offline'),
      );
      await tester.pumpWidget(_wrapWithHost(fake));
      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      await _fillValidAddForm(tester);
      await _tapVisible(tester, find.text('Simpan Kos'));

      await tester.ensureVisible(find.text('Coba Lagi'));
      await tester.pumpAndSettle();
      expect(
        find.text(
          'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
        ),
        findsOneWidget,
      );
      expect(find.byType(KosFormScreen), findsOneWidget);

      fake.error = null;
      await _tapVisible(tester, find.text('Coba Lagi'));

      expect(find.byType(KosFormScreen), findsNothing);
      expect(fake.lastInsertedPayload?['name'], 'Kos Anggrek');
    },
  );

  testWidgets(
    'US06-AC1 & US06-AC3 mode Edit mengisi data lama, menyimpan sisa kamar 0, dan mempertahankan fasilitas',
    (tester) async {
      final fake = _FakeOwnerKosDataSource();
      Kos? updatedResult;
      await tester.pumpWidget(
        _wrapWithHost(
          fake,
          existingKos: _sampleKos(),
          onResult: (kos) => updatedResult = kos,
        ),
      );
      await tester.tap(find.text('Buka Form'));
      await tester.pumpAndSettle();

      expect(find.text('Edit Kos'), findsOneWidget);
      expect(find.text('Kos Melati'), findsOneWidget);

      await _enterVisible(
        tester,
        find.widgetWithText(TextFormField, 'Sisa Kamar'),
        '0',
      );
      await _tapVisible(tester, find.text('Simpan Perubahan'));

      expect(find.byType(KosFormScreen), findsNothing);
      expect(fake.lastUpdatedId, 'kos-1');
      expect(fake.lastUpdatedPayload?['available_rooms'], 0);
      expect(fake.lastUpdatedPayload?['facilities'], ['WiFi', 'AC']);
      expect(updatedResult?.isFull, isTrue);
      expect(find.text('Perubahan kos berhasil disimpan.'), findsOneWidget);
    },
  );
}
