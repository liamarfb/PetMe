# Product Requirements Document (PRD): PetMe

## 1. Masalah dan Tujuan
* **Masalah:** Informasi adopsi dan jual beli hewan peliharaan tersebar di berbagai grup media sosial tanpa penyaringan kelayakan calon pengadopsi, rawan penipuan transaksi tanpa rekening bersama (rekber), serta berisiko meloloskan perdagangan satwa dilindungi.
* **Tujuan Terukur:**
  1. Menyediakan katalog adopsi dan jual beli hewan berbasis Supabase dengan waktu muat daftar $< 2$ detik pada koneksi normal.
  2. Menerapkan penyaringan (*screening*) kuesioner pada 100% pengajuan adopsi sebelum disetujui pemilik.
  3. Mengamankan 100% transaksi berbayar menggunakan status penahanan dana Rekber internal dengan mekanisme auto-selesai $2 \times 24$ jam.
  4. Memblokir 100% unggahan iklan yang mengandung kata kunci satwa dilindungi.

## 2. Pengguna
* **Guest (Pengguna Belum Login):** Dapat melihat daftar hewan, mencari/menyaring hewan, dan membuka detail hewan tanpa membuat akun.
* **Authenticated User (Pengguna Terdaftar - Akun Fleksibel):**
  * **Sebagai Adopter / Buyer:** Mengajukan adopsi (mengisi kuesioner), membeli hewan via simulasi pembayaran & Rekber, melakukan *in-app chat*, dan mengonfirmasi penerimaan hewan.
  * **Sebagai Owner / Seller:** Memposting iklan hewan (adopsi/jual), menyetujui/menolak pengajuan adopsi, memproses serah terima hewan, dan mengelola listing miliknya sendiri.

## 3. Scope Versi 1
* **Masuk dalam Scope (In-Scope):**
  * Autentikasi email & password (Supabase Auth) serta manajemen profil & lokasi dropdown (Provinsi, Kota/Kabupaten).
  * Katalog hewan (Kucing, Anjing, Kelinci, Burung, Hamster, Ikan Hias, Reptil non-dilindungi) dengan badge `ADOPSI` / `DIJUAL`, info medis/vaksin, dan *wishlist*.
  * Posting hewan dengan upload foto (Supabase Storage) dan *hard-rule* penolakan satwa dilindungi.
  * Pengajuan adopsi berbasis kuesioner kelayakan dan persetujuan pemilik.
  * Transaksi jual beli / biaya adopsi dengan simulasi *payment gateway*, penahanan dana Rekber, komplain, dan auto-selesai $2 \times 24$ jam.
  * *In-app realtime chat* per hewan antara calon pembeli/pengadopsi dan pemilik.
* **TIDAK Masuk dalam Scope (Out-of-Scope):**
  * Integrasi *payment gateway* uang asli (Midtrans/Xendit produksi) maupun pencairan dana ke rekening bank nyata.
  * Pencarian berbasis koordinat GPS / peta interaktif dan integrasi logistik/kurir pengiriman eksternal.
  * Sistem ulasan/rating pengguna, forum komunitas, dan verifikasi KTP/dokumen identitas resmi.

## 4. Non-Functional Requirements (NFR)
* **Keamanan:** Hak akses CRUD data dan pergantian status Rekber ditegakkan di backend melalui *Row Level Security (RLS)* dan fungsi database Supabase, bukan hanya menyembunyikan tombol di UI; kunci rahasia dibaca via `--dart-define`.
* **Keandalan:** Aplikasi menampilkan pesan galat yang informatif dan tidak *crash* ketika koneksi internet terputus atau server Supabase gagal merespons.
* **Kemudahan Pakai:** Pemisahan alur Adopsi dan Jual Beli ditandai badge warna kontras; seluruh alur utama dapat diselesaikan maksimal dalam 4 langkah layar.
* **Performa:** Foto hewan dikompresi di aplikasi menjadi $\le 2\text{ MB}$ sebelum diunggah ke Supabase Storage; daftar katalog menampilkan data maksimal 2 detik.
* **Privasi:** Nomor telepon dan detail jawaban kuesioner adopsi hanya dapat diakses oleh pemilik hewan terkait dan pengaju yang bersangkutan.

## 5. User Stories
* **US01:** Sebagai Guest atau Pengguna, saya ingin melihat daftar dan detail hewan peliharaan, agar dapat mengetahui kondisi, status vaksin, lokasi, dan harga/status adopsi hewan.
* **US02:** Sebagai Guest atau Pengguna, saya ingin mencari dan menyaring hewan berdasarkan kategori, tipe (adopsi/jual), dan lokasi dropdown, agar menemukan hewan yang sesuai.
* **US03:** Sebagai Pengguna Terdaftar, saya ingin mendaftar, masuk, dan keluar akun, agar dapat bertransaksi atau memposting hewan.
* **US04:** Sebagai Owner, saya ingin menambah, mengubah, dan menghapus listing hewan milik saya sendiri (dengan blokir satwa dilindungi), agar hewan saya dapat diadopsi atau dibeli.
* **US05:** Sebagai Adopter, saya ingin mengajukan adopsi dengan mengisi kuesioner kelayakan dan memantau persetujuan Owner, agar dapat mengadopsi hewan secara resmi.
* **US06:** Sebagai Buyer dan Seller, saya ingin melakukan transaksi jual beli melalui simulasi pembayaran dan Rekber (termasuk konfirmasi terima, komplain, dan auto-selesai $2 \times 24$ jam), agar transaksi aman.
* **US07:** Sebagai Pengguna Terdaftar, saya ingin mengirim pesan *real-time* kepada pemilik hewan dan menyimpan hewan ke wishlist, agar dapat berdiskusi sebelum bertransaksi.

