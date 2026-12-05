# Pengujian penerimaan Android + Firebase — target minimal 70%

**Status saat paket dibuat:** source telah disiapkan; hasil koneksi Android/Firebase milik pengguna belum diverifikasi. Project ID, akun Firebase pengujian, dan proyek Android lengkap belum tersedia dalam workspace. Jangan menuliskan “70% berjalan” hanya karena file source sudah tersedia atau demo lokal dapat dibuka.

Penyebut yang digunakan adalah 10 alur utama di bawah. Persentase lulus = jumlah alur yang benar-benar lulus ÷ 10 × 100%. Target tugas adalah sedikitnya 7 alur lulus, dengan alur 1 dan 2 wajib lulus agar ada bukti login Android dan penyimpanan database nyata. Sepakati rubrik ini dengan dosen jika rubrik resmi berbeda.

| No. | Alur | Langkah dan bukti lulus | Status Android/Firebase |
|---|---|---|---|
| 1 | Login HR | Jalankan APK/aplikasi Android, login akun Firebase; beranda muncul; sign out lalu login kembali. | Belum diuji |
| 2 | Tambah karyawan | Isi form, simpan; dokumen muncul pada `workspaces/{uid}/employees` dan indeks `employeeEmails`. Cocokkan ID. | Belum diuji |
| 3 | Edit karyawan | Ubah jabatan/email, simpan; tampilan dan Console berubah, revisi bertambah, email lama tidak tersangkut pada indeks. | Belum diuji |
| 4 | TNA | Isi aktual 1, target 5, bobot 5 untuk satu kompetensi; skor 100/prioritas tinggi; data asesmen terlihat di Console dan setelah buka kembali. | Belum diuji |
| 5 | Perencanaan | Buat draf dengan peserta terdaftar, tanggal, anggaran; dokumen training dan agenda kalender sesuai. | Belum diuji |
| 6 | Edit draf | Ubah anggaran/jadwal draf; baca ulang; perubahan konsisten pada UI dan server. | Belum diuji |
| 7 | Pelaksanaan | Jadwalkan lalu mulai; status server berubah `draft → scheduled → ongoing`; pelatihan tanpa peserta ditolak. | Belum diuji |
| 8 | Evaluasi dan laporan | Catat hadir, pre-test 50/post-test 85, selesaikan; kenaikan 35 poin untuk satu peserta, hasil terkunci, laporan sesuai data selesai. | Belum diuji |
| 9 | Hapus draf | Buat draf lain, hapus dengan konfirmasi; hilang dari UI dan server. Pelatihan selesai tidak dapat dihapus dari UI. | Belum diuji |
| 10 | Persistensi dan akses | Tutup/buka aplikasi; data kembali dari server pada UID yang sama. Akun lain tidak dapat membaca workspace tersebut. | Belum diuji |

Simpan bukti: versi aplikasi, versi Flutter, identitas perangkat Android, tanggal uji, nama skenario, hasil aktual, screenshot UI, dan ID dokumen Console (tanpa password/token). Untuk nomor 10, catat hasil uji akses ditolak dan pembacaan server setelah membuka ulang aplikasi.

Script integrasi `integration_test/firestore_flow_test.dart` menguji operasi backend terkait pada perangkat Android. Script tersebut tidak menggantikan pemeriksaan manual tampilan, pemasangan APK, dan buka ulang proses aplikasi. Ringkasan `HASIL FIREBASE NYATA: x/10` hanya sah bila script benar-benar dijalankan dengan konfigurasi Firebase Anda dan tidak dilewati.

## Pemeriksaan lokal yang disediakan

`test/domain_repository_test.dart`: perhitungan TNA, serialisasi/revisi, pemisahan UID pada adapter demo, email duplikat, konflik revisi, peserta/kapasitas, perubahan status, evaluasi, dan penghapusan draf.

`test/app_flow_test.dart`: login/navigasi, kalender, validasi form, pembersihan data/route ketika logout, dan layout ponsel/desktop.

Pengujian tersebut memakai repository in-memory. Status terperinci pelaksanaan lokal dicatat pada `docs/HASIL_UJI_LOKAL.md`. Pengujian Rules dan integrasi cloud tetap menunggu konfigurasi serta pelaksanaan pada proyek Anda.
