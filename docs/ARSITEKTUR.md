# Arsitektur HRIS Pelatihan berbasis TNA

Aplikasi menggunakan Flutter sebagai antarmuka Android dan Firebase sebagai Backend-as-a-Service. Cloud Firestore menyimpan data karyawan, asesmen TNA, rencana pelatihan, evaluasi, profil, perangkat, dan notifikasi. Firebase Authentication menangani email/password, verifikasi email, reset password, dan Google Sign-In. Cloud Functions mengirim FCM serta menulis antrean email yang diproses Trigger Email Extension.

```mermaid
flowchart TB
  subgraph Android["Aplikasi Android — Flutter"]
    UI["Halaman dan formulir"] --> STATE["AppState: sesi dan state tampilan"]
    STATE --> AUTHCLIENT["FirebaseAuthGateway"]
    STATE --> REPO["FirestoreHrRepository"]
    STATE --> NOTIF["Notification Repository + FCM Gateway"]
    STATE --> DOMAIN["Model, validasi, perhitungan TNA"]
    REPO --> DOMAIN
  end
  subgraph Firebase["Layanan Firebase"]
    AUTHCLIENT --> AUTH["Firebase Authentication"]
    AUTH -. "Identitas UID pada permintaan SDK" .-> RULES["Firestore Security Rules"]
    REPO -->|"Transaksi baca/tulis"| RULES
    NOTIF -->|"Profil, FID, status baca"| RULES
    RULES --> DB["Cloud Firestore"]
    DB -->|"Snapshot data dan status cache"| STATE
    DB --> FUNCTIONS["Cloud Functions"]
    FUNCTIONS --> FCM["Firebase Cloud Messaging"]
    FUNCTIONS --> MAIL["Trigger Email Extension"]
    FCM --> NOTIF
  end
  DB --> EMP["employees: profil dan asesmen terbaru"]
  DB --> TRN["trainings: peserta, status, evaluasi"]
  DB --> EMAIL["employeeEmails: indeks email unik"]
  DB --> NTF["notifications dan devices"]
```

Versi gambar tersedia pada `arsitektur_mobile.svg`; source diagram tersedia pada `arsitektur_mobile.mmd`.

## Tanggung jawab komponen

| Komponen | Berkas | Tanggung jawab |
|---|---|---|
| Bootstrap | `lib/main.dart`, `lib/backend/firebase_bootstrap.dart` | Inisialisasi Firebase dari opsi yang dipasok pengguna atau konfigurasi Android yang sudah ada; kegagalan ditampilkan tanpa beralih diam-diam ke demo. |
| Antarmuka | `lib/screens/`, `lib/widgets/` | Login, daftar akun, verifikasi email, Google Sign-In, notifikasi, karyawan, TNA, pelatihan, kalender, evaluasi, dan laporan. |
| State/sesi | `lib/state/app_state.dart`, `lib/app.dart` | Mendengarkan akun dan snapshot; mengosongkan data serta menghapus route lama ketika akun keluar/berganti; menangani loading, error, cache. |
| Domain | `lib/data/models.dart`, `lib/domain/validation.dart` | Gap kompetensi, skor prioritas, validasi peserta/nilai, revisi, aturan perubahan status. Tidak bergantung pada Firebase. |
| Autentikasi | `lib/backend/firebase_auth_gateway.dart` | Daftar, login email/Google, logout, verifikasi email, pemulihan password, dan pemulihan sesi. |
| Akses data | `lib/backend/firestore_hr_repository.dart` | Listener koleksi, transaksi server, indeks email unik, revisi untuk mencegah penimpaan data lama. |
| Notifikasi mobile | `lib/backend/firestore_notification_repository.dart`, `firebase_messaging_gateway.dart` | Profil, FID perangkat, listener notifikasi, badge unread, status baca, serta pesan foreground/background. |
| Otomasi backend | `backend/functions/index.js` | Membuat notifikasi, mengirim FCM, dan menulis antrean email berdasarkan perubahan data. |
| Konversi data | `lib/backend/firestore_codec.dart` | Konversi Timestamp Firestore menjadi DateTime model dan sebaliknya. |
| Otorisasi server | `backend/firestore.rules` | Isolasi UID, pembatasan field, validasi nilai dan status, aturan indeks email. Berkas perlu dipublikasikan oleh pemilik proyek. |
| Demo/pengujian | `lib/main_demo.dart`, `lib/repositories/demo_*` | Implementasi lokal dari kontrak yang sama; tidak dihitung sebagai bukti koneksi Firebase. |

## Batas workspace

Versi ini memakai satu workspace pribadi untuk setiap akun HR: `workspaces/{uid}`. Dua akun HR berbeda tidak otomatis melihat data organisasi yang sama. Label HR Administrator pada UI bukan sistem role bersama. Kebutuhan banyak HR dalam satu perusahaan memerlukan model membership/otorisasi tambahan; belum diimplementasikan pada versi ini.

