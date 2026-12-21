import 'dart:async';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/providers/my_kos_provider.dart';
import 'package:kosfinder/repositories/kos_repository.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class _FakeOwnerKosDataSource implements OwnerKosDataSource {
  _FakeOwnerKosDataSource({
    this.rows = const [],
    this.error,
    this.returnNullOnMutate = false,
  });

  List<Map<String, dynamic>> rows;
  Exception? error;
  bool returnNullOnMutate;
  String? lastQueriedOwnerId;
  Map<String, dynamic>? lastPayload;

  @override
  Future<List<Map<String, dynamic>>> fetchMyKosRows(String ownerId) async {
    if (error != null) throw error!;
    lastQueriedOwnerId = ownerId;
    return rows;
  }

  @override
  Future<Map<String, dynamic>> insertKosRow(
    Map<String, dynamic> payload,
  ) async {
    if (error != null) throw error!;
    lastPayload = payload;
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
    if (returnNullOnMutate) return null;
    lastPayload = payload;
    final existingIndex = rows.indexWhere((row) => row['id'] == id);
    if (existingIndex != -1) {
      final merged = {
        ...rows[existingIndex],
        ...payload,
      };
      rows[existingIndex] = merged;
      return merged;
    }
    return {
      'id': id,
      'owner_id': 'owner-1',
      ...payload,
      'profiles': {'name': 'Ibu Sari'},
    };
  }

  @override
  Future<Map<String, dynamic>?> deleteKosRow(String id) async {
    if (error != null) throw error!;
    if (returnNullOnMutate) return null;
    return {'id': id};
  }
}

Map<String, dynamic> _sampleRow({
  String id = 'kos-1',
  String name = 'Kos Melati',
  int monthlyPrice = 750000,
  int availableRooms = 2,
}) {
  return {
    'id': id,
    'owner_id': 'owner-1',
    'name': name,
    'area': 'Singaraja',
    'address': 'Jl. Ahmad Yani No. 10',
    'monthly_price': monthlyPrice,
    'type': 'Putri',
    'facilities': ['WiFi'],
    'description': 'Nyaman dan bersih.',
    'contact_phone': '081234567890',
    'available_rooms': availableRooms,
    'profiles': {'name': 'Ibu Sari'},
  };
}

KosInput _validInput({
  String name = 'Kos Melati Baru',
  int monthlyPrice = 800000,
  List<String> facilities = const ['WiFi', 'AC'],
  String contactPhone = '081234567890',
  int availableRooms = 3,
}) {
  return KosInput(
    name: name,
    area: 'Singaraja',
    address: 'Jl. Udayana No. 5',
    monthlyPrice: monthlyPrice,
    type: 'Putri',
    facilities: facilities,
    description: 'Dekat kampus.',
    contactPhone: contactPhone,
    availableRooms: availableRooms,
  );
}

