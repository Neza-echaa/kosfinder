import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeKosDataSource implements KosDataSource {
  _FakeKosDataSource({
    this.rows = const [],
    this.rowById,
    this.error,
  });

  final List<Map<String, dynamic>> rows;
  final Map<String, dynamic>? rowById;
  final Exception? error;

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

Map<String, dynamic> _sampleKosRow({
  String id = 'kos-1',
  String name = 'Kos Melati',
  int availableRooms = 2,
  String ownerName = 'Ibu Sari',
}) {
  return {
    'id': id,
    'owner_id': 'owner-1',
    'name': name,
    'area': 'Singaraja',
    'address': 'Jl. Ahmad Yani No. 10',
    'monthly_price': 750000,
    'type': 'Putri',
    'facilities': ['WiFi', 'AC'],
    'description': 'Dekat kampus dan nyaman.',
    'contact_phone': '081234567890',
    'available_rooms': availableRooms,
    'created_at': '2026-12-21T04:00:00.000Z',
    'updated_at': '2026-12-21T05:00:00.000Z',
    'profiles': {'name': ownerName},
  };
}

void main() {
  group('KosRepository.fetchPublicKos', () {
    test('mengembalikan daftar kos lengkap termasuk kos penuh', () async {
      final repo = KosRepository(
        dataSource: _FakeKosDataSource(
          rows: [
            _sampleKosRow(id: 'kos-1', name: 'Kos Melati', availableRooms: 2),
            _sampleKosRow(
              id: 'kos-2',
              name: 'Kos Mawar',
              availableRooms: 0,
              ownerName: 'Pak Budi',
            ),
          ],
        ),
      );

      final result = await repo.fetchPublicKos();
      expect(result, hasLength(2));
      expect(result[0].name, 'Kos Melati');
      expect(result[0].ownerName, 'Ibu Sari');
      expect(result[0].isFull, isFalse);
      expect(result[1].name, 'Kos Mawar');
      expect(result[1].ownerName, 'Pak Budi');
      expect(result[1].isFull, isTrue);
    });

    test('mengembalikan list kosong saat belum ada data kos', () async {
      final repo = KosRepository(dataSource: _FakeKosDataSource(rows: []));

      final result = await repo.fetchPublicKos();
      expect(result, isEmpty);
    });

    test('melempar KosRepositoryException ramah saat offline (SocketException)', () async {
      final repo = KosRepository(
        dataSource: _FakeKosDataSource(
          error: const SocketException('No internet'),
        ),
      );

      expect(
        repo.fetchPublicKos,
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('internet'),
          ),
        ),
      );
    });

    test('melempar KosRepositoryException ramah saat timeout', () async {
      final repo = KosRepository(
        dataSource: _FakeKosDataSource(
          error: TimeoutException('Timed out'),
        ),
      );

      expect(
        repo.fetchPublicKos,
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('terlalu lama'),
          ),
        ),
      );
    });

    test('melempar KosRepositoryException ramah saat error server Supabase', () async {
      final repo = KosRepository(
        dataSource: _FakeKosDataSource(
          error: const PostgrestException(message: 'Internal error'),
        ),
      );

      expect(
        repo.fetchPublicKos,
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('server'),
          ),
        ),
      );
    });
  });

  group('KosRepository.fetchKosById', () {
    test('mengembalikan detail kos beserta nama pemilik bila ditemukan', () async {
      final repo = KosRepository(
        dataSource: _FakeKosDataSource(rowById: _sampleKosRow()),
      );

      final result = await repo.fetchKosById('kos-1');
      expect(result, isNotNull);
      expect(result!.id, 'kos-1');
      expect(result.ownerName, 'Ibu Sari');
    });

    test('mengembalikan null bila kos tidak ditemukan atau ID kosong', () async {
      final repo = KosRepository(dataSource: _FakeKosDataSource(rowById: null));

      expect(await repo.fetchKosById('kos-hilang'), isNull);
      expect(await repo.fetchKosById('   '), isNull);
    });

    test('mengembalikan null bila format ID tidak valid di Postgres (22P02)', () async {
      final repo = KosRepository(
        dataSource: _FakeKosDataSource(
          error: const PostgrestException(
            message: 'invalid input syntax for type uuid',
            code: '22P02',
          ),
        ),
      );

      expect(await repo.fetchKosById('id-bukan-uuid'), isNull);
    });

    test('melempar KosRepositoryException ramah saat gagal koneksi', () async {
      final repo = KosRepository(
        dataSource: _FakeKosDataSource(
          error: const SocketException('Offline'),
        ),
      );

      expect(
        () => repo.fetchKosById('kos-1'),
        throwsA(isA<KosRepositoryException>()),
      );
    });
  });
}
