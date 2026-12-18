# AGENTS.md — Aturan Kerja Proyek PetMe

Dokumen ini adalah pedoman wajib bagi seluruh anggota tim maupun asisten AI (*coding agent*) yang berkontribusi pada proyek **PetMe** (Aplikasi Mobile Adopsi & Jual Beli Hewan Peliharaan).

---

## 1. Konteks Proyek & Tech Stack
* **Nama Proyek:** PetMe (Versi 1 / v0.1.0)
* **Deskripsi:** Platform mobile adopsi dan jual beli hewan peliharaan dengan kuesioner kelayakan adopsi, penahanan dana Rekber internal (auto-selesai $2 \times 24$ jam), *in-app realtime chat*, dan *hard-rule* pemblokiran satwa dilindungi.
* **Tech Stack:** Flutter (Dart), Provider (`ChangeNotifier`), Supabase (Auth, PostgreSQL + RLS, Storage, Realtime), dan GitHub.
* **Pola Arsitektur:** `Screen` $\rightarrow$ `Provider` $\rightarrow$ `Repository` $\rightarrow$ `Supabase`.

---

## 2. Dokumen Acuan Wajib
Sebelum menulis atau mengubah kode, selalu rujuk dokumen berikut:
1. `docs/PRD.md` — *Product Requirements Document*, User Stories (US01–US07), dan Acceptance Criteria (AC).
2. `docs/TASKS.md` — Daftar rincian tugas (T01–dst) dan target masing-masing anggota.
3. `docs/ARCHITECTURE.md` — Pola arsitektur, skema 7 tabel database, pembagian folder, dan cara rilis APK.

---

## 3. Aturan Kerja & Batasan File (WAJIB DIPATUHI)
1. **Dilarang Mengubah File di Luar Task:** Setiap anggota/agen **hanya boleh** membuat atau mengubah file di dalam folder eksklusif dan branch miliknya sendiri:
   * **Anggota 1 (Lead / `main`):** `lib/core/`, `lib/features/auth/`, `supabase/`, `docs/`, `AGENTS.md`, `README.md`
   * **Anggota 2 (`feat/anggota2-catalog`):** `lib/features/catalog/`
   * **Anggota 3 (`feat/anggota3-mypets`):** `lib/features/my_pets/`
   * **Anggota 4 (`feat/anggota4-adoption`):** `lib/features/adoption/`
   * **Anggota 5 (`feat/anggota5-transaction`):** `lib/features/chat/`, `lib/features/transaction/`
2. **Dilarang Menambah Package Tanpa Izin:** Tidak diperbolehkan menambahkan dependensi baru di `pubspec.yaml` di luar daftar package minimal (`supabase_flutter`, `provider`, `image_picker`, `flutter_image_compress`, `intl`) tanpa persetujuan Project Lead.
3. **Tiga Aturan Emas Software Engineer:**
   * Satu langkah, satu hasil, satu persetujuan.
   * Jangan menyetujui atau men-commit kode/policy yang tidak dipahami.
   * Rahasia tidak pernah masuk ke chat, kode, atau repository.

---

## 4. Aturan Keamanan (Security Rules)
* **Tanpa Hardcode Key:** `SUPABASE_URL` dan `SUPABASE_ANON_KEY` **wajib** dibaca melalui `String.fromEnvironment` menggunakan flag `--dart-define`.
* **Dilarang Menggunakan `service_role` Key:** Kunci `service_role` tidak boleh pernah ada di kode klien Flutter, chat, atau repository GitHub.
* **File `.env` Terlarang di Repo:** Pastikan `.env` selalu terdaftar di `.gitignore` dan tidak pernah ter-commit.
* **Wajib Row Level Security (RLS):** Seluruh tabel di Supabase wajib mengaktifkan RLS. Hak akses CRUD dan perubahan status Rekber harus ditegakkan di backend (database policy/function), bukan hanya menyembunyikan tombol di UI.
* **Privasi & Aturan Bisnis:**
  * Nomor telepon dan jawaban kuesioner adopsi hanya boleh diakses oleh pihak terkait (pengaju & pemilik hewan).
  * Unggahan iklan yang mengandung kata kunci satwa dilindungi wajib ditolak.

---

## 5. Definition of Done (DoD)
Sebuah task atau Pull Request (PR) dianggap **SELESAI** jika memenuhi seluruh kriteria berikut:
- [ ] Hanya mengubah file di dalam lingkup task dan folder eksklusif anggota terkait.
- [ ] Tidak ada *hardcoded* API key, password, `service_role` key, atau file `.env` pada *diff*.
- [ ] `flutter analyze` berjalan bersih tanpa *error* maupun *warning* kritis.
- [ ] `flutter test` (unit/widget test terkait) lulus 100%.
- [ ] Fitur telah diuji secara nyata di perangkat Android / emulator (termasuk skenario negatif: data kosong & tanpa internet).
- [ ] Jika menyentuh database/RLS, sudah diuji menggunakan **2 akun berbeda** (Akun B gagal mengubah/menghapus data milik Akun A).
- [ ] Pesan commit menyertakan ID task atau konvensi yang jelas (contoh: `T02: fitur autentikasi dan auto-create profile (US01-AC1)`).

---

## 6. Identitas Tim (Wajib Tampil di Halaman About)
Informasi berikut wajib ditampilkan secara akurat pada halaman **About** di dalam aplikasi:

| Peran | Nama Lengkap | NIM |
| :--- | :--- | :--- |
| **Anggota 1 (Project Lead)** | Liam Arta Febrio | 2415051087 |
| **Anggota 2 (Catalog & Wishlist)** | *[Isi Nama Anggota 2]* | *[Isi NIM Anggota 2]* |
| **Anggota 3 (My Pets & Upload)** | *[Isi Nama Anggota 3]* | *[Isi NIM Anggota 3]* |
| **Anggota 4 (Adoption & Screening)** | *[Isi Nama Anggota 4]* | *[Isi NIM Anggota 4]* |
| **Anggota 5 (Chat & Rekber)** | *[Isi Nama Anggota 5]* | *[Isi NIM Anggota 5]* |