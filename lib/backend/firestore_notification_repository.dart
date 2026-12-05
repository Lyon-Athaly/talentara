import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../data/notification_models.dart';
import '../domain/app_failure.dart';
import '../repositories/auth_gateway.dart';
import '../repositories/notification_repository.dart';
import 'firebase_errors.dart';

class FirestoreNotificationRepository implements NotificationRepository {
  FirestoreNotificationRepository({FirebaseFirestore? firestore})
    : _db = firestore ?? FirebaseFirestore.instance;

  final FirebaseFirestore _db;

  DocumentReference<Map<String, dynamic>> _workspace(String uid) {
    if (uid.isEmpty || uid.contains('/')) {
      throw const AppFailure('Sesi pengguna tidak valid.');
    }
    return _db.collection('workspaces').doc(uid);
  }

  CollectionReference<Map<String, dynamic>> _notifications(String uid) =>
      _workspace(uid).collection('notifications');

  CollectionReference<Map<String, dynamic>> _devices(String uid) =>
      _workspace(uid).collection('devices');

  String _deviceId(String installationId) => base64Url
      .encode(utf8.encode(installationId))
      .replaceAll('=', '');

  @override
  Stream<List<AppNotification>> watchNotifications(String uid) =>
      _notifications(uid)
          .orderBy('createdAt', descending: true)
          .limit(100)
          .snapshots(includeMetadataChanges: true)
          .map(
            (snapshot) => snapshot.docs.map((doc) {
              final data = doc.data();
              final createdAt = data['createdAt'];
              final readAt = data['readAt'];
              if (createdAt is! Timestamp ||
                  data['title'] is! String ||
                  data['body'] is! String) {
                throw const AppFailure(
                  'Format data notifikasi tidak sesuai.',
                  code: 'invalid-notification',
                );
              }
              return AppNotification(
                id: doc.id,
                kind: NotificationKind.parse(data['kind'] as String?),
                title: data['title'] as String,
                body: data['body'] as String,
                createdAt: createdAt.toDate(),
                entityId: data['entityId'] as String?,
                route: data['route'] as String?,
                readAt: readAt is Timestamp ? readAt.toDate() : null,
              );
            }).toList(growable: false),
          )
          .handleError((Object error, StackTrace stack) {
            Error.throwWithStackTrace(firebaseFailure(error), stack);
          });

  @override
  Future<void> syncUserProfile(AppUser user) => firebaseGuard(() async {
    final ref = _db.collection('users').doc(user.uid);
    await _db.runTransaction((transaction) async {
      final existing = await transaction.get(ref);
      transaction.set(ref, {
        'uid': user.uid,
        'email': user.email,
        'displayName': user.displayName,
        'photoUrl': user.photoUrl,
        'providerIds': user.providerIds,
        'emailVerified': user.emailVerified,
        'createdAt':
            existing.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
    });
  });

  @override
  Future<void> saveDevice(
    String uid, {
    required String installationId,
    required String platform,
  }) => firebaseGuard(() async {
    if (installationId.isEmpty || installationId.length > 512) {
      throw const AppFailure('Identitas perangkat notifikasi tidak valid.');
    }
    final ref = _devices(uid).doc(_deviceId(installationId));
    await _db.runTransaction((transaction) async {
      final existing = await transaction.get(ref);
      transaction.set(ref, {
        'installationId': installationId,
        'platform': platform,
        'enabled': true,
        'createdAt':
            existing.data()?['createdAt'] ?? FieldValue.serverTimestamp(),
        'lastSeenAt': FieldValue.serverTimestamp(),
      });
    });
  });

  @override
  Future<void> removeDevice(String uid, String installationId) =>
      firebaseGuard(() => _devices(uid).doc(_deviceId(installationId)).delete());

  @override
  Future<void> markRead(String uid, String notificationId) =>
      firebaseGuard(() async {
        if (notificationId.isEmpty || notificationId.contains('/')) {
          throw const AppFailure('ID notifikasi tidak valid.');
        }
        await _notifications(uid).doc(notificationId).update({
          'readAt': FieldValue.serverTimestamp(),
        });
      });

  @override
  Future<void> markAllRead(String uid) => firebaseGuard(() async {
    final unread = await _notifications(uid)
        .where('readAt', isNull: true)
        .limit(450)
        .get();
    if (unread.docs.isEmpty) return;
    final batch = _db.batch();
    for (final document in unread.docs) {
      batch.update(document.reference, {'readAt': FieldValue.serverTimestamp()});
    }
    await batch.commit();
  });

  @override
  Future<void> dispose() async {}
}