void main() {
  group('MyKosProvider.loadMyKos', () {
    test('memuat daftar kos milik pemilik dan menangani state kosong', () async {
      final fake = _FakeOwnerKosDataSource(rows: [_sampleRow()]);
      final provider = MyKosProvider(
        repository: KosRepository(ownerDataSource: fake),
      );

      await provider.loadMyKos('owner-1');
      expect(fake.lastQueriedOwnerId, 'owner-1');
      expect(provider.hasLoaded, isTrue);
      expect(provider.isEmpty, isFalse);
      expect(provider.items, hasLength(1));

      fake.rows = [];
      await provider.loadMyKos('owner-1');
      expect(provider.isEmpty, isTrue);

      provider.clear();
      expect(provider.hasLoaded, isFalse);
      expect(provider.items, isEmpty);
    });

    test('menyimpan errorMessage ramah saat gagal koneksi', () async {
      final provider = MyKosProvider(
        repository: KosRepository(
          ownerDataSource: _FakeOwnerKosDataSource(
            error: const SocketException('Offline'),
          ),
        ),
      );

      await provider.loadMyKos('owner-1');
      expect(provider.hasError, isTrue);
      expect(provider.errorMessage, contains('internet'));
    });
  });

  group('MyKosProvider.createKos (US05-AC1, US05-AC3)', () {
    test('berhasil menambah kos dan menyisipkannya ke daftar lokal', () async {
      final fake = _FakeOwnerKosDataSource();
      final provider = MyKosProvider(
        repository: KosRepository(ownerDataSource: fake),
      );

      final created = await provider.createKos(_validInput(facilities: const []));
      expect(created, isNotNull);
      expect(created!.id, 'kos-new');
      expect(created.facilities, isEmpty);
      expect(fake.lastPayload?.containsKey('owner_id'), isFalse);
      expect(provider.items.map((k) => k.id), ['kos-new']);
      expect(provider.actionErrorMessage, isNull);
    });

    test('menolak input tidak valid (harga <= 0, kontak < 9 digit, sisa kamar < 0)', () async {
      final provider = MyKosProvider(
        repository: KosRepository(ownerDataSource: _FakeOwnerKosDataSource()),
      );

      expect(await provider.createKos(_validInput(monthlyPrice: 0)), isNull);
      expect(provider.actionErrorMessage, contains('lebih dari 0'));

      expect(await provider.createKos(_validInput(contactPhone: '0812')), isNull);
      expect(provider.actionErrorMessage, contains('9 digit'));

      expect(await provider.createKos(_validInput(availableRooms: -1)), isNull);
      expect(provider.actionErrorMessage, contains('kurang dari 0'));
    });

    test('menyimpan pesan error ramah saat offline atau ditolak RLS (42501)', () async {
      final fake = _FakeOwnerKosDataSource(
        error: TimeoutException('Timeout'),
      );
      final provider = MyKosProvider(
        repository: KosRepository(ownerDataSource: fake),
      );

      expect(await provider.createKos(_validInput()), isNull);
      expect(provider.actionErrorMessage, contains('terlalu lama'));

      fake.error = const PostgrestException(
        message: 'new row violates row-level security policy',
        code: '42501',
      );
      expect(await provider.createKos(_validInput()), isNull);
      expect(provider.actionErrorMessage, contains('tidak memiliki izin'));
    });
  });

  group('MyKosProvider.updateKos (US06-AC1, US06-AC2, US06-AC3)', () {
    test('berhasil memperbarui data kos milik sendiri', () async {
      final fake = _FakeOwnerKosDataSource(rows: [_sampleRow()]);
      final provider = MyKosProvider(
        repository: KosRepository(ownerDataSource: fake),
      );
      await provider.loadMyKos('owner-1');

      final updated = await provider.updateKos(
        'kos-1',
        _validInput(name: 'Kos Melati Updated', availableRooms: 0),
      );

      expect(updated, isNotNull);
      expect(provider.items.first.name, 'Kos Melati Updated');
      expect(provider.items.first.isFull, isTrue);
    });

    test('menolak respons 0 baris (RLS lintas pemilik) dan menjaga data lokal', () async {
      final fake = _FakeOwnerKosDataSource(
        rows: [_sampleRow(name: 'Kos Asli')],
        returnNullOnMutate: true,
      );
      final provider = MyKosProvider(
        repository: KosRepository(ownerDataSource: fake),
      );
      await provider.loadMyKos('owner-1');

      final updated = await provider.updateKos('kos-1', _validInput(name: 'Hack'));
      expect(updated, isNull);
      expect(provider.actionErrorMessage, contains('tidak memiliki izin'));
      expect(provider.items.first.name, 'Kos Asli');
    });

    test('menangani error offline saat mengubah kos', () async {
      final fake = _FakeOwnerKosDataSource(rows: [_sampleRow()]);
      final provider = MyKosProvider(
        repository: KosRepository(ownerDataSource: fake),
      );
      await provider.loadMyKos('owner-1');

      fake.error = const SocketException('Offline');
      expect(await provider.updateKos('kos-1', _validInput()), isNull);
      expect(provider.actionErrorMessage, contains('internet'));
      expect(provider.items.first.name, 'Kos Melati');
    });
  });

  group('MyKosProvider.deleteKos (US07-AC1, US07-AC3)', () {
    test('berhasil menghapus kos milik sendiri dari daftar lokal', () async {
      final fake = _FakeOwnerKosDataSource(
        rows: [_sampleRow(id: 'kos-1'), _sampleRow(id: 'kos-2', name: 'Kos B')],
      );
      final provider = MyKosProvider(
        repository: KosRepository(ownerDataSource: fake),
      );
      await provider.loadMyKos('owner-1');

      final ok = await provider.deleteKos('kos-1');
      expect(ok, isTrue);
      expect(provider.items.map((k) => k.id), ['kos-2']);
    });

    test('menolak respons 0 baris (RLS) dan gagal offline tanpa menghapus data lokal', () async {
      final fake = _FakeOwnerKosDataSource(
        rows: [_sampleRow(id: 'kos-1')],
        returnNullOnMutate: true,
      );
      final provider = MyKosProvider(
        repository: KosRepository(ownerDataSource: fake),
      );
      await provider.loadMyKos('owner-1');

      expect(await provider.deleteKos('kos-1'), isFalse);
      expect(provider.actionErrorMessage, contains('tidak memiliki izin'));
      expect(provider.items, hasLength(1));

      provider.clearActionError();
      expect(provider.actionErrorMessage, isNull);

      fake.returnNullOnMutate = false;
      fake.error = const SocketException('Offline');
      expect(await provider.deleteKos('kos-1'), isFalse);
      expect(provider.actionErrorMessage, contains('internet'));
      expect(provider.items, hasLength(1));
    });
  });

  group('MyKosProvider.updateAvailableRooms (US06-AC1, US06-AC2, US06-AC3)', () {
    test('berhasil memperbarui sisa kamar ke 0 (Penuh) dan kembali ke > 0', () async {
      final fake = _FakeOwnerKosDataSource(
        rows: [_sampleRow(id: 'kos-1', availableRooms: 2)],
      );
      final provider = MyKosProvider(
        repository: KosRepository(ownerDataSource: fake),
      );
      await provider.loadMyKos('owner-1');

      final toZero = await provider.updateAvailableRooms('kos-1', 0);
      expect(toZero, isNotNull);
      expect(fake.lastPayload, {'available_rooms': 0});
      expect(provider.items.first.availableRooms, 0);
      expect(provider.items.first.isFull, isTrue);
      expect(provider.actionErrorMessage, isNull);

      final toThree = await provider.updateAvailableRooms('kos-1', 3);
      expect(toThree, isNotNull);
      expect(fake.lastPayload, {'available_rooms': 3});
      expect(provider.items.first.availableRooms, 3);
      expect(provider.items.first.isFull, isFalse);
    });

    test('menolak nilai < 0 dan ID kosong tanpa memanggil backend', () async {
      final fake = _FakeOwnerKosDataSource(
        rows: [_sampleRow(id: 'kos-1', availableRooms: 2)],
      );
      final provider = MyKosProvider(
        repository: KosRepository(ownerDataSource: fake),
      );
      await provider.loadMyKos('owner-1');

      expect(await provider.updateAvailableRooms('kos-1', -1), isNull);
      expect(provider.actionErrorMessage, contains('kurang dari 0'));
      expect(fake.lastPayload, isNull);
      expect(provider.items.first.availableRooms, 2);

      expect(await provider.updateAvailableRooms('   ', 1), isNull);
      expect(provider.actionErrorMessage, contains('ID kos tidak valid'));
      expect(fake.lastPayload, isNull);
    });

    test('menolak respons 0 baris (RLS), kode 42501, dan menangani gagal koneksi', () async {
      final fake = _FakeOwnerKosDataSource(
        rows: [_sampleRow(id: 'kos-1', availableRooms: 2)],
        returnNullOnMutate: true,
      );
      final provider = MyKosProvider(
        repository: KosRepository(ownerDataSource: fake),
      );
      await provider.loadMyKos('owner-1');

      expect(await provider.updateAvailableRooms('kos-1', 0), isNull);
      expect(provider.actionErrorMessage, contains('tidak memiliki izin'));
      expect(provider.items.first.availableRooms, 2);

      fake.returnNullOnMutate = false;
      fake.error = const PostgrestException(
        message: 'permission denied',
        code: '42501',
      );
      expect(await provider.updateAvailableRooms('kos-1', 0), isNull);
      expect(provider.actionErrorMessage, contains('tidak memiliki izin'));
      expect(provider.items.first.availableRooms, 2);

      fake.error = const SocketException('Offline');
      expect(await provider.updateAvailableRooms('kos-1', 0), isNull);
      expect(provider.actionErrorMessage, contains('internet'));
      expect(provider.items.first.availableRooms, 2);

      fake.error = TimeoutException('Timeout');
      expect(await provider.updateAvailableRooms('kos-1', 0), isNull);
      expect(provider.actionErrorMessage, contains('terlalu lama'));
      expect(provider.items.first.availableRooms, 2);
    });
  });
}
