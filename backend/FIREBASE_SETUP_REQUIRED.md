# Konfigurasi yang harus dilakukan pemilik proyek

Folder `backend/functions` hanya berisi source logika. Paket ini tidak membuat
atau mengubah `pubspec.yaml`, Gradle, AndroidManifest, `google-services.json`,
`firebase.json`, package Cloud Functions, maupun konfigurasi Firebase Console.

## Dependency Flutter

Jalankan sendiri dari root proyek:

```powershell
flutter pub add google_sign_in
flutter pub add firebase_messaging
```

Source menargetkan API `google_sign_in` 7.x dan `firebase_messaging` 17.x.

## Google Authentication

1. Firebase Console > Authentication > Sign-in method > Google > Enable.
2. Tambahkan SHA-1 dan SHA-256 aplikasi Android di Project settings.
3. Buat/catat Web OAuth Client ID.
4. Tambahkan saat menjalankan aplikasi:

```powershell
--dart-define=GOOGLE_SERVER_CLIENT_ID="WEB_OAUTH_CLIENT_ID.apps.googleusercontent.com"
```

Jalur ini tidak mewajibkan source mengubah `google-services.json`. Jika memilih
integrasi Gradle resmi, unduh ulang file tersebut setelah Google provider aktif.

## Firebase Cloud Messaging 17.x

API FCM terbaru menggunakan Firebase Installation ID (FID). Tambahkan sendiri
di dalam elemen `<application>` pada `android/app/src/main/AndroidManifest.xml`:

```xml
<meta-data
    android:name="firebase_messaging_installation_id_enabled"
    android:value="true" />
```

Dependency ini membutuhkan Android minSdk yang didukung paket saat dipasang.
Jika `flutter pub add` meminta minSdk 24, lakukan perubahan tersebut sendiri
setelah memeriksa konfigurasi Android proyek.

## Cloud Functions dan email

1. Jalankan `firebase init functions` sendiri dan pilih JavaScript.
2. Salin `backend/functions/index.js` ke `functions/index.js` yang dibuat CLI.
3. Dari folder `functions`, pasang versi yang mendukung FID:

```powershell
npm install firebase-functions firebase-admin@^14.5.0
```

4. Deploy dengan `firebase deploy --only functions`.
5. Instal Firebase Extension **Trigger Email** (`firestore-send-email`).
6. Gunakan nama koleksi email `mail`, lalu isi konfigurasi SMTP milik Anda.

Cloud Functions membutuhkan proyek Firebase dengan billing yang mendukung
deployment. Jangan menaruh password SMTP, service-account key, atau server key
FCM di source Flutter.

## Firestore Rules

Publikasikan isi `backend/firestore.rules` melalui Firebase Console. Rules baru
mengatur `users`, `devices`, dan `notifications`, serta menolak akses klien ke
koleksi `mail`.
