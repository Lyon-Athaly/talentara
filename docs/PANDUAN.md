# Panduan memasang source HRIS dan koneksi Firebase

Paket ini berisi source aplikasi, source aturan Firestore, diagram, dan pengujian. Paket tidak memuat/mengganti `pubspec.yaml`, lockfile, file Gradle, AndroidManifest, google-services.json, firebase_options.dart, firebase.json, atau pengaturan SDK. Tidak ada dependency yang dipasang otomatis dan tidak ada konfigurasi Firebase yang dipublikasikan otomatis.

## 1. Salin source

Gabungkan folder `lib`, `backend`, `docs`, `test`, dan `integration_test` ke proyek Flutter Anda. Entry point utama adalah `lib/main.dart` untuk Android/Firebase. `lib/main_demo.dart` adalah demo lokal terpisah. Pertahankan file konfigurasi proyek Anda sendiri. Jika masih ada `test/widget_test.dart` bawaan aplikasi counter, sesuaikan/hapus test lama itu sendiri karena konstruktor dan tampilan aplikasi sudah berbeda.

Komponen UI menggunakan API Flutter 3.35 atau lebih baru. Pengujian lokal memakai runtime Flutter 3.47.9/Dart 3.13.7 yang tersedia. Tidak dilakukan upgrade SDK proyek. Syarat versi native paket Firebase mengikuti versi yang cocok dengan SDK Anda.

## 2. Dependency yang perlu Anda tambahkan

Dari terminal pada root proyek Flutter:

```bash
flutter pub add firebase_core firebase_auth cloud_firestore
flutter pub add google_sign_in firebase_messaging
flutter pub get
```

Perintah ini akan mengubah `pubspec.yaml` dan lockfile ketika Anda jalankan. Perubahan tersebut sengaja diserahkan kepada Anda. Jangan menghapus dependency lain yang sudah ada.

`flutter_localizations` dari SDK Flutter tetap diperlukan seperti versi frontend. Bila belum ada, tambahkan di dalam bagian `dependencies` yang sudah ada:

```yaml
  flutter_localizations:
    sdk: flutter
```

Untuk unit/widget test, proyek Flutter biasanya sudah memiliki `flutter_test` pada `dev_dependencies`. Untuk pengujian integrasi opsional, tambahkan sendiri:

```yaml
dev_dependencies:
  flutter_test:
    sdk: flutter
  integration_test:
    sdk: flutter
```

Gabungkan dengan bagian `dev_dependencies` yang ada, jangan membuat kunci ganda. Jalankan `flutter pub get` setelah mengeditnya. Tidak diperlukan provider, http, shared_preferences, atau `flutter_local_notifications`. Node.js/Firebase Admin hanya diperlukan untuk deployment Cloud Functions, bukan ditanam di aplikasi Flutter.

## 3. Siapkan layanan Firebase melalui Console

