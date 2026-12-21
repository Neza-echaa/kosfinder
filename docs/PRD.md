# PRD: KosFinder (Versi 1)

## 1. Masalah dan Tujuan Terukur
**Masalah:** Informasi kos tersebar di media sosial, grup WhatsApp, dan dari mulut ke mulut sehingga pencari sulit membandingkan harga dan fasilitas, sementara pemilik kesulitan memperbarui ketersediaan kamar.

**Tujuan terukur v1:**
- Pencari dapat melihat daftar kos, membandingkan harga/tipe/fasilitas/sisa kamar, dan menemukan kos berdasarkan area/harga/fasilitas tanpa login dalam ≤ 3 langkah.
- 100% kos yang tersimpan memiliki data wajib lengkap (termasuk nomor kontak WA/telepon dan sisa kamar `integer >= 0`).
- Pemilik dapat menambah, mengubah (termasuk sisa kamar), atau menghapus kos miliknya sendiri dan perubahan langsung tercermin di daftar publik (< 3 detik pada koneksi normal).
- 0 kasus perubahan/penghapusan kos oleh pemilik lain (100% diblokir oleh kebijakan otorisasi Supabase).

## 2. Pengguna
- **Pencari Kos** (mahasiswa/masyarakat sekitar kampus, fokus awal Singaraja dan sekitarnya): mengakses tanpa login untuk melihat, mencari, menyaring, dan membaca detail kos.
- **Pemilik Kos**: mendaftar/masuk dengan email + password untuk mengelola satu atau lebih kos miliknya sendiri.

## 3. Scope Versi 1
**Masuk (In-Scope):**
- Daftar kos publik memuat semua kos sekaligus (tanpa paginasi) dengan ikon/placeholder seragam dan badge `"Penuh"` bila sisa kamar `0`.
- Pencarian teks bebas (area/alamat/nama kos, tidak peka huruf besar/kecil), filter harga maksimal, dan filter fasilitas tetap (`WiFi`, `AC`, `Kamar Mandi Dalam`, `Parkir Motor`, `Dapur`, `Kasur/Lemari`) dengan logika `DAN`.
- Halaman detail kos berisi nama kos, area, alamat lengkap, harga bulanan (`integer > 0`), tipe kos (`Putra`/`Putri`/`Campur`), fasilitas (opsional, boleh 0), deskripsi singkat, sisa kamar, nama pemilik (otomatis dari profil akun), dan nomor kontak WA/telepon (hanya angka, minimal 9 digit) dengan tombol salin nomor sederhana.
- Registrasi, login, dan logout pemilik (Supabase Auth: email + password, simpan nama pemilik di profil akun).
- Halaman terpisah `"Kos Saya"` dan CRUD kos milik sendiri (1 pemilik boleh banyak kos; semua field wajib kecuali fasilitas; hapus permanen dengan dialog konfirmasi).
- Penanganan kondisi kosong (`"Belum ada kos ditemukan"`) dan gagal koneksi/offline (pesan ramah + tombol `"Coba Lagi"`, tidak crash).

**TIDAK Masuk (Out-of-Scope):**
- Pembayaran online, chat dalam aplikasi, ulasan & rating, rekomendasi AI, verifikasi identitas pemilik, upload foto/URL foto, dan peta.
- Verifikasi email, lupa password, peran admin, arsip/soft-delete, pengurutan rumit, batas jumlah kos, dan cek anti-duplikat.

## 4. Non-Functional Requirements (NFR)
- **Keamanan:** Operasi tulis (`INSERT`/`UPDATE`/`DELETE`) hanya diizinkan bagi pemilik terautentikasi atas kos miliknya sendiri (uji: request lintas akun ke Supabase ditolak / 0 baris terpengaruh). Konfigurasi rahasia disimpan di `.env` yang diabaikan Git (uji: `git check-ignore .env`).
- **Keandalan:** Saat offline/timeout, 100% aksi jaringan menampilkan pesan ramah + tombol `"Coba Lagi"` tanpa crash (uji: matikan jaringan pada layar daftar, filter, detail, auth, dan CRUD).
- **Kemudahan Pakai:** Pencari dapat membuka daftar tanpa login serta menjangkau filter atau detail dalam ≤ 2 ketukan; semua pesan validasi, kosong, dan error memakai bahasa Indonesia jelas (uji: walkthrough pengguna baru).
- **Performa:** Daftar dan hasil filter tampil ≤ 3 detik pada jaringan stabil dengan 50 data kos tanpa freeze saat mengetik pencarian (uji: jalankan di perangkat Android fisik seperti RMX3063).
- **Privasi:** Pencari tidak menyerahkan data pribadi; password dikelola Supabase Auth (tidak disimpan plaintext di tabel publik); API publik hanya memaparkan data kos, nama pemilik, dan nomor WA/telepon (uji: inspeksi respons publik tanpa token).

