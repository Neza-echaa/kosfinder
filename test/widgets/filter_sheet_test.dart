import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/main.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:kosfinder/widgets/filter_sheet.dart';

class _FakeKosDataSource implements KosDataSource {
  _FakeKosDataSource({this.rows = const []});

  final List<Map<String, dynamic>> rows;

  @override
  Future<List<Map<String, dynamic>>> fetchPublicKosRows() async => rows;

  @override
  Future<Map<String, dynamic>?> fetchKosRowById(String id) async => null;
}

List<Map<String, dynamic>> _sampleRows() {
  return [
    {
      'id': 'kos-1',
      'owner_id': 'owner-1',
      'name': 'Kos Melati',
      'area': 'Singaraja',
      'address': 'Jl. Ahmad Yani No. 10',
      'monthly_price': 600000,
      'type': 'Putri',
      'facilities': ['WiFi', 'Parkir Motor'],
      'description': 'Dekat kampus.',
      'contact_phone': '081234567890',
      'available_rooms': 2,
      'profiles': {'name': 'Ibu Sari'},
    },
    {
      'id': 'kos-2',
      'owner_id': 'owner-2',
      'name': 'Kos Anggrek',
      'area': 'Banyuasri',
      'address': 'Jl. Gajah Mada No. 5',
      'monthly_price': 900000,
      'type': 'Campur',
      'facilities': ['WiFi', 'AC', 'Kamar Mandi Dalam'],
      'description': 'Nyaman.',
      'contact_phone': '081234567891',
      'available_rooms': 1,
      'profiles': {'name': 'Pak Budi'},
    },
    {
      'id': 'kos-3',
      'owner_id': 'owner-3',
      'name': 'Wisma Dahlia',
      'area': 'Panji',
      'address': 'Jl. Udayana No. 22',
      'monthly_price': 1200000,
      'type': 'Putra',
      'facilities': ['WiFi', 'AC', 'Dapur'],
      'description': 'Parkir luas.',
      'contact_phone': '081234567892',
      'available_rooms': 0,
      'profiles': {'name': 'Bu Dewi'},
    },
  ];
}

void main() {
  group('FilterSheet', () {
    testWidgets('menampilkan 6 chip fasilitas dan validasi harga 0', (
      tester,
    ) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: FilterSheet(),
          ),
        ),
      );

      for (final facility in kKosFacilities) {
        expect(find.widgetWithText(FilterChip, facility), findsOneWidget);
      }

      await tester.enterText(find.byType(TextField), '0');
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(
        find.text('Harga maksimal harus berupa angka lebih dari 0'),
        findsOneWidget,
      );
    });
  });

  group('KosListScreen pencarian dan filter (US02)', () {
    testWidgets('US02-AC1 pencarian case-insensitive dan tombol hapus teks', (
      tester,
    ) async {
      await tester.pumpWidget(
        MyApp(
          kosRepository: KosRepository(
            dataSource: _FakeKosDataSource(rows: _sampleRows()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'bAnYuAsRi');
      await tester.pumpAndSettle();

      expect(find.text('Kos Anggrek'), findsOneWidget);
      expect(find.text('Kos Melati'), findsNothing);
      expect(find.text('Wisma Dahlia'), findsNothing);

      await tester.tap(find.byTooltip('Hapus pencarian'));
      await tester.pumpAndSettle();

      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Kos Anggrek'), findsOneWidget);
      expect(find.text('Wisma Dahlia'), findsOneWidget);
    });

    testWidgets(
      'US02-AC2 & US02-AC3 filter harga maks + fasilitas DAN, hasil kosong, dan reset',
      (tester) async {
        await tester.pumpWidget(
          MyApp(
            kosRepository: KosRepository(
              dataSource: _FakeKosDataSource(rows: _sampleRows()),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byTooltip('Filter'));
        await tester.pumpAndSettle();

        await tester.enterText(
          find.descendant(
            of: find.byType(FilterSheet),
            matching: find.byType(TextField),
          ),
          '900000',
        );
        await tester.tap(find.widgetWithText(FilterChip, 'WiFi'));
        await tester.tap(find.widgetWithText(FilterChip, 'AC'));
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();

        expect(find.text('Kos Anggrek'), findsOneWidget);
        expect(find.text('Kos Melati'), findsNothing);
        expect(find.text('Wisma Dahlia'), findsNothing);
        expect(find.text('Maks Rp900.000'), findsOneWidget);

        // Tambah fasilitas yang membuat hasil kosong
        await tester.tap(find.byTooltip('Filter'));
        await tester.pumpAndSettle();
        await tester.tap(find.widgetWithText(FilterChip, 'Dapur'));
        await tester.tap(find.text('Terapkan'));
        await tester.pumpAndSettle();

        expect(find.text('Belum ada kos ditemukan'), findsOneWidget);

        // Reset dari empty state mengembalikan semua daftar
        await tester.tap(find.widgetWithText(OutlinedButton, 'Reset Filter'));
        await tester.pumpAndSettle();

        expect(find.text('Kos Melati'), findsOneWidget);
        expect(find.text('Kos Anggrek'), findsOneWidget);
        expect(find.text('Wisma Dahlia'), findsOneWidget);
      },
    );

    testWidgets('tombol Reset di FilterSheet menghapus filter harga dan fasilitas', (
      tester,
    ) async {
      await tester.pumpWidget(
        MyApp(
          kosRepository: KosRepository(
            dataSource: _FakeKosDataSource(rows: _sampleRows()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.widgetWithText(FilterChip, 'AC'));
      await tester.tap(find.text('Terapkan'));
      await tester.pumpAndSettle();

      expect(find.text('Kos Melati'), findsNothing);

      await tester.tap(find.byTooltip('Filter'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Reset'));
      await tester.pumpAndSettle();

      expect(find.text('Kos Melati'), findsOneWidget);
      expect(find.text('Kos Anggrek'), findsOneWidget);
      expect(find.text('Wisma Dahlia'), findsOneWidget);
    });
  });
}
