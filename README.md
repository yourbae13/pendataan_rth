# Pendataan RTH & Pohon Kota

Aplikasi Flutter Android offline-first untuk mendata ruang terbuka hijau (RTH),
penanaman pohon baru, dan pohon rawan tumbang (SDG 13 & SDG 15).

## Fitur
- Native splash (flutter_native_splash) + splash inisialisasi bertema RTH
- Login/registrasi anggota tim survei (Supabase Auth), sesi pulih otomatis
- Beranda: total pohon/RTH terdata, antrean pending, jumlah pohon rawan tumbang
- 3 tab BottomNav dalam `IndexedStack` (pencarian & filter tidak hilang)
- CRUD offline di SQLite per `user_id`, soft delete + Snackbar UNDO
- Sinkronisasi upload-then-download ke Supabase (UUID + upsert + revision)
- Profil: statistik survei lokal, Mode Gelap (shared_preferences), Keluar

## Menjalankan
1. Jalankan `supabase/schema.sql` di SQL Editor Supabase.
2. Salin `supabase.example.json` menjadi `supabase.json`, isi URL & key.
3. ```
   flutter pub get
   dart run flutter_native_splash:create
   flutter run --dart-define-from-file=supabase.json
   flutter build apk --debug --dart-define-from-file=supabase.json
   ```
