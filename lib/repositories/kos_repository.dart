import 'dart:async';
import 'dart:io';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../models/kos.dart';

/// Exception ramah pengguna yang dilempar [KosRepository] saat akses data gagal.
class KosRepositoryException implements Exception {
  const KosRepositoryException(this.message);

  final String message;

  @override
  String toString() => message;
}

/// Data input untuk menambah atau mengubah kos (tanpa `id` maupun `owner_id`).
class KosInput {
  const KosInput({
    required this.name,
    required this.area,
    required this.address,
    required this.monthlyPrice,
    required this.type,
    required this.facilities,
    required this.description,
    required this.contactPhone,
    required this.availableRooms,
  });

  final String name;
  final String area;
  final String address;
  final int monthlyPrice;
  final String type;
  final List<String> facilities;
  final String description;
  final String contactPhone;
  final int availableRooms;

  static final RegExp _phoneRegex = RegExp(r'^[0-9]{9,}$');

  /// Memvalidasi seluruh aturan wajib PRD; mengembalikan pesan error bila tidak valid.
  String? validate() {
    if (name.trim().isEmpty) return 'Nama kos wajib diisi.';
    if (area.trim().isEmpty) return 'Area wajib diisi.';
    if (address.trim().isEmpty) return 'Alamat lengkap wajib diisi.';
    if (monthlyPrice <= 0) return 'Harga bulanan harus lebih dari 0.';
    if (!kKosTypes.contains(type)) return 'Tipe kos tidak valid.';
    if (facilities.any((f) => !kKosFacilities.contains(f))) {
      return 'Daftar fasilitas mengandung pilihan tidak valid.';
    }
    if (description.trim().isEmpty) return 'Deskripsi singkat wajib diisi.';
    final trimmedPhone = contactPhone.trim();
    if (trimmedPhone.isEmpty) return 'Nomor kontak WA/telepon wajib diisi.';
    if (!_phoneRegex.hasMatch(trimmedPhone)) {
      return 'Nomor kontak hanya boleh berisi angka minimal 9 digit.';
    }
    if (availableRooms < 0) return 'Sisa kamar tidak boleh kurang dari 0.';
    return null;
  }

  /// Konversi ke payload kolom tabel `public.kos`.
  Map<String, dynamic> toPayload() {
    return {
      'name': name.trim(),
      'area': area.trim(),
      'address': address.trim(),
      'monthly_price': monthlyPrice,
      'type': type,
      'facilities': facilities.toSet().toList(),
      'description': description.trim(),
      'contact_phone': contactPhone.trim(),
      'available_rooms': availableRooms,
    };
  }
}

/// Kontrak sumber data kos publik agar [KosRepository] mudah diuji tanpa jaringan.
abstract class KosDataSource {
  Future<List<Map<String, dynamic>>> fetchPublicKosRows();
  Future<Map<String, dynamic>?> fetchKosRowById(String id);
}

/// Kontrak sumber data operasi milik pemilik (`US05`–`US07`).
///
/// Dipisah dari [KosDataSource] agar test lama yang hanya mengimplementasi
/// baca publik tetap kompatibel tanpa diubah.
abstract class OwnerKosDataSource {
  Future<List<Map<String, dynamic>>> fetchMyKosRows(String ownerId);
  Future<Map<String, dynamic>> insertKosRow(Map<String, dynamic> payload);
  Future<Map<String, dynamic>?> updateKosRow(
    String id,
    Map<String, dynamic> payload,
  );
  Future<Map<String, dynamic>?> deleteKosRow(String id);
}

/// Implementasi [KosDataSource] dan [OwnerKosDataSource] yang terhubung ke Supabase.
class SupabaseKosDataSource implements KosDataSource, OwnerKosDataSource {
  SupabaseKosDataSource([SupabaseClient? client])
      : _client = client ?? Supabase.instance.client;

  final SupabaseClient _client;

  /// Query select dengan join nama pemilik dari tabel publik `profiles`.
  static const String selectWithOwner = '*, profiles(name)';

