# KosFinder

Aplikasi mobile pencarian dan pengelolaan kos berbasis **Flutter** dan **Supabase**, dikembangkan untuk tugas **Worksheet 11b — Vibe Coding Terstruktur** (Pemrograman Berbasis Mobile).

## Identitas
- **Nama:** Neza Aulia Safitri
- **NIM:** 2415051035
- **Repository:** https://github.com/Neza-echaa/kosfinder
- **Rilis APK:** https://github.com/Neza-echaa/kosfinder/releases/tag/v0.1.0

## Fitur Utama
### Pencari Kos (tanpa login)
- Melihat daftar kos yang tersimpan di database Supabase.
- Melihat detail kos (harga, tipe, alamat, fasilitas, sisa kamar, dan kontak pemilik).
- Mencari kos berdasarkan area (*case-insensitive*) serta memfilter harga maksimal dan fasilitas.
- Penanganan state kosong dan error koneksi dengan pesan ramah serta tombol **Coba Lagi**.
- Halaman **About** berisi informasi aplikasi, NIM, dan Nama pengembang.

### Pemilik Kos (dengan login)
- Registrasi, login, dan logout menggunakan Supabase Auth.
- Menambah, mengubah, dan menghapus kos **milik sendiri** (dengan dialog konfirmasi hapus).
- **Fitur Bonus (Slice 5):** kontrol cepat ketersediaan kamar (`-` / `+`) langsung di halaman **Kos Saya** yang otomatis menyinkronkan badge **Penuh** ke daftar publik dan halaman detail.
- Keamanan hak akses ditegakkan langsung di backend menggunakan **Row Level Security (RLS)** Supabase.

## Batasan Versi 1 (v0.1.0)
Sesuai `docs/PRD.md`, versi pertama **tidak mencakup**:
- Pembayaran online
- Chat di dalam aplikasi
- Ulasan dan rating
- Rekomendasi AI
- Verifikasi identitas pemilik
- Upload foto kos
- Peta interaktif

## Cara Menjalankan di Lokal
1. Pastikan **Flutter SDK** sudah terpasang dan proyek Supabase aktif (skema telah dijalankan dari `supabase/migrations/001_init.sql`).
2. Buat file `.env` di root proyek (file ini sudah masuk `.gitignore` dan **tidak boleh** di-commit) dengan isi:
   ```env
   SUPABASE_URL=https://YOUR_PROJECT_ID.supabase.co
   SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY