import 'dart:async';

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../data/notification_models.dart';
import '../domain/app_failure.dart';
import '../repositories/auth_gateway.dart';
import '../repositories/hr_repository.dart';
import '../repositories/demo_hr_repository.dart';
import '../repositories/messaging_gateway.dart';
import '../repositories/notification_repository.dart';

/// Mengatur sesi, listener, dan state UI. Tidak menyimpan password/token.
class AppState extends ChangeNotifier {
  AppState({
    required AuthGateway auth,
    required HrRepository repository,
    NotificationRepository? notificationRepository,
    MessagingGateway? messagingGateway,
  // Parameter tetap bernama publik agar constructor dapat dipanggil dari
  // library lain; field internal sengaja bersifat private.
  // ignore: prefer_initializing_formals
  }) : _auth = auth,
       // ignore: prefer_initializing_formals
       _repository = repository,
       _notificationRepository =
           notificationRepository ?? NoopNotificationRepository(),
       _messagingGateway = messagingGateway ?? NoopMessagingGateway() {
    _authSubscription = _auth.authStateChanges().listen(
      (user) {
        unawaited(_setUser(user));
      },
      onError: (Object error) {
        authReady = true;
        sessionError = 'Sesi tidak dapat dibaca. Coba masuk kembali.';
        _notify();
      },
    );
    _foregroundMessageSubscription = _messagingGateway
        .foregroundMessages()
        .listen((message) {
          foregroundPush = message;
          _notify();
        });
    _openedMessageSubscription = _messagingGateway.openedMessages().listen((
      message,
    ) {
      openedPush = message;
      foregroundPush = null;
      final id = message.notificationId;
      if (id != null && _user != null) {
        unawaited(markNotificationRead(id));
      }
      _notify();
    });
  }
  final AuthGateway _auth;
  final HrRepository _repository;
  final NotificationRepository _notificationRepository;
  final MessagingGateway _messagingGateway;
  late final StreamSubscription<AppUser?> _authSubscription;
  late final StreamSubscription<PushMessage> _foregroundMessageSubscription;
  late final StreamSubscription<PushMessage> _openedMessageSubscription;
  StreamSubscription<DataPage<Employee>>? _employeeSubscription;
  StreamSubscription<DataPage<Training>>? _trainingSubscription;
  StreamSubscription<List<AppNotification>>? _notificationSubscription;
  List<Employee> _employees = [];
  List<Training> _trainings = [];
  List<AppNotification> _notifications = [];
  AppUser? _user;
  bool _employeesLoaded = false, _trainingsLoaded = false;
  bool _employeeCache = true, _trainingCache = true;
  bool _disposed = false;
  String? _employeeError, _trainingError;
  int _generation = 0, _idSequence = 0;
  int demoRevision = 0;
  bool authReady = false;
  String? sessionError;
  String? notificationError;
  DateTime? lastServerSync;
  PushPermissionStatus notificationPermission =
      PushPermissionStatus.unavailable;
  PushMessage? foregroundPush;
  PushMessage? openedPush;