## 5. User Stories
- **US01:** Sebagai pencari kos, saya ingin melihat daftar kos tanpa login, agar dapat langsung membandingkan pilihan kos.
- **US02:** Sebagai pencari kos, saya ingin mencari berdasarkan teks area/alamat/nama dan menyaring harga maksimal serta fasilitas, agar cepat menemukan kos sesuai kebutuhan.
- **US03:** Sebagai pencari kos, saya ingin melihat detail lengkap suatu kos beserta kontak pemilik, agar dapat mempertimbangkan dan menghubungi pemilik.
- **US04:** Sebagai pemilik kos, saya ingin mendaftar, masuk, dan keluar (logout) dengan email dan password, agar dapat mengakses dan mengamankan sesi pengelolaan `"Kos Saya"`.
- **US05:** Sebagai pemilik kos, saya ingin menambah data kos baru, agar kos saya tampil bagi pencari.
- **US06:** Sebagai pemilik kos, saya ingin mengubah data dan sisa kamar kos milik saya sendiri, agar informasi selalu mutakhir.
- **US07:** Sebagai pemilik kos, saya ingin menghapus kos milik saya sendiri setelah konfirmasi, agar kos yang tidak relevan tidak lagi tampil.

## 6. Acceptance Criteria
**US01 — Daftar Kos**
- **US01-AC1:** *Given* terdapat data kos di Supabase (termasuk kos dengan sisa kamar `0`), *When* pencari membuka aplikasi tanpa login, *Then* semua kos tampil dengan ikon placeholder seragam, harga bulanan, tipe, area, fasilitas, dan kos bersisa `0` tetap tampil dengan badge `"Penuh"`.
- **US01-AC2:** *Given* belum ada data kos tersimpan, *When* pencari membuka daftar kos, *Then* tampil pesan `"Belum ada kos ditemukan"`.
- **US01-AC3:** *Given* perangkat sedang offline/gagal terhubung ke server, *When* pencari membuka daftar kos, *Then* aplikasi tidak crash dan menampilkan pesan error ramah dengan tombol `"Coba Lagi"`.

**US02 — Cari & Filter Kos**
- **US02-AC1:** *Given* tersedia beberapa kos di daftar, *When* pencari mengetik kata kunci bebas (mis. huruf kecil/besar campur), *Then* sistem menampilkan kos yang kata kuncinya cocok pada area, alamat lengkap, atau nama kos secara case-insensitive.
- **US02-AC2:** *Given* pencari mengisi harga maksimal (angka) dan/atau memilih satu atau lebih fasilitas tetap, *When* filter diterapkan, *Then* hanya kos dengan harga `<=` harga maksimal dan memiliki **semua** fasilitas terpilih (logika `DAN`) yang ditampilkan.
- **US02-AC3:** *Given* tidak ada kos yang cocok (atau koneksi gagal saat menyaring), *When* hasil dimuat, *Then* tampil `"Belum ada kos ditemukan"` (atau pesan error ramah + tombol `"Coba Lagi"` tanpa crash bila gagal koneksi).

**US03 — Detail Kos**
- **US03-AC1:** *Given* pencari berada di daftar kos, *When* pencari memilih salah satu kos, *Then* halaman detail menampilkan nama kos, area, alamat lengkap, harga bulanan, tipe kos, fasilitas, deskripsi singkat, sisa kamar (badge `"Penuh"` bila `0`), nama pemilik (dari profil akun), nomor WA/telepon beserta tombol salin nomor sederhana, dan ikon placeholder seragam.
- **US03-AC2:** *Given* koneksi gagal saat membuka detail, *When* data detail diminta, *Then* aplikasi tidak crash dan menampilkan pesan error ramah + tombol `"Coba Lagi"`.
- **US03-AC3:** *Given* kos yang dipilih baru dihapus pemilik, *When* detail dimuat, *Then* aplikasi tidak crash dan menampilkan pesan bahwa data tidak ditemukan.

