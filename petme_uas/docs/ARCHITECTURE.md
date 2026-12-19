# Architecture Document: PetMe (v0.1.0)

**Dokumen Acuan:** `docs/PRD.md`, `docs/TASKS.md`, `AGENTS.md`  
**Stack:** Flutter • Provider • Supabase (Auth, PostgreSQL + RLS, Storage, Realtime) • GitHub  

---

## 1. Pola Arsitektur Aplikasi (Screen – Provider – Repository – Supabase)

Aplikasi **PetMe** menggunakan pola arsitektur berlapis berbasis fitur (*Feature-First Layered Architecture*) untuk menjaga pemisahan tanggung jawab dan memudahkan kerja paralel 5 anggota tim:

```text
[ Screen / UI ]  --->  [ Provider (State) ]  --->  [ Repository ]  --->  [ Supabase ]
  (Widgets)             (ChangeNotifier)          (CRUD & Mapping)      (DB/Auth/Storage)
```

1. **Screen (UI Layer):** Hanya merender tampilan, form input, dan memicu aksi ke `Provider`. Tidak boleh memanggil `SupabaseClient` secara langsung.
2. **Provider (State Management):** Mengelola *state* UI (`isLoading`, `errorMessage`, data list/detail) menggunakan package `provider` (`ChangeNotifier`) serta validasi logika bisnis (misal: *hard-rule* blokir kata kunci satwa dilindungi).
3. **Repository (Data Layer):** Menjembatani aplikasi dengan Supabase (query tabel, upload foto ke bucket `pet-images`, stream realtime chat) dan mengubah JSON menjadi model Dart.
4. **Supabase (Backend & Security):** Menangani autentikasi (`auth.users`), penyimpanan data relasional, *Row Level Security (RLS)*, trigger auto-create profil, serta logika keamanan status Rekber.

---

## 2. Pembagian Folder Eksklusif (5 Anggota)

Untuk mencegah konflik *merge* di GitHub, setiap anggota bekerja di *branch* fitur dan folder eksklusif masing-masing:

| Peran & Branch | Folder Eksklusif | Tanggung Jawab Utama |
| :--- | :--- | :--- |
| **Anggota 1 (Lead)**<br>`main` | `lib/core/`, `lib/features/auth/`, `supabase/`, `docs/`, `AGENTS.md`, `README.md` | Pondasi proyek, konfigurasi `--dart-define`, migrasi SQL & RLS, Auth, Profil, Saldo (`wallet_balance`), halaman About, review PR & rilis APK. |
| **Anggota 2**<br>`feat/anggota2-catalog` | `lib/features/catalog/` | Beranda katalog hewan, pencarian & filter (kategori, tipe, dropdown lokasi), detail hewan, dan fitur *Wishlist*. |
| **Anggota 3**<br>`feat/anggota3-mypets` | `lib/features/my_pets/` | Manajemen listing hewan milik sendiri (CRUD), kompresi ($\le 2\text{ MB}$) & upload foto ke `pet-images`, dan *hard-rule* blokir satwa dilindungi. |
| **Anggota 4**<br>`feat/anggota4-adoption` | `lib/features/adoption/` | Form kuesioner kelayakan adopsi, daftar pengajuan masuk/keluar, dan aksi terima/tolak oleh Owner. |
| **Anggota 5**<br>`feat/anggota5-transaction` | `lib/features/chat/`, `lib/features/transaction/` | *In-app realtime chat* per hewan, simulasi pembayaran, alur Rekber (`escrow_held`, `delivered`, `completed`, `disputed`), dan auto-selesai $2 \times 24$ jam. |

---

## 3. Rencana Tabel Database & Relasi (7 Tabel Inti)

Seluruh nominal harga dan saldo menggunakan tipe `NUMERIC(14, 2)`. Semua tabel wajib mengaktifkan **Row Level Security (RLS)**.

