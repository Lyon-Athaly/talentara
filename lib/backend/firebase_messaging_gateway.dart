import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../data/notification_models.dart';
import '../repositories/messaging_gateway.dart';
import '../repositories/notification_repository.dart';
import 'firebase_errors.dart';

/// Handler harus top-level agar tetap tersedia pada isolate background.
/// Payload notifikasi ditampilkan oleh sistem operasi; data permanen dibaca
/// kembali dari koleksi Firestore ketika aplikasi dibuka.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {}

class FirebaseMessagingGateway implements MessagingGateway {
  FirebaseMessagingGateway(
    this._notificationRepository, {
    FirebaseMessaging? messaging,
  }) : _messaging = messaging ?? FirebaseMessaging.instance;

  final NotificationRepository _notificationRepository;
  final FirebaseMessaging _messaging;
  final _foreground = StreamController<PushMessage>.broadcast();
  final _opened = StreamController<PushMessage>.broadcast();
  StreamSubscription<RemoteMessage>? _foregroundSubscription;
  StreamSubscription<RemoteMessage>? _openedSubscription;
  StreamSubscription<String>? _registeredSubscription;
  String? _uid;
  String? _installationId;
  bool _messageListenersReady = false;

  @override
  Stream<PushMessage> foregroundMessages() => _foreground.stream;

  @override
  Stream<PushMessage> openedMessages() => _opened.stream;

  PushMessage _decode(RemoteMessage message) => PushMessage(
    title:
        message.notification?.title ??
        message.data['title'] ??
        'Notifikasi Talentara',
    body: message.notification?.body ?? message.data['body'] ?? '',
    notificationId: message.data['notificationId'],
    route: message.data['route'],
    entityId: message.data['entityId'],
  );

  Future<void> _prepareMessageListeners() async {
    if (_messageListenersReady) return;
    _messageListenersReady = true;
    _foregroundSubscription = FirebaseMessaging.onMessage.listen(
      (message) => _foreground.add(_decode(message)),
    );
    _openedSubscription = FirebaseMessaging.onMessageOpenedApp.listen(
      (message) => _opened.add(_decode(message)),
    );
    final initial = await _messaging.getInitialMessage();
    if (initial != null) _opened.add(_decode(initial));
  }

  PushPermissionStatus _status(AuthorizationStatus status) => switch (status) {
    AuthorizationStatus.authorized => PushPermissionStatus.authorized,
    AuthorizationStatus.provisional => PushPermissionStatus.provisional,
    AuthorizationStatus.denied => PushPermissionStatus.denied,
    AuthorizationStatus.deniedPermanently => PushPermissionStatus.denied,
    AuthorizationStatus.notDetermined => PushPermissionStatus.notDetermined,
  };

  String get _platform => kIsWeb
      ? 'web'
      : switch (defaultTargetPlatform) {
          TargetPlatform.android => 'android',
          TargetPlatform.iOS => 'ios',
          TargetPlatform.macOS => 'macos',
          TargetPlatform.windows => 'windows',
          TargetPlatform.linux => 'linux',
          TargetPlatform.fuchsia => 'fuchsia',
        };

  Future<void> _register() async {
    _registeredSubscription ??= _messaging.onRegistered.listen(
      (installationId) async {
        _installationId = installationId;
        final uid = _uid;
        if (uid != null) {
          try {
            await _notificationRepository.saveDevice(
              uid,
              installationId: installationId,
              platform: _platform,
            );
          } catch (_) {
            // Registrasi FCM tetap valid; sinkronisasi akan dicoba lagi saat
            // connect berikutnya.
          }
        }
      },
    );
    await _messaging.register();
  }

  @override
  Future<PushPermissionStatus> connect(String uid) => firebaseGuard(() async {
    _uid = uid;
    await _prepareMessageListeners();
    final status = _status(
      (await _messaging.getNotificationSettings()).authorizationStatus,
    );
    if (status == PushPermissionStatus.authorized ||
        status == PushPermissionStatus.provisional) {
      await _register();
    }
    return status;
  });

  @override
  Future<PushPermissionStatus> requestPermissionAndConnect(String uid) =>
      firebaseGuard(() async {
        _uid = uid;
        await _prepareMessageListeners();
        final settings = await _messaging.requestPermission(
          alert: true,
          badge: true,
          sound: true,
        );
        final status = _status(settings.authorizationStatus);
        if (status == PushPermissionStatus.authorized ||
            status == PushPermissionStatus.provisional) {
          await _register();
        }
        return status;
      });

  @override
  Future<void> disconnect() => firebaseGuard(() async {
    final uid = _uid;
    final installationId = _installationId;
    _uid = null;
    if (uid != null && installationId != null) {
      await _notificationRepository.removeDevice(uid, installationId);
    }
  });

  @override
  Future<void> dispose() async {
    await _foregroundSubscription?.cancel();
    await _openedSubscription?.cancel();
    await _registeredSubscription?.cancel();
    await _foreground.close();
    await _opened.close();
  }
}
