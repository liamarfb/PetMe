# Usulan desain modul katalog (Anggota 2 → Anggota 1)

Dokumen ini membandingkan kode Anggota 1 yang sekarang ada di `main` (commit `8b844a0`, "Ui adjustment dan database variable name adjustment") dengan rancangan katalog Anggota 2 (Beranda, Detail, Filter, Favorit). Tujuannya supaya Anggota 1 bisa memutuskan per poin: **setuju**, **tidak**, atau **diubah**.

Kolom "Keputusan" silakan diisi.

---

## 1. Yang sudah diikuti dari Anggota 1 (tidak perlu diputuskan)

| Bagian | Punya Anggota 1 | Dipakai di katalog |
|---|---|---|
| Arsitektur | Screen → Provider → Repository → Supabase (`docs/architecture.md`) | Sama |
| Kolom foto | `pets.images` (dulu `image_urls`) | `Pet.fromJson` membaca `images` |
| Daftar lokasi | `lib/core/constants/indonesia_regions.dart` ("Kota Denpasar", "Kab. Gianyar") | Filter Provinsi → Kota memakai `IndonesiaRegions.provincesWithCities` |
| Kategori | Nilai yang disimpan form Anggota 3 | Filter memakai nilai yang sama persis (lihat poin 6) |
| Batas folder | AGENTS.md | Anggota 2 hanya mengubah `lib/features/catalog/`, `test/catalog_test.dart`, dan ai-log sendiri |
| Ide alur utama | Kartu "Screening Layak" & "Rekber 2 x 24 Jam" di Beranda sementara | Digabung jadi satu kartu oranye "Adopsi atau beli, semuanya aman" |
| Package | `supabase_flutter`, `provider` | Tidak menambah package baru |

---

## 2. Palet warna

Rancangan katalog memakai palet krem-oranye yang sedikit lebih terang dan hangat. Saat ini palet katalog ada di `lib/features/catalog/preview/petme_preview_theme.dart` (tidak mengubah `app_theme.dart`).

| Peran | `app_theme.dart` (Anggota 1) | Usulan katalog | Keputusan |
|---|---|---|---|
| Latar halaman | `#FFF7ED` | `#F8F2EB` | |
| Kartu / kolom isian | `#FFFFFF` | `#FFFFFF` (sama) | |
| Garis tepi kartu | `#FED7AA` | `#E9DED2` | |
| Tombol utama | `#C2410C` | `#E5692A` | |
| Oranye aksen (ikon, ♡) | `#F97316` | `#E8702F` | |
| Oranye muda | `#FFEDD5` | `#FBE6D6` | |
| Teks utama | `#0F172A` (abu kebiruan) | `#2B2420` (coklat tua) | |
| Teks pendukung | `#475569` | `#6B6159` | |

**Alasan:** teks coklat tua lebih menyatu dengan latar krem, dan oranye `#E5692A` tetap kontras untuk tulisan putih tapi tidak terlalu gelap.

Catatan: form Anggota 3 (`feat/anggota3-mypets`) sudah memakai sebagian warna usulan ini (`#2B2420`, `#6B6159`, `#E9DED2`, `#F8F2EB`, `#E5692A`) dicampur `#C2410C`.

**Kalau disetujui:** nilai di `PetMeColors.light` / `ColorScheme` pada `app_theme.dart` diganti (oleh Anggota 1), lalu katalog berhenti memakai palet sendiri dan membaca `context.petMeColors`.

---

## 3. Badge ADOPSI / DIJUAL

| | Anggota 1 | Usulan katalog | Keputusan |
|---|---|---|---|
| ADOPSI | Biru muda `#DBEAFE`, teks `#1D4ED8` | Hijau penuh `#2E7D5B`, teks putih | |
| DIJUAL | Oranye muda `#FFEDD5`, teks `#C2410C` | Biru tua penuh `#34557F`, teks putih | |

**Alasan:** PRD (Kebutuhan Non-Fungsional, Kemudahan Pakai) meminta alur Adopsi dan Jual Beli "ditandai badge warna kontras". Badge DIJUAL oranye muda terlihat mirip tombol oranye, jadi kurang menonjol.

---

## 4. Halaman awal: Guest boleh lihat katalog