  AppUser? get user => _user;
  bool get signedIn => _user != null;
  bool get isDemo => _auth.isDemo;
  bool get requiresEmailVerification =>
      signedIn && !isDemo && !(_user?.emailVerified ?? false);
  bool get isLoading =>
      signedIn &&
      !requiresEmailVerification &&
      (!_employeesLoaded || !_trainingsLoaded);
  bool get fromCache => !isDemo && (_employeeCache || _trainingCache);
  String? get syncError => _employeeError ?? _trainingError;
  List<Employee> get employees => List.unmodifiable(_employees);
  List<Training> get trainings => List.unmodifiable(_trainings);
  List<AppNotification> get notifications => List.unmodifiable(_notifications);
  int get unreadNotifications =>
      _notifications.where((notification) => !notification.isRead).length;
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _setUser(AppUser? user, {bool force = false}) async {
    if (_disposed) return;
    final sameUser = user?.uid == _user?.uid &&
        user?.email == _user?.email &&
        user?.displayName == _user?.displayName &&
        user?.photoUrl == _user?.photoUrl &&
        user?.emailVerified == _user?.emailVerified &&
        _sameProviders(user?.providerIds, _user?.providerIds);
    if (!force && authReady && sameUser) return;
    final generation = ++_generation;
    _user = user;
    authReady = true;
    sessionError = null;
    _employees = [];
    _trainings = [];
    _notifications = [];
    _employeeError = _trainingError = null;
    notificationError = null;
    _employeesLoaded = _trainingsLoaded = false;
    _employeeCache = _trainingCache = true;
    lastServerSync = null;
    _notify();
    final oldEmployees = _employeeSubscription;
    final oldTrainings = _trainingSubscription;
    final oldNotifications = _notificationSubscription;
    _employeeSubscription = null;
    _trainingSubscription = null;
    _notificationSubscription = null;
    await oldEmployees?.cancel();
    await oldTrainings?.cancel();
    await oldNotifications?.cancel();
    try {
      await _messagingGateway.disconnect();
    } catch (_) {
      // Logout/pergantian akun tetap berjalan walau pembersihan device gagal.
    }
    if (_disposed || generation != _generation || user == null) return;
    final uid = user.uid;
    try {
      await _notificationRepository.syncUserProfile(user);
    } catch (error) {
      notificationError = error is AppFailure
          ? error.message
          : 'Profil akun belum dapat disinkronkan.';
      _notify();
    }
    if (requiresEmailVerification) return;

    _notificationSubscription = _notificationRepository
        .watchNotifications(uid)
        .listen(
          (items) {
            if (_disposed || generation != _generation) return;
            _notifications = List.unmodifiable(items);
            notificationError = null;
            _notify();
          },
          onError: (Object error) {
            if (_disposed || generation != _generation) return;
            notificationError = error is AppFailure
                ? error.message
                : 'Notifikasi belum dapat dimuat.';
            _notify();
          },
        );
    _employeeSubscription = _repository
        .watchEmployees(uid)
        .listen(
          (page) {
            if (_disposed || generation != _generation) return;
            _employees = List.unmodifiable(page.items);
            _employeesLoaded = true;
            _employeeCache = page.fromCache;
            _employeeError = null;
            if (!page.fromCache && !isDemo) lastServerSync = DateTime.now();
            _notify();
          },
          onError: (Object error) {
            if (_disposed || generation != _generation) return;
            _employeeError = error is AppFailure
                ? error.message
                : 'Data karyawan belum dapat dimuat.';
            _notify();
          },
        );
    _trainingSubscription = _repository
        .watchTrainings(uid)
        .listen(
          (page) {
            if (_disposed || generation != _generation) return;
            _trainings = List.unmodifiable(page.items);
            _trainingsLoaded = true;
            _trainingCache = page.fromCache;
            _trainingError = null;
            if (!page.fromCache && !isDemo) lastServerSync = DateTime.now();
            _notify();
          },
          onError: (Object error) {
            if (_disposed || generation != _generation) return;
            _trainingError = error is AppFailure
                ? error.message
                : 'Data pelatihan belum dapat dimuat.';
            _notify();
          },
        );
    unawaited(_connectMessaging(uid, generation));
  }

  Future<void> _connectMessaging(String uid, int generation) async {
    try {
      final status = await _messagingGateway.connect(uid);
      if (_disposed || generation != _generation) return;
      notificationPermission = status;
      _notify();
    } catch (error) {
      if (_disposed || generation != _generation) return;
      notificationError = error is AppFailure
          ? error.message
          : 'Layanan push notification belum dapat diaktifkan.';
      _notify();
    }
  }

  String get _uid {
    final user = _user;
    if (user == null) throw const AppFailure('Silakan masuk terlebih dahulu.');
    return user.uid;
  }

