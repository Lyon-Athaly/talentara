enum NotificationKind {
  account,
  employee,
  assessment,
  training,
  system;

  static NotificationKind parse(String? value) => values.firstWhere(
    (item) => item.name == value,
    orElse: () => NotificationKind.system,
  );
}

class AppNotification {
  const AppNotification({
    required this.id,
    required this.kind,
    required this.title,
    required this.body,
    required this.createdAt,
    this.entityId,
    this.route,
    this.readAt,
  });

  final String id;
  final NotificationKind kind;
  final String title;
  final String body;
  final DateTime createdAt;
  final String? entityId;
  final String? route;
  final DateTime? readAt;

  bool get isRead => readAt != null;
}

enum PushPermissionStatus {
  unavailable,
  notDetermined,
  denied,
  authorized,
  provisional;

  String get label => switch (this) {
    PushPermissionStatus.unavailable => 'Tidak tersedia',
    PushPermissionStatus.notDetermined => 'Belum diminta',
    PushPermissionStatus.denied => 'Ditolak',
    PushPermissionStatus.authorized => 'Aktif',
    PushPermissionStatus.provisional => 'Aktif sementara',
  };
}

class PushMessage {
  const PushMessage({
    required this.title,
    required this.body,
    this.notificationId,
    this.route,
    this.entityId,
  });

  final String title;
  final String body;
  final String? notificationId;
  final String? route;
  final String? entityId;
}
