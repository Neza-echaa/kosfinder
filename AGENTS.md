# AGENTS.md — Aturan Kerja Agen AI untuk KosFinder

## Konteks Proyek & Dokumen Acuan
**KosFinder** adalah aplikasi Android untuk membantu mahasiswa dan masyarakat sekitar kampus mencari serta membandingkan kos (tanpa login), dan memungkinkan pemilik kos (dengan login) mempublikasikan serta mengelola kos miliknya sendiri.

Sebelum mengerjakan task, selalu rujuk dokumen berikut (bila sudah tersedia):
- `docs/PRD.md` — kebutuhan produk, scope v1, NFR, user stories, dan acceptance criteria.
- `docs/ARCHITECTURE.md` — arsitektur aplikasi, struktur folder, skema data, dan kebijakan Supabase *(akan ditambahkan)*.
- `docs/TASKS.md` — daftar task beserta ID dan urutan pengerjaan *(akan ditambahkan)*.

## Cara Kerja
- Kerjakan **satu task per permintaan**.
- **Jangan mengubah file di luar cakupan task** yang sedang dikerjakan.
- **Rencanakan dulu** sebelum melakukan perubahan besar atau lintas banyak file.
- Pilih **solusi paling sederhana** yang memenuhi acceptance criteria.
- **Jangan menambah package/dependency** baru di `pubspec.yaml` tanpa persetujuan pemilik proyek.
- Jangan menambah fitur di luar scope yang tercatat di `docs/PRD.md`.

## Teknologi
- **Framework:** Flutter (Android)
- **State Management:** Provider
- **Backend:** Supabase (Auth & Database Postgres)

## Keamanan
- **Tidak ada API key, token, atau password** yang ditulis langsung (*hardcoded*) di dalam kode sumber atau di-commit ke Git. Gunakan konfigurasi `.env` yang sudah diabaikan di `.gitignore`.
- **`service_role` key tidak pernah dipakai** di dalam aplikasi Flutter (hanya gunakan `anon`/publishable key di sisi klien).
- Semua hak akses baca/tulis data **wajib ditegakkan di backend melalui Row Level Security (RLS)** di Supabase, bukan hanya disembunyikan di UI.

## Aturan Git
- **Satu task = satu commit.**
- Pesan commit **wajib menyebut ID task** (contoh: `feat(T01): ...`, `fix(T03): ...`).
- Jangan melakukan push atau perubahan branch tanpa instruksi eksplisit.

## Definition of Done (DoD)
Sebuah task dianggap selesai jika seluruh poin berikut terpenuhi:
1. `flutter analyze` bersih (tanpa error/warning terkait perubahan).
2. `flutter test` lulus.
3. Aplikasi berhasil dijalankan dan dicek di device/emulator yang tersedia.
4. Laporkan secara jujur **apa yang sudah diuji dan apa yang belum diuji**.

## Identitas Aplikasi (Halaman About)
Pada halaman **About** aplikasi KosFinder, tampilkan NIM dan Nama pemilik proyek persis sebagai berikut:
- `2415051035 - Neza Aulia Safitri`
