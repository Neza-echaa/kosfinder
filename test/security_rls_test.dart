import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/my_kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

/// Simulasi backend Postgres + PostgREST yang menegakkan policy RLS sesuai
/// `supabase/migrations/001_init.sql` (`kos_select_public`, `kos_insert_own`,
/// `kos_update_own`, `kos_delete_own`).
///
/// Catatan: Test ini memverifikasi kontrak penanganan RLS dan regresi di sisi
/// aplikasi tanpa menyentuh file `.env` maupun server Supabase asli.
/// Pengujian langsung dengan 2 akun nyata (Pemilik A & B) tetap dilakukan
/// secara manual terhadap proyek Supabase yang sudah menjalankan migrasi.
class _RlsEnforcingKosDataSource
    implements KosDataSource, OwnerKosDataSource {
  _RlsEnforcingKosDataSource({List<Map<String, dynamic>>? initialRows})
      : _rows = List<Map<String, dynamic>>.from(initialRows ?? const []);

  final List<Map<String, dynamic>> _rows;

  /// Identitas pengguna aktif yang mewakili `auth.uid()` di Postgres (`null` = anon).
  String? activeAuthUid;

  /// Mode penolakan RLS untuk `UPDATE`/`DELETE`:
  /// - `false` (default PostgREST): mengembalikan `null` (0 baris terpengaruh).
  /// - `true`: melempar `PostgrestException` kode `42501`.
  bool throw42501OnCrossOwner = false;

  List<Map<String, dynamic>> get rawRows => List.unmodifiable(_rows);

  @override
  Future<List<Map<String, dynamic>>> fetchPublicKosRows() async =>
      List<Map<String, dynamic>>.from(_rows);

  @override
  Future<Map<String, dynamic>?> fetchKosRowById(String id) async {
    for (final row in _rows) {
      if (row['id'] == id) return Map<String, dynamic>.from(row);
    }
    return null;
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMyKosRows(String ownerId) async {
    if (activeAuthUid == null) {
      throw const PostgrestException(
        message: 'permission denied for table kos',
        code: '42501',
      );
    }
    return _rows
        .where((row) => row['owner_id'] == ownerId)
        .map((row) => Map<String, dynamic>.from(row))
        .toList();
  }

  @override
  Future<Map<String, dynamic>> insertKosRow(
    Map<String, dynamic> payload,
  ) async {
    if (activeAuthUid == null) {
      throw const PostgrestException(
        message: 'new row violates row-level security policy',
        code: '42501',
      );
    }
    final resolvedOwnerId = (payload['owner_id'] as String?) ?? activeAuthUid!;
    if (resolvedOwnerId != activeAuthUid) {
      throw const PostgrestException(
        message: 'new row violates row-level security policy for table "kos"',
        code: '42501',
      );
    }
    final created = {
      'id': 'kos-${_rows.length + 1}',
      ...payload,
      'owner_id': resolvedOwnerId,
      'profiles': {'name': 'Pemilik $resolvedOwnerId'},
    };
    _rows.add(created);
    return Map<String, dynamic>.from(created);
  }

  @override
  Future<Map<String, dynamic>?> updateKosRow(
    String id,
    Map<String, dynamic> payload,
  ) async {
    final index = _rows.indexWhere((row) => row['id'] == id);
    if (index == -1) return null;

    final existing = _rows[index];
    final targetOwnerId = existing['owner_id'] as String;
    if (activeAuthUid == null || targetOwnerId != activeAuthUid) {
      if (throw42501OnCrossOwner) {
        throw const PostgrestException(
          message: 'new row violates row-level security policy for table "kos"',
          code: '42501',
        );
      }
      // Perilaku standar PostgREST/Supabase saat `using (auth.uid() = owner_id)` false.
      return null;
    }

    final nextOwnerId = (payload['owner_id'] as String?) ?? targetOwnerId;
    if (nextOwnerId != activeAuthUid) {
      throw const PostgrestException(
        message: 'new row violates row-level security policy for table "kos"',
        code: '42501',
      );
    }

    final updated = {
      ...existing,
      ...payload,
      'owner_id': nextOwnerId,
    };
    _rows[index] = updated;
    return Map<String, dynamic>.from(updated);
  }

  @override
  Future<Map<String, dynamic>?> deleteKosRow(String id) async {
    final index = _rows.indexWhere((row) => row['id'] == id);
    if (index == -1) return null;

    final existing = _rows[index];
    if (activeAuthUid == null || existing['owner_id'] != activeAuthUid) {
      if (throw42501OnCrossOwner) {
        throw const PostgrestException(
          message: 'permission denied for table kos',
          code: '42501',
        );
      }
      return null;
    }

    _rows.removeAt(index);
    return {'id': id};
  }
}

KosInput _validInput({
  String name = 'Kos Melati',
  int monthlyPrice = 750000,
  int availableRooms = 2,
}) {
  return KosInput(
    name: name,
    area: 'Singaraja',
    address: 'Jl. Ahmad Yani No. 10',
    monthlyPrice: monthlyPrice,
    type: 'Putri',
    facilities: const ['WiFi', 'AC'],
    description: 'Nyaman dan dekat kampus.',
    contactPhone: '081234567890',
    availableRooms: availableRooms,
  );
}

void main() {
  late _RlsEnforcingKosDataSource rlsDb;
  late KosRepository repo;

  setUp(() {
    rlsDb = _RlsEnforcingKosDataSource(
      initialRows: [
        {
          'id': 'kos-a',
          'owner_id': 'owner-a',
          'name': 'Kos Milik A',
          'area': 'Singaraja',
          'address': 'Jl. Ahmad Yani No. 1',
          'monthly_price': 700000,
          'type': 'Putri',
          'facilities': ['WiFi'],
          'description': 'Kos asli milik Pemilik A.',
          'contact_phone': '081234567890',
          'available_rooms': 3,
          'profiles': {'name': 'Pemilik A'},
        },
        {
          'id': 'kos-b',
          'owner_id': 'owner-b',
          'name': 'Kos Milik B',
          'area': 'Banyuasri',
          'address': 'Jl. Gajah Mada No. 2',
          'monthly_price': 900000,
          'type': 'Putra',
          'facilities': ['AC'],
          'description': 'Kos asli milik Pemilik B.',
          'contact_phone': '089876543210',
          'available_rooms': 1,
          'profiles': {'name': 'Pemilik B'},
        },
      ],
    );
    repo = KosRepository(dataSource: rlsDb, ownerDataSource: rlsDb);
  });

  group('Verifikasi kontrak RLS lintas akun (US06-AC2, US07-AC3, NFR Keamanan)', () {
    test('pengguna anonim dapat membaca daftar publik tetapi ditolak mengubah/menghapus', () async {
      rlsDb.activeAuthUid = null;

      final publicList = await repo.fetchPublicKos();
      expect(publicList, hasLength(2));

      await expectLater(
        () => repo.updateKos('kos-a', _validInput(name: 'Diubah Anonim')),
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('tidak memiliki izin'),
          ),
        ),
      );
      await expectLater(
        () => repo.deleteKos('kos-a'),
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('tidak memiliki izin'),
          ),
        ),
      );

      final unchanged = await repo.fetchKosById('kos-a');
      expect(unchanged?.name, 'Kos Milik A');
      expect(unchanged?.availableRooms, 3);
    });

    test('US06-AC2: Pemilik B tidak dapat mengubah kos milik Pemilik A (0 baris & 42501)', () async {
      rlsDb.activeAuthUid = 'owner-b';

      // Skenario default PostgREST: 0 baris dikembalikan
      await expectLater(
        () => repo.updateKos(
          'kos-a',
          _validInput(name: 'Diubah oleh B', availableRooms: 0),
        ),
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('tidak memiliki izin'),
          ),
        ),
      );

      // Skenario error eksplisit Postgres 42501
      rlsDb.throw42501OnCrossOwner = true;
      await expectLater(
        () => repo.updateKos('kos-a', _validInput(name: 'Diubah oleh B lagi')),
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('tidak memiliki izin'),
          ),
        ),
      );

      final kosA = await repo.fetchKosById('kos-a');
      expect(kosA?.name, 'Kos Milik A');
      expect(kosA?.ownerId, 'owner-a');
      expect(kosA?.monthlyPrice, 700000);
      expect(kosA?.availableRooms, 3);
    });

    test('US07-AC3: Pemilik B tidak dapat menghapus kos milik Pemilik A (0 baris & 42501)', () async {
      rlsDb.activeAuthUid = 'owner-b';

      await expectLater(
        () => repo.deleteKos('kos-a'),
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('tidak memiliki izin'),
          ),
        ),
      );

      rlsDb.throw42501OnCrossOwner = true;
      await expectLater(
        () => repo.deleteKos('kos-a'),
        throwsA(
          isA<KosRepositoryException>().having(
            (e) => e.message,
            'message',
            contains('tidak memiliki izin'),
          ),
        ),
      );

      expect(rlsDb.rawRows, hasLength(2));
      expect(await repo.fetchKosById('kos-a'), isNotNull);
    });

    test('KosInput.toPayload tidak mengirim owner_id agar selalu diisi auth.uid() di DB', () async {
      final payload = _validInput().toPayload();
      expect(payload.containsKey('owner_id'), isFalse);
      expect(payload.containsKey('id'), isFalse);

      // Upaya spoofing owner_id langsung ke datasource tetap ditolak RLS
      rlsDb.activeAuthUid = 'owner-b';
      await expectLater(
        () => rlsDb.insertKosRow({...payload, 'owner_id': 'owner-a'}),
        throwsA(
          isA<PostgrestException>().having((e) => e.code, 'code', '42501'),
        ),
      );
    });

    test('Regresi: Pemilik A tetap dapat mengubah dan menghapus kos miliknya sendiri tanpa menyentuh kos B', () async {
      rlsDb.activeAuthUid = 'owner-a';

      final updated = await repo.updateKos(
        'kos-a',
        _validInput(name: 'Kos A Baru', monthlyPrice: 800000, availableRooms: 0),
      );
      expect(updated.name, 'Kos A Baru');
      expect(updated.isFull, isTrue);

      await repo.deleteKos('kos-a');
      expect(await repo.fetchKosById('kos-a'), isNull);

      final kosB = await repo.fetchKosById('kos-b');
      expect(kosB?.name, 'Kos Milik B');
      expect(kosB?.ownerId, 'owner-b');
    });

    test('Regresi MyKosProvider: state lokal tetap utuh bila update/delete lintas pemilik ditolak', () async {
      rlsDb.activeAuthUid = 'owner-b';
      final provider = MyKosProvider(repository: repo);
      await provider.loadMyKos('owner-b');

      expect(provider.items.map((k) => k.id), ['kos-b']);

      final updated = await provider.updateKos(
        'kos-a',
        _validInput(name: 'Hack Kos A'),
      );
      expect(updated, isNull);
      expect(provider.actionErrorMessage, contains('tidak memiliki izin'));

      final deleted = await provider.deleteKos('kos-a');
      expect(deleted, isFalse);
      expect(provider.actionErrorMessage, contains('tidak memiliki izin'));

      expect(provider.items.map((k) => k.id), ['kos-b']);
      expect((await repo.fetchKosById('kos-a'))?.name, 'Kos Milik A');
    });
  });
}
