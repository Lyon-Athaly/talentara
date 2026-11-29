import 'package:firebase_core/firebase_core.dart';

import '../domain/app_failure.dart';

/// Membaca konfigurasi yang dipasok pengguna, tanpa mengubah Gradle/manifest.
/// Android: dapat memakai konfigurasi native yang sudah ada, atau empat
/// --dart-define berikut. Tidak berisi service-account/private key.
class FirebaseBootstrap {
  static Future<FirebaseApp> initialize() async {
    const apiKey = String.fromEnvironment('FIREBASE_API_KEY');
    const appId = String.fromEnvironment('FIREBASE_APP_ID');
    const senderId = String.fromEnvironment('FIREBASE_MESSAGING_SENDER_ID');
    const projectId = String.fromEnvironment('FIREBASE_PROJECT_ID');
    final values = [apiKey, appId, senderId, projectId];
    if (values.any((v) => v.isNotEmpty) && values.any((v) => v.isEmpty)) {
      throw const AppFailure(
        'Konfigurasi Firebase belum lengkap. Ikuti panduan pemasangan aplikasi.',
        code: 'configuration-incomplete',
      );
    }
    if (Firebase.apps.any((a) => a.name == '[DEFAULT]')) return Firebase.app();
    if (values.every((v) => v.isNotEmpty)) {
      return Firebase.initializeApp(
        options: const FirebaseOptions(
          apiKey: apiKey,
          appId: appId,
          messagingSenderId: senderId,
          projectId: projectId,
        ),
      );
    }
    // Jalur ini memerlukan konfigurasi Android Firebase milik pengguna.
    // Tidak ada fallback otomatis ke database demo ketika konfigurasi gagal.
    return Firebase.initializeApp();
  }
}
