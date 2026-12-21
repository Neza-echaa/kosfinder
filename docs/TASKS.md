# TASKS: KosFinder (Versi 1)

Urutan task disusun per **vertical slice** mengacu pada [PRD.md](PRD.md), [ARCHITECTURE.md](ARCHITECTURE.md), dan [AGENTS.md](../AGENTS.md). Setiap task = 1 commit menyebut ID task, dan setiap slice menghasilkan aplikasi yang bisa dijalankan.

## Slice 1 — Daftar dan Detail Kos
*Hasil slice:* Aplikasi bisa dijalankan tanpa login; pencari dapat melihat daftar kos, membuka detail & menyalin nomor WA, serta membuka halaman About.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| T01 | Tambah `provider` & `supabase_flutter` (setelah persetujuan), buat `AppConfig` (`--dart-define`), dan inisialisasi Supabase di `main.dart` | US01–US07, NFR Keamanan | `pubspec.yaml`, `pubspec.lock`, `lib/config/app_config.dart`, `lib/main.dart` | `flutter analyze`, `flutter test`, jalankan di RMX3063 dengan `--dart-define` (tidak crash & gagal cepat bila variabel kosong) | Selesai |
| T02 | Buat model `Kos`, `OwnerProfile`, konstanta tipe & 6 fasilitas tetap, serta helper format Rupiah | US01, US03; US01-AC1, US03-AC1 | `lib/models/kos.dart`, `lib/models/owner_profile.dart`, `lib/utils/formatters.dart`, `test/models/kos_test.dart` | Unit test mapping JSON (`fromJson`/`toJson`) & format Rupiah + `flutter analyze` | Selesai |
| T03 | Buat `KosRepository` untuk ambil daftar kos publik (join `profiles.name`) dan detail kos by ID | US01, US03; US01-AC1, US01-AC3, US03-AC2, US03-AC3 | `lib/repositories/kos_repository.dart`, `test/repositories/kos_repository_test.dart` | `flutter test` & `flutter analyze` (uji respons normal, kosong, tidak ditemukan, dan gagal koneksi) | Selesai |
| T04 | Buat `KosProvider` (state loading/error/kosong/data publik & detail) dan daftarkan di `MultiProvider` | US01, US03; US01-AC1, US01-AC2, US01-AC3, US03-AC2, US03-AC3 | `lib/providers/kos_provider.dart`, `lib/main.dart`, `test/providers/kos_provider_test.dart` | Unit test state loading/success/empty/error + `flutter analyze` | Selesai |
| T05 | Buat widget `KosCard`, `EmptyState`, `ErrorState`, dan `KosListScreen` sebagai halaman awal aplikasi | US01; US01-AC1, US01-AC2, US01-AC3 | `lib/widgets/kos_card.dart`, `lib/widgets/empty_state.dart`, `lib/widgets/error_state.dart`, `lib/screens/kos_list_screen.dart`, `lib/main.dart`, `test/widget_test.dart` | Jalankan di RMX3063: cek daftar, badge `"Penuh"` (kamar `0`), state kosong, dan mode pesawat (`"Coba Lagi"`) | selesai |
| T06 | Buat `KosDetailScreen` (info lengkap, nama pemilik, nomor WA + tombol salin `Clipboard`, badge `"Penuh"`, state error/tidak ditemukan) & hubungkan dari daftar | US03; US03-AC1, US03-AC2, US03-AC3 | `lib/screens/kos_detail_screen.dart`, `lib/screens/kos_list_screen.dart` | Jalankan di RMX3063: buka detail, salin nomor lalu tempel untuk cek clipboard, uji offline & ID tidak ada | Selesai |
| T07 | Buat `AboutScreen` menampilkan `2415051035 - Neza Aulia Safitri` & sambungkan ikon Info di `KosListScreen` | `AGENTS.md` (Halaman About) | `lib/screens/about_screen.dart`, `lib/screens/kos_list_screen.dart` | Jalankan di RMX3063: ketuk ikon Info dan pastikan teks NIM & Nama tampil tepat | Selesai |

## Slice 2 — Pencarian dan Filter
*Hasil slice:* Aplikasi bisa dijalankan; pencari dapat mencari area/alamat/nama serta menyaring harga maksimal dan fasilitas (`DAN`) secara instan.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| T08 | Tambah logika pencarian teks bebas (case-insensitive), filter harga maks, filter fasilitas logika `DAN`, dan reset filter di `KosProvider` | US02; US02-AC1, US02-AC2, US02-AC3 | `lib/providers/kos_provider.dart`, `test/providers/kos_provider_test.dart` | Unit test pencarian area/alamat/nama, kombinasi harga + beberapa fasilitas `DAN`, dan hasil kosong | Selesai |
| T09 | Tambah kolom pencarian dan bottom-sheet filter (harga maks & 6 chip fasilitas + reset) di `KosListScreen` | US02; US02-AC1, US02-AC2, US02-AC3 | `lib/screens/kos_list_screen.dart`, `lib/widgets/filter_sheet.dart` | Jalankan di RMX3063: uji huruf besar/kecil, filter harga & banyak fasilitas, hasil kosong `"Belum ada kos ditemukan"`, dan offline | Selesai |

