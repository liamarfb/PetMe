## Cara Menjalankan Aplikasi

Aplikasi ini menggunakan `--dart-define` agar kredensial Supabase tidak tersimpan di dalam kode.

```bash
flutter pub get
flutter run \
  --dart-define=SUPABASE_URL= https://pmbqcnhbqltceqhyqgyi.supabase.co
  --dart-define=SUPABASE_ANON_KEY= hEPoV9vknnf93ki4Dg9BMA_5fJscYaV