  @override
  Future<List<Map<String, dynamic>>> fetchPublicKosRows() async {
    final response = await _client
        .from('kos')
        .select(selectWithOwner)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  @override
  Future<Map<String, dynamic>?> fetchKosRowById(String id) async {
    return await _client
        .from('kos')
        .select(selectWithOwner)
        .eq('id', id)
        .maybeSingle();
  }

  @override
  Future<List<Map<String, dynamic>>> fetchMyKosRows(String ownerId) async {
    final response = await _client
        .from('kos')
        .select(selectWithOwner)
        .eq('owner_id', ownerId)
        .order('created_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  @override
  Future<Map<String, dynamic>> insertKosRow(
    Map<String, dynamic> payload,
  ) async {
    return await _client
        .from('kos')
        .insert(payload)
        .select(selectWithOwner)
        .single();
  }

  @override
  Future<Map<String, dynamic>?> updateKosRow(
    String id,
    Map<String, dynamic> payload,
  ) async {
    return await _client
        .from('kos')
        .update(payload)
        .eq('id', id)
        .select(selectWithOwner)
        .maybeSingle();
  }

  @override
  Future<Map<String, dynamic>?> deleteKosRow(String id) async {
    return await _client
        .from('kos')
        .delete()
        .eq('id', id)
        .select('id')
        .maybeSingle();
  }
}

/// Repository untuk membaca data kos publik/detail serta mengelola "Kos Saya".
class KosRepository {
  KosRepository({
    KosDataSource? dataSource,
    OwnerKosDataSource? ownerDataSource,
  })  : _customDataSource = dataSource,
        _customOwnerDataSource = ownerDataSource;

  final KosDataSource? _customDataSource;
  final OwnerKosDataSource? _customOwnerDataSource;

  KosDataSource get _dataSource =>
      _customDataSource ?? SupabaseKosDataSource();

  OwnerKosDataSource get _ownerDataSource {
    if (_customOwnerDataSource != null) return _customOwnerDataSource;
    final Object? ds = _customDataSource;
    if (ds is OwnerKosDataSource) return ds;
    return SupabaseKosDataSource();
  }

  /// Mengambil seluruh daftar kos publik (termasuk yang penuh) beserta nama pemilik.
  Future<List<Kos>> fetchPublicKos() async {
    try {
      final rows = await _dataSource.fetchPublicKosRows();
      return rows.map(Kos.fromJson).toList();
    } on PostgrestException {
      throw const KosRepositoryException(
        'Gagal memuat daftar kos dari server. Silakan coba lagi.',
      );
    } on SocketException {
      throw const KosRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on TimeoutException {
      throw const KosRepositoryException(
        'Koneksi ke server terlalu lama. Silakan coba lagi.',
      );
    } on Exception {
      throw const KosRepositoryException(
        'Terjadi kesalahan saat memuat daftar kos. Silakan coba lagi.',
      );
    }
  }

  /// Mengambil detail kos berdasarkan [id].
  ///
  /// Mengembalikan `null` bila kos tidak ditemukan atau sudah dihapus.
  Future<Kos?> fetchKosById(String id) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      return null;
    }

    try {
      final row = await _dataSource.fetchKosRowById(trimmedId);
      if (row == null) return null;
      return Kos.fromJson(row);
    } on PostgrestException catch (e) {
      if (e.code == '22P02') {
        return null;
      }
      throw const KosRepositoryException(
        'Gagal memuat detail kos dari server. Silakan coba lagi.',
      );
    } on SocketException {
      throw const KosRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on TimeoutException {
      throw const KosRepositoryException(
        'Koneksi ke server terlalu lama. Silakan coba lagi.',
      );
    } on Exception {
      throw const KosRepositoryException(
        'Terjadi kesalahan saat memuat detail kos. Silakan coba lagi.',
      );
    }
  }

  /// Mengambil daftar kos milik [ownerId] untuk halaman `"Kos Saya"`.
  Future<List<Kos>> fetchMyKos(String ownerId) async {
    final trimmedOwnerId = ownerId.trim();
    if (trimmedOwnerId.isEmpty) {
      return const [];
    }

    try {
      final rows = await _ownerDataSource.fetchMyKosRows(trimmedOwnerId);
      return rows.map(Kos.fromJson).toList();
    } on PostgrestException catch (e) {
      throw KosRepositoryException(
        _mapPostgrestException(e, 'Gagal memuat daftar kos Anda.'),
      );
    } on SocketException {
      throw const KosRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on TimeoutException {
      throw const KosRepositoryException(
        'Koneksi ke server terlalu lama. Silakan coba lagi.',
      );
    } on Exception {
      throw const KosRepositoryException(
        'Terjadi kesalahan saat memuat daftar kos Anda. Silakan coba lagi.',
      );
    }
  }

  /// Menambahkan kos baru milik pemilik yang sedang login (`US05-AC1`).
  Future<Kos> createKos(KosInput input) async {
    final validationError = input.validate();
    if (validationError != null) {
      throw KosRepositoryException(validationError);
    }

    try {
      final row = await _ownerDataSource.insertKosRow(input.toPayload());
      return Kos.fromJson(row);
    } on KosRepositoryException {
      rethrow;
    } on PostgrestException catch (e) {
      throw KosRepositoryException(
        _mapPostgrestException(e, 'Gagal menyimpan kos baru.'),
      );
    } on SocketException {
      throw const KosRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on TimeoutException {
      throw const KosRepositoryException(
        'Koneksi ke server terlalu lama. Silakan coba lagi.',
      );
    } on Exception {
      throw const KosRepositoryException(
        'Terjadi kesalahan saat menyimpan kos baru. Silakan coba lagi.',
      );
    }
  }

  /// Mengubah data kos milik sendiri (`US06-AC1`, `US06-AC2`).
  ///
  /// Melempar [KosRepositoryException] bila server mengembalikan 0 baris
  /// (mis. ditolak RLS karena bukan pemilik atau kos sudah dihapus).
  Future<Kos> updateKos(String id, KosInput input) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const KosRepositoryException('ID kos tidak valid.');
    }
    final validationError = input.validate();
    if (validationError != null) {
      throw KosRepositoryException(validationError);
    }

    try {
      final row = await _ownerDataSource.updateKosRow(
        trimmedId,
        input.toPayload(),
      );
      if (row == null) {
        throw const KosRepositoryException(
          'Kos tidak ditemukan atau Anda tidak memiliki izin untuk mengubah kos ini.',
        );
      }
      return Kos.fromJson(row);
    } on KosRepositoryException {
      rethrow;
    } on PostgrestException catch (e) {
      throw KosRepositoryException(
        _mapPostgrestException(e, 'Gagal memperbarui data kos.'),
      );
    } on SocketException {
      throw const KosRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on TimeoutException {
      throw const KosRepositoryException(
        'Koneksi ke server terlalu lama. Silakan coba lagi.',
      );
    } on Exception {
      throw const KosRepositoryException(
        'Terjadi kesalahan saat memperbarui data kos. Silakan coba lagi.',
      );
    }
  }

  /// Memperbarui sisa kamar kos milik sendiri secara cepat (`US06-AC1`, `US06-AC2`, `US06-AC3`).
  ///
  /// Melempar [KosRepositoryException] bila nilai `< 0`, ID kosong, gagal koneksi,
  /// atau server mengembalikan 0 baris (ditolak RLS / kos tidak ditemukan).
  Future<Kos> updateAvailableRooms(String id, int availableRooms) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const KosRepositoryException('ID kos tidak valid.');
    }
    if (availableRooms < 0) {
      throw const KosRepositoryException(
        'Sisa kamar tidak boleh kurang dari 0.',
      );
    }

    try {
      final row = await _ownerDataSource.updateKosRow(
        trimmedId,
        {'available_rooms': availableRooms},
      );
      if (row == null) {
        throw const KosRepositoryException(
          'Kos tidak ditemukan atau Anda tidak memiliki izin untuk mengubah kos ini.',
        );
      }
      return Kos.fromJson(row);
    } on KosRepositoryException {
      rethrow;
    } on PostgrestException catch (e) {
      throw KosRepositoryException(
        _mapPostgrestException(e, 'Gagal memperbarui sisa kamar.'),
      );
    } on SocketException {
      throw const KosRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on TimeoutException {
      throw const KosRepositoryException(
        'Koneksi ke server terlalu lama. Silakan coba lagi.',
      );
    } on Exception {
      throw const KosRepositoryException(
        'Terjadi kesalahan saat memperbarui sisa kamar. Silakan coba lagi.',
      );
    }
  }

  /// Menghapus permanen kos milik sendiri (`US07-AC1`, `US07-AC3`).
  ///
  /// Melempar [KosRepositoryException] bila server mengembalikan 0 baris
  /// (mis. ditolak RLS karena bukan pemilik atau kos sudah dihapus).
  Future<void> deleteKos(String id) async {
    final trimmedId = id.trim();
    if (trimmedId.isEmpty) {
      throw const KosRepositoryException('ID kos tidak valid.');
    }

    try {
      final deleted = await _ownerDataSource.deleteKosRow(trimmedId);
      if (deleted == null) {
        throw const KosRepositoryException(
          'Kos tidak ditemukan atau Anda tidak memiliki izin untuk menghapus kos ini.',
        );
      }
    } on KosRepositoryException {
      rethrow;
    } on PostgrestException catch (e) {
      throw KosRepositoryException(
        _mapPostgrestException(e, 'Gagal menghapus kos.'),
      );
    } on SocketException {
      throw const KosRepositoryException(
        'Tidak dapat terhubung ke internet. Periksa koneksi lalu coba lagi.',
      );
    } on TimeoutException {
      throw const KosRepositoryException(
        'Koneksi ke server terlalu lama. Silakan coba lagi.',
      );
    } on Exception {
      throw const KosRepositoryException(
        'Terjadi kesalahan saat menghapus kos. Silakan coba lagi.',
      );
    }
  }

  String _mapPostgrestException(PostgrestException error, String fallback) {
    if (error.code == '42501') {
      return 'Anda tidak memiliki izin untuk melakukan tindakan ini.';
    }
    if (error.code == '23514') {
      return 'Data yang dikirim tidak sesuai aturan validasi.';
    }
    if (error.code == '22P02') {
      return 'ID kos tidak valid.';
    }
    return '$fallback Silakan coba lagi.';
  }
}
