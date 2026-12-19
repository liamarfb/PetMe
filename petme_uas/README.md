# PetMe (`petme_uas`)

Platform mobile adopsi dan jual beli hewan peliharaan dengan kuesioner kelayakan adopsi, penahanan dana Rekber internal (auto-selesai 2 × 24 jam), *in-app realtime chat*, dan *hard-rule* pemblokiran satwa dilindungi.

## Persiapan Database (Supabase)

1. Buka **Supabase Dashboard → SQL Editor**.
2. Jalankan migrasi secara berurutan:
   - `supabase/migrations/001_init.sql` *(untuk instalasi baru; jika sudah pernah jalan, jalankan `002_align_schema_and_security.sql`)*
   - `supabase/migrations/003_rekber_rpc_and_realtime.sql` *(Realtime Chat & RPC Rekber)*
   - `supabase/migrations/004_protected_wildlife_trigger.sql` *(Trigger backend pemblokiran satwa dilindungi)*
   - `supabase/migrations/005_fix_adoption_rls.sql` *(Penguatan RLS & transisi status pengajuan adopsi)*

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
