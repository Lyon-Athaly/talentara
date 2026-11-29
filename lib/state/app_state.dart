import 'dart:async';

import 'package:flutter/material.dart';

import '../data/models.dart';
import '../domain/app_failure.dart';
import '../repositories/auth_gateway.dart';
import '../repositories/hr_repository.dart';
import '../repositories/demo_hr_repository.dart';

/// Mengatur sesi, listener, dan state UI. Tidak menyimpan password/token.
class AppState extends ChangeNotifier {
  AppState({required AuthGateway auth, required HrRepository repository})
    : _auth = auth,
      _repository = repository {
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
  }
  final AuthGateway _auth;
  final HrRepository _repository;
  late final StreamSubscription<AppUser?> _authSubscription;
  StreamSubscription<DataPage<Employee>>? _employeeSubscription;
  StreamSubscription<DataPage<Training>>? _trainingSubscription;
  List<Employee> _employees = [];
  List<Training> _trainings = [];
  AppUser? _user;
  bool _employeesLoaded = false, _trainingsLoaded = false;
  bool _employeeCache = true, _trainingCache = true;
  bool _disposed = false;
  String? _employeeError, _trainingError;
  int _generation = 0, _idSequence = 0;
  int demoRevision = 0;
  bool authReady = false;
  String? sessionError;
  DateTime? lastServerSync;

  AppUser? get user => _user;
  bool get signedIn => _user != null;
  bool get isDemo => _auth.isDemo;
  bool get isLoading => signedIn && (!_employeesLoaded || !_trainingsLoaded);
  bool get fromCache => !isDemo && (_employeeCache || _trainingCache);
  String? get syncError => _employeeError ?? _trainingError;
  List<Employee> get employees => List.unmodifiable(_employees);
  List<Training> get trainings => List.unmodifiable(_trainings);
  void _notify() {
    if (!_disposed) notifyListeners();
  }

  Future<void> _setUser(AppUser? user, {bool force = false}) async {
    if (_disposed) return;
    if (!force && authReady && user?.uid == _user?.uid) return;
    final generation = ++_generation;
    _user = user;
    authReady = true;
    sessionError = null;
    _employees = [];
    _trainings = [];
    _employeeError = _trainingError = null;
    _employeesLoaded = _trainingsLoaded = false;
    _employeeCache = _trainingCache = true;
    lastServerSync = null;
    _notify();
    final oldEmployees = _employeeSubscription;
    final oldTrainings = _trainingSubscription;
    _employeeSubscription = null;
    _trainingSubscription = null;
    await oldEmployees?.cancel();
    await oldTrainings?.cancel();
    if (_disposed || generation != _generation || user == null) return;
    final uid = user.uid;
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
  }

  String get _uid {
    final user = _user;
    if (user == null) throw const AppFailure('Silakan masuk terlebih dahulu.');
    return user.uid;
  }

  Future<void> login(String email, String password) =>
      _auth.signIn(email, password);
  Future<void> logout() => _auth.signOut();
  Future<void> resetPassword(String email) => _auth.resetPassword(email);
  Future<void> reload() => _setUser(_user, force: true);
  Future<void> verifyConnection() => _repository.verifyConnection(_uid);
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
    await _employeeSubscription?.cancel();
    await _trainingSubscription?.cancel();
    await _auth.dispose();
    await _repository.dispose();
  }
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
