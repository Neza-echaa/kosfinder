import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/screens/kos_detail_screen.dart';
import 'package:provider/provider.dart';

class _FakeKosDataSource implements KosDataSource {
  _FakeKosDataSource({
    this.rows = const [],
    this.rowById,
    this.detailError,
  });

  List<Map<String, dynamic>> rows;
  Map<String, dynamic>? rowById;
  Exception? detailError;

  @override
  Future<List<Map<String, dynamic>>> fetchPublicKosRows() async => rows;

  @override
  Future<Map<String, dynamic>?> fetchKosRowById(String id) async {
    if (detailError != null) throw detailError!;
    return rowById;
  }
}

Map<String, dynamic> _sampleKosRow({
  String id = 'kos-1',
  String name = 'Kos Melati',
  int availableRooms = 2,
  List<String> facilities = const ['WiFi', 'AC'],
  String? ownerName = 'Ibu Sari',
}) {
  return {
    'id': id,
    'owner_id': 'owner-1',
    'name': name,
    'area': 'Singaraja',
    'address': 'Jl. Ahmad Yani No. 10, Singaraja',
    'monthly_price': 750000,
    'type': 'Putri',
    'facilities': facilities,
    'description': 'Kos bersih dan dekat kampus.',
    'contact_phone': '081234567890',
    'available_rooms': availableRooms,
    if (ownerName != null) 'profiles': {'name': ownerName},
  };
}

Widget _wrapDetail(KosDataSource dataSource, {String kosId = 'kos-1'}) {
  return ChangeNotifierProvider(
    create: (_) => KosProvider(repository: KosRepository(dataSource: dataSource)),
    child: MaterialApp(
      home: KosDetailScreen(kosId: kosId),
    ),
  );
}

void main() {
  testWidgets(
    'US03-AC1 menampilkan info lengkap kos, nama pemilik, dan tombol Salin nomor',
    (tester) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            final args = call.arguments as Map<dynamic, dynamic>;
            copiedText = args['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(() {
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        );
      });

      final dataSource = _FakeKosDataSource(
        rowById: _sampleKosRow(availableRooms: 0),
      );

      await tester.pumpWidget(_wrapDetail(dataSource));
      await tester.pumpAndSettle();

      expect(find.text('Detail Kos'), findsOneWidget);
      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Penuh'), findsOneWidget);
      expect(find.text('Rp750.000/bulan'), findsOneWidget);
      expect(find.text('Kos Putri'), findsOneWidget);
      expect(find.text('Singaraja'), findsOneWidget);
      expect(find.text('0 kamar tersedia'), findsOneWidget);
      expect(find.text('Jl. Ahmad Yani No. 10, Singaraja'), findsOneWidget);
      expect(find.text('WiFi'), findsOneWidget);
      expect(find.text('AC'), findsOneWidget);
      expect(find.text('Kos bersih dan dekat kampus.'), findsOneWidget);
      expect(find.byIcon(Icons.home_rounded), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Salin'), 300);
      expect(find.text('Ibu Sari'), findsOneWidget);
      expect(find.text('081234567890'), findsOneWidget);

      await tester.tap(find.text('Salin'));
      await tester.pumpAndSettle();

      expect(copiedText, '081234567890');
      expect(find.text('Nomor kontak disalin'), findsOneWidget);
    },
  );

  testWidgets('US03-AC1 menampilkan teks fallback saat fasilitas kosong', (
    tester,
  ) async {
    final dataSource = _FakeKosDataSource(
      rowById: _sampleKosRow(facilities: const []),
    );

    await tester.pumpWidget(_wrapDetail(dataSource));
    await tester.pumpAndSettle();

    expect(find.text('Tidak ada fasilitas tambahan'), findsOneWidget);
  });

  testWidgets(
    'US03-AC2 menampilkan pesan error ramah dan tombol Coba Lagi yang dapat memulihkan detail',
    (tester) async {
      final dataSource = _FakeKosDataSource(
        detailError: const SocketException('No internet'),
      );

      await tester.pumpWidget(_wrapDetail(dataSource));
      await tester.pumpAndSettle();

      expect(
        find.text(
          'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
        ),
        findsOneWidget,
      );
      expect(find.text('Coba Lagi'), findsOneWidget);

      dataSource.detailError = null;
      dataSource.rowById = _sampleKosRow();

      await tester.tap(find.text('Coba Lagi'));
      await tester.pumpAndSettle();

      expect(find.text('Kos Melati'), findsOneWidget);
    },
  );

  testWidgets(
    'US03-AC3 menampilkan pesan tidak ditemukan bila kos sudah dihapus',
    (tester) async {
      final dataSource = _FakeKosDataSource(rowById: null);

      await tester.pumpWidget(_wrapDetail(dataSource, kosId: 'kos-hilang'));
      await tester.pumpAndSettle();

      expect(
        find.text('Data kos tidak ditemukan atau sudah dihapus'),
        findsOneWidget,
      );
      expect(find.text('Kembali'), findsOneWidget);
    },
  );

  testWidgets('Navigasi dari KosListScreen ke KosDetailScreen berjalan', (
    tester,
  ) async {
    final row = _sampleKosRow();
    final dataSource = _FakeKosDataSource(rows: [row], rowById: row);

    await tester.pumpWidget(
      MyApp(kosRepository: KosRepository(dataSource: dataSource)),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Kos Melati'));
    await tester.pumpAndSettle();

    expect(find.text('Detail Kos'), findsOneWidget);
    expect(find.text('Jl. Ahmad Yani No. 10, Singaraja'), findsOneWidget);
  });
}