| | Sekarang (`main.dart`) | Usulan | Keputusan |
|---|---|---|---|
| Buka aplikasi tanpa login | `_AuthGate` langsung menampilkan `LoginScreen` | Langsung Beranda katalog | |
| Kapan login diminta | Sebelum masuk aplikasi | Saat menekan ♡ Favorit, Chat, Ajukan adopsi, atau Beli Sekarang | |

**Alasan:** PRD bagian Persona: *"Guest (Pengguna Belum Login): Dapat melihat daftar hewan, mencari/menyaring hewan, dan membuka detail hewan tanpa membuat akun."*

---

## 5. Navigasi bawah & Beranda

| | Sekarang | Usulan | Keputusan |
|---|---|---|---|
| Menu bawah | Beranda, Profil (`NavigationBar` bawaan) | Beranda, Favorit, Chat, Profil. Menu aktif berupa pil oranye | |
| Beranda | `_TemporaryHomeScreen` (kartu sapaan, Alur Utama, Akses Cepat, Logout) | `HomeCatalogScreen` dari `lib/features/catalog/screens/` | |
| Sapaan | Kartu gradasi besar "Halo, [nama]!" + email | Satu baris kecil "Halo, [nama]" yang diketik ulang terus ("Halo, pecinta hewan" untuk Guest) | |
| Profil & Saldo, Tentang, Logout | Di Beranda (Akses Cepat) | Dipindah ke tab Profil. Saldo tidak tampil di Beranda karena data pribadi | |

Cara memasang Beranda katalog di `main.dart` (bagian Anggota 1):

```dart
HomeCatalogScreen(
  catalog: catalogProvider,
  wishlist: wishlistProvider,
  userName: authProvider.userDisplayName, // null untuk Guest
)
```

---

## 6. Kategori hewan

| | PRD | Form Anggota 3 | Katalog sekarang | Keputusan |
|---|---|---|---|---|
| Ikan | "Ikan Hias" | `'Ikan'` | `'Ikan'` (ikut Anggota 3) | |
| Lainnya | Tidak ada | `'Lainnya'` | `'Lainnya'` (ikut Anggota 3) | |

**Usulan:** daftar kategori dipindah ke satu tempat bersama, misalnya `lib/core/constants/pet_categories.dart`, supaya form dan filter tidak pernah beda.

---

## 7. Logo & tipografi

| | Sekarang | Usulan | Keputusan |
|---|---|---|---|
| Logo di Beranda | Kotak ikon + tulisan "PetMe" | Ikon jejak kaki oranye + tulisan "PetMe" dua warna (coklat & oranye) dibelah garis meliuk | |
| Ikon kategori | - | Ikon garis hewan gaya Lucide, digambar Flutter sendiri (tanpa package/emoji) | |
| Font | Roboto bawaan | **Poppins**, dimuat lewat `FontLoader` dari `lib/features/catalog/widgets/petme_fonts.dart` (dipangkas ke huruf Latin, ~98 KB untuk 5 ketebalan). Tidak menambah package dan tidak mengubah `pubspec.yaml`. Supaya dipakai di seluruh aplikasi: panggil `await loadPetMeFonts()` di `main()` dan isi `fontFamily: petMeFontFamily` di `AppTheme` | |

---

## 8. Hal database yang dibutuhkan katalog

| Kebutuhan | Kondisi | Permintaan | Keputusan |
|---|---|---|---|
| Nama pemilik di Detail (T04: "profil owner") | Policy `profiles` perlu dicek apakah orang lain boleh membaca `full_name` | Tambah policy select untuk kolom publik (`full_name`, `city`) atau view `public_profiles` | |
| Info steril | Tidak ada kolom | Cukup ditulis di `medical_info` (tidak perlu kolom baru) | |

---

## 9. Ringkasan yang perlu dijawab

1. Palet warna (poin 2): pakai usulan katalog atau tetap `app_theme.dart`?
2. Badge kontras (poin 3): setuju?
3. Guest langsung ke Beranda (poin 4): setuju?
4. Menu bawah 4 tab + Beranda katalog jadi halaman utama (poin 5): setuju?
5. Daftar kategori bersama di `lib/core` (poin 6): setuju? Siapa yang buat?
6. Font Poppins untuk seluruh aplikasi (poin 7): setuju? (tanpa package baru)
7. Policy baca nama pemilik (poin 8): bisa ditambahkan?