## Slice 3 — Login Pemilik
*Hasil slice:* Aplikasi bisa dijalankan; pemilik dapat daftar, masuk ke halaman `"Kos Saya"`, dan keluar (*logout*).

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| T10 | Buat `AuthRepository` (daftar dengan metadata `name`, masuk, logout, sesi aktif) dan `AuthProvider` lalu daftarkan di `MultiProvider` | US04; US04-AC1, US04-AC2, US04-AC3 | `lib/repositories/auth_repository.dart`, `lib/providers/auth_provider.dart`, `lib/main.dart`, `test/providers/auth_provider_test.dart` | Unit test state auth sukses/gagal/logout + `flutter analyze` | Selesai |
| T11 | Buat `AuthScreen` (mode Masuk & Daftar email/password + nama pemilik) dan hubungkan ikon Pemilik di `KosListScreen` | US04; US04-AC1, US04-AC2, US04-AC3 | `lib/screens/auth_screen.dart`, `lib/screens/kos_list_screen.dart` | Jalankan di RMX3063: daftar akun baru, login akun terdaftar, uji password salah, email duplikat, dan mode offline | Selesai |
| T12 | Buat kerangka `MyKosScreen` dengan proteksi sesi login dan tombol Logout kembali ke `KosListScreen` | US04; US04-AC2 | `lib/screens/my_kos_screen.dart`, `lib/screens/auth_screen.dart`, `lib/screens/kos_list_screen.dart` | Jalankan di RMX3063: login masuk ke `"Kos Saya"`, tekan Logout, pastikan sesi berakhir & ikon Pemilik membuka `AuthScreen` lagi | Selesai |

## Slice 4 — Tambah, Ubah, Hapus Kos Milik Sendiri
*Hasil slice:* Aplikasi v1 lengkap bisa dijalankan; pemilik mengelola banyak kos miliknya sendiri dan akses lintas pemilik ditolak RLS.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| T13 | Lengkapi `KosRepository` (ambil `"Kos Saya"`, tambah, ubah & hapus dengan pengecekan 0 baris RLS) dan buat `MyKosProvider` | US05, US06, US07; US05-AC1, US05-AC3, US06-AC1, US06-AC2, US07-AC1, US07-AC3 | `lib/repositories/kos_repository.dart`, `lib/providers/my_kos_provider.dart`, `lib/main.dart`, `test/providers/my_kos_provider_test.dart` | Unit test tambah/ubah/hapus, simulasi error offline, dan respons 0 baris (RLS) + `flutter analyze` | Selesai |
| T14 | Buat `KosFormScreen` (mode tambah & edit) dengan validasi wajib (harga `int > 0`, kontak angka `>= 9` digit, sisa kamar `int >= 0`, fasilitas chip opsional) | US05, US06; US05-AC1, US05-AC2, US05-AC3, US06-AC1, US06-AC3 | `lib/screens/kos_form_screen.dart`, `test/screens/kos_form_screen_test.dart` | Widget test validasi input wajib/salah + jalankan di RMX3063 untuk simpan saat online & offline (`"Coba Lagi"`) | Selesai |
| T15 | Lengkapi `MyKosScreen` dengan daftar kos milik pemilik, tombol Tambah/Edit, dialog konfirmasi Hapus permanen, dan refresh daftar publik | US05, US06, US07; US05-AC1, US06-AC1, US07-AC1, US07-AC2, US07-AC3 | `lib/screens/my_kos_screen.dart`, `lib/screens/kos_list_screen.dart` | Jalankan di RMX3063: tambah 2 kos, edit data, batal hapus, hapus permanen, cek perubahan langsung tampil di daftar publik | Selesai |
| T16 | Verifikasi penolakan RLS lintas akun (Pemilik B mencoba ubah & hapus kos Pemilik A) dan lengkapi uji regresi dasar | US06, US07; US06-AC2, US07-AC3, NFR Keamanan | `test/security_rls_test.dart` *(atau dokumentasi hasil uji bila manual)* | Uji 2 akun (A & B): kirim `UPDATE`/`DELETE` kos A memakai token B → pastikan 0 baris berubah & data A tetap utuh | Selesai |

## Slice 5 (Bonus) — Ketersediaan Kamar
*Hasil slice:* Aplikasi bisa dijalankan dengan pembaruan cepat sisa kamar langsung dari `"Kos Saya"` dan sinkronisasi instan badge `"Penuh"`.

| ID | Tujuan | Story & AC | File yang Boleh Diubah | Cara Menguji | Status |
|---|---|---|---|---|---|
| T17 | Tambah fungsi `updateAvailableRooms` di `KosRepository` dan `MyKosProvider` (validasi `integer >= 0` & cek 0 baris RLS) | US06; US06-AC1, US06-AC2, US06-AC3 | `lib/repositories/kos_repository.dart`, `lib/providers/my_kos_provider.dart`, `test/providers/my_kos_provider_test.dart` | Unit test update ke `0` & `> 0`, tolak nilai `< 0`, dan tangani gagal koneksi | Selesai |
| T18 | Tambah kontrol cepat `-` / `+` sisa kamar di kartu `"Kos Saya"` dan sinkronkan refresh ke `KosListScreen` & `KosDetailScreen` | US01, US03, US06; US01-AC1, US03-AC1, US06-AC1 | `lib/screens/my_kos_screen.dart`, `lib/screens/kos_list_screen.dart` | Jalankan di RMX3063: turunkan sisa kamar ke `0` → pastikan badge `"Penuh"` muncul di daftar & detail; naikkan ke `1` → badge hilang | Selesai |
