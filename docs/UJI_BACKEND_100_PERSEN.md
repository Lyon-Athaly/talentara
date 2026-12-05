# Checklist penerimaan backend 100%

Source logika telah mencakup seluruh alur di bawah. Status 100% baru dapat
dinyatakan setelah dependency dipasang, rules dipublikasikan, Functions dan
Trigger Email dideploy, lalu setiap skenario benar-benar lulus pada Android.

| No. | Skenario | Bukti lulus |
|---:|---|---|
| 1 | Daftar email/password | Akun muncul di Authentication dan aplikasi membuka layar verifikasi. |
| 2 | Verifikasi email | Email diterima; setelah tautan ditekan, workspace dapat dibuka. |
| 3 | Login email/password | Beranda tampil dan sesi pulih setelah aplikasi dibuka ulang. |
| 4 | Lupa password | Email reset diterima dan password baru dapat digunakan. |
| 5 | Login Google | Pemilih akun tampil; akun dan dokumen `users/{uid}` terbentuk. |
| 6 | Profil dan isolasi UID | Nama/email tampil di profil; akun lain tidak membaca workspace pengguna. |
| 7 | Karyawan | Tambah/edit terbaca kembali dari server dan indeks email konsisten. |
| 8 | TNA | Asesmen tersimpan; prioritas dan laporan di aplikasi sesuai. |
| 9 | Pelatihan | Draf, edit, jadwalkan, mulai, evaluasi, selesai, dan hapus draf berjalan. |
| 10 | Output database | Karyawan, TNA, pelatihan, kalender, dan laporan tampil dari Firestore. |
| 11 | Model notifikasi | Dokumen tampil pada `workspaces/{uid}/notifications` dan di ikon lonceng. |
| 12 | Status baca | Badge berkurang setelah satu/semua notifikasi ditandai dibaca. |
| 13 | FCM | FID tersimpan di `devices`; push diterima foreground, background, dan terminated. |
| 14 | Email lainnya | Email selamat datang, prioritas TNA, dan perubahan status pelatihan diterima. |
| 15 | Security Rules | Klien tidak dapat membuat `mail`/notifikasi palsu atau membaca UID lain. |

Untuk setiap skenario, simpan screenshot aplikasi, Firebase Console, tanggal,
perangkat, hasil aktual, serta ID dokumen yang relevan tanpa menampilkan
password, OAuth secret, service-account key, atau kredensial SMTP.
