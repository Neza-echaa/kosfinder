# Arsitektur Aplikasi: KosFinder (Versi 1)

Dokumen ini mengacu pada [PRD.md](PRD.md) dan [AGENTS.md](../AGENTS.md) dengan pendekatan paling sederhana.

## 1. Komponen Aplikasi (`Screen → Provider → Repository → Supabase`)
| Lapisan | Komponen | Tugas Utama | Story |
|---|---|---|---|
| Konfigurasi | `AppConfig` (`lib/config/app_config.dart`) | Membaca `SUPABASE_URL` & `SUPABASE_ANON_KEY` dari `--dart-define`; gagal cepat bila kosong. | US01–US07 |
| Model | `Kos`, `OwnerProfile`, konstanta fasilitas & tipe (`lib/models/`) | Representasi data bertipe kuat (`monthlyPrice: int`, `availableRooms: int`, `facilities: List<String>`) & mapping JSON. | US01–US07 |
| Repository | `KosRepository` (`lib/repositories/kos_repository.dart`) | Query Supabase: ambil semua kos publik (join `profiles.name`), detail by ID, daftar `"Kos Saya"`, tambah, ubah, hapus kos. | US01–US03, US05–US07 |
| Repository | `AuthRepository` (`lib/repositories/auth_repository.dart`) | Bungkus Supabase Auth: daftar (simpan `name` ke metadata), masuk, logout, & sesi aktif. | US04–US07 |
| Provider | `KosProvider` (`lib/providers/kos_provider.dart`) | State daftar publik, detail kos, loading/error/offline, serta filter lokal (kata kunci area/alamat/nama case-insensitive, harga maksimal, fasilitas logika `DAN`). | US01–US03 |
| Provider | `AuthProvider` (`lib/providers/auth_provider.dart`) | State sesi & profil pemilik, loading/error, aksi daftar/masuk/logout. | US04–US07 |
| Provider | `MyKosProvider` (`lib/providers/my_kos_provider.dart`) | State `"Kos Saya"`, aksi tambah/ubah/hapus kos milik sendiri, & pemicu refresh daftar publik. | US05–US07 |
| Screen | `KosListScreen`, `KosDetailScreen`, `AuthScreen`, `MyKosScreen`, `KosFormScreen`, `AboutScreen` | Menampilkan UI, validasi form, empty state (`"Belum ada kos ditemukan"`), error ramah + `"Coba Lagi"`, serta dialog konfirmasi hapus. | US01–US07 |
| Widget | `KosCard`, `EmptyState`, `ErrorState` (`lib/widgets/`) | Ikon placeholder seragam, badge `"Penuh"` saat sisa kamar `0`, tampilan kosong & error yang dipakai ulang. | US01–US07 |

*Catatan kesederhanaan:* Karena v1 memuat semua kos tanpa paginasi (`PRD §7`), filter pencarian/harga/fasilitas dijalankan di memori pada `KosProvider` agar ketikan pencarian instan tanpa query berulang ke server.

## 2. Daftar Layar dan Alur Navigasi
Navigasi memakai `Navigator` standar Flutter (tanpa package router tambahan). Aplikasi langsung membuka `KosListScreen` tanpa login.

```mermaid
flowchart LR
    List["KosListScreen (Daftar & Filter)"] -->|Tap kartu| Detail["KosDetailScreen (Detail & Salin WA)"]
    List -->|Tap Pemilik - belum login| Auth["AuthScreen (Masuk / Daftar)"]
    List -->|Tap Pemilik - sudah login| Mine["MyKosScreen (Kos Saya & Logout)"]
    List -->|Tap Info| About["AboutScreen (Identitas)"]
    Auth -->|Login / Daftar sukses| Mine
    Mine -->|Tap Tambah / Edit| Form["KosFormScreen (Form Kos)"]
    Mine -->|Tap Hapus| Confirm["Dialog Konfirmasi Hapus"]
    Mine -->|Tap Logout| List
```

- **`KosListScreen`** (`US01`, `US02`): daftar publik, pencarian, filter harga maks & fasilitas chip, ikon Pemilik & About.
- **`KosDetailScreen`** (`US03`): info lengkap kos, nama pemilik, nomor WA/telepon + tombol salin (`Clipboard`), badge `"Penuh"`.
- **`AuthScreen`** (`US04`): tab/mode Masuk dan Daftar (email, password, nama pemilik saat daftar).
- **`MyKosScreen`** (`US04`, `US06`, `US07`): daftar kos milik pemilik aktif, tombol Tambah, Edit, Hapus (konfirmasi), dan Logout.
- **`KosFormScreen`** (`US05`, `US06`): form tambah/edit (harga `int > 0`, kontak angka `>= 9` digit, sisa kamar `int >= 0`, fasilitas chip opsional).
- **`AboutScreen`**: informasi aplikasi dan identitas `2415051035 - Neza Aulia Safitri` (`AGENTS.md`).

