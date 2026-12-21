import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _FakeKosDataSource implements KosDataSource {
  _FakeKosDataSource({
    this.rows = const [],
    this.error,
  });

  List<Map<String, dynamic>> rows;
  Exception? error;

  @override
  Future<List<Map<String, dynamic>>> fetchPublicKosRows() async {
    if (error != null) throw error!;
    return rows;
  }

  @override
  Future<Map<String, dynamic>?> fetchKosRowById(String id) async => null;
}

Map<String, dynamic> _sampleRow({
  required String id,
  required String name,
  required String area,
  required String type,
  required int price,
  required int availableRooms,
  List<String> facilities = const [],
}) {
  return {
    'id': id,
    'owner_id': 'owner-1',
    'name': name,
    'area': area,
    'address': 'Jl. Contoh No. 1',
    'monthly_price': price,
    'type': type,
    'facilities': facilities,
    'description': 'Kos nyaman dekat kampus.',
    'contact_phone': '081234567890',
    'available_rooms': availableRooms,
    'profiles': {'name': 'Ibu Sari'},
  };
}

void main() {
  testWidgets('US01-AC1 menampilkan daftar kos termasuk badge Penuh', (
    tester,
  ) async {
    final dataSource = _FakeKosDataSource(
      rows: [
        _sampleRow(
          id: 'kos-1',
          name: 'Kos Melati',
          area: 'Singaraja',
          type: 'Putri',
          price: 750000,
          availableRooms: 2,
          facilities: ['WiFi', 'AC'],
        ),
        _sampleRow(
          id: 'kos-2',
          name: 'Kos Mawar',
          area: 'Banyuasri',
          type: 'Campur',
          price: 500000,
          availableRooms: 0,
        ),
      ],
    );

    await tester.pumpWidget(
      MyApp(kosRepository: KosRepository(dataSource: dataSource)),
    );
    await tester.pumpAndSettle();

    expect(find.text('KosFinder'), findsOneWidget);
    expect(find.text('Kos Melati'), findsOneWidget);
    expect(find.text('Singaraja • Putri'), findsOneWidget);
    expect(find.text('Rp750.000/bulan'), findsOneWidget);
    expect(find.text('Sisa 2 kamar'), findsOneWidget);
    expect(find.text('WiFi'), findsOneWidget);
    expect(find.text('AC'), findsOneWidget);

    expect(find.text('Kos Mawar'), findsOneWidget);
    expect(find.text('Penuh'), findsOneWidget);
    expect(find.byIcon(Icons.home_rounded), findsNWidgets(2));
  });

  testWidgets('US01-AC2 menampilkan pesan kosong saat belum ada data kos', (
    tester,
  ) async {
    final dataSource = _FakeKosDataSource(rows: []);

    await tester.pumpWidget(
      MyApp(kosRepository: KosRepository(dataSource: dataSource)),
    );
    await tester.pumpAndSettle();

    expect(find.text('Belum ada kos ditemukan'), findsOneWidget);
  });

  testWidgets(
    'US01-AC3 menampilkan error ramah dan tombol Coba Lagi yang dapat memulihkan daftar',
    (tester) async {
      final dataSource = _FakeKosDataSource(
        error: const SocketException('No internet'),
      );

      await tester.pumpWidget(
        MyApp(kosRepository: KosRepository(dataSource: dataSource)),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
        ),
        findsOneWidget,
      );
      expect(find.text('Coba Lagi'), findsOneWidget);

      dataSource.error = null;
      dataSource.rows = [
        _sampleRow(
          id: 'kos-1',
          name: 'Kos Melati',
          area: 'Singaraja',
          type: 'Putri',
          price: 750000,
          availableRooms: 1,
        ),
      ];

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Kos Melati'), findsOneWidget);
    },
  );
}
