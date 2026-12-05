import '../data/notification_models.dart';
import 'auth_gateway.dart';

abstract class NotificationRepository {
  Stream<List<AppNotification>> watchNotifications(String uid);
  Future<void> syncUserProfile(AppUser user);
  Future<void> saveDevice(
    String uid, {
    required String installationId,
    required String platform,
  });
  Future<void> removeDevice(String uid, String installationId);
  Future<void> markRead(String uid, String notificationId);
  Future<void> markAllRead(String uid);
  Future<void> dispose();
}

class NoopNotificationRepository implements NotificationRepository {
  @override
  Stream<List<AppNotification>> watchNotifications(String uid) =>
      Stream.value(const <AppNotification>[]);

  @override
  Future<void> syncUserProfile(AppUser user) async {}

  @override
  Future<void> saveDevice(
    String uid, {
    required String installationId,
    required String platform,
  }) async {}

  @override
  Future<void> removeDevice(String uid, String installationId) async {}

  @override
  Future<void> markRead(String uid, String notificationId) async {}

  @override
  Future<void> markAllRead(String uid) async {}

  @override
  Future<void> dispose() async {}
}