  Future<void> login(String email, String password) =>
      _auth.signIn(email, password);
  Future<void> loginWithGoogle() => _auth.signInWithGoogle();
  Future<void> signUp(String name, String email, String password) =>
      _auth.signUp(name, email, password);
  Future<void> logout() async {
    try {
      await _messagingGateway.disconnect();
    } catch (_) {
      // Sesi harus tetap dapat ditutup walaupun device tidak dapat dihapus.
    }
    await _auth.signOut();
  }
  Future<void> resetPassword(String email) => _auth.resetPassword(email);
  Future<void> sendEmailVerification() => _auth.sendEmailVerification();
  Future<void> refreshAccount() => _auth.refreshUser();
  Future<void> reload() => _setUser(_user, force: true);
  Future<void> verifyConnection() => _repository.verifyConnection(_uid);
  Future<PushPermissionStatus> enableNotifications() async {
    notificationPermission = await _messagingGateway
        .requestPermissionAndConnect(_uid);
    _notify();
    return notificationPermission;
  }

  Future<void> markNotificationRead(String id) =>
      _notificationRepository.markRead(_uid, id);
  Future<void> markAllNotificationsRead() =>
      _notificationRepository.markAllRead(_uid);
  void clearForegroundPush() {
    foregroundPush = null;
    _notify();
  }
  String newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${++_idSequence}';
  Employee? findEmployee(String id) {
    for (final e in _employees) {
      if (e.id == id) return e;
    }
    return null;
  }

  Employee employee(String id) =>
      findEmployee(id) ??
      (throw const AppFailure('Karyawan tidak ditemukan. Kembali ke daftar.'));
  Training training(String id) => _trainings.firstWhere(
    (t) => t.id == id,
    orElse: () => throw const AppFailure('Pelatihan tidak ditemukan.'),
  );

  Future<void> saveEmployee(Employee value) =>
      _repository.saveEmployee(_uid, value);
  Future<void> saveTraining(Training value) =>
      _repository.saveTrainingDraft(_uid, value);
  Future<void> advanceTraining(String id, {int? expectedRevision}) =>
      _repository.advanceTraining(
        _uid,
        id,
        expectedRevision ?? training(id).revision,
      );
  Future<void> saveResult(
    String trainingId,
    String employeeId,
    LearningResult result, {
    int? expectedRevision,
  }) => _repository.saveResult(
    _uid,
    trainingId,
    employeeId,
    result,
    expectedRevision ?? training(trainingId).revision,
  );
  Future<void> deleteDraft(String id, {int? expectedRevision}) => _repository
      .deleteDraft(_uid, id, expectedRevision ?? training(id).revision);
  Future<void> resetDemo() async {
    final repo = _repository;
    if (!isDemo || repo is! DemoHrRepository) {
      throw const AppFailure('Reset data hanya tersedia pada mode demo.');
    }
    demoRevision++;
    await repo.resetDemo(_uid);
  }

  List<Employee> get assessed =>
      _employees.where((e) => e.assessment != null).toList();
  List<Employee> get highPriority =>
      assessed.where((e) => e.assessment!.priority == Priority.high).toList();
  double get totalBudget => _trainings.fold(0, (s, t) => s + t.budget);
  List<LearningResult> get completedResults => _trainings
      .where((t) => t.status == TrainingStatus.completed)
      .expand((t) => t.results.values)
      .toList();
  double? get averageImprovement {
    final values = completedResults
        .where((r) => r.attended && r.improvement != null)
        .toList();
    return values.isEmpty
        ? null
        : values.fold<double>(0, (v, r) => v + r.improvement!) / values.length;
  }

  @override
  void dispose() {
    _disposed = true;
    _generation++;
    unawaited(_close());
    super.dispose();
  }

  Future<void> _close() async {
    await _authSubscription.cancel();
    await _foregroundMessageSubscription.cancel();
    await _openedMessageSubscription.cancel();
    await _employeeSubscription?.cancel();
    await _trainingSubscription?.cancel();
    await _notificationSubscription?.cancel();
    await _messagingGateway.dispose();
    await _notificationRepository.dispose();
    await _auth.dispose();
    await _repository.dispose();
  }

  bool _sameProviders(List<String>? first, List<String>? second) {
    final a = first ?? const <String>[];
    final b = second ?? const <String>[];
    if (a.length != b.length) return false;
    return a.toSet().containsAll(b);
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
