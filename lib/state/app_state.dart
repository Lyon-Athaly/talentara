import 'package:flutter/material.dart';

import '../data/demo_data.dart';
import '../data/models.dart';

/// State frontend saja. Semua perubahan berlaku selama aplikasi terbuka.
/// Saat integrasi Firebase dilakukan, hubungkan metode penyimpanan di sini
/// ke repository Firestore dan ganti login demo dengan Firebase Authentication.
class AppState extends ChangeNotifier {
  AppState({DateTime? now}) {
    final date = now ?? DateTime.now();
    _employees = demoEmployees(date);
    _trainings = demoTrainings(date);
  }

  late List<Employee> _employees;
  late List<Training> _trainings;
  List<Employee> get employees => List.unmodifiable(_employees);
  List<Training> get trainings => List.unmodifiable(_trainings);
  bool signedIn = false;
  int demoRevision = 0;
  int _idSequence = 0;

  Future<void> _commit(
    List<Employee> employees,
    List<Training> trainings,
  ) async {
    _employees = employees;
    _trainings = trainings;
    notifyListeners();
  }

  void login() {
    signedIn = true;
    notifyListeners();
  }

  void logout() {
    signedIn = false;
    notifyListeners();
  }

  String newId(String prefix) =>
      '$prefix-${DateTime.now().microsecondsSinceEpoch}-${++_idSequence}';
  Employee employee(String id) => _employees.firstWhere((e) => e.id == id);
  Training training(String id) => _trainings.firstWhere((t) => t.id == id);
  Future<void> saveEmployee(Employee value) async {
    if (value.name.trim().isEmpty ||
        value.role.trim().isEmpty ||
        !departments.contains(value.department) ||
        !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.email)) {
      throw ArgumentError('Data karyawan belum valid.');
    }
    if (_employees.any(
      (e) =>
          e.id != value.id &&
          e.email.toLowerCase() == value.email.toLowerCase(),
    )) {
      throw ArgumentError('Email sudah digunakan karyawan lain.');
    }
    final assessment = value.assessment;
    if (assessment != null &&
        (assessment.ratings.isEmpty ||
            assessment.objective.trim().isEmpty ||
            assessment.evidence.trim().isEmpty ||
            assessment.ratings.map((r) => r.name).toSet().length !=
                assessment.ratings.length ||
            assessment.ratings.any(
              (r) =>
                  !competencies.contains(r.name) ||
                  r.current < 1 ||
                  r.current > 5 ||
                  r.target < 1 ||
                  r.target > 5 ||
                  r.importance < 1 ||
                  r.importance > 5,
            ))) {
      throw ArgumentError('Lengkapi konteks dan penilaian kompetensi (1–5).');
    }
    final list = [..._employees];
    final index = list.indexWhere((e) => e.id == value.id);
    if (index < 0) {
      list.add(value);
    } else {
      list[index] = value;
    }
    await _commit(list, _trainings);
  }

  Future<void> saveTraining(Training value) async {
    if (value.title.trim().isEmpty ||
        value.provider.trim().isEmpty ||
        value.location.trim().isEmpty ||
        value.description.trim().isEmpty ||
        !competencies.contains(value.competency) ||
        !['Offline', 'Online', 'Hybrid'].contains(value.mode) ||
        value.end.isBefore(value.start) ||
        !value.budget.isFinite ||
        value.budget < 0 ||
        value.capacity < 1 ||
        value.participantIds.length > value.capacity ||
        value.participantIds.toSet().length != value.participantIds.length ||
        value.participantIds.any((id) => !_employees.any((e) => e.id == id))) {
      throw ArgumentError(
        'Periksa judul, tanggal, anggaran, kapasitas, dan peserta.',
      );
    }
    final list = [..._trainings];
    final index = list.indexWhere((t) => t.id == value.id);
    if (index < 0) {
      list.add(value);
    } else {
      list[index] = value;
    }
    await _commit(_employees, list);
  }

  Future<void> advanceTraining(String id) async {
    final item = training(id);
    if (item.status == TrainingStatus.completed) return;
    if (item.participantIds.isEmpty) {
      throw StateError('Tambahkan minimal satu peserta.');
    }
    if (item.status == TrainingStatus.ongoing && !item.canComplete) {
      throw StateError('Lengkapi kehadiran dan nilai peserta yang hadir.');
    }
    await saveTraining(
      item.copyWith(status: TrainingStatus.values[item.status.index + 1]),
    );
  }

  Future<void> saveResult(
    String trainingId,
    String employeeId,
    LearningResult result,
  ) async {
    final item = training(trainingId);
    if (item.status != TrainingStatus.ongoing ||
        !item.participantIds.contains(employeeId)) {
      throw StateError(
        'Evaluasi hanya dapat diisi saat pelatihan berlangsung.',
      );
    }
    if (!result.complete ||
        (result.attended &&
            [
              result.before!,
              result.after!,
            ].any((v) => !v.isFinite || v < 0 || v > 100))) {
      throw ArgumentError('Nilai harus antara 0 dan 100.');
    }
    await saveTraining(
      item.copyWith(results: {...item.results, employeeId: result}),
    );
  }

  Future<void> deleteDraft(String id) async {
    if (training(id).status != TrainingStatus.draft) {
      throw StateError('Hanya draf yang dapat dihapus.');
    }
    await _commit(_employees, _trainings.where((t) => t.id != id).toList());
  }

  Future<void> resetDemo() async {
    demoRevision++;
    final now = DateTime.now();
    await _commit(demoEmployees(now), demoTrainings(now));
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
}

class AppScope extends InheritedNotifier<AppState> {
  const AppScope({super.key, required AppState state, required super.child})
    : super(notifier: state);
  static AppState of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<AppScope>()!.notifier!;
}
