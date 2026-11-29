import '../data/models.dart';

class DataPage<T> {
  const DataPage(this.items, {this.fromCache = false});
  final List<T> items;
  final bool fromCache;
}

/// Semua metode menerima UID dari sesi autentikasi, bukan input form.
abstract class HrRepository {
  Stream<DataPage<Employee>> watchEmployees(String uid);
  Stream<DataPage<Training>> watchTrainings(String uid);
  Future<void> saveEmployee(String uid, Employee employee);
  Future<void> saveTrainingDraft(String uid, Training training);
  Future<void> advanceTraining(String uid, String id, int expectedRevision);
  Future<void> saveResult(
    String uid,
    String trainingId,
    String employeeId,
    LearningResult result,
    int expectedRevision,
  );
  Future<void> deleteDraft(String uid, String id, int expectedRevision);
  Future<void> verifyConnection(String uid);
  Future<void> dispose();
}
