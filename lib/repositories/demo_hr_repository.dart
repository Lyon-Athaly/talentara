import 'dart:async';

import '../data/demo_data.dart';
import '../data/models.dart';
import '../domain/app_failure.dart';
import '../domain/validation.dart';
import 'hr_repository.dart';

class _Workspace {
  _Workspace(DateTime now, bool seed) {
    if (seed) {
      employees.addEntries(demoEmployees(now).map((e) => MapEntry(e.id, e)));
      trainings.addEntries(demoTrainings(now).map((t) => MapEntry(t.id, t)));
    }
  }
  final employees = <String, Employee>{};
  final trainings = <String, Training>{};
  final changes = StreamController<void>.broadcast();
}

/// Adapter in-memory untuk demo dan uji kontrak; tidak menulis ke Firebase.
class DemoHrRepository implements HrRepository {
  DemoHrRepository({this.withDemoData = true, DateTime? now})
    : _now = now ?? DateTime.now();
  final bool withDemoData;
  final DateTime _now;
  final _workspaces = <String, _Workspace>{};
  _Workspace _workspace(String uid) {
    if (uid.isEmpty || uid.contains('/')) {
      throw const AppFailure('Sesi tidak valid.');
    }
    return _workspaces.putIfAbsent(uid, () => _Workspace(_now, withDemoData));
  }

  Stream<DataPage<T>> _watch<T>(_Workspace ws, List<T> Function() items) =>
      Stream.multi((output) {
        final sub = ws.changes.stream.listen(
          (_) => output.add(DataPage(items())),
        );
        output.add(DataPage(items()));
        output.onCancel = sub.cancel;
      });
  @override
  Stream<DataPage<Employee>> watchEmployees(String uid) {
    final ws = _workspace(uid);
    return _watch(ws, () => ws.employees.values.toList());
  }

  @override
  Stream<DataPage<Training>> watchTrainings(String uid) {
    final ws = _workspace(uid);
    return _watch(ws, () => ws.trainings.values.toList());
  }

  @override
  Future<void> saveEmployee(String uid, Employee value) async {
    final ws = _workspace(uid);
    validateEmployee(value);
    checkRevision(value.revision, ws.employees[value.id]?.revision ?? 0);
    if (ws.employees.values.any(
      (e) => e.id != value.id && emailKey(e.email) == emailKey(value.email),
    )) {
      throw const AppFailure(
        'Email sudah digunakan oleh karyawan lain.',
        code: 'duplicate-email',
      );
    }
    ws.employees[value.id] = value.copyWith(revision: value.revision + 1);
    ws.changes.add(null);
  }

  @override
  Future<void> saveTrainingDraft(String uid, Training value) async {
    final ws = _workspace(uid), old = _workspace(uid).trainings[value.id];
    validateTraining(value, ws.employees.keys.toSet());
    checkRevision(value.revision, old?.revision ?? 0);
    if ((old != null && old.status != TrainingStatus.draft) ||
        value.status != TrainingStatus.draft ||
        value.results.isNotEmpty) {
      throw const AppFailure('Hanya draf pelatihan yang dapat diedit.');
    }
    ws.trainings[value.id] = value.copyWith(revision: value.revision + 1);
    ws.changes.add(null);
  }

  Training _get(_Workspace ws, String id, int expectedRevision) {
    final current = ws.trainings[id];
    if (current == null) throw const AppFailure('Pelatihan tidak ditemukan.');
    checkRevision(expectedRevision, current.revision);
    return current;
  }

  @override
  Future<void> advanceTraining(
    String uid,
    String id,
    int expectedRevision,
  ) async {
    final ws = _workspace(uid);
    ws.trainings[id] = nextTraining(_get(ws, id, expectedRevision));
    ws.changes.add(null);
  }

  @override
  Future<void> saveResult(
    String uid,
    String trainingId,
    String employeeId,
    LearningResult result,
    int expectedRevision,
  ) async {
    final ws = _workspace(uid);
    final current = _get(ws, trainingId, expectedRevision);
    if (current.status != TrainingStatus.ongoing ||
        !current.participantIds.contains(employeeId)) {
      throw const AppFailure(
        'Evaluasi hanya untuk peserta pelatihan yang berlangsung.',
      );
    }
    validateResult(result);
    ws.trainings[trainingId] = current.copyWith(
      results: {...current.results, employeeId: result},
      revision: current.revision + 1,
    );
    ws.changes.add(null);
  }

  @override
  Future<void> deleteDraft(String uid, String id, int expectedRevision) async {
    final ws = _workspace(uid);
    if (_get(ws, id, expectedRevision).status != TrainingStatus.draft) {
      throw const AppFailure('Hanya draf yang dapat dihapus.');
    }
    ws.trainings.remove(id);
    ws.changes.add(null);
  }

  @override
  Future<void> verifyConnection(String uid) async {
    throw const AppFailure('Mode demo tidak terhubung ke database Firebase.');
  }

  Future<void> resetDemo(String uid) async {
    final ws = _workspace(uid);
    ws.employees
      ..clear()
      ..addEntries(demoEmployees(DateTime.now()).map((e) => MapEntry(e.id, e)));
    ws.trainings
      ..clear()
      ..addEntries(demoTrainings(DateTime.now()).map((t) => MapEntry(t.id, t)));
    ws.changes.add(null);
  }

  @override
  Future<void> dispose() async {
    for (final ws in _workspaces.values) {
      await ws.changes.close();
    }
  }
}