Gunakan [Firebase Console](https://console.firebase.google.com/) dan proyek khusus aplikasi/studi kasus ini.

1. Buat/pilih proyek Firebase, lalu daftarkan aplikasi Android. Isikan package name yang persis sama dengan `applicationId` proyek Android Anda. Jangan mengubah applicationId hanya agar sesuai contoh.
2. Pada Authentication, aktifkan metode Email/Password dan Google. Tambahkan SHA-1/SHA-256 Android serta catat Web OAuth Client ID. Akun juga dapat dibuat melalui halaman Daftar pada aplikasi. Akun demo `hr@talentara.demo` bukan akun Firebase otomatis.
3. Buat Cloud Firestore database `(default)` dengan Standard edition / Native mode. Pilih lokasi yang sesuai kebutuhan Anda. Source ini tidak memakai Realtime Database atau database MongoDB-compatible.
4. Buka bagian Rules pada Cloud Firestore, salin source dari `backend/firestore.rules`, lalu Publish setelah Anda meninjaunya. Gunakan database khusus aplikasi ini; jika database juga digunakan aplikasi lain, gabungkan aturan dengan hati-hati dan pertahankan aturan aplikasi tersebut.
5. Jangan menambahkan data koleksi secara manual untuk memulai. Login, buat karyawan melalui UI, lalu buat asesmen dan pelatihan; dokumen dan indeks email dibuat oleh aplikasi.
6. Ikuti `backend/FIREBASE_SETUP_REQUIRED.md` untuk FCM, Cloud Functions, dan Trigger Email Extension. Konfigurasi tersebut tidak dipasang otomatis oleh paket source.

Rules yang disertakan membatasi satu UID ke workspace-nya sendiri. Model ini belum menyediakan workspace perusahaan bersama lintas akun HR.

## 4. Hubungkan tanpa menulis file konfigurasi proyek

Source `FirebaseBootstrap` dapat membaca empat nilai `--dart-define`. Ambil nilai yang benar dari konfigurasi aplikasi Android yang Anda daftarkan di Firebase Console. Bila Anda mengunduh `google-services.json` untuk melihat nilainya, file tersebut tidak perlu ditambahkan ke proyek untuk jalur ini.

| Argumen | Nilai pada konfigurasi Firebase |
|---|---|
| `FIREBASE_API_KEY` | `client` yang package name-nya cocok → `api_key[0].current_key` |
| `FIREBASE_APP_ID` | `client` yang cocok → `client_info.mobilesdk_app_id`; bentuknya `1:...:android:...`, bukan package name |
| `FIREBASE_MESSAGING_SENDER_ID` | `project_info.project_number` |
| `FIREBASE_PROJECT_ID` | `project_info.project_id` |

Perintah satu baris berikut dapat dipakai pada terminal Windows maupun Bash; ganti setiap placeholder dengan nilai proyek Anda:

```bash
flutter run -t lib/main.dart --dart-define=FIREBASE_API_KEY=YOUR_API_KEY --dart-define=FIREBASE_APP_ID=YOUR_ANDROID_APP_ID --dart-define=FIREBASE_MESSAGING_SENDER_ID=YOUR_PROJECT_NUMBER --dart-define=FIREBASE_PROJECT_ID=YOUR_PROJECT_ID --dart-define=GOOGLE_SERVER_CLIENT_ID=YOUR_WEB_OAUTH_CLIENT_ID
```

Pilih perangkat Android saat diminta atau tambahkan `-d ID_PERANGKAT` sesuai `flutter devices`. Keempat argumen harus disertakan kembali saat build/run berikutnya. Opsi aplikasi Firebase bukan service-account/private key; jangan memasukkan kunci Admin SDK ke aplikasi mobile.

Jika proyek Android Anda memang sudah dikonfigurasi untuk Firebase, keempat argumen dapat dihilangkan: source akan mencoba inisialisasi native default. Untuk proyek baru, jalur dart-define di atas paling langsung dengan source yang disertakan.

Alternatif resmi adalah FlutterFire CLI (`flutterfire configure`); tool itu dapat membuat/mengubah file konfigurasi. Jangan menjalankannya bila belum ingin mengubah konfigurasi proyek. Jika Anda memilih jalur CLI, ikuti [panduan resmi](https://firebase.google.com/docs/flutter/setup), dan gunakan `DefaultFirebaseOptions.currentPlatform` yang dihasilkannya pada bootstrap Anda. Paket ini sengaja tidak membuat file tersebut.

## 5. Pemeriksaan Android yang hanya dilakukan jika diperlukan

Koneksi database tetap membutuhkan dependency native dan izin internet Android yang benar. Source Dart tidak bisa menggantikan kebutuhan tersebut.

- Pastikan perangkat/emulator terdeteksi oleh `flutter devices`.
- Jika build menyatakan minSdk/compileSdk/Gradle/Java tidak cocok dengan paket Firebase yang dipilih, ikuti versi minimum pada pesan build dan dokumentasi paket. Jangan melakukan `flutter upgrade`, mengganti Gradle, atau mengubah SDK tanpa meninjau dampaknya pada proyek Anda. Dokumentasi Firebase saat penulisan menyebut perangkat Android 7.0/API 24 atau lebih baru; versi dependency yang Anda pilih menentukan persyaratan build sebenarnya.
- Jika izin internet belum terdapat pada manifest varian yang dijalankan, Anda perlu menambahkannya sendiri di dalam `<manifest>`, di luar `<application>` pada manifest yang sesuai:

```xml
<uses-permission android:name="android.permission.INTERNET" />
```

Untuk APK release, periksa manifest utama, bukan hanya manifest debug. Tidak perlu izin penyimpanan, kamera, lokasi, atau cleartext HTTP untuk alur Firebase ini.

Setelah konfigurasi Anda siap, APK debug dapat dibuat dengan `flutter build apk --debug` disertai empat `--dart-define` yang sama. APK belum dibangun atau diuji pada perangkat Android dalam paket ini.

## 6. Jalankan dan buktikan alur utama

Login menggunakan akun HR Firebase. Buat karyawan → isi asesmen TNA → pilih Rencanakan pelatihan → isi jadwal/anggaran/peserta → simpan draf → jadwalkan → mulai → isi evaluasi peserta → selesaikan → buka Laporan. Periksa dokumen pada Firebase Console. Tutup aplikasi lalu jalankan kembali dengan konfigurasi yang sama untuk membuktikan data tetap ada.

Pada profil HR tersedia “Periksa koneksi database”. Pemeriksaan memakai pembacaan server langsung, bukan cache. Jika gagal, periksa koneksi internet, project ID, database `(default)`, metode login, dan Rules. Pesan “Mode demo” berarti Anda menjalankan `main_demo.dart`; hasil mode itu bukan bukti backend Firebase berjalan.

## 7. Pengujian

Unit/widget test (tanpa koneksi cloud):

```bash
flutter test test/domain_repository_test.dart test/app_flow_test.dart
```

Pengujian backend nyata bersifat opt-in dan memakai akun khusus pengujian. File `integration_test/firestore_flow_test.dart` menulis rekaman berawalan `UJI_`; satu karyawan dan satu pelatihan selesai sengaja ditinggalkan sebagai bukti. Hapus hanya rekaman berawalan tersebut secara manual melalui Console setelah pemeriksaan. Jangan gunakan akun berisi data operasional untuk pengujian ini.

```bash
flutter test integration_test/firestore_flow_test.dart -d ID_ANDROID --dart-define=RUN_FIREBASE_INTEGRATION=true --dart-define=TEST_EMAIL=EMAIL_AKUN_UJI --dart-define=TEST_PASSWORD=PASSWORD_AKUN_UJI --dart-define=FIREBASE_API_KEY=YOUR_API_KEY --dart-define=FIREBASE_APP_ID=YOUR_ANDROID_APP_ID --dart-define=FIREBASE_MESSAGING_SENDER_ID=YOUR_PROJECT_NUMBER --dart-define=FIREBASE_PROJECT_ID=YOUR_PROJECT_ID
```

Jangan membagikan perintah/log yang memuat password akun uji. Pengujian ini akan sign out setelah selesai. Tanpa `RUN_FIREBASE_INTEGRATION=true`, test dilewati dan tidak boleh dicatat sebagai lulus.

Setelah Functions dideploy, jalankan `integration_test/notification_flow_test.dart`
dengan define yang sama serta `RUN_NOTIFICATION_INTEGRATION=true`. Test tersebut
membuat satu draf sementara, menunggu output notifikasi Functions, menguji
`readAt`, lalu menghapus drafnya.

Untuk target backend baru, gunakan `docs/UJI_BACKEND_100_PERSEN.md`. Keberhasilan unit test lokal tidak menggantikan bukti aplikasi Android, Functions, push, dan email yang benar-benar terhubung.

## Rujukan

- [Firebase Flutter setup](https://firebase.google.com/docs/flutter/setup)
- [Opsi inisialisasi Firebase](https://firebase.google.com/support/guides/init-options)
- [Firebase Authentication email/password](https://firebase.google.com/docs/auth/flutter/password-auth)
- [Transaksi Firestore dan kebutuhan koneksi online](https://pub.dev/documentation/cloud_firestore/latest/cloud_firestore/FirebaseFirestore/runTransaction.html)
