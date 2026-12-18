# PetMe (`petme_uas`)

Platform mobile adopsi dan jual beli hewan peliharaan dengan kuesioner kelayakan adopsi, penahanan dana Rekber internal (auto-selesai 2 × 24 jam), *in-app realtime chat*, dan *hard-rule* pemblokiran satwa dilindungi.

## Persiapan Database (Supabase)

1. Buka **Supabase Dashboard → SQL Editor**.
2. Untuk instalasi baru, jalankan `supabase/migrations/001_init.sql` lalu `supabase/migrations/003_rekber_rpc_and_realtime.sql`.
3. Jika database sudah pernah menjalankan versi awal `001_init.sql`, jalankan `supabase/migrations/002_align_schema_and_security.sql` lalu `supabase/migrations/003_rekber_rpc_and_realtime.sql` untuk menyelaraskan nama kolom (`images`, `questionnaire_answers`, `seller_id`, `auto_release_at`), mengaktifkan proteksi backend `wallet_balance`, membuat bucket Storage `pet-images`, mengaktifkan Realtime Chat, dan memasang fungsi RPC Rekber.

## Cara Menjalankan Aplikasi

Aplikasi ini menggunakan `--dart-define` agar kredensial Supabase **tidak pernah di-hardcode** di dalam kode maupun repository.

### Windows (PowerShell — 1 baris)
```powershell
flutter pub get
flutter run -d chrome --dart-define=SUPABASE_URL=https://xxxx.supabase.co --dart-define=SUPABASE_PUBLISHABLE_KEY=isi_publishable_key_kamu_di_sini
```

### macOS / Linux (Bash)
```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL=https://xxxx.supabase.co \
  --dart-define=SUPABASE_PUBLISHABLE_KEY=isi_publishable_key_kamu_di_sini
```

> Catatan: Flag lama `--dart-define=SUPABASE_ANON_KEY=...` juga tetap didukung sebagai fallback.

## Verifikasi Kualitas Kode

```powershell
flutter analyze
flutter test
```
