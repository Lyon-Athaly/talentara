import '../data/models.dart';
import 'app_failure.dart';

String emailKey(String email) => email.trim().toLowerCase();

void checkRevision(int expected, int actual) {
  if (expected != actual) {
    throw const AppFailure(
      'Data telah berubah. Kembali ke daftar, buka kembali formulir, lalu coba lagi.',
      code: 'conflict',
    );
  }
}

void validateEmployee(Employee value) {
  if (value.id.isEmpty ||
      value.id.contains('/') ||
      value.name.trim().isEmpty ||
      value.name.length > 120 ||
      value.role.trim().isEmpty ||
      value.role.length > 120 ||
      !departments.contains(value.department) ||
      value.email.length > 254 ||
      value.email.contains('/') ||
      !RegExp(r'^[^\s@]+@[^\s@]+\.[^\s@]+$').hasMatch(value.email.trim())) {
    throw const AppFailure(
      'Periksa nama, jabatan, departemen, dan email karyawan.',
    );
  }
  final a = value.assessment;
  if (a != null &&
      (a.ratings.isEmpty ||
          a.ratings.length > competencies.length ||
          a.objective.trim().isEmpty ||
          a.objective.length > 3000 ||
          a.evidence.trim().isEmpty ||
          a.evidence.length > 5000 ||
          a.ratings.map((r) => r.name).toSet().length != a.ratings.length ||
          a.ratings.any(
            (r) =>
                !competencies.contains(r.name) ||
                r.current < 1 ||
                r.current > 5 ||
                r.target < 1 ||
                r.target > 5 ||
                r.importance < 1 ||
                r.importance > 5,
          ))) {
    throw const AppFailure('Lengkapi konteks dan penilaian kompetensi (1–5).');
  }
}

void validateTraining(Training value, Set<String> employeeIds) {
  if (value.id.isEmpty ||
      value.id.contains('/') ||
      value.title.trim().isEmpty ||
      value.title.length > 200 ||
      value.provider.trim().isEmpty ||
      value.provider.length > 200 ||
      value.location.trim().isEmpty ||
      value.location.length > 500 ||
      value.description.trim().isEmpty ||
      value.description.length > 5000 ||
      !competencies.contains(value.competency) ||
      !['Offline', 'Online', 'Hybrid'].contains(value.mode) ||
      value.end.isBefore(value.start) ||
      !value.budget.isFinite ||
      value.budget < 0 ||
      value.budget > 1000000000000 ||
      value.capacity < 1 ||
      value.capacity > 50 ||
      value.participantIds.length > value.capacity ||
      value.participantIds.toSet().length != value.participantIds.length ||
      value.participantIds.any((id) => !employeeIds.contains(id))) {
    throw const AppFailure(
      'Periksa detail, tanggal, anggaran, dan peserta. Kapasitas versi ini 1–50 orang.',
    );
  }
}

void validateResult(LearningResult result) {
  if (!result.complete ||
      (!result.attended && (result.before != null || result.after != null)) ||
      (result.attended &&
          [
            result.before!,
            result.after!,
          ].any((n) => !n.isFinite || n < 0 || n > 100))) {
    throw const AppFailure(
      'Nilai harus 0–100. Peserta absen tidak diberi nilai.',
    );
  }
}

Training nextTraining(Training value) {
  if (value.status == TrainingStatus.completed) {
    throw const AppFailure('Pelatihan sudah selesai dan tidak dapat diubah.');
  }
  if (value.participantIds.isEmpty) {
    throw const AppFailure('Tambahkan minimal satu peserta.');
  }
  if (value.status == TrainingStatus.ongoing) {
    if (!value.canComplete) {
      throw const AppFailure('Lengkapi kehadiran dan evaluasi semua peserta.');
    }
    for (final id in value.participantIds) {
      validateResult(value.results[id]!);
    }
  }
  return value.copyWith(
    status: TrainingStatus.values[value.status.index + 1],
    revision: value.revision + 1,
  );
}