| Tabel | Relasi & Kolom Kunci | Keterangan & Aturan RLS |
| :--- | :--- | :--- |
| **`profiles`** | `id` (PK, FK $\to$ `auth.users`), `full_name`, `phone`, `province`, `city`, `bank_name`, `bank_account_number`, `bank_account_name`, `wallet_balance` | Dibuat otomatis via trigger saat Register. Hanya pemilik akun yang bisa mengedit profilnya; `phone` dilindungi privasinya dan `wallet_balance` read-only bagi klien (dilindungi trigger backend). |
| **`pets`** | `id` (PK), `owner_id` (FK $\to$ `profiles`), `name`, `category`, `listing_type` (`adoption`/`sale`), `price`, `province`, `city`, `status` (`available`/`reserved`/`adopted`/`sold`), `images` | Publik/Guest boleh membaca (`SELECT`) data `available`. Hanya `owner_id` yang boleh `INSERT`, `UPDATE`, `DELETE`. |
| **`adoption_requests`** | `id` (PK), `pet_id` (FK $\to$ `pets`), `adopter_id` (FK $\to$ `profiles`), `owner_id` (FK), `questionnaire_answers` (JSONB), `status` (`pending`/`approved`/`rejected`) | Hanya `adopter_id` dan `owner_id` terkait yang dapat membaca jawaban kuesioner. |
| **`transactions`** | `id` (PK), `pet_id` (FK), `buyer_id` (FK), `seller_id` (FK), `amount`, `payment_method`, `status` (`pending`/`escrow_held`/`delivered`/`completed`/`disputed`/`refunded`), `delivered_at`, `auto_release_at` | Hanya `buyer_id` dan `seller_id` yang boleh melihat/memproses transaksi miliknya. Auto-selesai $2 \times 24$ jam setelah `delivered_at` (`auto_release_at`). |
| **`chat_rooms`** | `id` (PK), `pet_id` (FK), `buyer_id` (FK), `seller_id` (FK), `created_at` | Hanya peserta (`buyer_id` atau `seller_id`) yang dapat mengakses ruang chat. |
| **`messages`** | `id` (PK), `room_id` (FK $\to$ `chat_rooms`), `sender_id` (FK), `content`, `created_at` | Menggunakan Supabase Realtime; hanya peserta `room_id` yang boleh `SELECT` dan `INSERT`. |
| **`wishlists`** | `id` (PK), `user_id` (FK $\to$ `profiles`), `pet_id` (FK $\to$ `pets`) | Unik per `(user_id, pet_id)`. Hanya pemilik `user_id` yang dapat mengelola wishlist-nya. |

* **Storage Bucket:** `pet-images` (publik untuk baca, terautentikasi untuk unggah/hapus foto milik sendiri).

---

## 4. Konfigurasi Keamanan (`--dart-define`)

Kunci API Supabase **tidak boleh** ditulis (*hardcode*) di dalam kode atau di-commit ke GitHub (`.env` wajib masuk `.gitignore`). Aplikasi membaca konfigurasi melalui `String.fromEnvironment`:

```dart
// lib/core/config/supabase_config.dart
class SupabaseConfig {
  static const String supabaseUrl = String.fromEnvironment('SUPABASE_URL');
  static const String supabasePublishableKey =
      String.fromEnvironment('SUPABASE_PUBLISHABLE_KEY');
  static const String supabaseAnonKey =
      String.fromEnvironment('SUPABASE_ANON_KEY');
}
```

**Cara Menjalankan Secara Lokal:**
```bash
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=isi_publishable_key_kamu_di_sini
```

---

## 5. Daftar Package Minimal (`pubspec.yaml`)

Penambahan package di luar daftar ini memerlukan persetujuan Project Lead:

* `supabase_flutter`: Integrasi Auth, Database, Storage, dan Realtime.
* `provider`: Manajemen *state* aplikasi.
* `image_picker`: Memilih foto hewan dari galeri/kamera.
* `flutter_image_compress`: Kompresi foto hewan menjadi $\le 2\text{ MB}$ sebelum diunggah.
* `intl`: Format mata uang Rupiah dan tanggal/waktu.

---

## 6. Cara Build & Rilis APK (v0.1.0)

1. Pastikan seluruh pengujian lulus:
   ```bash
   flutter analyze
   flutter test
   ```
2. Pastikan proyek Supabase dalam keadaan aktif (tidak *paused*).
3. Jalankan perintah *build* APK dengan menyuntikkan konfigurasi produksi:
   ```bash
   flutter build apk --release \
     --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
     --dart-define=SUPABASE_PUBLISHABLE_KEY=isi_publishable_key_kamu_di_sini
   ```
4. Ambil file APK di `build/app/outputs/flutter-apk/app-release.apk`.
5. Buat Git Tag `v0.1.0` (`git tag v0.1.0 && git push origin v0.1.0`), lalu unggah file APK ke menu **GitHub Releases** (jangan pernah commit file `.apk` ke dalam repository).