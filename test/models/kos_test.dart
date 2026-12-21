import 'package:flutter_test/flutter_test.dart';
import 'package:kosfinder/models/kos.dart';
import 'package:kosfinder/models/owner_profile.dart';
import 'package:kosfinder/utils/formatters.dart';

void main() {
  group('Konstanta Kos', () {
    test('berisi tepat 3 tipe kos sesuai PRD', () {
      expect(kKosTypes, ['Putra', 'Putri', 'Campur']);
    });

    test('berisi tepat 6 fasilitas tetap sesuai PRD', () {
      expect(kKosFacilities, [
        'WiFi',
        'AC',
        'Kamar Mandi Dalam',
        'Parkir Motor',
        'Dapur',
        'Kasur/Lemari',
      ]);
    });
  });

  group('OwnerProfile', () {
    test('fromJson dan toJson memetakan data profil dengan benar', () {
      final json = {
        'id': 'owner-1',
        'name': 'Ibu Sari',
        'created_at': '2026-12-21T04:00:00.000Z',
      };

      final profile = OwnerProfile.fromJson(json);
      expect(profile.id, 'owner-1');
      expect(profile.name, 'Ibu Sari');
      expect(profile.createdAt, DateTime.parse('2026-12-21T04:00:00.000Z'));

      expect(profile.toJson(), json);
    });
  });

  group('Kos', () {
    test('fromJson memetakan data lengkap termasuk join profiles.name', () {
      final json = {
        'id': 'kos-1',
        'owner_id': 'owner-1',
        'name': 'Kos Melati',
        'area': 'Singaraja',
        'address': 'Jl. Ahmad Yani No. 10',
        'monthly_price': 750000,
        'type': 'Putri',
        'facilities': ['WiFi', 'Kamar Mandi Dalam'],
        'description': 'Dekat kampus dan nyaman.',
        'contact_phone': '081234567890',
        'available_rooms': 2,
        'created_at': '2026-12-21T04:00:00.000Z',
        'updated_at': '2026-12-21T05:00:00.000Z',
        'profiles': {'name': 'Ibu Sari'},
      };

      final kos = Kos.fromJson(json);
      expect(kos.id, 'kos-1');
      expect(kos.ownerId, 'owner-1');
      expect(kos.name, 'Kos Melati');
      expect(kos.area, 'Singaraja');
      expect(kos.address, 'Jl. Ahmad Yani No. 10');
      expect(kos.monthlyPrice, 750000);
      expect(kos.type, 'Putri');
      expect(kos.facilities, ['WiFi', 'Kamar Mandi Dalam']);
      expect(kos.description, 'Dekat kampus dan nyaman.');
      expect(kos.contactPhone, '081234567890');
      expect(kos.availableRooms, 2);
      expect(kos.ownerName, 'Ibu Sari');
      expect(kos.isFull, isFalse);
      expect(kos.createdAt, DateTime.parse('2026-12-21T04:00:00.000Z'));
      expect(kos.updatedAt, DateTime.parse('2026-12-21T05:00:00.000Z'));
    });

    test('fromJson menangani fasilitas kosong, tanpa profil, dan status penuh', () {
      final kos = Kos.fromJson({
        'id': 'kos-2',
        'owner_id': 'owner-2',
        'name': 'Kos Mawar',
        'area': 'Banyuasri',
        'address': 'Jl. Gajah Mada No. 5',
        'monthly_price': 500000,
        'type': 'Campur',
        'facilities': null,
        'description': 'Parkir luas.',
        'contact_phone': '089876543210',
        'available_rooms': 0,
      });

      expect(kos.facilities, isEmpty);
      expect(kos.ownerName, isNull);
      expect(kos.isFull, isTrue);
      expect(kos.createdAt, isNull);
      expect(kos.updatedAt, isNull);
    });

    test('toJson menghasilkan key snake_case tanpa owner_name', () {
      const kos = Kos(
        id: 'kos-3',
        ownerId: 'owner-3',
        name: 'Kos Cempaka',
        area: 'Panji',
        address: 'Jl. Udayana No. 12',
        monthlyPrice: 1200000,
        type: 'Putra',
        facilities: ['AC', 'WiFi'],
        description: 'Bebas jam malam.',
        contactPhone: '08111222333',
        availableRooms: 1,
        ownerName: 'Pak Budi',
      );

      final map = kos.toJson();
      expect(map.containsKey('owner_name'), isFalse);
      expect(map.containsKey('profiles'), isFalse);
      expect(map, {
        'id': 'kos-3',
        'owner_id': 'owner-3',
        'name': 'Kos Cempaka',
        'area': 'Panji',
        'address': 'Jl. Udayana No. 12',
        'monthly_price': 1200000,
        'type': 'Putra',
        'facilities': ['AC', 'WiFi'],
        'description': 'Bebas jam malam.',
        'contact_phone': '08111222333',
        'available_rooms': 1,
      });
    });

    test('copyWith memperbarui sisa kamar tanpa mengubah field lain', () {
      const kos = Kos(
        id: 'kos-4',
        ownerId: 'owner-4',
        name: 'Kos Dahlia',
        area: 'Singaraja',
        address: 'Jl. Kartini No. 8',
        monthlyPrice: 600000,
        type: 'Putri',
        facilities: [],
        description: 'Lingkungan tenang.',
        contactPhone: '08123456789',
        availableRooms: 3,
      );

      final updated = kos.copyWith(availableRooms: 0);
      expect(updated.availableRooms, 0);
      expect(updated.isFull, isTrue);
      expect(updated.name, 'Kos Dahlia');
    });
  });

  group('Formatters', () {
    test('formatRupiah memformat nol, ratusan, ribuan, jutaan, dan negatif', () {
      expect(formatRupiah(0), 'Rp0');
      expect(formatRupiah(500), 'Rp500');
      expect(formatRupiah(1500), 'Rp1.500');
      expect(formatRupiah(750000), 'Rp750.000');
      expect(formatRupiah(1250000), 'Rp1.250.000');
      expect(formatRupiah(-50000), '-Rp50.000');
    });

    test('formatMonthlyPrice menambahkan akhiran /bulan', () {
      expect(formatMonthlyPrice(750000), 'Rp750.000/bulan');
    });
  });
}
