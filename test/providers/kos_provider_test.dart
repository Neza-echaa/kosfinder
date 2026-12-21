import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/providers/kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';

class _FakeKosDataSource implements KosDataSource {
  _FakeKosDataSource({
    this.rows = const [],
    this.rowById,
    this.error,
  });

  List<Map<String, dynamic>> rows;
  Map<String, dynamic>? rowById;
  Exception? error;

  @override
  Future<List<Map<String, dynamic>>> fetchPublicKosRows() async {
    if (error != null) throw error!;
    return rows;
  }

  @override
  Future<Map<String, dynamic>?> fetchKosRowById(String id) async {
    if (error != null) throw error!;
    return rowById;
  }
}

Map<String, dynamic> _sampleRow({
  String id = 'kos-1',
  String name = 'Kos Melati',
  int availableRooms = 2,
}) {
  return {
    'id': id,
    'owner_id': 'owner-1',
    'name': name,
    'area': 'Singaraja',
    'address': 'Jl. Ahmad Yani No. 10',
    'monthly_price': 750000,
    'type': 'Putri',
    'facilities': ['WiFi'],
    'description': 'Nyaman dan bersih.',
    'contact_phone': '081234567890',
    'available_rooms': availableRooms,
    'profiles': {'name': 'Ibu Sari'},
  };
}

void main() {
  group('KosProvider.loadPublicKos', () {
    test('beralih loading -> success dengan daftar kos termasuk yang penuh', () async {
      final provider = KosProvider(
        repository: KosRepository(
          dataSource: _FakeKosDataSource(
            rows: [
              _sampleRow(id: 'kos-1', name: 'Kos Melati', availableRooms: 2),
              _sampleRow(id: 'kos-2', name: 'Kos Mawar', availableRooms: 0),
            ],
          ),
        ),
      );

      final loadingStates = <bool>[];
      provider.addListener(() => loadingStates.add(provider.isLoading));

      await provider.loadPublicKos();

      expect(loadingStates, [true, false]);
      expect(provider.isLoading, isFalse);
      expect(provider.hasLoaded, isTrue);
      expect(provider.hasError, isFalse);
      expect(provider.isEmpty, isFalse);
      expect(provider.items, hasLength(2));
      expect(provider.items[1], isA<Kos>());
      expect(provider.items[1].isFull, isTrue);
    });

    test('menandai isEmpty saat daftar kos dari server kosong', () async {
      final provider = KosProvider(
        repository: KosRepository(dataSource: _FakeKosDataSource(rows: [])),
      );

      await provider.loadPublicKos();

      expect(provider.isLoading, isFalse);
      expect(provider.hasLoaded, isTrue);
      expect(provider.hasError, isFalse);
      expect(provider.isEmpty, isTrue);
      expect(provider.items, isEmpty);
    });

    test('menyimpan errorMessage ramah saat gagal koneksi', () async {
      final dataSource = _FakeKosDataSource(
        error: const KosRepositoryException(
          'Tidak dapat terhubung ke internet.',
        ),
      );
      final provider = KosProvider(
        repository: KosRepository(dataSource: dataSource),
      );

      await provider.loadPublicKos();

      expect(provider.isLoading, isFalse);
      expect(provider.hasError, isTrue);
      expect(provider.errorMessage, isNotNull);
      expect(provider.isEmpty, isFalse);
    });

    test('clear errorMessage saat Coba Lagi berhasil', () async {
      final dataSource = _FakeKosDataSource(
        error: const KosRepositoryException('Gagal koneksi.'),
      );
      final provider = KosProvider(
        repository: KosRepository(dataSource: dataSource),
      );

      await provider.loadPublicKos();
      expect(provider.hasError, isTrue);

      dataSource.error = null;
      dataSource.rows = [_sampleRow()];
      await provider.loadPublicKos();

      expect(provider.hasError, isFalse);
      expect(provider.errorMessage, isNull);
      expect(provider.items, hasLength(1));
    });
  });

  group('KosProvider.loadKosDetail', () {
    test('menyimpan selectedKos bila data ditemukan', () async {
      final provider = KosProvider(
        repository: KosRepository(
          dataSource: _FakeKosDataSource(rowById: _sampleRow()),
        ),
      );

      await provider.loadKosDetail('kos-1');

      expect(provider.isLoadingDetail, isFalse);
      expect(provider.isDetailNotFound, isFalse);
      expect(provider.detailErrorMessage, isNull);
      expect(provider.selectedKos?.id, 'kos-1');
      expect(provider.selectedKos?.ownerName, 'Ibu Sari');
    });

    test('menandai isDetailNotFound bila kos sudah dihapus/tidak ada', () async {
      final provider = KosProvider(
        repository: KosRepository(dataSource: _FakeKosDataSource(rowById: null)),
      );

      await provider.loadKosDetail('kos-hilang');

      expect(provider.isLoadingDetail, isFalse);
      expect(provider.selectedKos, isNull);
      expect(provider.isDetailNotFound, isTrue);
      expect(provider.detailErrorMessage, isNull);
    });

    test('menyimpan detailErrorMessage bila gagal koneksi', () async {
      final provider = KosProvider(
        repository: KosRepository(
          dataSource: _FakeKosDataSource(
            error: const KosRepositoryException('Koneksi terputus.'),
          ),
        ),
      );

      await provider.loadKosDetail('kos-1');

      expect(provider.isLoadingDetail, isFalse);
      expect(provider.selectedKos, isNull);
      expect(provider.isDetailNotFound, isFalse);
      expect(provider.detailErrorMessage, isNotNull);
    });

    test('clearDetail mereset seluruh state detail', () async {
      final provider = KosProvider(
        repository: KosRepository(
          dataSource: _FakeKosDataSource(rowById: _sampleRow()),
        ),
      );

      await provider.loadKosDetail('kos-1');
      expect(provider.selectedKos, isNotNull);

      provider.clearDetail();
      expect(provider.selectedKos, isNull);
      expect(provider.detailErrorMessage, isNull);
      expect(provider.isDetailNotFound, isFalse);
      expect(provider.isLoadingDetail, isFalse);
    });
  });
}