**US04 — Daftar & Masuk Pemilik**
- **US04-AC1:** *Given* pemilik mengisi nama pemilik, email valid yang belum terdaftar, dan password, *When* menekan daftar, *Then* akun dibuat melalui Supabase Auth dan pemilik dapat menggunakan fitur pengelolaan kos.
- **US04-AC2:** *Given* akun sudah terdaftar, *When* pemilik masuk dengan email dan password yang benar, *Then* sesi autentikasi aktif dan pemilik diarahkan ke halaman `"Kos Saya"`; saat menekan tombol keluar (*logout*), sesi berakhir dan akses `"Kos Saya"` tertutup.
- **US04-AC3:** *Given* kredensial salah, email sudah dipakai, atau koneksi gagal, *When* pemilik mengirim form daftar/masuk, *Then* tampil pesan error ramah tanpa crash dan akses pengelolaan tetap tertutup.

**US05 — Tambah Kos**
- **US05-AC1:** *Given* pemilik sudah login dan mengisi seluruh field wajib (nama kos, area, alamat, harga `integer > 0`, tipe `Putra`/`Putri`/`Campur`, deskripsi singkat, nomor kontak WA/telepon hanya angka minimal 9 digit, sisa kamar `integer >= 0`; fasilitas opsional boleh 0), *When* menyimpan kos, *Then* data tersimpan terikat ke ID pemilik (nama pemilik otomatis dari profil akun) di Supabase dan tampil di daftar publik serta `"Kos Saya"`; pemilik dapat mengulangi untuk banyak kos.
- **US05-AC2:** *Given* ada field wajib yang kosong (termasuk nomor kontak WA/telepon), nomor kontak berisi non-angka atau `< 9` digit, harga `<= 0`/bukan integer, atau sisa kamar `< 0`, *When* pemilik menekan simpan, *Then* penyimpanan ditolak dengan pesan validasi jelas.
- **US05-AC3:** *Given* koneksi gagal saat menyimpan kos baru, *When* pemilik menekan simpan, *Then* tampil pesan error ramah + tombol `"Coba Lagi"` tanpa crash dan data tidak terduplikasi.

**US06 — Ubah Kos Milik Sendiri**
- **US06-AC1:** *Given* pemilik login membuka kos miliknya sendiri, *When* mengubah data (mis. sisa kamar menjadi `0`) dengan input valid dan menyimpan, *Then* perubahan tersimpan di Supabase dan badge `"Penuh"` tampil di daftar publik.
- **US06-AC2:** *Given* pemilik login mencoba mengubah kos milik pemilik lain (lewat UI maupun permintaan langsung ke Supabase), *When* permintaan update dikirim, *Then* backend menolak aksi tersebut dan data kos orang lain tidak berubah.
- **US06-AC3:** *Given* koneksi gagal atau field wajib dikosongkan (termasuk nomor kontak WA/telepon), *When* pemilik menyimpan perubahan, *Then* perubahan ditolak dengan pesan validasi/error ramah (+ tombol `"Coba Lagi"` untuk gagal koneksi) tanpa crash.

**US07 — Hapus Kos Milik Sendiri**
- **US07-AC1:** *Given* pemilik login menekan hapus pada kos miliknya sendiri, *When* menyetujui dialog konfirmasi, *Then* kos terhapus permanen dari Supabase dan hilang dari daftar publik.
- **US07-AC2:** *Given* dialog konfirmasi hapus sedang tampil, *When* pemilik memilih batal, *Then* kos tidak terhapus dan tetap tampil.
- **US07-AC3:** *Given* pemilik login mencoba menghapus kos milik pemilik lain (atau koneksi gagal saat menghapus), *When* permintaan hapus dikirim, *Then* backend menolak / aplikasi menampilkan pesan error ramah (+ tombol `"Coba Lagi"` untuk gagal koneksi) dan data tidak hilang secara tidak sah.

## 7. Keputusan Final (Hasil Klarifikasi)
1. **Fasilitas opsional:** Pemilik boleh menyimpan kos dengan `0` fasilitas yang dipilih (tidak wajib minimal 1).
2. **Logika filter fasilitas:** Memakai logika **`DAN`** — kos harus memiliki semua fasilitas yang dipilih pencari.
3. **Logout & halaman "Kos Saya":** Tombol keluar (*logout*) wajib tersedia, dan daftar `"Kos Saya"` dipisahkan dari daftar publik.
4. **Salin nomor kontak:** Tombol salin nomor WA/telepon sederhana disertakan di halaman detail kos.
5. **Validasi nomor & harga:** Nomor WA/telepon wajib hanya angka dengan minimal 9 digit; harga bulanan wajib `integer > 0`.
6. **Nama pemilik:** Otomatis mengikuti profil akun pemilik (tidak diketik ulang di form per kos).
7. **Paginasi daftar publik:** Memuat semua kos sekaligus di versi 1 (tanpa paginasi).