## 6. Acceptance Criteria (AC)
* **US01-AC1:** *Given* pengguna membuka beranda dengan internet aktif, *When* data dimuat dari Supabase, *Then* daftar kartu hewan tampil lengkap dengan foto, nama, kategori, lokasi, dan badge `ADOPSI` atau `DIJUAL`.
* **US01-AC2 (Data Kosong):** *Given* belum ada hewan berstatus `available` di database, *When* beranda dimuat, *Then* tampil pesan *"Belum ada hewan tersedia saat ini"*.
* **US01-AC3 (Koneksi Gagal):** *Given* perangkat tidak memiliki koneksi internet, *When* pengguna memuat beranda atau detail hewan, *Then* aplikasi menampilkan pesan gagal memuat koneksi dan tombol *"Coba Lagi"* tanpa *crash*.
* **US02-AC1:** *Given* pengguna berada di beranda, *When* memilih filter kategori *"Kucing"*, tipe *"Adopsi"*, dan Provinsi/Kota tertentu, *Then* hanya hewan yang memenuhi seluruh kriteria tersebut yang ditampilkan.
* **US02-AC2 (Hasil Kosong):** *Given* kata kunci pencarian atau kombinasi filter tidak cocok dengan data mana pun, *When* pencarian dijalankan, *Then* tampil pesan *"Hewan yang kamu cari tidak ditemukan"*.
* **US03-AC1:** *Given* pengguna mengisi email dan password valid pada halaman Register/Login, *When* tombol dikirim, *Then* akun terautentikasi via Supabase Auth dan profil otomatis terbentuk di tabel `profiles`.
* **US03-AC2:** *Given* pengguna sudah login, *When* menekan tombol Logout di halaman Profil, *Then* sesi dihapus dan pengguna kembali ke mode Guest.
* **US04-AC1:** *Given* Owner mengisi form tambah hewan peliharaan umum dan mencentang pernyataan bukan satwa dilindungi, *When* disimpan, *Then* foto terunggah ke Storage dan data tersimpan di tabel `pets`.
* **US04-AC2 (Hard-Rule Satwa Dilindungi):** *Given* Owner memasukkan nama/ras satwa dilindungi (misal *"Kukang"* atau *"Elang"*), *When* menekan simpan, *Then* sistem menolak penyimpanan dan menampilkan peringatan pelanggaran aturan satwa dilindungi.
* **US04-AC3 (Akses Ditolak):** *Given* Pengguna B login, *When* mencoba mengubah atau menghapus data hewan milik Pengguna A (baik lewat UI maupun permintaan API langsung), *Then* backend RLS menolak operasi tersebut.
* **US05-AC1:** *Given* Adopter membuka detail hewan berstatus `ADOPSI`, *When* mengisi seluruh kuesioner kelayakan dan menekan kirim, *Then* pengajuan tersimpan dengan status `pending` dan tampil di daftar pengajuan milik Owner.
* **US05-AC2:** *Given* Owner menyetujui salah satu pengajuan adopsi, *When* tombol *"Terima"* ditekan, *Then* status pengajuan menjadi `approved` dan status hewan berubah menjadi `adopted` (jika gratis) atau masuk ke pembayaran Rekber (jika berbiaya).
* **US06-AC1:** *Given* Buyer menekan *"Beli Sekarang"*, memilih metode bayar simulasi, dan menekan *"Simulasi Konfirmasi Bayar"*, *When* diproses, *Then* status transaksi menjadi `escrow_held` dan status hewan terkunci menjadi `reserved`.
* **US06-AC2:** *Given* Seller sudah mengubah status menjadi `delivered`, *When* Buyer menekan *"Hewan Diterima"* ATAU waktu telah melewati $2 \times 24$ jam tanpa komplain, *Then* status menjadi `completed` dan saldo Rekber masuk ke `wallet_balance` Seller.
* **US06-AC3 (Komplain):** *Given* transaksi berstatus `delivered` dan belum melewati $2 \times 24$ jam, *When* Buyer menekan *"Ajukan Komplain"*, *Then* status berubah menjadi `disputed` dan pencairan dana ke Seller ditahan.
* **US07-AC1:** *Given* Adopter/Buyer login dan membuka detail hewan, *When* menekan ikon Wishlist, *Then* hewan tersimpan ke daftar favorit; dan *When* mengirim pesan di ruang chat hewan tersebut, *Then* pesan langsung muncul secara *real-time* di layar penerima.

## 7. Pertanyaan yang Masih Ambigu (Untuk Konfirmasi SE)
1. **Penyelesaian Status `disputed` (Komplain):** Karena versi 1 tidak memiliki panel Admin khusus, bagaimana skenario demo penyelesaian jika transaksi berstatus `disputed`—apakah cukup berhenti pada status *"Dalam Peninjauan"* atau disediakan tombol simulasi *"Selesaikan Komplain (Refund ke Buyer)"*?
2. **Penarikan Saldo Wallet Seller:** Setelah dana Rekber masuk ke `wallet_balance` Seller, apakah cukup menampilkan riwayat penambahan saldo di profil atau perlu tombol simulasi *"Tarik Saldo ke Rekening"*?
3. **Batas Maksimal Foto per Listing:** Berapa jumlah maksimal foto yang boleh diunggah dalam satu postingan hewan (misalnya maksimal 3 foto per hewan)?