## 3. Rencana Database & Aturan Akses (RLS)
Skema lengkap tersedia di [`supabase/migrations/001_init.sql`](../supabase/migrations/001_init.sql).

- **`public.profiles`**: `id uuid PK (FK → auth.users.id)`, `name text NOT NULL`, `created_at timestamptz`. Baris dibuat otomatis lewat trigger `on_auth_user_created` dari metadata `name` saat registrasi (tanpa menyimpan email/password di tabel publik).
- **`public.kos`**:
  - `id uuid PK`, `owner_id uuid NOT NULL DEFAULT auth.uid() (FK → public.profiles.id ON DELETE CASCADE)`.
  - `name`, `area`, `address`, `description` (`text NOT NULL`, tidak kosong).
  - `monthly_price integer NOT NULL CHECK (monthly_price > 0)`.
  - `type text NOT NULL CHECK (type IN ('Putra', 'Putri', 'Campur'))`.
  - `facilities text[] NOT NULL DEFAULT '{}'` (subset dari 6 fasilitas tetap, boleh kosong).
  - `contact_phone text NOT NULL CHECK (contact_phone ~ '^[0-9]{9,}$')`.
  - `available_rooms integer NOT NULL CHECK (available_rooms >= 0)`.
  - `created_at`, `updated_at` (`timestamptz`, diperbarui otomatis oleh trigger).
- **Indeks:** `owner_id`, `monthly_price`, dan GIN pada `facilities`.

**Aturan Akses (Row Level Security):**
| Tabel | `SELECT` | `INSERT` | `UPDATE` | `DELETE` |
|---|---|---|---|---|
| `profiles` | Publik (`anon` & `authenticated`) hanya membaca `id`, `name`, `created_at` | `authenticated` (`auth.uid() = id`) | `authenticated` (`auth.uid() = id`) | Tidak diizinkan (cascade dari `auth.users`) |
| `kos` | Publik (`anon` & `authenticated`) | `authenticated` (`auth.uid() = owner_id`) | `authenticated` (`auth.uid() = owner_id`) | `authenticated` (`auth.uid() = owner_id`) |

*Catatan:* `service_role` key tidak pernah dipakai di aplikasi; pembatasan edit/hapus lintas pemilik (`US06-AC2`, `US07-AC3`) ditegakkan langsung oleh policy RLS di Postgres.

## 4. Konfigurasi Lingkungan (`--dart-define`)
URL proyek dan `anon`/publishable key Supabase **tidak ditulis di kode sumber** dan **tidak di-commit**.
- `AppConfig` membaca nilai lewat `const String.fromEnvironment('SUPABASE_URL')` dan `const String.fromEnvironment('SUPABASE_ANON_KEY')`.
- Saat menjalankan lokal:
  ```bash
  flutter run --dart-define=SUPABASE_URL=<url> --dart-define=SUPABASE_ANON_KEY=<anon_key>
  ```
  (atau memakai `--dart-define-from-file=.env` bila berisi format `KEY=VALUE`; file `.env` sudah diabaikan di `.gitignore`).

## 5. Cara Rilis (Build APK & GitHub Release)
1. Naikkan `version` di `pubspec.yaml` (mis. `1.0.0+1`).
2. Pastikan `flutter analyze` bersih dan `flutter test` lulus.
3. Build APK release:
   ```bash
   flutter build apk --release --dart-define=SUPABASE_URL=<url> --dart-define=SUPABASE_ANON_KEY=<anon_key>
   ```
   Hasil APK berada di `build/app/outputs/flutter-apk/app-release.apk`.
4. Buat tag Git (mis. `git tag v1.0.0 && git push origin v1.0.0`), lalu buat **GitHub Release** di repositori `Neza-echaa/kosfinder`, unggah `app-release.apk`, dan tulis catatan rilis singkat.

## 6. Package yang Dibutuhkan
Belum ditambahkan ke `pubspec.yaml` (menunggu persetujuan sesuai `AGENTS.md`).

| Package | Alasan | Story |
|---|---|---|
| `provider` | State management (`ChangeNotifier`) untuk memisahkan UI dari state loading/error/filter/auth sesuai `AGENTS.md`. | US01–US07 |
| `supabase_flutter` | Klien resmi Supabase untuk Auth (email + password, persistensi sesi) dan query Postgres dengan RLS. | US01–US07 |

Kebutuhan lain memakai bawaan Flutter/Dart: `Navigator` untuk routing (`US01–US07`), `Clipboard` (`flutter/services.dart`) untuk salin nomor WA/telepon (`US03`), serta helper Dart sederhana untuk format Rupiah (`US01–US03`).
