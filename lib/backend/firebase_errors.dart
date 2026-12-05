import 'package:firebase_core/firebase_core.dart';

import '../domain/app_failure.dart';

AppFailure firebaseFailure(Object error) {
  if (error is AppFailure) return error;
  if (error is FirebaseException) {
    final message = switch (error.code) {
      'invalid-credential' ||
      'wrong-password' ||
      'user-not-found' => 'Email atau kata sandi tidak sesuai.',
      'invalid-email' => 'Format email tidak valid.',
      'email-already-in-use' => 'Email tersebut sudah terdaftar.',
      'weak-password' => 'Kata sandi terlalu lemah. Gunakan minimal 8 karakter.',
      'requires-recent-login' =>
        'Silakan keluar dan masuk kembali sebelum melanjutkan.',
      'account-exists-with-different-credential' =>
        'Email sudah terdaftar dengan metode login yang berbeda.',
      'user-disabled' => 'Akun ini dinonaktifkan. Hubungi administrator.',
      'too-many-requests' => 'Terlalu banyak percobaan. Tunggu beberapa saat.',
      'network-request-failed' || 'unavailable' || 'deadline-exceeded' =>
        'Koneksi belum tersedia. Periksa internet, lalu coba lagi.',
      'permission-denied' =>
        'Akses data ditolak. Periksa akun dan aturan akses database.',
      'unauthenticated' => 'Sesi berakhir. Silakan masuk kembali.',
      'failed-precondition' =>
        'Layanan database belum siap. Hubungi administrator.',
      'aborted' => 'Data sedang berubah. Buka kembali formulir lalu coba lagi.',
      'operation-not-allowed' =>
        'Metode login belum diaktifkan oleh administrator.',
      _ => 'Operasi belum berhasil. Silakan coba lagi.',
    };
    return AppFailure(message, code: error.code);
  }
  if (error is FormatException || error is TypeError) {
    return const AppFailure(
      'Format data database tidak sesuai versi aplikasi.',
      code: 'invalid-data',
    );
  }
  return const AppFailure('Operasi belum berhasil. Silakan coba lagi.');
}

Future<T> firebaseGuard<T>(Future<T> Function() operation) async {
  try {
    return await operation();
  } catch (error) {
    throw firebaseFailure(error);
  }
}
