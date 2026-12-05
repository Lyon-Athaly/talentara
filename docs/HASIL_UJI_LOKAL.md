# Hasil pemeriksaan lokal

Tanggal pemeriksaan: 29 November 2026. Runtime pemeriksaan yang tersedia: Flutter 3.47.9 dan Dart 3.13.7. Pemeriksaan tidak mengubah SDK, dependency, `pubspec.yaml`, Gradle, AndroidManifest, maupun konfigurasi Firebase proyek pengguna.

## Hasil

Sembilan pengujian lokal berhasil dan tidak ada kegagalan:

1. Perhitungan TNA, prioritas, serialisasi tanggal, dan revisi.
2. Penyimpanan sesi pada repository demo dan pemisahan data antar-UID.
3. Penolakan email karyawan duplikat tanpa membedakan huruf besar/kecil.
4. Pencegahan formulir dengan revisi lama menimpa data terbaru.
5. Penolakan peserta tidak terdaftar serta kapasitas/daftar peserta tidak valid.
6. Siklus draf, terjadwal, berlangsung, evaluasi, selesai, dan penguncian hasil.
7. Peserta absen, penyelesaian pelatihan, dan penghapusan draf.
8. Login, lima menu, kalender, validasi form, logout, serta pembersihan route/data sesi.
9. Layout pada lebar 320 piksel dan 1280 piksel tanpa exception/overflow.

Ringkasan runner: `LOCAL_CHECKS: 9; FAILURES: 0` dan `All tests passed`.

## Batas hasil

Pengujian lokal memakai implementasi repository in-memory dengan kontrak yang sama. Paket Firebase tidak dipasang ke proyek selama pekerjaan ini sesuai batasan pengguna. Karena itu, source khusus Firebase dan Rules telah ditinjau serta diformat, tetapi belum dikompilasi bersama dependency Firebase milik proyek pengguna, belum dipublikasikan, dan belum dijalankan pada Android/Firebase nyata.

Uji nyata tersedia di `integration_test/firestore_flow_test.dart`. Hasil 70% harus dicatat setelah dependency, project ID, akun uji, Firestore, Authentication, dan Rules milik pengguna disiapkan sesuai `PANDUAN.md`.
