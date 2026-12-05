import 'package:flutter/material.dart';
import 'package:firebase_messaging/firebase_messaging.dart';

import 'app.dart';
import 'backend/firebase_bootstrap.dart';
import 'backend/firebase_auth_gateway.dart';
import 'backend/firebase_messaging_gateway.dart';
import 'backend/firestore_hr_repository.dart';
import 'backend/firestore_notification_repository.dart';
import 'screens/startup_screen.dart';
import 'state/app_state.dart';

/// Entry point Android/Firebase. Tidak pernah mengganti kegagalan koneksi
/// dengan data demo. Konfigurasi pengguna dijelaskan dalam docs/PANDUAN.md.
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try {
    await FirebaseBootstrap.initialize();
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
    final notificationRepository = FirestoreNotificationRepository();
    runApp(
      MyApp(
        state: AppState(
          auth: FirebaseAuthGateway(),
          repository: FirestoreHrRepository(),
          notificationRepository: notificationRepository,
          messagingGateway: FirebaseMessagingGateway(notificationRepository),
        ),
      ),
    );
  } catch (_) {
    runApp(StartupScreen(onRetry: main));
  }
}
