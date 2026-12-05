# Perluasan backend dan notifikasi

## Source yang telah ditambahkan

- Pendaftaran email/password dan pengiriman email verifikasi.
- Login Google dengan Web OAuth Client ID dari `--dart-define`.
- Lupa password, refresh status verifikasi, logout, dan sinkronisasi profil.
- Model Firestore untuk `users`, `devices`, dan `notifications`.
- Listener notifikasi, badge unread, tandai satu/semua dibaca, dan navigasi.
- FCM berbasis Firebase Installation ID untuk foreground, background, dan tap.
- Cloud Functions untuk notifikasi akun, karyawan, TNA, dan status pelatihan.
- Antrean `mail` untuk email selamat datang, prioritas TNA, dan pelatihan.
- Rules untuk profil, device, notifikasi, verifikasi email, serta penolakan akses
  klien terhadap email bebas.
- Checklist penerimaan dan integration test notifikasi.

## File environment yang sengaja tidak diubah/dibuat

- `pubspec.yaml` dan lockfile
- folder/file Gradle
- `AndroidManifest.xml`
- `google-services.json` dan `firebase_options.dart`
- `firebase.json`, `.firebaserc`, serta package Cloud Functions
- konfigurasi SMTP, service-account key, atau secret lain

Semua tindakan yang memang harus mengubah konfigurasi dijelaskan pada
`backend/FIREBASE_SETUP_REQUIRED.md` dan harus dilakukan sendiri oleh pemilik
proyek setelah meninjau dampaknya.