UID berasal dari Firebase Authentication, bukan diisi melalui formulir. Password dan token tidak ditulis ke dokumen Firestore oleh aplikasi. Firestore Rules tetap memeriksa UID pada server.

## Alur penyimpanan

1. Pengguna login. AppState memasang listener pada `employees` dan `trainings` di workspace UID tersebut.
2. Pengguna mengisi formulir. Validasi domain memeriksa isi data.
3. Repository membuka transaksi dan membaca versi dokumen terbaru. Semua read dilakukan sebelum write.
4. Revisi formulir dibandingkan dengan revisi server. Konflik menghasilkan pesan untuk membuka kembali formulir; tidak menimpa data terbaru.
5. Transaksi menyimpan dokumen, menaikkan `revision`, dan memberi `updatedAt` dari server. Perubahan email karyawan memperbarui indeks email dalam transaksi yang sama.
6. Future penyimpanan selesai setelah transaksi berhasil. Listener memperbarui halaman dan ringkasan laporan.

Transaksi membutuhkan jaringan. Snapshot cache diberi penanda pada UI. Aplikasi tidak mengklaim penulisan berhasil saat offline dan tidak memakai data demo sebagai pengganti kegagalan Firebase.

## Model dokumen

| Path | Field utama | Catatan |
|---|---|---|
| `workspaces/{uid}/employees/{employeeId}` | `id`, `name`, `role`, `department`, `email`, `emailKey`, `assessment`, `revision`, `createdAt`, `updatedAt` | `assessment` boleh null; saat diisi berisi `objective`, `evidence`, `date` Timestamp, dan daftar `ratings`. |
| `workspaces/{uid}/employeeEmails/{emailLowercase}` | `employeeId` | Menjaga email unik per workspace. Tidak dibuat secara manual. |
| `workspaces/{uid}/trainings/{trainingId}` | `id`, `title`, `competency`, `provider`, `location`, `mode`, `description`, `start`, `end`, `budget`, `capacity`, `participantIds`, `status`, `results`, `revision`, `lastEvaluatedEmployeeId`, `createdAt`, `updatedAt` | `start`/`end` Timestamp; `results` map berdasarkan ID peserta. |
| `trainings.results.{employeeId}` | `attended`, `before`, `after` | Nilai 0–100; peserta absen menyimpan before/after null. |
| `users/{uid}` | `email`, `displayName`, `photoUrl`, `providerIds`, `emailVerified` | Profil akun untuk tampilan serta resolusi penerima email. |
| `workspaces/{uid}/devices/{deviceId}` | `installationId`, `platform`, `enabled`, `lastSeenAt` | FID perangkat untuk target push notification. |
| `workspaces/{uid}/notifications/{id}` | `kind`, `title`, `body`, `route`, `entityId`, `readAt`, `createdAt` | Ditulis Cloud Functions; aplikasi hanya membaca dan memperbarui `readAt`. |
| `mail/{id}` | `to`, `message` | Antrean tepercaya untuk Trigger Email Extension; akses aplikasi klien ditolak. |

Dokumen parent `workspaces/{uid}` tidak perlu dibuat terlebih dahulu; Firestore mendukung subkoleksi tanpa dokumen parent berisi field. Nama koleksi dan field harus mengikuti source. Tidak diperlukan composite index karena pencarian, filter, urutan, dan agregasi saat ini dilakukan di aplikasi atas koleksi workspace.

Pembatasan versi studi kasus: maksimal 50 peserta per pelatihan; koleksi workspace dibaca penuh; asesmen menyimpan hasil terbaru, bukan riwayat asesmen; penghapusan karyawan tidak disediakan agar referensi peserta tetap utuh. Anggaran adalah rencana, bukan realisasi biaya.

## Logika TNA

Skala aktual, target, dan bobot adalah 1–5. Gap = maks(0, target − aktual). Skor karyawan = Σ(gap × bobot)/(4 × Σbobot) × 100. Prioritas tinggi ≥50, sedang ≥25 dan <50, rendah <25. Angka tersebut merupakan aturan studi kasus yang dapat disesuaikan, bukan standar TNA universal. Skor dihitung dari data penilaian yang tersimpan; klien tidak menyimpan skor agregat sebagai fakta otoritatif.

Status pelatihan bergerak dari `draft` → `scheduled` → `ongoing` → `completed`. Draf dapat diedit/dihapus. Penjadwalan memerlukan peserta. Penyelesaian memerlukan kehadiran dan nilai setiap peserta yang hadir; setelah selesai hasil dikunci. Laporan memakai data pelatihan yang selesai dan mengecualikan peserta absen dari rata-rata selisih nilai.

## Rujukan implementasi

- [Firebase untuk Flutter](https://firebase.google.com/docs/flutter/setup)
- [Autentikasi email/password](https://firebase.google.com/docs/auth/flutter/password-auth)
- [Transaksi Firestore](https://firebase.google.com/docs/firestore/manage-data/transactions)
- [Pembatasan field melalui Rules](https://firebase.google.com/docs/firestore/security/rules-fields)
