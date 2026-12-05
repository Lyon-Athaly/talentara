import '../data/notification_models.dart';

abstract class MessagingGateway {
  Stream<PushMessage> foregroundMessages();
  Stream<PushMessage> openedMessages();
  Future<PushPermissionStatus> connect(String uid);
  Future<PushPermissionStatus> requestPermissionAndConnect(String uid);
  Future<void> disconnect();
  Future<void> dispose();
}

class NoopMessagingGateway implements MessagingGateway {
  @override
  Stream<PushMessage> foregroundMessages() =>
      const Stream<PushMessage>.empty();

  @override
  Stream<PushMessage> openedMessages() => const Stream<PushMessage>.empty();

  @override
  Future<PushPermissionStatus> connect(String uid) async =>
      PushPermissionStatus.unavailable;

  @override
  Future<PushPermissionStatus> requestPermissionAndConnect(String uid) async =>
      PushPermissionStatus.unavailable;

  @override
  Future<void> disconnect() async {}

  @override
  Future<void> dispose() async {}
}
