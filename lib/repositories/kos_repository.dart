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

/// Kontrak sumber data kos agar [KosRepository] mudah diuji tanpa jaringan.
abstract class KosDataSource {
  Future<List<Map<String, dynamic>>> fetchPublicKosRows();
  Future<Map<String, dynamic>?> fetchKosRowById(String id);
}

/// Implementasi [KosDataSource] yang terhubung ke Supabase Postgres.
class SupabaseKosDataSource implements KosDataSource {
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
}

/// Repository untuk membaca data kos publik dan detail kos.
class KosRepository {
  KosRepository({KosDataSource? dataSource}) : _customDataSource = dataSource;

  final KosDataSource? _customDataSource;

  KosDataSource get _dataSource =>
      _customDataSource ?? SupabaseKosDataSource();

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
}
